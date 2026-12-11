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
      Awvalid, Awlock, Wvalid, Bready, Arvalid, Arlock, Rready : Boolean := False;
      Wlast : Boolean := False;
      Awaddr, Araddr, Wdata : Word := 0;
      Wstrb : Word := 0;
      Awlen, Arlen : Natural range 0 .. 255 := 0;
      Awid, Arid : Word := 0;
      Awsize, Arsize : Natural := 0;
      Awburst, Arburst : Natural := 0;
      Awcache, Awprot, Awqos, Awregion : Natural := 0;
      Arcache, Arprot, Arqos, Arregion : Natural := 0;
   end record;

   type Bus_Response is record
      Awready, Wready, Arready, Bvalid, Rvalid, Rlast : Boolean := False;
      Bid, Rid : Word := 0;
      Bresp, Rresp : Natural := 0;
      Rdata : Word := 0;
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
   type Phase_Kind is (Idle, Send_AW, Send_W, Wait_B, Send_AR, Wait_R, Drop_W, Error_B, Error_R);
   type Flags is array (Positive range <>) of Boolean;
   type Model (Master_Count, Target_Count : Positive) is record
      Priority : Positive := 1;
      Phase : Phase_Kind := Idle;
      Owner : Positive := 1;
      Target : Natural := 0;
      Prefer_Read : Flags (1 .. Master_Count) := (others => False);
      Saved : Bus_Request;
      Beats_Left : Natural := 0;
      Tag_Width : Positive range 1 .. 32 := 4;
   end record;
end Peripheral_Design;
