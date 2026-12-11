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

   procedure Initialize (Device : out Model; Tag_Width : Positive := 4)
   is
   begin
      Device := (Master_Count => Device.Master_Count, Target_Count => Device.Target_Count,
                 Tag_Width => Tag_Width, others => <>);
   end Initialize;

   function Next_Index (Current, Count : Positive) return Positive is
     (Current mod Count + 1);

   --  Search in round-robin order starting at the next eligible priority.
   function Winner (Device : Model; Initiators : Request_Array) return Natural is
      Index : Positive := Device.Priority;
   begin
      for Count in 1 .. Device.Master_Count loop
         if Initiators (Index).Awvalid or Initiators (Index).Arvalid then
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
                 First < Low or Last > High
               then
                  return 0;
               end if;
               Selected := Index;
            end if;
         end if;
      end loop;
      return Selected;
   end Decode_Range;

   --  Decode the inclusive footprint of a FIXED, INCR, or WRAP burst.
   function Burst_Target
     (Address : Word; Length, Size, Kind : Natural; Locked : Boolean;
      Windows : Window_Array) return Natural
   is
      Beats, Beat_Size, Aligned, Span : Unsigned_64;
      First, Last : Unsigned_64;
   begin
      if Locked or Size > 2 or Kind > 2 or Length > 255 then
         return 0;
      end if;
      Beats := Unsigned_64 (Length) + 1;
      Beat_Size := 2 ** Size;
      First := Unsigned_64 (Address);
      Aligned := First / Beat_Size * Beat_Size;
      case Kind is
         when 0 =>
            if Beats > 16 then
               return 0;
            end if;
            Last := Aligned + Beat_Size - 1;
         when 1 =>
            Last := Aligned + Beats * Beat_Size - 1;
         when others =>
            if First /= Aligned or Beats not in 2 | 4 | 8 | 16 then
               return 0;
            end if;
            Span := Beats * Beat_Size;
            First := Aligned / Span * Span;
            Last := First + Span - 1;
      end case;
      if Last > Unsigned_64 (Word'Last) or First / 4096 /= Last / 4096 then
         return 0;
      end if;
      return Decode_Range (Word (First), Word (Last), Windows);
   end Burst_Target;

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
   begin
      if Initiators'First /= 1 or Initiators'Last /= Device.Master_Count or
        Replies'First /= 1 or Replies'Last /= Device.Master_Count or
        Targets'First /= 1 or Targets'Last /= Device.Target_Count or
        Requests'First /= 1 or Requests'Last /= Device.Target_Count or
        Windows'First /= 1 or Windows'Last /= Device.Target_Count
      then
         raise Constraint_Error with "port arrays must match the model and start at one";
      end if;

      declare
         Tag_Limit : constant Unsigned_64 := 2 ** Device.Tag_Width;
      begin
         for Item of Initiators loop
            if Unsigned_64 (Item.Awid) >= Tag_Limit or Unsigned_64 (Item.Arid) >= Tag_Limit then
               raise Constraint_Error with "initiator ID exceeds configured width";
            end if;
         end loop;
         for Item of Targets loop
            if Unsigned_64 (Item.Bid) >= Tag_Limit or Unsigned_64 (Item.Rid) >= Tag_Limit then
               raise Constraint_Error with "target ID exceeds configured width";
            end if;
         end loop;
      end;
      Replies := (others => (others => <>));
      Requests := (others => (others => <>));
      if Reset then
         Initialize (Next_State, Device.Tag_Width);
         return;
      end if;
      Next_State := Device;

      case Device.Phase is
         when Idle =>
            Owner := Winner (Device, Initiators);
            if Owner /= 0 then
               Next_State.Owner := Owner;
               Next_State.Priority := Next_Index (Owner, Device.Master_Count);
               Next_State.Saved := Initiators (Owner);
               if Initiators (Owner).Arvalid and
                 (Device.Prefer_Read (Owner) or not Initiators (Owner).Awvalid)
               then
                  Replies (Owner).Arready := True;
                  Next_State.Prefer_Read (Owner) := False;
                  Next_State.Beats_Left := Initiators (Owner).Arlen + 1;
                  Target := Burst_Target
                    (Initiators (Owner).Araddr, Initiators (Owner).Arlen,
                     Initiators (Owner).Arsize, Initiators (Owner).Arburst,
                     Initiators (Owner).Arlock, Windows);
                  Next_State.Phase := (if Target = 0 then Error_R else Send_AR);
               else
                  Replies (Owner).Awready := True;
                  Next_State.Prefer_Read (Owner) := True;
                  Next_State.Beats_Left := Initiators (Owner).Awlen + 1;
                  Target := Burst_Target
                    (Initiators (Owner).Awaddr, Initiators (Owner).Awlen,
                     Initiators (Owner).Awsize, Initiators (Owner).Awburst,
                     Initiators (Owner).Awlock, Windows);
                  Next_State.Phase := (if Target = 0 then Drop_W else Send_AW);
               end if;
               Next_State.Target := Target;
            end if;
         when Send_AW =>
            Requests (Target).Awvalid := Device.Saved.Awvalid;
            Requests (Target).Awaddr := Device.Saved.Awaddr;
            Requests (Target).Awlen := Device.Saved.Awlen;
            Requests (Target).Awsize := Device.Saved.Awsize;
            Requests (Target).Awburst := Device.Saved.Awburst;
            Requests (Target).Awid := Device.Saved.Awid;
            Requests (Target).Awlock := Device.Saved.Awlock;
            Requests (Target).Awcache := Device.Saved.Awcache;
            Requests (Target).Awprot := Device.Saved.Awprot;
            Requests (Target).Awqos := Device.Saved.Awqos;
            Requests (Target).Awregion := Device.Saved.Awregion;
            if Targets (Target).Awready then
               Next_State.Phase := Send_W;
            end if;
         when Send_AR =>
            Requests (Target).Arvalid := Device.Saved.Arvalid;
            Requests (Target).Araddr := Device.Saved.Araddr;
            Requests (Target).Arlen := Device.Saved.Arlen;
            Requests (Target).Arsize := Device.Saved.Arsize;
            Requests (Target).Arburst := Device.Saved.Arburst;
            Requests (Target).Arid := Device.Saved.Arid;
            Requests (Target).Arlock := Device.Saved.Arlock;
            Requests (Target).Arcache := Device.Saved.Arcache;
            Requests (Target).Arprot := Device.Saved.Arprot;
            Requests (Target).Arqos := Device.Saved.Arqos;
            Requests (Target).Arregion := Device.Saved.Arregion;
            if Targets (Target).Arready then
               Next_State.Phase := Wait_R;
            end if;
         when Send_W =>
            Requests (Target).Wvalid := Initiators (Owner).Wvalid;
            Requests (Target).Wdata := Initiators (Owner).Wdata;
            Requests (Target).Wstrb := Initiators (Owner).Wstrb;
            Requests (Target).Wlast := Initiators (Owner).Wlast;
            Replies (Owner).Wready := Targets (Target).Wready;
            if Initiators (Owner).Wvalid and Targets (Target).Wready and
              Initiators (Owner).Wlast
            then
               Next_State.Phase := Wait_B;
            end if;
         when Wait_B =>
            Replies (Owner).Bvalid := Targets (Target).Bvalid;
            Replies (Owner).Bid := Targets (Target).Bid;
            Replies (Owner).Bresp := Targets (Target).Bresp;
            Requests (Target).Bready := Initiators (Owner).Bready;
            if Targets (Target).Bvalid and Initiators (Owner).Bready then
               Next_State.Phase := Idle;
            end if;
         when Wait_R =>
            Replies (Owner).Rvalid := Targets (Target).Rvalid;
            Replies (Owner).Rid := Targets (Target).Rid;
            Replies (Owner).Rdata := Targets (Target).Rdata;
            Replies (Owner).Rresp := Targets (Target).Rresp;
            Replies (Owner).Rlast := Targets (Target).Rlast;
            Requests (Target).Rready := Initiators (Owner).Rready;
            if Targets (Target).Rvalid and Initiators (Owner).Rready and Targets (Target).Rlast then
               Next_State.Phase := Idle;
            end if;
         when Drop_W =>
            --  Drain every beat of a rejected AW before issuing its single B response.
            Replies (Owner).Wready := True;
            if Initiators (Owner).Wvalid then
               Next_State.Beats_Left := Device.Beats_Left - 1;
               if Device.Beats_Left = 1 then
                  Next_State.Phase := Error_B;
               end if;
            end if;
         when Error_B =>
            Replies (Owner) := (Bvalid => True, Bresp => 3, Bid => Device.Saved.Awid, others => <>);
            if Initiators (Owner).Bready then
               Next_State.Phase := Idle;
            end if;
         when Error_R =>
            --  Synthesize the complete rejected read burst, holding it under stalls.
            Replies (Owner) := (Rvalid => True, Rresp => 3, Rid => Device.Saved.Arid,
                                Rlast => Device.Beats_Left = 1, others => <>);
            if Initiators (Owner).Rready then
               Next_State.Beats_Left := Device.Beats_Left - 1;
               if Device.Beats_Left = 1 then
                  Next_State.Phase := Idle;
               end if;
            end if;
      end case;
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
