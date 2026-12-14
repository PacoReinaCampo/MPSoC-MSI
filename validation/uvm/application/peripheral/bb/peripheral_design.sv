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
//              BackBone Bus Interface                                        //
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

module peripheral_design #(
  parameter PLEN      = 32,
  parameter XLEN      = 32,
  parameter MEM_DEPTH = 256
) (
  input  logic              mclk,
  input  logic              puc_rst,

  input  logic [  PLEN-1:0] per_addr,
  input  logic              per_en,
  input  logic [XLEN/8-1:0] per_we,
  input  logic [  XLEN-1:0] per_din,
  output logic [  XLEN-1:0] per_dout,
  output logic              per_ready,
  output logic              per_error
);
  localparam MASTERS = 2;
  localparam SLAVES  = 2;

  logic [MASTERS-1:0][       2:0] mst_priority;
  logic [MASTERS-1:0][  PLEN-1:0] mst_per_addr;
  logic [MASTERS-1:0]             mst_per_en;
  logic [MASTERS-1:0][XLEN/8-1:0] mst_per_we;
  logic [MASTERS-1:0][  XLEN-1:0] mst_per_din;
  logic [MASTERS-1:0][  XLEN-1:0] mst_per_dout;
  logic [MASTERS-1:0]             mst_per_ready;
  logic [MASTERS-1:0]             mst_per_error;

  logic [ SLAVES-1:0][  PLEN-1:0] slv_addr_mask;
  logic [ SLAVES-1:0][  PLEN-1:0] slv_addr_base;
  logic [ SLAVES-1:0][  PLEN-1:0] slv_per_addr;
  logic [ SLAVES-1:0]             slv_per_en;
  logic [ SLAVES-1:0][XLEN/8-1:0] slv_per_we;
  logic [ SLAVES-1:0][  XLEN-1:0] slv_per_din;
  logic [ SLAVES-1:0][  XLEN-1:0] slv_per_dout;

  logic                           m1_req_ready;
  logic                           m1_rsp_valid;
  logic [   XLEN-1:0]             m1_rsp_rdata;
  logic                           m1_rsp_err;
  logic                           unused_m1;

  assign unused_m1 = m1_req_ready ^ m1_rsp_valid ^ (^m1_rsp_rdata) ^ m1_rsp_err;

  assign mst_priority[0] = 3'd7;
  assign mst_per_addr[0] = per_addr;
  assign mst_per_en[0]   = per_en;
  assign mst_per_we[0]   = per_we;
  assign mst_per_din[0]  = per_din;
  assign per_dout        = mst_per_dout[0];
  assign per_ready       = mst_per_ready[0];
  assign per_error       = mst_per_error[0];

  assign mst_priority[1] = 3'd1;

  peripheral_bfm_master_bb #(
    .PLEN(PLEN),
    .XLEN(XLEN)
  ) u_mst1 (
    .puc_rst  (puc_rst),
    .mclk     (mclk),
    .req_valid(1'b0),
    .req_write(1'b0),
    .req_addr ({PLEN{1'b0}}),
    .req_wdata({XLEN{1'b0}}),
    .req_strb ({(XLEN/8){1'b0}}),
    .req_ready(m1_req_ready),
    .rsp_valid(m1_rsp_valid),
    .rsp_rdata(m1_rsp_rdata),
    .rsp_err  (m1_rsp_err),
    .per_addr (mst_per_addr[1]),
    .per_en   (mst_per_en[1]),
    .per_we   (mst_per_we[1]),
    .per_din  (mst_per_din[1]),
    .per_dout (mst_per_dout[1]),
    .per_ready(mst_per_ready[1]),
    .per_error(mst_per_error[1])
  );

  assign slv_addr_base[0] = 32'h0000_0000;
  assign slv_addr_mask[0] = 32'hFFFF_FC00;
  assign slv_addr_base[1] = 32'h0000_0400;
  assign slv_addr_mask[1] = 32'hFFFF_FC00;

  peripheral_msi_interface_bb #(
    .PLEN   (PLEN),
    .XLEN   (XLEN),
    .MASTERS(MASTERS),
    .SLAVES (SLAVES)
  ) u_msi_bb (
    .puc_rst      (puc_rst),
    .mclk         (mclk),
    .mst_priority (mst_priority),
    .mst_per_addr (mst_per_addr),
    .mst_per_en   (mst_per_en),
    .mst_per_we   (mst_per_we),
    .mst_per_din  (mst_per_din),
    .mst_per_dout (mst_per_dout),
    .mst_per_ready(mst_per_ready),
    .mst_per_error(mst_per_error),
    .slv_addr_mask(slv_addr_mask),
    .slv_addr_base(slv_addr_base),
    .slv_per_addr (slv_per_addr),
    .slv_per_en   (slv_per_en),
    .slv_per_we   (slv_per_we),
    .slv_per_din  (slv_per_din),
    .slv_per_dout (slv_per_dout)
  );

  peripheral_bfm_slave_bb #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_slv0 (
    .puc_rst (puc_rst),
    .mclk    (mclk),
    .per_addr(slv_per_addr[0]),
    .per_en  (slv_per_en[0]),
    .per_we  (slv_per_we[0]),
    .per_din (slv_per_din[0]),
    .per_dout(slv_per_dout[0])
  );

  peripheral_bfm_slave_bb #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_slv1 (
    .puc_rst (puc_rst),
    .mclk    (mclk),
    .per_addr(slv_per_addr[1]),
    .per_en  (slv_per_en[1]),
    .per_we  (slv_per_we[1]),
    .per_din (slv_per_din[1]),
    .per_dout(slv_per_dout[1])
  );
endmodule
