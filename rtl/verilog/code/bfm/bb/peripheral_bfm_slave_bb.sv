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
//              BackBone Bus Interface                                        //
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

module peripheral_bfm_slave_bb #(
  parameter PLEN      = 14,
  parameter XLEN      = 16,
  parameter MEM_DEPTH = 256
) (
  // Global Signals
  input logic puc_rst,
  input logic mclk,

  // BackBone Bus Target Interface
  input  logic [  PLEN  -1:0] per_addr,
  input  logic                per_en,
  input  logic [XLEN/8  -1:0] per_we,
  input  logic [  XLEN  -1:0] per_din,
  output logic [  XLEN  -1:0] per_dout
);

  //////////////////////////////////////////////////////////////////////////////
  // Constants
  //////////////////////////////////////////////////////////////////////////////

  localparam BYTES_PER_WORD = XLEN / 8;
  localparam IDX_BITS       = $clog2(MEM_DEPTH);

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  logic [XLEN    -1:0] mem [0:MEM_DEPTH-1];
  logic [IDX_BITS-1:0] addr_idx;
  logic                unused_addr;

  genvar i;

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  // BackBone Bus per_addr is a 14-bit word address (logical byte address = {per_addr, 1'b0})
  assign unused_addr = ^per_addr;
  assign addr_idx    = per_addr[IDX_BITS-1:0];

  // BackBone Bus OR-bus combinational read: drives 0 when unselected or during write
  assign per_dout    = (per_en && !(|per_we)) ? mem[addr_idx] : '0;

  generate
    for (i = 0; i < MEM_DEPTH; i = i + 1) begin : gen_mem
      always_ff @(posedge mclk or posedge puc_rst) begin
        if (puc_rst) begin
          mem[i] <= '0;
        end else if (per_en && (addr_idx == IDX_BITS'(i))) begin
          for (int b = 0; b < BYTES_PER_WORD; b++) begin
            if (per_we[b]) begin
              mem[i][b*8 +: 8] <= per_din[b*8 +: 8];
            end
          end
        end
      end
    end
  endgenerate

endmodule
