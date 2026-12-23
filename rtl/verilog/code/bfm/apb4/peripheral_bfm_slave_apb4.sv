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

// Service APB4 transactions using local storage.
module peripheral_bfm_slave_apb4 #(
  // Bus geometry and configuration parameters.
  parameter PLEN      = 32,
  parameter XLEN      = 32,
  parameter MEM_DEPTH = 256
) (
  // Global Signals
  input logic preset_n,
  input logic pclk,

  // APB4 Slave Interface
  input  logic                psel,
  input  logic                penable,
  input  logic [  PLEN  -1:0] paddr,
  input  logic [  XLEN  -1:0] pwdata,
  output logic [  XLEN  -1:0] prdata,
  input  logic                pwrite,
  input  logic [XLEN/8  -1:0] pstrb,
  input  logic [         2:0] pprot,
  output logic                pready,
  output logic                pslverr
);

  import peripheral_apb4_pkg::*;

  // Address geometry of the word array.
  localparam BYTES_PER_WORD = XLEN / 8;
  localparam WORD_SHIFT = $clog2(BYTES_PER_WORD);  // Omit byte offset bits.
  localparam IDX_BITS = $clog2(MEM_DEPTH);  // Bits per word index.

  // Storage indexed by the decoded word address.
  logic [XLEN    -1:0] mem         [0:MEM_DEPTH-1];
  logic [IDX_BITS-1:0] addr_idx;
  logic                unused_prot;

  assign unused_prot = preset_n ^ (^paddr) ^ (^pprot);
  assign addr_idx    = paddr[WORD_SHIFT+:IDX_BITS];

  assign pready  = 1'b1;
  assign pslverr = PRESP_OKAY;
  assign prdata  = (psel && !pwrite) ? mem[addr_idx] : '0;

  // Commit writes to the selected storage location.
  always_ff @(posedge pclk) begin : p_write_memory
    if (psel && penable && pwrite) begin
      for (int b = 0; b < BYTES_PER_WORD; b++) begin
        if (pstrb[b]) begin
          mem[addr_idx][b*8+:8] <= pwdata[b*8+:8];
        end
      end
    end
  end

endmodule
