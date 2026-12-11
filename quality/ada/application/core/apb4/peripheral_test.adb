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

   Inputs (1) := (Psel => True, Paddr => 16#100#, others => <>);
   Inputs (2) := (Psel => True, Paddr => 16#200#, others => <>);
   Step;
   Check (Requests = Empty_Requests, "arbitration captures selection");
   Inputs (1).Penable := True;
   Step;
   Check (Requests (1).Psel and not Requests (1).Penable, "downstream setup");
   Step;
   Check (Requests (1).Penable and not Replies (1).Pready, "downstream wait");
   Targets (1) := (Pready => True, Prdata => 16#FACE#, others => <>);
   Step;
   Check (Replies (1).Pready and Replies (1).Prdata = 16#FACE#, "response returns to owner");
   Inputs (2).Penable := True;
   Step;
   Step;
   Check (Requests (2).Psel and not Requests (1).Psel, "round-robin next setup");
   Targets (2).Pready := True;
   Step;
   Inputs (1).Paddr := 16#300#;
   Step;
   Step;
   Step;
   Check (Replies (1).Pready and Replies (1).Pslverr, "unmapped response");
   Ada.Text_IO.Put_Line ("MSI APB4 tests passed");
end Peripheral_Test;
