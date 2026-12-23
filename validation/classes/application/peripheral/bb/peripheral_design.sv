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
//              Classes PERIPHERAL MSI Crossbar Wrapper                       //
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

// Connect the BB interconnect to the verification targets.
module peripheral_design #(
  // Bus geometry and configuration parameters.
  parameter        PLEN      = peripheral_bb_pkg::BB_ADDR_WIDTH,
  parameter        XLEN      = peripheral_bb_pkg::BB_DATA_WIDTH,
  parameter        MEM_DEPTH = 4,
  parameter [14:0] BASE_ADDR = peripheral_bb_pkg::BB_BASE_ADDR
) (
  // Peripheral address, data and write controls.
  output logic [  XLEN-1:0] per_dout,
  input  logic              mclk,
  input  logic [  PLEN-1:0] per_addr,
  input  logic [  XLEN-1:0] per_din,
  input  logic              per_en,
  input  logic [XLEN/8-1:0] per_we,
  input  logic              puc_rst
);
  // Number of initiator and target ports.
  localparam MASTERS = 2;
  localparam SLAVES = 2;

  // Priorities and signals for each master connected to the interconnect.
  logic [MASTERS-1:0][       2:0] mst_priority;
  logic [MASTERS-1:0][  PLEN-1:0] mst_per_addr;
  logic [MASTERS-1:0]             mst_per_en;
  logic [MASTERS-1:0][XLEN/8-1:0] mst_per_we;
  logic [MASTERS-1:0][  XLEN-1:0] mst_per_din;
  logic [MASTERS-1:0][  XLEN-1:0] mst_per_dout;

  // Slave decode windows and target-side connections.
  logic [SLAVES-1:0][  PLEN-1:0] slv_addr_mask;
  logic [SLAVES-1:0][  PLEN-1:0] slv_addr_base;
  logic [SLAVES-1:0][  PLEN-1:0] slv_per_addr;
  logic [SLAVES-1:0]             slv_per_en;
  logic [SLAVES-1:0][XLEN/8-1:0] slv_per_we;
  logic [SLAVES-1:0][  XLEN-1:0] slv_per_din;
  logic [SLAVES-1:0][  XLEN-1:0] slv_per_dout;

  // Status of the auxiliary master.
  logic            m1_req_ready;
  logic            m1_rsp_valid;
  logic [XLEN-1:0] m1_rsp_rdata;
  logic            unused_m1;

  assign unused_m1 = m1_req_ready ^ m1_rsp_valid ^ (^m1_rsp_rdata);

  assign mst_priority[0] = 3'd7;
  assign mst_per_addr[0] = per_addr;
  assign mst_per_en[0]   = per_en;
  assign mst_per_we[0]   = per_we;
  assign mst_per_din[0]  = per_din;
  assign per_dout        = mst_per_dout[0];

  assign mst_priority[1] = 3'd1;

  // Keep the auxiliary initiator connected but idle.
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
    .req_strb ({(XLEN / 8) {1'b0}}),
    .req_ready(m1_req_ready),
    .rsp_valid(m1_rsp_valid),
    .rsp_rdata(m1_rsp_rdata),
    .per_addr (mst_per_addr[1]),
    .per_en   (mst_per_en[1]),
    .per_we   (mst_per_we[1]),
    .per_din  (mst_per_din[1]),
    .per_dout (mst_per_dout[1])
  );

  // Slave 0: BASE_ADDR[14:1]..+3 (14'h00C8..14'h00CB); Slave 1: +4..+7 (14'h00CC..14'h00CF)
  assign slv_addr_mask[0] = 14'h3FFC;
  assign slv_addr_base[0] = BASE_ADDR[14:1];
  assign slv_addr_mask[1] = 14'h3FFC;
  assign slv_addr_base[1] = BASE_ADDR[14:1] + 14'd4;

  // Route BB accesses between initiators and targets.
  peripheral_msi_interface_bb #(
    .PLEN   (PLEN),
    .XLEN   (XLEN),
    .MASTERS(MASTERS),
    .SLAVES (SLAVES)
  ) u_msi (
    .puc_rst      (puc_rst),
    .mclk         (mclk),
    .mst_priority (mst_priority),
    .mst_per_addr (mst_per_addr),
    .mst_per_en   (mst_per_en),
    .mst_per_we   (mst_per_we),
    .mst_per_din  (mst_per_din),
    .mst_per_dout (mst_per_dout),
    .slv_addr_mask(slv_addr_mask),
    .slv_addr_base(slv_addr_base),
    .slv_per_addr (slv_per_addr),
    .slv_per_en   (slv_per_en),
    .slv_per_we   (slv_per_we),
    .slv_per_din  (slv_per_din),
    .slv_per_dout (slv_per_dout)
  );

  // Service requests mapped to the first target.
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

  // Service requests mapped to the second target.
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
