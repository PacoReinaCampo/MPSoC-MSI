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
//              WishBone B4 Bus Interface                                     //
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

// Connect the Wishbone interconnect to the verification targets.
module peripheral_design #(
  // Bus geometry and configuration parameters.
  parameter PLEN      = 32,
  parameter XLEN      = 32,
  parameter MEM_DEPTH = 256
) (
  // Clock for Wishbone transfers.
  input logic wb_clk_i,
  input logic wb_rst_i,

  // Wishbone request and completion signals.
  input  logic [  PLEN-1:0] wb_adr_i,
  input  logic [  XLEN-1:0] wb_dat_i,
  output logic [  XLEN-1:0] wb_dat_o,
  input  logic [XLEN/8-1:0] wb_sel_i,
  input  logic              wb_we_i,
  input  logic              wb_cyc_i,
  input  logic              wb_stb_i,
  input  logic [       2:0] wb_cti_i,
  input  logic [       1:0] wb_bte_i,
  output logic              wb_ack_o,
  output logic              wb_err_o,
  output logic              wb_rty_o
);
  // Number of initiator and target ports.
  localparam MASTERS = 2;
  localparam SLAVES = 2;

  // Priorities and signals for each master connected to the interconnect.
  logic [MASTERS-1:0][       2:0] mst_priority;
  logic [MASTERS-1:0][  PLEN-1:0] mst_adr_i;
  logic [MASTERS-1:0][  XLEN-1:0] mst_dat_i;
  logic [MASTERS-1:0][  XLEN-1:0] mst_dat_o;
  logic [MASTERS-1:0][XLEN/8-1:0] mst_sel_i;
  logic [MASTERS-1:0]             mst_we_i;
  logic [MASTERS-1:0]             mst_cyc_i;
  logic [MASTERS-1:0]             mst_stb_i;
  logic [MASTERS-1:0][       2:0] mst_cti_i;
  logic [MASTERS-1:0][       1:0] mst_bte_i;
  logic [MASTERS-1:0]             mst_ack_o;
  logic [MASTERS-1:0]             mst_err_o;
  logic [MASTERS-1:0]             mst_rty_o;

  // Slave decode windows and target-side connections.
  logic [SLAVES-1:0][  PLEN-1:0] slv_addr_mask;
  logic [SLAVES-1:0][  PLEN-1:0] slv_addr_base;
  logic [SLAVES-1:0][  PLEN-1:0] slv_adr_o;
  logic [SLAVES-1:0][  XLEN-1:0] slv_dat_o;
  logic [SLAVES-1:0][  XLEN-1:0] slv_dat_i;
  logic [SLAVES-1:0][XLEN/8-1:0] slv_sel_o;
  logic [SLAVES-1:0]             slv_we_o;
  logic [SLAVES-1:0]             slv_cyc_o;
  logic [SLAVES-1:0]             slv_stb_o;
  logic [SLAVES-1:0][       2:0] slv_cti_o;
  logic [SLAVES-1:0][       1:0] slv_bte_o;
  logic [SLAVES-1:0]             slv_ack_i;
  logic [SLAVES-1:0]             slv_err_i;
  logic [SLAVES-1:0]             slv_rty_i;

  // Status of the auxiliary master.
  logic            m1_req_ready;
  logic            m1_rsp_valid;
  logic [XLEN-1:0] m1_rsp_rdata;
  logic            m1_rsp_err;
  logic            unused_m1;

  assign unused_m1 = m1_req_ready ^ m1_rsp_valid ^ (^m1_rsp_rdata) ^ m1_rsp_err;

  assign mst_priority[0] = 3'd7;
  assign mst_adr_i[0]    = wb_adr_i;
  assign mst_dat_i[0]    = wb_dat_i;
  assign wb_dat_o        = mst_dat_o[0];
  assign mst_sel_i[0]    = wb_sel_i;
  assign mst_we_i[0]     = wb_we_i;
  assign mst_cyc_i[0]    = wb_cyc_i;
  assign mst_stb_i[0]    = wb_stb_i;
  assign mst_cti_i[0]    = wb_cti_i;
  assign mst_bte_i[0]    = wb_bte_i;
  assign wb_ack_o        = mst_ack_o[0];
  assign wb_err_o        = mst_err_o[0];
  assign wb_rty_o        = mst_rty_o[0];

  assign mst_priority[1] = 3'd1;

  // Keep the auxiliary initiator connected but idle.
  peripheral_bfm_master_wb #(
    .PLEN(PLEN),
    .XLEN(XLEN)
  ) u_mst1 (
    .wb_rst_i (wb_rst_i),
    .wb_clk_i (wb_clk_i),
    .req_valid(1'b0),
    .req_write(1'b0),
    .req_addr ({PLEN{1'b0}}),
    .req_wdata({XLEN{1'b0}}),
    .req_sel  ({(XLEN / 8) {1'b0}}),
    .req_ready(m1_req_ready),
    .rsp_valid(m1_rsp_valid),
    .rsp_rdata(m1_rsp_rdata),
    .rsp_err  (m1_rsp_err),
    .wb_adr_o (mst_adr_i[1]),
    .wb_dat_o (mst_dat_i[1]),
    .wb_dat_i (mst_dat_o[1]),
    .wb_sel_o (mst_sel_i[1]),
    .wb_we_o  (mst_we_i[1]),
    .wb_cyc_o (mst_cyc_i[1]),
    .wb_stb_o (mst_stb_i[1]),
    .wb_cti_o (mst_cti_i[1]),
    .wb_bte_o (mst_bte_i[1]),
    .wb_ack_i (mst_ack_o[1]),
    .wb_err_i (mst_err_o[1]),
    .wb_rty_i (mst_rty_o[1])
  );

  assign slv_addr_base[0] = 32'h0000_0000;
  assign slv_addr_mask[0] = 32'hFFFF_FC00;
  assign slv_addr_base[1] = 32'h0000_0400;
  assign slv_addr_mask[1] = 32'hFFFF_FC00;

  // Route Wishbone accesses between initiators and targets.
  peripheral_msi_interface_wb #(
    .PLEN   (PLEN),
    .XLEN   (XLEN),
    .MASTERS(MASTERS),
    .SLAVES (SLAVES)
  ) u_msi_wb (
    .wb_rst_i     (wb_rst_i),
    .wb_clk_i     (wb_clk_i),
    .mst_priority (mst_priority),
    .mst_adr_i    (mst_adr_i),
    .mst_dat_i    (mst_dat_i),
    .mst_dat_o    (mst_dat_o),
    .mst_sel_i    (mst_sel_i),
    .mst_we_i     (mst_we_i),
    .mst_cyc_i    (mst_cyc_i),
    .mst_stb_i    (mst_stb_i),
    .mst_cti_i    (mst_cti_i),
    .mst_bte_i    (mst_bte_i),
    .mst_ack_o    (mst_ack_o),
    .mst_err_o    (mst_err_o),
    .mst_rty_o    (mst_rty_o),
    .slv_addr_mask(slv_addr_mask),
    .slv_addr_base(slv_addr_base),
    .slv_adr_o    (slv_adr_o),
    .slv_dat_o    (slv_dat_o),
    .slv_dat_i    (slv_dat_i),
    .slv_sel_o    (slv_sel_o),
    .slv_we_o     (slv_we_o),
    .slv_cyc_o    (slv_cyc_o),
    .slv_stb_o    (slv_stb_o),
    .slv_cti_o    (slv_cti_o),
    .slv_bte_o    (slv_bte_o),
    .slv_ack_i    (slv_ack_i),
    .slv_err_i    (slv_err_i),
    .slv_rty_i    (slv_rty_i)
  );

  // Service requests mapped to the first target.
  peripheral_bfm_slave_wb #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_slv0 (
    .wb_rst_i(wb_rst_i),
    .wb_clk_i(wb_clk_i),
    .wb_adr_i(slv_adr_o[0]),
    .wb_dat_i(slv_dat_o[0]),
    .wb_dat_o(slv_dat_i[0]),
    .wb_sel_i(slv_sel_o[0]),
    .wb_we_i (slv_we_o[0]),
    .wb_cyc_i(slv_cyc_o[0]),
    .wb_stb_i(slv_stb_o[0]),
    .wb_cti_i(slv_cti_o[0]),
    .wb_bte_i(slv_bte_o[0]),
    .wb_ack_o(slv_ack_i[0]),
    .wb_err_o(slv_err_i[0]),
    .wb_rty_o(slv_rty_i[0])
  );

  // Service requests mapped to the second target.
  peripheral_bfm_slave_wb #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_slv1 (
    .wb_rst_i(wb_rst_i),
    .wb_clk_i(wb_clk_i),
    .wb_adr_i(slv_adr_o[1]),
    .wb_dat_i(slv_dat_o[1]),
    .wb_dat_o(slv_dat_i[1]),
    .wb_sel_i(slv_sel_o[1]),
    .wb_we_i (slv_we_o[1]),
    .wb_cyc_i(slv_cyc_o[1]),
    .wb_stb_i(slv_stb_o[1]),
    .wb_cti_i(slv_cti_o[1]),
    .wb_bte_i(slv_bte_o[1]),
    .wb_ack_o(slv_ack_i[1]),
    .wb_err_o(slv_err_i[1]),
    .wb_rty_o(slv_rty_i[1])
  );
endmodule
