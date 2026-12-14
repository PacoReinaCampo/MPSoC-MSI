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

module peripheral_design #(
  parameter PLEN      = 32,
  parameter XLEN      = 32,
  parameter MEM_DEPTH = 256
) (
  input  logic              PCLK,
  input  logic              PRESETn,

  input  logic              PSEL,
  input  logic              PENABLE,
  input  logic [  PLEN-1:0] PADDR,
  input  logic [  XLEN-1:0] PWDATA,
  output logic [  XLEN-1:0] PRDATA,
  input  logic              PWRITE,
  input  logic [XLEN/8-1:0] PSTRB,
  input  logic [       2:0] PPROT,
  output logic              PREADY,
  output logic              PSLVERR
);
  localparam MASTERS = 2;
  localparam SLAVES  = 2;

  logic [MASTERS-1:0][       2:0] mst_priority;
  logic [MASTERS-1:0]             mst_PSEL;
  logic [MASTERS-1:0]             mst_PENABLE;
  logic [MASTERS-1:0][  PLEN-1:0] mst_PADDR;
  logic [MASTERS-1:0][  XLEN-1:0] mst_PWDATA;
  logic [MASTERS-1:0][  XLEN-1:0] mst_PRDATA;
  logic [MASTERS-1:0]             mst_PWRITE;
  logic [MASTERS-1:0][XLEN/8-1:0] mst_PSTRB;
  logic [MASTERS-1:0][       2:0] mst_PPROT;
  logic [MASTERS-1:0]             mst_PREADY;
  logic [MASTERS-1:0]             mst_PSLVERR;

  logic [ SLAVES-1:0][  PLEN-1:0] slv_addr_mask;
  logic [ SLAVES-1:0][  PLEN-1:0] slv_addr_base;
  logic [ SLAVES-1:0]             slv_PSEL;
  logic [ SLAVES-1:0]             slv_PENABLE;
  logic [ SLAVES-1:0][  PLEN-1:0] slv_PADDR;
  logic [ SLAVES-1:0][  XLEN-1:0] slv_PWDATA;
  logic [ SLAVES-1:0][  XLEN-1:0] slv_PRDATA;
  logic [ SLAVES-1:0]             slv_PWRITE;
  logic [ SLAVES-1:0][XLEN/8-1:0] slv_PSTRB;
  logic [ SLAVES-1:0][       2:0] slv_PPROT;
  logic [ SLAVES-1:0]             slv_PREADY;
  logic [ SLAVES-1:0]             slv_PSLVERR;

  logic                           m1_req_ready;
  logic                           m1_rsp_valid;
  logic [   XLEN-1:0]             m1_rsp_rdata;
  logic                           m1_rsp_err;
  logic                           unused_m1;

  assign unused_m1 = m1_req_ready ^ m1_rsp_valid ^ (^m1_rsp_rdata) ^ m1_rsp_err;

  assign mst_priority[0] = 3'd7;
  assign mst_PSEL[0]     = PSEL;
  assign mst_PENABLE[0]  = PENABLE;
  assign mst_PADDR[0]    = PADDR;
  assign mst_PWDATA[0]   = PWDATA;
  assign mst_PWRITE[0]   = PWRITE;
  assign mst_PSTRB[0]    = PSTRB;
  assign mst_PPROT[0]    = PPROT;
  assign PRDATA          = mst_PRDATA[0];
  assign PREADY          = mst_PREADY[0];
  assign PSLVERR         = mst_PSLVERR[0];

  assign mst_priority[1] = 3'd1;

  peripheral_bfm_master_apb4 #(
    .PLEN(PLEN),
    .XLEN(XLEN)
  ) u_mst1 (
    .PRESETn  (PRESETn),
    .PCLK     (PCLK),
    .req_valid(1'b0),
    .req_write(1'b0),
    .req_addr ({PLEN{1'b0}}),
    .req_wdata({XLEN{1'b0}}),
    .req_strb ({(XLEN/8){1'b0}}),
    .req_ready(m1_req_ready),
    .rsp_valid(m1_rsp_valid),
    .rsp_rdata(m1_rsp_rdata),
    .rsp_err  (m1_rsp_err),
    .PSEL     (mst_PSEL[1]),
    .PENABLE  (mst_PENABLE[1]),
    .PADDR    (mst_PADDR[1]),
    .PWDATA   (mst_PWDATA[1]),
    .PRDATA   (mst_PRDATA[1]),
    .PWRITE   (mst_PWRITE[1]),
    .PSTRB    (mst_PSTRB[1]),
    .PPROT    (mst_PPROT[1]),
    .PREADY   (mst_PREADY[1]),
    .PSLVERR  (mst_PSLVERR[1])
  );

  // Slave 0: 0x0000_0000..0x0000_03FF, Slave 1: 0x0000_0400..0x0000_07FF, >=0x0800 decode error
  assign slv_addr_base[0] = 32'h0000_0000;
  assign slv_addr_mask[0] = 32'hFFFF_FC00;
  assign slv_addr_base[1] = 32'h0000_0400;
  assign slv_addr_mask[1] = 32'hFFFF_FC00;

  peripheral_msi_interface_apb4 #(
    .PLEN   (PLEN),
    .XLEN   (XLEN),
    .MASTERS(MASTERS),
    .SLAVES (SLAVES)
  ) u_msi_apb4 (
    .PRESETn      (PRESETn),
    .PCLK         (PCLK),
    .mst_priority (mst_priority),
    .mst_PSEL     (mst_PSEL),
    .mst_PENABLE  (mst_PENABLE),
    .mst_PADDR    (mst_PADDR),
    .mst_PWDATA   (mst_PWDATA),
    .mst_PRDATA   (mst_PRDATA),
    .mst_PWRITE   (mst_PWRITE),
    .mst_PSTRB    (mst_PSTRB),
    .mst_PPROT    (mst_PPROT),
    .mst_PREADY   (mst_PREADY),
    .mst_PSLVERR  (mst_PSLVERR),
    .slv_addr_mask(slv_addr_mask),
    .slv_addr_base(slv_addr_base),
    .slv_PSEL     (slv_PSEL),
    .slv_PENABLE  (slv_PENABLE),
    .slv_PADDR    (slv_PADDR),
    .slv_PWDATA   (slv_PWDATA),
    .slv_PRDATA   (slv_PRDATA),
    .slv_PWRITE   (slv_PWRITE),
    .slv_PSTRB    (slv_PSTRB),
    .slv_PPROT    (slv_PPROT),
    .slv_PREADY   (slv_PREADY),
    .slv_PSLVERR  (slv_PSLVERR)
  );

  peripheral_bfm_slave_apb4 #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_slv0 (
    .PRESETn(PRESETn),
    .PCLK   (PCLK),
    .PSEL   (slv_PSEL[0]),
    .PENABLE(slv_PENABLE[0]),
    .PADDR  (slv_PADDR[0]),
    .PWDATA (slv_PWDATA[0]),
    .PRDATA (slv_PRDATA[0]),
    .PWRITE (slv_PWRITE[0]),
    .PSTRB  (slv_PSTRB[0]),
    .PPROT  (slv_PPROT[0]),
    .PREADY (slv_PREADY[0]),
    .PSLVERR(slv_PSLVERR[0])
  );

  peripheral_bfm_slave_apb4 #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_slv1 (
    .PRESETn(PRESETn),
    .PCLK   (PCLK),
    .PSEL   (slv_PSEL[1]),
    .PENABLE(slv_PENABLE[1]),
    .PADDR  (slv_PADDR[1]),
    .PWDATA (slv_PWDATA[1]),
    .PRDATA (slv_PRDATA[1]),
    .PWRITE (slv_PWRITE[1]),
    .PSTRB  (slv_PSTRB[1]),
    .PPROT  (slv_PPROT[1]),
    .PREADY (slv_PREADY[1]),
    .PSLVERR(slv_PSLVERR[1])
  );
endmodule
