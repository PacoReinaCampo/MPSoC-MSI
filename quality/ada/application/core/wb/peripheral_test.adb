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

with Ada.Text_IO;
with Peripheral_Design; use Peripheral_Design;

procedure Peripheral_Test is
   use type Word;

   Device : Model (2, 2);
   Inputs, Requests : Request_Array (1 .. 2);
   Targets, Replies : Response_Array (1 .. 2);
   Empty_Requests : constant Request_Array (1 .. 2) := (others => (others => <>));
   Windows : constant Window_Array (1 .. 2) :=
     (1 => (Base => 16#100#, Mask => 16#FFFF_FF00#, Enabled => True),
      2 => (Base => 16#200#, Mask => 16#FFFF_FF00#, Enabled => True));

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Check;

   procedure Step is
   begin
      Tick (Device, Inputs, Targets, Windows, False, Requests, Replies);
   end Step;
begin
   Initialize (Device);

   Inputs (1) := (Cyc_I => True, Stb_I => True, Adr_I => 16#100#, others => <>);
   Inputs (2) := (Cyc_I => True, Stb_I => True, Adr_I => 16#200#, others => <>);
   Evaluate (Device, Inputs, Targets, Windows, False, Requests, Replies);
   Check (Requests (1).Cyc_I and not Requests (2).Cyc_I, "combinational first grant");
   Step;
   Check (Requests (1).Cyc_I and not Replies (1).Ack_O, "first grant waits for target");
   Targets (1) := (Ack_O => True, Dat_O => 16#FACE#, others => <>);
   Step;
   Check (Replies (1).Ack_O and Replies (1).Dat_O = 16#FACE#, "response returns to owner");
   Targets (2).Ack_O := True;
   Step;
   Check (Requests (2).Cyc_I and Replies (2).Ack_O, "round-robin grant");
   Inputs (1).Adr_I := 16#300#;
   Step;
   Check (Replies (1).Err_O and Requests = Empty_Requests, "unmapped address");
   Ada.Text_IO.Put_Line ("MSI WB tests passed");
end Peripheral_Test;
