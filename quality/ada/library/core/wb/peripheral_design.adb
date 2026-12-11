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

   procedure Initialize (Device : out Model; Word_Addressed : Boolean := False)
   is
   begin
      Device := (Master_Count => Device.Master_Count, Target_Count => Device.Target_Count,
                 Word_Addressed => Word_Addressed, others => <>);
   end Initialize;

   function Next_Index (Current, Count : Positive) return Positive is
     (Current mod Count + 1);

   --  Search in round-robin order starting at the next eligible priority.
   function Winner (Device : Model; Initiators : Request_Array) return Natural is
      Index : Positive := Device.Priority;
   begin
      for Count in 1 .. Device.Master_Count loop
         if Initiators (Index).Cyc_I and Initiators (Index).Stb_I then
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
      Owner, Target : Natural := 0;
      Address : Word;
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
         Initialize (Next_State, Device.Word_Addressed);
         return;
      end if;
      Next_State := Device;

      --  A selected Classic transfer retains its route until termination or cancellation.
      if Device.Phase = Idle then
         Owner := Winner (Device, Initiators);
         if Owner /= 0 then
            Address := Initiators (Owner).Adr_I;
            if not Device.Word_Addressed or Address <= 16#3FFF_FFFF# then
               if Device.Word_Addressed then
                  Address := Shift_Left (Address, 2);
               end if;
               Target := Decode_Range (Address, Address, Windows);
            end if;
            Next_State.Priority := Next_Index (Owner, Device.Master_Count);
            if Target = 0 then
               Replies (Owner).Err_O := True;
            else
               Next_State.Owner := Owner;
               Next_State.Target := Target;
               Next_State.Phase := Wait_Target;
            end if;
         end if;
      else
         Owner := Device.Owner;
         Target := Device.Target;
      end if;

      if Target /= 0 then
         if not Initiators (Owner).Cyc_I then
            Next_State.Phase := Idle;
         else
            Requests (Target) := Initiators (Owner);
            if Initiators (Owner).Stb_I then
               Replies (Owner) := Targets (Target);
               if Replies (Owner).Ack_O or Replies (Owner).Err_O then
                  Next_State.Phase := Idle;
               end if;
            end if;
         end if;
      end if;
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
