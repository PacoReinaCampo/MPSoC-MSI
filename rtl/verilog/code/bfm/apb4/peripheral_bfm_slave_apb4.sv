////////////////////////////////////////////////////////////////////////////////
//                                            __ _      _     _               //
//                                           / _(_)    | |   | |              //
//                __ _ _   _  ___  ___ _ __ | |_ _  ___| | __| |              //
//               / _` | | | |/ _ \/ _ \ '_ \|  _| |/ _ \ |/ _` |              //
//              | (_| | |_| |  __/  __/ | | | | | |  __/ | (_| |              //
//               \__, |\__,_|\___|\___|_| |_|_| |_|\___|_|\__,_|              //
//                  | |                                                       //
//                  |_|                                                       //
//                                                                            //
//                                                                            //
//              Peripheral-BFM for MPSoC                                      //
//              Bus Functional Model Slave                                    //
//              AMBA4 APB Bus Interface                                       //
//                                                                            //
////////////////////////////////////////////////////////////////////////////////
// Copyright (c) 2018-2019 by the author(s)
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
// THE SOFTWARE.
//
////////////////////////////////////////////////////////////////////////////////
// Author(s):
//   Paco Reina Campo <pacoreinacampo@queenfield.tech>

module peripheral_bfm_slave_apb4 #(
  parameter PLEN      = 32,
  parameter XLEN      = 32,
  parameter MEM_DEPTH = 256
) (
  // Global Signals
  input logic PRESETn,
  input logic PCLK,

  // APB4 Slave Interface
  input  logic                PSEL,
  input  logic                PENABLE,
  input  logic [  PLEN  -1:0] PADDR,
  input  logic [  XLEN  -1:0] PWDATA,
  output logic [  XLEN  -1:0] PRDATA,
  input  logic                PWRITE,
  input  logic [XLEN/8  -1:0] PSTRB,
  input  logic [         2:0] PPROT,
  output logic                PREADY,
  output logic                PSLVERR
);

  //////////////////////////////////////////////////////////////////////////////
  // Constants
  //////////////////////////////////////////////////////////////////////////////

  import peripheral_apb4_pkg::*;

  localparam BYTES_PER_WORD = XLEN / 8;
  localparam WORD_SHIFT     = $clog2(BYTES_PER_WORD);
  localparam IDX_BITS       = $clog2(MEM_DEPTH);

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  logic [XLEN    -1:0] mem [0:MEM_DEPTH-1];
  logic [IDX_BITS-1:0] addr_idx;
  logic                unused_prot;

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  assign unused_prot = PRESETn ^ (^PADDR) ^ (^PPROT);
  assign addr_idx    = PADDR[WORD_SHIFT +: IDX_BITS];

  assign PREADY  = 1'b1;
  assign PSLVERR = PRESP_OKAY;
  assign PRDATA  = (PSEL && !PWRITE) ? mem[addr_idx] : '0;

  always_ff @(posedge PCLK) begin
    if (PSEL && PENABLE && PWRITE) begin
      for (int b = 0; b < BYTES_PER_WORD; b++) begin
        if (PSTRB[b]) begin
          mem[addr_idx][b*8 +: 8] <= PWDATA[b*8 +: 8];
        end
      end
    end
  end

endmodule
