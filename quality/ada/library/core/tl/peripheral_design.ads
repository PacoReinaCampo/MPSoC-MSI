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

with Interfaces;

package Peripheral_Design is
   subtype Word is Interfaces.Unsigned_32;
   use type Word;

   type Bus_Request is record
      A_Valid, A_Corrupt, D_Ready : Boolean := False;
      A_Opcode : Natural := 0;
      A_Param : Natural := 0;
      A_Source : Word := 0;
      A_Size : Natural := 0;
      A_Address, A_Data : Word := 0;
      A_Mask : Word := 0;
   end record;

   type Bus_Response is record
      A_Ready, D_Valid, D_Denied, D_Corrupt : Boolean := False;
      D_Opcode, D_Param, D_Size, D_Sink : Natural := 0;
      D_Source : Word := 0;
      D_Data : Word := 0;
   end record;

   type Request_Array is array (Positive range <>) of Bus_Request;
   type Response_Array is array (Positive range <>) of Bus_Response;

   --  Each enabled window uses a high-bit mask and an aligned power-of-two span.
   type Target_Window is record
      Base, Mask : Word := 0;
      Enabled : Boolean := False;
   end record;
   type Window_Array is array (Positive range <>) of Target_Window;

   type Model (Master_Count, Target_Count : Positive) is private;

   procedure Initialize (Device : out Model; Tag_Width : Positive := 4);

   --  Observe combinational outputs without advancing the arbitration state.
   procedure Evaluate
     (Device     : Model;
      Initiators : Request_Array;
      Targets    : Response_Array;
      Windows    : Window_Array;
      Reset      : Boolean;
      Requests   : out Request_Array;
      Replies    : out Response_Array);

   --  Return the same outputs as Evaluate and commit one edge.
   procedure Tick
     (Device     : in out Model;
      Initiators : Request_Array;
      Targets    : Response_Array;
      Windows    : Window_Array;
      Reset      : Boolean;
      Requests   : out Request_Array;
      Replies    : out Response_Array);

private
   type Phase_Kind is (Idle, Send_A, Wait_D, Denied_D);

   type Model (Master_Count, Target_Count : Positive) is record
      Priority : Positive := 1;
      Phase : Phase_Kind := Idle;
      Owner : Positive := 1;
      Target : Natural := 0;
      Saved : Bus_Request;
      Tag_Width : Positive range 1 .. 32 := 4;
   end record;
end Peripheral_Design;
