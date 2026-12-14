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
//              TileLink Bus Interface                                        //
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

module peripheral_bfm_slave_tl #(
  parameter PLEN      = 32,
  parameter XLEN      = 32,
  parameter TL_SRCW   = 8,
  parameter TL_SINKW  = 1,
  parameter TL_SZW    = 3,
  parameter MEM_DEPTH = 256
) (
  // Global Signals
  input logic rst,
  input logic clk,

  // Channel A Signals
  input  logic                a_valid,
  output logic                a_ready,
  input  logic [         2:0] a_opcode,
  input  logic [         2:0] a_param,
  input  logic [  TL_SZW-1:0] a_size,
  input  logic [ TL_SRCW-1:0] a_source,
  input  logic [    PLEN-1:0] a_address,
  input  logic [  XLEN/8-1:0] a_mask,
  input  logic [    XLEN-1:0] a_data,
  input  logic                a_corrupt,

  // Channel D Signals
  output logic                d_valid,
  input  logic                d_ready,
  output logic [         2:0] d_opcode,
  output logic [         1:0] d_param,
  output logic [  TL_SZW-1:0] d_size,
  output logic [ TL_SRCW-1:0] d_source,
  output logic [TL_SINKW-1:0] d_sink,
  output logic                d_denied,
  output logic [    XLEN-1:0] d_data,
  output logic                d_corrupt
);

  //////////////////////////////////////////////////////////////////////////////
  // Constants
  //////////////////////////////////////////////////////////////////////////////

  import peripheral_tl_pkg::*;

  localparam BYTES_PER_WORD = XLEN / 8;
  localparam WORD_SHIFT     = $clog2(BYTES_PER_WORD);
  localparam IDX_BITS       = $clog2(MEM_DEPTH);

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  logic [XLEN    -1:0] mem [0:MEM_DEPTH-1];
  logic                resp_pending;
  logic                unused_a;

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  assign unused_a = (^a_address) ^ (^a_param) ^ a_corrupt;
  assign a_ready  = !resp_pending;
  assign d_valid  = resp_pending;

  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      resp_pending <= 1'b0;
      d_opcode     <= TL_D_ACCESSACK;
      d_param      <= 2'd0;
      d_size       <= '0;
      d_source     <= '0;
      d_sink       <= '0;
      d_denied     <= 1'b0;
      d_data       <= '0;
      d_corrupt    <= 1'b0;
    end else begin
      if (resp_pending && d_ready) begin
        resp_pending <= 1'b0;
      end

      if (a_valid && !resp_pending) begin
        resp_pending <= 1'b1;
        d_param      <= 2'd0;
        d_size       <= a_size;
        d_source     <= a_source;
        d_sink       <= '0;
        d_denied     <= 1'b0;
        d_corrupt    <= 1'b0;
        if (a_opcode == TL_A_GET) begin
          d_opcode <= TL_D_ACCESSACKDATA;
          d_data   <= mem[a_address[WORD_SHIFT +: IDX_BITS]];
        end else begin
          d_opcode <= TL_D_ACCESSACK;
          d_data   <= '0;
          for (int b = 0; b < BYTES_PER_WORD; b++) begin
            if (a_mask[b]) begin
              mem[a_address[WORD_SHIFT +: IDX_BITS]][b*8 +: 8] <= a_data[b*8 +: 8];
            end
          end
        end
      end
    end
  end

endmodule
