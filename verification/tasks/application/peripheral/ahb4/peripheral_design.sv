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
//              Tasks PERIPHERAL MSI Crossbar Wrapper                         //
//              AMBA4 AHB-Lite Bus Interface                                  //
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
  input  logic            HCLK,
  input  logic            HRESETn,

  input  logic            HSEL,
  input  logic [PLEN-1:0] HADDR,
  input  logic [XLEN-1:0] HWDATA,
  output logic [XLEN-1:0] HRDATA,
  input  logic            HWRITE,
  input  logic [     2:0] HSIZE,
  input  logic [     2:0] HBURST,
  input  logic [     3:0] HPROT,
  input  logic [     1:0] HTRANS,
  input  logic            HMASTLOCK,
  input  logic            HREADY,
  output logic            HREADYOUT,
  output logic            HRESP
);
  import peripheral_ahb4_pkg::*;

  localparam MASTERS = 2;
  localparam SLAVES  = 3;

  logic [MASTERS-1:0][     2:0] mst_priority;
  logic [MASTERS-1:0]           mst_HSEL;
  logic [MASTERS-1:0][PLEN-1:0] mst_HADDR;
  logic [MASTERS-1:0][XLEN-1:0] mst_HWDATA;
  logic [MASTERS-1:0][XLEN-1:0] mst_HRDATA;
  logic [MASTERS-1:0]           mst_HWRITE;
  logic [MASTERS-1:0][     2:0] mst_HSIZE;
  logic [MASTERS-1:0][     2:0] mst_HBURST;
  logic [MASTERS-1:0][     3:0] mst_HPROT;
  logic [MASTERS-1:0][     1:0] mst_HTRANS;
  logic [MASTERS-1:0]           mst_HMASTLOCK;
  logic [MASTERS-1:0]           mst_HREADYOUT;
  logic [MASTERS-1:0]           mst_HREADY;
  logic [MASTERS-1:0]           mst_HRESP;

  logic [ SLAVES-1:0][PLEN-1:0] slv_addr_mask;
  logic [ SLAVES-1:0][PLEN-1:0] slv_addr_base;
  logic [ SLAVES-1:0]           slv_HSEL;
  logic [ SLAVES-1:0][PLEN-1:0] slv_HADDR;
  logic [ SLAVES-1:0][XLEN-1:0] slv_HWDATA;
  logic [ SLAVES-1:0][XLEN-1:0] slv_HRDATA;
  logic [ SLAVES-1:0]           slv_HWRITE;
  logic [ SLAVES-1:0][     2:0] slv_HSIZE;
  logic [ SLAVES-1:0][     2:0] slv_HBURST;
  logic [ SLAVES-1:0][     3:0] slv_HPROT;
  logic [ SLAVES-1:0][     1:0] slv_HTRANS;
  logic [ SLAVES-1:0]           slv_HMASTLOCK;
  logic [ SLAVES-1:0]           slv_HREADYOUT;
  logic [ SLAVES-1:0]           slv_HREADY;
  logic [ SLAVES-1:0]           slv_HRESP;

  logic                         m1_req_ready;
  logic                         m1_rsp_valid;
  logic [   XLEN-1:0]           m1_rsp_rdata;
  logic                         m1_rsp_err;
  logic                         unused_m1;

  assign unused_m1 = m1_req_ready ^ m1_rsp_valid ^ (^m1_rsp_rdata) ^ m1_rsp_err;

  // Master 0: external verification port
  assign mst_priority[0]  = 3'd7;
  assign mst_HSEL[0]      = HSEL;
  assign mst_HADDR[0]     = HADDR;
  assign mst_HWDATA[0]    = HWDATA;
  assign mst_HWRITE[0]    = HWRITE;
  assign mst_HSIZE[0]     = HSIZE;
  assign mst_HBURST[0]    = HBURST;
  assign mst_HPROT[0]     = HPROT;
  assign mst_HTRANS[0]    = HTRANS;
  assign mst_HMASTLOCK[0] = HMASTLOCK;
  assign mst_HREADY[0]    = HREADY;
  assign HRDATA           = mst_HRDATA[0];
  assign HREADYOUT        = mst_HREADYOUT[0];
  assign HRESP            = mst_HRESP[0];

  // Master 1: auxiliary RTL BFM master (idle)
  assign mst_priority[1]  = 3'd1;
  assign mst_HREADY[1]    = mst_HREADYOUT[1];

  peripheral_bfm_master_ahb4 #(
    .PLEN(PLEN),
    .XLEN(XLEN)
  ) u_mst1 (
    .HRESETn  (HRESETn),
    .HCLK     (HCLK),
    .req_valid(1'b0),
    .req_write(1'b0),
    .req_addr ({PLEN{1'b0}}),
    .req_wdata({XLEN{1'b0}}),
    .req_size (3'b010),
    .req_ready(m1_req_ready),
    .rsp_valid(m1_rsp_valid),
    .rsp_rdata(m1_rsp_rdata),
    .rsp_err  (m1_rsp_err),
    .HSEL     (mst_HSEL[1]),
    .HADDR    (mst_HADDR[1]),
    .HWDATA   (mst_HWDATA[1]),
    .HRDATA   (mst_HRDATA[1]),
    .HWRITE   (mst_HWRITE[1]),
    .HSIZE    (mst_HSIZE[1]),
    .HBURST   (mst_HBURST[1]),
    .HPROT    (mst_HPROT[1]),
    .HTRANS   (mst_HTRANS[1]),
    .HMASTLOCK(mst_HMASTLOCK[1]),
    .HREADY   (mst_HREADYOUT[1]),
    .HRESP    (mst_HRESP[1])
  );

  // Address map:
  //   Slave 0: 0x0000_0000 .. 0x0000_03FF (RAM 0)
  //   Slave 1: 0x0000_0400 .. 0x0000_07FF (RAM 1)
  //   Slave 2: 0x0000_0800 .. 0x0000_0BFF (Default Error Slave)
  assign slv_addr_base[0] = 32'h0000_0000;
  assign slv_addr_mask[0] = 32'hFFFF_FC00;
  assign slv_addr_base[1] = 32'h0000_0400;
  assign slv_addr_mask[1] = 32'hFFFF_FC00;
  assign slv_addr_base[2] = 32'h0000_0800;
  assign slv_addr_mask[2] = 32'hFFFF_FC00;

  peripheral_msi_interface_ahb4 #(
    .PLEN   (PLEN),
    .XLEN   (XLEN),
    .MASTERS(MASTERS),
    .SLAVES (SLAVES)
  ) u_msi_ahb4 (
    .HRESETn      (HRESETn),
    .HCLK         (HCLK),
    .mst_priority (mst_priority),
    .mst_HSEL     (mst_HSEL),
    .mst_HADDR    (mst_HADDR),
    .mst_HWDATA   (mst_HWDATA),
    .mst_HRDATA   (mst_HRDATA),
    .mst_HWRITE   (mst_HWRITE),
    .mst_HSIZE    (mst_HSIZE),
    .mst_HBURST   (mst_HBURST),
    .mst_HPROT    (mst_HPROT),
    .mst_HTRANS   (mst_HTRANS),
    .mst_HMASTLOCK(mst_HMASTLOCK),
    .mst_HREADYOUT(mst_HREADYOUT),
    .mst_HREADY   (mst_HREADY),
    .mst_HRESP    (mst_HRESP),
    .slv_addr_mask(slv_addr_mask),
    .slv_addr_base(slv_addr_base),
    .slv_HSEL     (slv_HSEL),
    .slv_HADDR    (slv_HADDR),
    .slv_HWDATA   (slv_HWDATA),
    .slv_HRDATA   (slv_HRDATA),
    .slv_HWRITE   (slv_HWRITE),
    .slv_HSIZE    (slv_HSIZE),
    .slv_HBURST   (slv_HBURST),
    .slv_HPROT    (slv_HPROT),
    .slv_HTRANS   (slv_HTRANS),
    .slv_HMASTLOCK(slv_HMASTLOCK),
    .slv_HREADYOUT(slv_HREADYOUT),
    .slv_HREADY   (slv_HREADY),
    .slv_HRESP    (slv_HRESP)
  );

  peripheral_bfm_slave_ahb4 #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_slv0 (
    .HRESETn  (HRESETn),
    .HCLK     (HCLK),
    .HSEL     (slv_HSEL[0]),
    .HADDR    (slv_HADDR[0]),
    .HWDATA   (slv_HWDATA[0]),
    .HRDATA   (slv_HRDATA[0]),
    .HWRITE   (slv_HWRITE[0]),
    .HSIZE    (slv_HSIZE[0]),
    .HBURST   (slv_HBURST[0]),
    .HPROT    (slv_HPROT[0]),
    .HTRANS   (slv_HTRANS[0]),
    .HMASTLOCK(slv_HMASTLOCK[0]),
    .HREADY   (slv_HREADYOUT[0]),
    .HREADYOUT(slv_HREADY[0]),
    .HRESP    (slv_HRESP[0])
  );

  peripheral_bfm_slave_ahb4 #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_slv1 (
    .HRESETn  (HRESETn),
    .HCLK     (HCLK),
    .HSEL     (slv_HSEL[1]),
    .HADDR    (slv_HADDR[1]),
    .HWDATA   (slv_HWDATA[1]),
    .HRDATA   (slv_HRDATA[1]),
    .HWRITE   (slv_HWRITE[1]),
    .HSIZE    (slv_HSIZE[1]),
    .HBURST   (slv_HBURST[1]),
    .HPROT    (slv_HPROT[1]),
    .HTRANS   (slv_HTRANS[1]),
    .HMASTLOCK(slv_HMASTLOCK[1]),
    .HREADY   (slv_HREADYOUT[1]),
    .HREADYOUT(slv_HREADY[1]),
    .HRESP    (slv_HRESP[1])
  );

  // Slave 2: default error responder
  logic slv2_err_q;
  logic unused_slv2;
  assign unused_slv2 = (^slv_HADDR[2]) ^ (^slv_HWDATA[2]) ^ slv_HWRITE[2] ^
                       (^slv_HSIZE[2]) ^ (^slv_HBURST[2]) ^ (^slv_HPROT[2]) ^ slv_HMASTLOCK[2];
  always_ff @(posedge HCLK or negedge HRESETn) begin
    if (!HRESETn) begin
      slv2_err_q <= 1'b0;
    end else if (slv_HREADYOUT[2]) begin
      slv2_err_q <= slv_HSEL[2] && (slv_HTRANS[2] == HTRANS_NONSEQ || slv_HTRANS[2] == HTRANS_SEQ);
    end
  end
  assign slv_HRDATA[2] = '0;
  assign slv_HREADY[2] = 1'b1;
  assign slv_HRESP[2]  = slv2_err_q ? HRESP_ERROR : HRESP_OKAY;
endmodule
