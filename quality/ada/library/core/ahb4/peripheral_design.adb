-- Copyright (c) 2020-2024 by the author(s)                                      --
--                                                                               --
-- Permission is hereby granted, free of charge, to any person obtaining a copy  --
-- of this software and associated documentation files (the "Software"), to deal --
-- in the Software without restriction, including without limitation the rights  --
-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell     --
-- copies of the Software, and to permit persons to whom the Software is         --
-- furnished to do so, subject to the following conditions:                      --
--                                                                               --
-- The above copyright notice and this permission notice shall be included in    --
-- all copies or substantial portions of the Software.                           --
--                                                                               --
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR    --
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,      --
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE   --
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER        --
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, --
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN     --
-- THE SOFTWARE.                                                                 --
--                                                                               --
-- ============================================================================= --
-- Author(s):                                                                    --
--   Paco Reina Campo <pacoreinacampo@queenfield.tech>                           --
--                                                                               --

with Interfaces; use Interfaces;

package body Peripheral_Design is

   procedure Initialize (Device : out Model)
   is
   begin
      Device := (Master_Count => Device.Master_Count, Target_Count => Device.Target_Count,
                 others => <>);
   end Initialize;

   function Next_Index (Current, Count : Positive) return Positive is
     (Current mod Count + 1);

   --  Search in round-robin order starting at the next eligible priority.
   function Winner (Device : Model) return Natural is
      Index : Positive := Device.Priority;
   begin
      for Count in 1 .. Device.Master_Count loop
         if Device.Pending (Index) then
            return Index;
         end if;
         Index := Next_Index (Index, Device.Master_Count);
      end loop;
      return 0;
   end Winner;

   --  Accept the entire interval only when one well-formed window owns it.
   function Decode_Range (First, Last : Word; Windows : Window_Array) return Natural is
      Address_Mask : constant Word := Word'Last;
      Span, Low, High : Word;
      Selected : Natural := 0;
   begin
      for Index in Windows'Range loop
         if Windows (Index).Enabled then
            Span := Address_Mask xor (Windows (Index).Mask and Address_Mask);
            Low := Windows (Index).Base and Windows (Index).Mask and Address_Mask;
            High := Low or Span;
            if First <= High and Last >= Low then
               if Selected /= 0 or (Span and (Span + 1)) /= 0 or
                 Unsigned_64 (Span) + 1 < 4 or First < Low or Last > High
               then
                  return 0;
               end if;
               Selected := Index;
            end if;
         end if;
      end loop;
      return Selected;
   end Decode_Range;

   procedure Cycle
     (Device     : Model;
      Next_State : out Model;
      Initiators : Request_Array;
      Targets    : Response_Array;
      Windows    : Window_Array;
      Reset      : Boolean;
      Requests   : out Request_Array;
      Replies    : out Response_Array)
   is
      Owner : Natural := Device.Owner;
      Target : Natural := Device.Target;
      Address : Word;
      Completed : Natural := 0;
   begin
      if Initiators'First /= 1 or Initiators'Last /= Device.Master_Count or
        Replies'First /= 1 or Replies'Last /= Device.Master_Count or
        Targets'First /= 1 or Targets'Last /= Device.Target_Count or
        Requests'First /= 1 or Requests'Last /= Device.Target_Count or
        Windows'First /= 1 or Windows'Last /= Device.Target_Count
      then
         raise Constraint_Error with "port arrays must match the model and start at one";
      end if;

      Replies := (others => (others => <>));
      Requests := (others => (others => <>));
      if Reset then
         Initialize (Next_State);
         return;
      end if;
      Next_State := Device;

      case Device.Phase is
         when Idle =>
            Owner := Winner (Device);
            if Owner /= 0 then
               Address := Device.Saved (Owner).Haddr;
               Target := Decode_Range (Address, Address, Windows);
               Next_State.Owner := Owner;
               Next_State.Priority := Next_Index (Owner, Device.Master_Count);
               if Target = 0 or Device.Saved (Owner).Hsize > 2 or
                 Device.Saved (Owner).Hburst /= 0 or Device.Saved (Owner).Htrans /= 2 or
                 Device.Saved (Owner).Hmastlock
               then
                  Next_State.Phase := Error_First;
               else
                  Next_State.Target := Target;
                  Next_State.Phase := Address_Phase;
               end if;
            end if;
         when Address_Phase =>
            --  Present the buffered address before forwarding the current write data.
            Requests (Target).Hsel := Device.Saved (Owner).Hsel;
            Requests (Target).Haddr := Device.Saved (Owner).Haddr;
            Requests (Target).Htrans := Device.Saved (Owner).Htrans;
            Requests (Target).Hsize := Device.Saved (Owner).Hsize;
            Requests (Target).Hburst := Device.Saved (Owner).Hburst;
            Requests (Target).Hprot := Device.Saved (Owner).Hprot;
            Requests (Target).Hmastlock := Device.Saved (Owner).Hmastlock;
            Requests (Target).Hwrite := Device.Saved (Owner).Hwrite;
            Requests (Target).Hready := True;
            Next_State.Phase := Data_Phase;
         when Data_Phase =>
            Requests (Target).Hwdata := Initiators (Owner).Hwdata;
            Replies (Owner).Hresp := Targets (Target).Hresp;
            Replies (Owner).Hrdata := Targets (Target).Hrdata;
            if Targets (Target).Hreadyout then
               Completed := Owner;
               if Initiators (Owner).Hready then
                  Requests (Target).Hready := True;
                  Next_State.Phase := Idle;
               end if;
            end if;
         when Error_First =>
            Replies (Owner).Hresp := True;
            Next_State.Phase := Error_Last;
         when Error_Last =>
            Replies (Owner).Hresp := True;
            Completed := Owner;
            if Initiators (Owner).Hready then
               Next_State.Phase := Idle;
            end if;
      end case;

      --  A free or retiring per-initiator address slot can accept a new address.
      for Index in Initiators'Range loop
         if not Device.Pending (Index) or Completed = Index then
            Replies (Index).Hreadyout := True;
            if Initiators (Index).Hready then
               Next_State.Pending (Index) := Initiators (Index).Hsel and
                 Initiators (Index).Htrans in 2 .. 3;
               if Next_State.Pending (Index) then
                  Next_State.Saved (Index) := Initiators (Index);
               end if;
            end if;
         end if;
      end loop;
   end Cycle;

   procedure Evaluate
     (Device     : Model;
      Initiators : Request_Array;
      Targets    : Response_Array;
      Windows    : Window_Array;
      Reset      : Boolean;
      Requests   : out Request_Array;
      Replies    : out Response_Array)
   is
      Ignored : Model (Device.Master_Count, Device.Target_Count);
   begin
      Cycle (Device, Ignored, Initiators, Targets, Windows, Reset, Requests, Replies);
   end Evaluate;

   procedure Tick
     (Device     : in out Model;
      Initiators : Request_Array;
      Targets    : Response_Array;
      Windows    : Window_Array;
      Reset      : Boolean;
      Requests   : out Request_Array;
      Replies    : out Response_Array)
   is
      Next_State : Model (Device.Master_Count, Device.Target_Count);
   begin
      Cycle (Device, Next_State, Initiators, Targets, Windows, Reset, Requests, Replies);
      Device := Next_State;
   end Tick;
end Peripheral_Design;
