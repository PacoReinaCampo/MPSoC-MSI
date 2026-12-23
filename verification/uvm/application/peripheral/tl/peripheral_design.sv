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
//              UVM PERIPHERAL MSI Crossbar Wrapper                           //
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

// Connect the TileLink interconnect to the verification targets.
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

  // TileLink request channel.
  input  logic               a_valid,
  output logic               a_ready,
  input  logic [        2:0] a_opcode,
  input  logic [        2:0] a_param,
  input  logic [ TL_SZW-1:0] a_size,
  input  logic [TL_SRCW-1:0] a_source,
  input  logic [   PLEN-1:0] a_address,
  input  logic [ XLEN/8-1:0] a_mask,
  input  logic [   XLEN-1:0] a_data,
  input  logic               a_corrupt,

  // TileLink response channel.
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
  // Number of initiator and target ports.
  localparam MASTERS = 2;
  localparam SLAVES = 2;

  // Priorities and signals for each master connected to the interconnect.
  logic [MASTERS-1:0][         2:0] mst_priority;
  logic [MASTERS-1:0]               mst_a_valid;
  logic [MASTERS-1:0]               mst_a_ready;
  logic [MASTERS-1:0][         2:0] mst_a_opcode;
  logic [MASTERS-1:0][         2:0] mst_a_param;
  logic [MASTERS-1:0][  TL_SZW-1:0] mst_a_size;
  logic [MASTERS-1:0][ TL_SRCW-1:0] mst_a_source;
  logic [MASTERS-1:0][    PLEN-1:0] mst_a_address;
  logic [MASTERS-1:0][  XLEN/8-1:0] mst_a_mask;
  logic [MASTERS-1:0][    XLEN-1:0] mst_a_data;
  logic [MASTERS-1:0]               mst_a_corrupt;
  logic [MASTERS-1:0]               mst_d_valid;
  logic [MASTERS-1:0]               mst_d_ready;
  logic [MASTERS-1:0][         2:0] mst_d_opcode;
  logic [MASTERS-1:0][         1:0] mst_d_param;
  logic [MASTERS-1:0][  TL_SZW-1:0] mst_d_size;
  logic [MASTERS-1:0][ TL_SRCW-1:0] mst_d_source;
  logic [MASTERS-1:0][TL_SINKW-1:0] mst_d_sink;
  logic [MASTERS-1:0]               mst_d_denied;
  logic [MASTERS-1:0][    XLEN-1:0] mst_d_data;
  logic [MASTERS-1:0]               mst_d_corrupt;

  // Slave decode windows and target-side connections.
  logic [SLAVES-1:0][    PLEN-1:0] slv_addr_mask;
  logic [SLAVES-1:0][    PLEN-1:0] slv_addr_base;
  logic [SLAVES-1:0]               slv_a_valid;
  logic [SLAVES-1:0]               slv_a_ready;
  logic [SLAVES-1:0][         2:0] slv_a_opcode;
  logic [SLAVES-1:0][         2:0] slv_a_param;
  logic [SLAVES-1:0][  TL_SZW-1:0] slv_a_size;
  logic [SLAVES-1:0][ TL_SRCW-1:0] slv_a_source;
  logic [SLAVES-1:0][    PLEN-1:0] slv_a_address;
  logic [SLAVES-1:0][  XLEN/8-1:0] slv_a_mask;
  logic [SLAVES-1:0][    XLEN-1:0] slv_a_data;
  logic [SLAVES-1:0]               slv_a_corrupt;
  logic [SLAVES-1:0]               slv_d_valid;
  logic [SLAVES-1:0]               slv_d_ready;
  logic [SLAVES-1:0][         2:0] slv_d_opcode;
  logic [SLAVES-1:0][         1:0] slv_d_param;
  logic [SLAVES-1:0][  TL_SZW-1:0] slv_d_size;
  logic [SLAVES-1:0][ TL_SRCW-1:0] slv_d_source;
  logic [SLAVES-1:0][TL_SINKW-1:0] slv_d_sink;
  logic [SLAVES-1:0]               slv_d_denied;
  logic [SLAVES-1:0][    XLEN-1:0] slv_d_data;
  logic [SLAVES-1:0]               slv_d_corrupt;

  // Status of the auxiliary master.
  logic            m1_req_ready;
  logic            m1_rsp_valid;
  logic [XLEN-1:0] m1_rsp_rdata;
  logic            m1_rsp_err;
  logic            unused_m1;

  assign unused_m1 = m1_req_ready ^ m1_rsp_valid ^ (^m1_rsp_rdata) ^ m1_rsp_err;

  assign mst_priority[0]  = 3'd7;
  assign mst_a_valid[0]   = a_valid;
  assign a_ready          = mst_a_ready[0];
  assign mst_a_opcode[0]  = a_opcode;
  assign mst_a_param[0]   = a_param;
  assign mst_a_size[0]    = a_size;
  assign mst_a_source[0]  = a_source;
  assign mst_a_address[0] = a_address;
  assign mst_a_mask[0]    = a_mask;
  assign mst_a_data[0]    = a_data;
  assign mst_a_corrupt[0] = a_corrupt;
  assign d_valid          = mst_d_valid[0];
  assign mst_d_ready[0]   = d_ready;
  assign d_opcode         = mst_d_opcode[0];
  assign d_param          = mst_d_param[0];
  assign d_size           = mst_d_size[0];
  assign d_source         = mst_d_source[0];
  assign d_sink           = mst_d_sink[0];
  assign d_denied         = mst_d_denied[0];
  assign d_data           = mst_d_data[0];
  assign d_corrupt        = mst_d_corrupt[0];

  assign mst_priority[1] = 3'd1;

  // Keep the auxiliary initiator connected but idle.
  peripheral_bfm_master_tl #(
    .PLEN    (PLEN),
    .XLEN    (XLEN),
    .TL_SRCW (TL_SRCW),
    .TL_SINKW(TL_SINKW),
    .TL_SZW  (TL_SZW)
  ) u_mst1 (
    .rst       (rst),
    .clk       (clk),
    .req_valid (1'b0),
    .req_write (1'b0),
    .req_source({TL_SRCW{1'b0}}),
    .req_addr  ({PLEN{1'b0}}),
    .req_wdata ({XLEN{1'b0}}),
    .req_mask  ({(XLEN / 8) {1'b0}}),
    .req_ready (m1_req_ready),
    .rsp_valid (m1_rsp_valid),
    .rsp_rdata (m1_rsp_rdata),
    .rsp_err   (m1_rsp_err),
    .a_valid   (mst_a_valid[1]),
    .a_ready   (mst_a_ready[1]),
    .a_opcode  (mst_a_opcode[1]),
    .a_param   (mst_a_param[1]),
    .a_size    (mst_a_size[1]),
    .a_source  (mst_a_source[1]),
    .a_address (mst_a_address[1]),
    .a_mask    (mst_a_mask[1]),
    .a_data    (mst_a_data[1]),
    .a_corrupt (mst_a_corrupt[1]),
    .d_valid   (mst_d_valid[1]),
    .d_ready   (mst_d_ready[1]),
    .d_opcode  (mst_d_opcode[1]),
    .d_param   (mst_d_param[1]),
    .d_size    (mst_d_size[1]),
    .d_source  (mst_d_source[1]),
    .d_sink    (mst_d_sink[1]),
    .d_denied  (mst_d_denied[1]),
    .d_data    (mst_d_data[1]),
    .d_corrupt (mst_d_corrupt[1])
  );

  assign slv_addr_base[0] = 32'h0000_0000;
  assign slv_addr_mask[0] = 32'hFFFF_FC00;
  assign slv_addr_base[1] = 32'h0000_0400;
  assign slv_addr_mask[1] = 32'hFFFF_FC00;

  // Route TileLink accesses between initiators and targets.
  peripheral_msi_interface_tl #(
    .PLEN    (PLEN),
    .XLEN    (XLEN),
    .TL_SRCW (TL_SRCW),
    .TL_SINKW(TL_SINKW),
    .TL_SZW  (TL_SZW),
    .MASTERS (MASTERS),
    .SLAVES  (SLAVES)
  ) u_msi_tl (
    .rst          (rst),
    .clk          (clk),
    .mst_priority (mst_priority),
    .mst_a_valid  (mst_a_valid),
    .mst_a_ready  (mst_a_ready),
    .mst_a_opcode (mst_a_opcode),
    .mst_a_param  (mst_a_param),
    .mst_a_size   (mst_a_size),
    .mst_a_source (mst_a_source),
    .mst_a_address(mst_a_address),
    .mst_a_mask   (mst_a_mask),
    .mst_a_data   (mst_a_data),
    .mst_a_corrupt(mst_a_corrupt),
    .mst_d_valid  (mst_d_valid),
    .mst_d_ready  (mst_d_ready),
    .mst_d_opcode (mst_d_opcode),
    .mst_d_param  (mst_d_param),
    .mst_d_size   (mst_d_size),
    .mst_d_source (mst_d_source),
    .mst_d_sink   (mst_d_sink),
    .mst_d_denied (mst_d_denied),
    .mst_d_data   (mst_d_data),
    .mst_d_corrupt(mst_d_corrupt),
    .slv_addr_mask(slv_addr_mask),
    .slv_addr_base(slv_addr_base),
    .slv_a_valid  (slv_a_valid),
    .slv_a_ready  (slv_a_ready),
    .slv_a_opcode (slv_a_opcode),
    .slv_a_param  (slv_a_param),
    .slv_a_size   (slv_a_size),
    .slv_a_source (slv_a_source),
    .slv_a_address(slv_a_address),
    .slv_a_mask   (slv_a_mask),
    .slv_a_data   (slv_a_data),
    .slv_a_corrupt(slv_a_corrupt),
    .slv_d_valid  (slv_d_valid),
    .slv_d_ready  (slv_d_ready),
    .slv_d_opcode (slv_d_opcode),
    .slv_d_param  (slv_d_param),
    .slv_d_size   (slv_d_size),
    .slv_d_source (slv_d_source),
    .slv_d_sink   (slv_d_sink),
    .slv_d_denied (slv_d_denied),
    .slv_d_data   (slv_d_data),
    .slv_d_corrupt(slv_d_corrupt)
  );

  // Service requests mapped to the first target.
  peripheral_bfm_slave_tl #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .TL_SRCW  (TL_SRCW),
    .TL_SINKW (TL_SINKW),
    .TL_SZW   (TL_SZW),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_slv0 (
    .rst      (rst),
    .clk      (clk),
    .a_valid  (slv_a_valid[0]),
    .a_ready  (slv_a_ready[0]),
    .a_opcode (slv_a_opcode[0]),
    .a_param  (slv_a_param[0]),
    .a_size   (slv_a_size[0]),
    .a_source (slv_a_source[0]),
    .a_address(slv_a_address[0]),
    .a_mask   (slv_a_mask[0]),
    .a_data   (slv_a_data[0]),
    .a_corrupt(slv_a_corrupt[0]),
    .d_valid  (slv_d_valid[0]),
    .d_ready  (slv_d_ready[0]),
    .d_opcode (slv_d_opcode[0]),
    .d_param  (slv_d_param[0]),
    .d_size   (slv_d_size[0]),
    .d_source (slv_d_source[0]),
    .d_sink   (slv_d_sink[0]),
    .d_denied (slv_d_denied[0]),
    .d_data   (slv_d_data[0]),
    .d_corrupt(slv_d_corrupt[0])
  );

  // Service requests mapped to the second target.
  peripheral_bfm_slave_tl #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .TL_SRCW  (TL_SRCW),
    .TL_SINKW (TL_SINKW),
    .TL_SZW   (TL_SZW),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_slv1 (
    .rst      (rst),
    .clk      (clk),
    .a_valid  (slv_a_valid[1]),
    .a_ready  (slv_a_ready[1]),
    .a_opcode (slv_a_opcode[1]),
    .a_param  (slv_a_param[1]),
    .a_size   (slv_a_size[1]),
    .a_source (slv_a_source[1]),
    .a_address(slv_a_address[1]),
    .a_mask   (slv_a_mask[1]),
    .a_data   (slv_a_data[1]),
    .a_corrupt(slv_a_corrupt[1]),
    .d_valid  (slv_d_valid[1]),
    .d_ready  (slv_d_ready[1]),
    .d_opcode (slv_d_opcode[1]),
    .d_param  (slv_d_param[1]),
    .d_size   (slv_d_size[1]),
    .d_source (slv_d_source[1]),
    .d_sink   (slv_d_sink[1]),
    .d_denied (slv_d_denied[1]),
    .d_data   (slv_d_data[1]),
    .d_corrupt(slv_d_corrupt[1])
  );
endmodule
