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
     (A_Valid => True, A_Address => 16#100#, A_Opcode => 4, A_Size => 2, A_Source => 3, others => <>);
   Inputs (2) :=
     (A_Valid => True, A_Address => 16#300#, A_Opcode => 4, A_Size => 2, A_Source => 4, others => <>);
   Step;
   Check (Replies (1).A_Ready and not Replies (2).A_Ready, "one address accepted");
   Inputs (1).A_Valid := False;
   Step;
   Check (Requests (1).A_Valid and Requests (1).A_Source = 3, "latched A request");
   Targets (1).A_Ready := True;
   Step;
   Targets (1) := (D_Valid => True, D_Data => 16#FACE#, D_Source => 3, others => <>);
   Step;
   Check (Replies (1).D_Valid and not Requests (1).D_Ready, "D backpressure");
   Inputs (1).D_Ready := True;
   Step;
   Check (Replies (1).D_Data = 16#FACE# and Requests (1).D_Ready, "D response to owner");
   Step;
   Check (Replies (2).A_Ready, "next initiator accepted");
   Step;
   Check (Replies (2).D_Valid and Replies (2).D_Denied and Replies (2).D_Corrupt and
          Replies (2).D_Source = 4, "denied response retains source");
   Ada.Text_IO.Put_Line ("MSI TL tests passed");
end Peripheral_Test;
