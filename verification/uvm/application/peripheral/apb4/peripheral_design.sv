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
//              AMBA4 APB4 Bus Interface                                      //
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

// Connect the APB4 interconnect to the verification targets.
module peripheral_design #(
  // Bus geometry and configuration parameters.
  parameter PLEN      = 32,
  parameter XLEN      = 32,
  parameter MEM_DEPTH = 256
) (
  // Clock for APB4 transfers.
  input logic pclk,
  input logic preset_n,

  // APB selection, access controls and data.
  input  logic              psel,
  input  logic              penable,
  input  logic [  PLEN-1:0] paddr,
  input  logic [  XLEN-1:0] pwdata,
  output logic [  XLEN-1:0] prdata,
  input  logic              pwrite,
  input  logic [XLEN/8-1:0] pstrb,
  input  logic [       2:0] pprot,
  output logic              pready,
  output logic              pslverr
);
  // Number of initiator and target ports.
  localparam MASTERS = 2;
  localparam SLAVES = 2;

  // Priorities and signals for each master connected to the interconnect.
  logic [MASTERS-1:0][       2:0] mst_priority;
  logic [MASTERS-1:0]             mst_psel;
  logic [MASTERS-1:0]             mst_penable;
  logic [MASTERS-1:0][  PLEN-1:0] mst_paddr;
  logic [MASTERS-1:0][  XLEN-1:0] mst_pwdata;
  logic [MASTERS-1:0][  XLEN-1:0] mst_prdata;
  logic [MASTERS-1:0]             mst_pwrite;
  logic [MASTERS-1:0][XLEN/8-1:0] mst_pstrb;
  logic [MASTERS-1:0][       2:0] mst_pprot;
  logic [MASTERS-1:0]             mst_pready;
  logic [MASTERS-1:0]             mst_pslverr;

  // Slave decode windows and target-side connections.
  logic [SLAVES-1:0][  PLEN-1:0] slv_addr_mask;
  logic [SLAVES-1:0][  PLEN-1:0] slv_addr_base;
  logic [SLAVES-1:0]             slv_psel;
  logic [SLAVES-1:0]             slv_penable;
  logic [SLAVES-1:0][  PLEN-1:0] slv_paddr;
  logic [SLAVES-1:0][  XLEN-1:0] slv_pwdata;
  logic [SLAVES-1:0][  XLEN-1:0] slv_prdata;
  logic [SLAVES-1:0]             slv_pwrite;
  logic [SLAVES-1:0][XLEN/8-1:0] slv_pstrb;
  logic [SLAVES-1:0][       2:0] slv_pprot;
  logic [SLAVES-1:0]             slv_pready;
  logic [SLAVES-1:0]             slv_pslverr;

  // Status of the auxiliary master.
  logic            m1_req_ready;
  logic            m1_rsp_valid;
  logic [XLEN-1:0] m1_rsp_rdata;
  logic            m1_rsp_err;
  logic            unused_m1;

  assign unused_m1 = m1_req_ready ^ m1_rsp_valid ^ (^m1_rsp_rdata) ^ m1_rsp_err;

  assign mst_priority[0] = 3'd7;
  assign mst_psel[0]     = psel;
  assign mst_penable[0]  = penable;
  assign mst_paddr[0]    = paddr;
  assign mst_pwdata[0]   = pwdata;
  assign mst_pwrite[0]   = pwrite;
  assign mst_pstrb[0]    = pstrb;
  assign mst_pprot[0]    = pprot;
  assign prdata          = mst_prdata[0];
  assign pready          = mst_pready[0];
  assign pslverr         = mst_pslverr[0];

  assign mst_priority[1] = 3'd1;

  // Keep the auxiliary initiator connected but idle.
  peripheral_bfm_master_apb4 #(
    .PLEN(PLEN),
    .XLEN(XLEN)
  ) u_mst1 (
    .preset_n (preset_n),
    .pclk     (pclk),
    .req_valid(1'b0),
    .req_write(1'b0),
    .req_addr ({PLEN{1'b0}}),
    .req_wdata({XLEN{1'b0}}),
    .req_strb ({(XLEN / 8) {1'b0}}),
    .req_ready(m1_req_ready),
    .rsp_valid(m1_rsp_valid),
    .rsp_rdata(m1_rsp_rdata),
    .rsp_err  (m1_rsp_err),
    .psel     (mst_psel[1]),
    .penable  (mst_penable[1]),
    .paddr    (mst_paddr[1]),
    .pwdata   (mst_pwdata[1]),
    .prdata   (mst_prdata[1]),
    .pwrite   (mst_pwrite[1]),
    .pstrb    (mst_pstrb[1]),
    .pprot    (mst_pprot[1]),
    .pready   (mst_pready[1]),
    .pslverr  (mst_pslverr[1])
  );

  // Slave 0: 0x0000_0000..0x0000_03FF, Slave 1: 0x0000_0400..0x0000_07FF, >=0x0800 decode error
  assign slv_addr_base[0] = 32'h0000_0000;
  assign slv_addr_mask[0] = 32'hFFFF_FC00;
  assign slv_addr_base[1] = 32'h0000_0400;
  assign slv_addr_mask[1] = 32'hFFFF_FC00;

  // Route APB4 accesses between initiators and targets.
  peripheral_msi_interface_apb4 #(
    .PLEN   (PLEN),
    .XLEN   (XLEN),
    .MASTERS(MASTERS),
    .SLAVES (SLAVES)
  ) u_msi_apb4 (
    .preset_n     (preset_n),
    .pclk         (pclk),
    .mst_priority (mst_priority),
    .mst_psel     (mst_psel),
    .mst_penable  (mst_penable),
    .mst_paddr    (mst_paddr),
    .mst_pwdata   (mst_pwdata),
    .mst_prdata   (mst_prdata),
    .mst_pwrite   (mst_pwrite),
    .mst_pstrb    (mst_pstrb),
    .mst_pprot    (mst_pprot),
    .mst_pready   (mst_pready),
    .mst_pslverr  (mst_pslverr),
    .slv_addr_mask(slv_addr_mask),
    .slv_addr_base(slv_addr_base),
    .slv_psel     (slv_psel),
    .slv_penable  (slv_penable),
    .slv_paddr    (slv_paddr),
    .slv_pwdata   (slv_pwdata),
    .slv_prdata   (slv_prdata),
    .slv_pwrite   (slv_pwrite),
    .slv_pstrb    (slv_pstrb),
    .slv_pprot    (slv_pprot),
    .slv_pready   (slv_pready),
    .slv_pslverr  (slv_pslverr)
  );

  // Service requests mapped to the first target.
  peripheral_bfm_slave_apb4 #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_slv0 (
    .preset_n(preset_n),
    .pclk    (pclk),
    .psel    (slv_psel[0]),
    .penable (slv_penable[0]),
    .paddr   (slv_paddr[0]),
    .pwdata  (slv_pwdata[0]),
    .prdata  (slv_prdata[0]),
    .pwrite  (slv_pwrite[0]),
    .pstrb   (slv_pstrb[0]),
    .pprot   (slv_pprot[0]),
    .pready  (slv_pready[0]),
    .pslverr (slv_pslverr[0])
  );

  // Service requests mapped to the second target.
  peripheral_bfm_slave_apb4 #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_slv1 (
    .preset_n(preset_n),
    .pclk    (pclk),
    .psel    (slv_psel[1]),
    .penable (slv_penable[1]),
    .paddr   (slv_paddr[1]),
    .pwdata  (slv_pwdata[1]),
    .prdata  (slv_prdata[1]),
    .pwrite  (slv_pwrite[1]),
    .pstrb   (slv_pstrb[1]),
    .pprot   (slv_pprot[1]),
    .pready  (slv_pready[1]),
    .pslverr (slv_pslverr[1])
  );
endmodule
