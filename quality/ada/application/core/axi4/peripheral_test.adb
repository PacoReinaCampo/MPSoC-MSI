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

   Inputs (1) :=
     (Arvalid => True, Araddr => 16#100#, Arsize => 2, Arburst => 1, Arid => 3, others => <>);
   Inputs (2) :=
     (Arvalid => True, Araddr => 16#2FC#, Arlen => 1, Arsize => 2,
      Arburst => 1, Arid => 4, others => <>);
   Step;
   Check (Replies (1).Arready and not Replies (2).Arready, "round-robin address acceptance");
   Inputs (1).Arvalid := False;
   Targets (1).Arready := True;
   Step;
   Check (Requests (1).Arvalid and Requests (1).Arid = 3, "saved read address");
   Targets (1) := (Rvalid => True, Rid => 3, Rdata => 16#FACE#, Rlast => True, others => <>);
   Step;
   Check (Replies (1).Rvalid and not Requests (1).Rready, "read backpressure");
   Inputs (1).Rready := True;
   Step;
   Check (Replies (1).Rdata = 16#FACE# and Requests (1).Rready, "response returns to owner");
   Step;
   Check (Replies (2).Arready, "second initiator accepted");
   Inputs (2).Arvalid := False;
   Step;
   Check (Replies (2).Rvalid and Replies (2).Rresp = 3 and not Replies (2).Rlast and
          Replies (2).Rid = 4, "cross-window burst rejected");
   Inputs (2).Rready := True;
   Step;
   Check (not Replies (2).Rlast, "first error beat held until accepted");
   Step;
   Check (Replies (2).Rlast and Replies (2).Rresp = 3, "last synthetic error beat");
   Ada.Text_IO.Put_Line ("MSI AXI4 tests passed");
end Peripheral_Test;
