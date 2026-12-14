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
//              Bus Functional Model Master                                   //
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

module peripheral_bfm_master_tl #(
  parameter PLEN     = 32,
  parameter XLEN     = 32,
  parameter TL_SRCW  = 8,
  parameter TL_SINKW = 1,
  parameter TL_SZW   = 3
) (
  // Global Signals
  input logic rst,
  input logic clk,

  // Host Command Interface
  input  logic                req_valid,
  input  logic                req_write,
  input  logic [ TL_SRCW-1:0] req_source,
  input  logic [    PLEN-1:0] req_addr,
  input  logic [    XLEN-1:0] req_wdata,
  input  logic [  XLEN/8-1:0] req_mask,
  output logic                req_ready,
  output logic                rsp_valid,
  output logic [    XLEN-1:0] rsp_rdata,
  output logic                rsp_err,

  // Channel A Signals
  output logic                a_valid,
  input  logic                a_ready,
  output logic [         2:0] a_opcode,
  output logic [         2:0] a_param,
  output logic [  TL_SZW-1:0] a_size,
  output logic [ TL_SRCW-1:0] a_source,
  output logic [    PLEN-1:0] a_address,
  output logic [  XLEN/8-1:0] a_mask,
  output logic [    XLEN-1:0] a_data,
  output logic                a_corrupt,

  // Channel D Signals
  input  logic                d_valid,
  output logic                d_ready,
  input  logic [         2:0] d_opcode,
  input  logic [         1:0] d_param,
  input  logic [  TL_SZW-1:0] d_size,
  input  logic [ TL_SRCW-1:0] d_source,
  input  logic [TL_SINKW-1:0] d_sink,
  input  logic                d_denied,
  input  logic [    XLEN-1:0] d_data,
  input  logic                d_corrupt
);

  //////////////////////////////////////////////////////////////////////////////
  // Constants
  //////////////////////////////////////////////////////////////////////////////

  import peripheral_tl_pkg::*;

  localparam [TL_SZW-1:0] WORD_SIZE = TL_SZW'($clog2(XLEN / 8));

  localparam [1:0] ST_IDLE   = 2'd0;
  localparam [1:0] ST_SEND_A = 2'd1;
  localparam [1:0] ST_WAIT_D = 2'd2;

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  logic [1:0] state;
  logic       unused_d;

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  assign unused_d  = (^d_opcode) ^ (^d_param) ^ (^d_size) ^ (^d_source) ^ (^d_sink);
  assign req_ready = (state == ST_IDLE);

  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      state     <= ST_IDLE;
      a_valid   <= 1'b0;
      a_opcode  <= TL_A_GET;
      a_param   <= 3'd0;
      a_size    <= WORD_SIZE;
      a_source  <= '0;
      a_address <= '0;
      a_mask    <= '0;
      a_data    <= '0;
      a_corrupt <= 1'b0;
      d_ready   <= 1'b0;
      rsp_valid <= 1'b0;
      rsp_rdata <= '0;
      rsp_err   <= 1'b0;
    end else begin
      rsp_valid <= 1'b0;

      case (state)
        ST_IDLE: begin
          if (req_valid) begin
            a_valid   <= 1'b1;
            a_opcode  <= req_write ? ((&req_mask) ? TL_A_PUTFULLDATA : TL_A_PUTPARTIALDATA) : TL_A_GET;
            a_param   <= 3'd0;
            a_size    <= WORD_SIZE;
            a_source  <= req_source;
            a_address <= req_addr;
            a_mask    <= req_mask;
            a_data    <= req_wdata;
            a_corrupt <= 1'b0;
            state     <= ST_SEND_A;
          end
        end

        ST_SEND_A: begin
          if (a_ready) begin
            a_valid <= 1'b0;
            d_ready <= 1'b1;
            state   <= ST_WAIT_D;
          end
        end

        ST_WAIT_D: begin
          if (d_valid) begin
            d_ready   <= 1'b0;
            rsp_valid <= 1'b1;
            rsp_rdata <= d_data;
            rsp_err   <= d_denied | d_corrupt;
            state     <= ST_IDLE;
          end
        end

        default: begin
          state <= ST_IDLE;
        end
      endcase
    end
  end

endmodule
