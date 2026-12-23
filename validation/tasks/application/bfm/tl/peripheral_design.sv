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
//              MPSoC-MSI Verification                                        //
//              Tasks BFM Design Wrapper                                      //
//              TileLink TL-UL Bus Interface                                  //
//                                                                            //
////////////////////////////////////////////////////////////////////////////////
// Copyright (c) 2022-2025 by the author(s)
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

// Connect the TileLink bus functional models to the host test interface.
module peripheral_design #(
  // Bus geometry and configuration parameters.
  parameter PLEN      = 32,
  parameter XLEN      = 32,
  parameter TL_SRCW   = 8,
  parameter TL_SINKW  = 1,
  parameter TL_SZW    = 3,
  parameter MEM_DEPTH = 256
) (
  // Clock for TileLink transfers.
  input logic clk,
  input logic rst,

  // Host command and response handshakes.
  input  logic              req_valid,
  input  logic              req_write,
  input  logic [  PLEN-1:0] req_addr,
  input  logic [  XLEN-1:0] req_wdata,
  input  logic [XLEN/8-1:0] req_strb,
  output logic              req_ready,
  output logic              rsp_valid,
  output logic [  XLEN-1:0] rsp_rdata,
  output logic              rsp_err
);
  import peripheral_tl_pkg::*;

  // TileLink request channel.
  logic               a_valid;
  logic               a_ready_slv;
  logic               a_ready;
  logic [        2:0] a_opcode;
  logic [        2:0] a_param;
  logic [ TL_SZW-1:0] a_size;
  logic [TL_SRCW-1:0] a_source;
  logic [   PLEN-1:0] a_address;
  logic [ XLEN/8-1:0] a_mask;
  logic [   XLEN-1:0] a_data;
  logic               a_corrupt;

  // TileLink response channel.
  logic                d_valid_slv;
  logic                d_valid;
  logic                d_ready;
  logic [         2:0] d_opcode_slv;
  logic [         2:0] d_opcode;
  logic [         1:0] d_param_slv;
  logic [         1:0] d_param;
  logic [  TL_SZW-1:0] d_size_slv;
  logic [  TL_SZW-1:0] d_size;
  logic [ TL_SRCW-1:0] d_source_slv;
  logic [ TL_SRCW-1:0] d_source;
  logic [TL_SINKW-1:0] d_sink_slv;
  logic [TL_SINKW-1:0] d_sink;
  logic                d_denied_slv;
  logic                d_denied;
  logic [    XLEN-1:0] d_data_slv;
  logic [    XLEN-1:0] d_data;
  logic                d_corrupt_slv;
  logic                d_corrupt;

  // Address checks for requests outside the implemented memory.
  logic               addr_oob;
  logic               oob_valid_q;
  logic [        2:0] oob_opcode_q;
  logic [ TL_SZW-1:0] oob_size_q;
  logic [TL_SRCW-1:0] oob_source_q;

  assign addr_oob  = (a_address[PLEN-1:10] != '0);
  assign a_ready   = addr_oob ? !oob_valid_q : a_ready_slv;
  assign d_valid   = oob_valid_q ? 1'b1 : d_valid_slv;
  assign d_opcode  = oob_valid_q ? oob_opcode_q : d_opcode_slv;
  assign d_param   = oob_valid_q ? 2'd0 : d_param_slv;
  assign d_size    = oob_valid_q ? oob_size_q : d_size_slv;
  assign d_source  = oob_valid_q ? oob_source_q : d_source_slv;
  assign d_sink    = oob_valid_q ? '0 : d_sink_slv;
  assign d_denied  = oob_valid_q ? 1'b1 : d_denied_slv;
  assign d_data    = oob_valid_q ? '0 : d_data_slv;
  assign d_corrupt = oob_valid_q ? 1'b0 : d_corrupt_slv;

  // Track the response to an unmapped address.
  always_ff @(posedge clk or posedge rst) begin : p_decode_error
    if (rst) begin
      oob_valid_q  <= 1'b0;
      oob_opcode_q <= OPCODE_TL_D_ACCESS_ACK;
      oob_size_q   <= '0;
      oob_source_q <= '0;
    end else begin
      if (oob_valid_q && d_ready) begin
        oob_valid_q <= 1'b0;
      end
      if (a_valid && addr_oob && !oob_valid_q) begin
        oob_valid_q  <= 1'b1;
        oob_opcode_q <= (a_opcode == OPCODE_TL_A_GET) ? OPCODE_TL_D_ACCESS_ACK_DATA : OPCODE_TL_D_ACCESS_ACK;
        oob_size_q   <= a_size;
        oob_source_q <= a_source;
      end
    end
  end

  // Translate host commands into bus transfers.
  peripheral_bfm_master_tl #(
    .PLEN    (PLEN),
    .XLEN    (XLEN),
    .TL_SRCW (TL_SRCW),
    .TL_SINKW(TL_SINKW),
    .TL_SZW  (TL_SZW)
  ) u_bfm_master (
    .rst       (rst),
    .clk       (clk),
    .req_valid (req_valid),
    .req_write (req_write),
    .req_source({TL_SRCW{1'b0}}),
    .req_addr  (req_addr),
    .req_wdata (req_wdata),
    .req_mask  (req_strb),
    .req_ready (req_ready),
    .rsp_valid (rsp_valid),
    .rsp_rdata (rsp_rdata),
    .rsp_err   (rsp_err),
    .a_valid   (a_valid),
    .a_ready   (a_ready),
    .a_opcode  (a_opcode),
    .a_param   (a_param),
    .a_size    (a_size),
    .a_source  (a_source),
    .a_address (a_address),
    .a_mask    (a_mask),
    .a_data    (a_data),
    .a_corrupt (a_corrupt),
    .d_valid   (d_valid),
    .d_ready   (d_ready),
    .d_opcode  (d_opcode),
    .d_param   (d_param),
    .d_size    (d_size),
    .d_source  (d_source),
    .d_sink    (d_sink),
    .d_denied  (d_denied),
    .d_data    (d_data),
    .d_corrupt (d_corrupt)
  );

  // Service the bus with the functional target model.
  peripheral_bfm_slave_tl #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .TL_SRCW  (TL_SRCW),
    .TL_SINKW (TL_SINKW),
    .TL_SZW   (TL_SZW),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_bfm_slave (
    .rst      (rst),
    .clk      (clk),
    .a_valid  (a_valid && !addr_oob),
    .a_ready  (a_ready_slv),
    .a_opcode (a_opcode),
    .a_param  (a_param),
    .a_size   (a_size),
    .a_source (a_source),
    .a_address(a_address),
    .a_mask   (a_mask),
    .a_data   (a_data),
    .a_corrupt(a_corrupt),
    .d_valid  (d_valid_slv),
    .d_ready  (d_ready && !oob_valid_q),
    .d_opcode (d_opcode_slv),
    .d_param  (d_param_slv),
    .d_size   (d_size_slv),
    .d_source (d_source_slv),
    .d_sink   (d_sink_slv),
    .d_denied (d_denied_slv),
    .d_data   (d_data_slv),
    .d_corrupt(d_corrupt_slv)
  );
endmodule
