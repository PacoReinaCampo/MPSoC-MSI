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

// Connect the AHB4 interconnect to the verification targets.
module peripheral_design #(
  // Bus geometry and configuration parameters.
  parameter PLEN      = 32,
  parameter XLEN      = 32,
  parameter MEM_DEPTH = 256
) (
  // Clock for AHB4 transfers.
  input logic hclk,
  input logic hreset_n,

  // AHB address, data and transfer handshakes.
  input  logic            hsel,
  input  logic [PLEN-1:0] haddr,
  input  logic [XLEN-1:0] hwdata,
  output logic [XLEN-1:0] hrdata,
  input  logic            hwrite,
  input  logic [     2:0] hsize,
  input  logic [     2:0] hburst,
  input  logic [     3:0] hprot,
  input  logic [     1:0] htrans,
  input  logic            hmastlock,
  input  logic            hready,
  output logic            hreadyout,
  output logic            hresp
);
  import peripheral_ahb4_pkg::*;

  // Number of initiator and target ports.
  localparam MASTERS = 2;
  localparam SLAVES = 3;

  // Priorities and signals for each master connected to the interconnect.
  logic [MASTERS-1:0][     2:0] mst_priority;
  logic [MASTERS-1:0]           mst_hsel;
  logic [MASTERS-1:0][PLEN-1:0] mst_haddr;
  logic [MASTERS-1:0][XLEN-1:0] mst_hwdata;
  logic [MASTERS-1:0][XLEN-1:0] mst_hrdata;
  logic [MASTERS-1:0]           mst_hwrite;
  logic [MASTERS-1:0][     2:0] mst_hsize;
  logic [MASTERS-1:0][     2:0] mst_hburst;
  logic [MASTERS-1:0][     3:0] mst_hprot;
  logic [MASTERS-1:0][     1:0] mst_htrans;
  logic [MASTERS-1:0]           mst_hmastlock;
  logic [MASTERS-1:0]           mst_hreadyout;
  logic [MASTERS-1:0]           mst_hready;
  logic [MASTERS-1:0]           mst_hresp;

  // Slave decode windows and target-side connections.
  logic [SLAVES-1:0][PLEN-1:0] slv_addr_mask;
  logic [SLAVES-1:0][PLEN-1:0] slv_addr_base;
  logic [SLAVES-1:0]           slv_hsel;
  logic [SLAVES-1:0][PLEN-1:0] slv_haddr;
  logic [SLAVES-1:0][XLEN-1:0] slv_hwdata;
  logic [SLAVES-1:0][XLEN-1:0] slv_hrdata;
  logic [SLAVES-1:0]           slv_hwrite;
  logic [SLAVES-1:0][     2:0] slv_hsize;
  logic [SLAVES-1:0][     2:0] slv_hburst;
  logic [SLAVES-1:0][     3:0] slv_hprot;
  logic [SLAVES-1:0][     1:0] slv_htrans;
  logic [SLAVES-1:0]           slv_hmastlock;
  logic [SLAVES-1:0]           slv_hreadyout;
  logic [SLAVES-1:0]           slv_hready;
  logic [SLAVES-1:0]           slv_hresp;

  // Status of the auxiliary master.
  logic            m1_req_ready;
  logic            m1_rsp_valid;
  logic [XLEN-1:0] m1_rsp_rdata;
  logic            m1_rsp_err;
  logic            unused_m1;

  assign unused_m1 = m1_req_ready ^ m1_rsp_valid ^ (^m1_rsp_rdata) ^ m1_rsp_err;

  // Master 0: external verification port
  assign mst_priority[0]  = 3'd7;
  assign mst_hsel[0]      = hsel;
  assign mst_haddr[0]     = haddr;
  assign mst_hwdata[0]    = hwdata;
  assign mst_hwrite[0]    = hwrite;
  assign mst_hsize[0]     = hsize;
  assign mst_hburst[0]    = hburst;
  assign mst_hprot[0]     = hprot;
  assign mst_htrans[0]    = htrans;
  assign mst_hmastlock[0] = hmastlock;
  assign mst_hready[0]    = hready;
  assign hrdata           = mst_hrdata[0];
  assign hreadyout        = mst_hreadyout[0];
  assign hresp            = mst_hresp[0];

  // Master 1: auxiliary RTL BFM master (idle)
  assign mst_priority[1] = 3'd1;
  assign mst_hready[1]   = mst_hreadyout[1];

  // Keep the auxiliary initiator connected but idle.
  peripheral_bfm_master_ahb4 #(
    .PLEN(PLEN),
    .XLEN(XLEN)
  ) u_mst1 (
    .hreset_n (hreset_n),
    .hclk     (hclk),
    .req_valid(1'b0),
    .req_write(1'b0),
    .req_addr ({PLEN{1'b0}}),
    .req_wdata({XLEN{1'b0}}),
    .req_size (3'b010),
    .req_ready(m1_req_ready),
    .rsp_valid(m1_rsp_valid),
    .rsp_rdata(m1_rsp_rdata),
    .rsp_err  (m1_rsp_err),
    .hsel     (mst_hsel[1]),
    .haddr    (mst_haddr[1]),
    .hwdata   (mst_hwdata[1]),
    .hrdata   (mst_hrdata[1]),
    .hwrite   (mst_hwrite[1]),
    .hsize    (mst_hsize[1]),
    .hburst   (mst_hburst[1]),
    .hprot    (mst_hprot[1]),
    .htrans   (mst_htrans[1]),
    .hmastlock(mst_hmastlock[1]),
    .hready   (mst_hreadyout[1]),
    .hresp    (mst_hresp[1])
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

  // Route AHB4 accesses between initiators and targets.
  peripheral_msi_interface_ahb4 #(
    .PLEN   (PLEN),
    .XLEN   (XLEN),
    .MASTERS(MASTERS),
    .SLAVES (SLAVES)
  ) u_msi_ahb4 (
    .hreset_n     (hreset_n),
    .hclk         (hclk),
    .mst_priority (mst_priority),
    .mst_hsel     (mst_hsel),
    .mst_haddr    (mst_haddr),
    .mst_hwdata   (mst_hwdata),
    .mst_hrdata   (mst_hrdata),
    .mst_hwrite   (mst_hwrite),
    .mst_hsize    (mst_hsize),
    .mst_hburst   (mst_hburst),
    .mst_hprot    (mst_hprot),
    .mst_htrans   (mst_htrans),
    .mst_hmastlock(mst_hmastlock),
    .mst_hreadyout(mst_hreadyout),
    .mst_hready   (mst_hready),
    .mst_hresp    (mst_hresp),
    .slv_addr_mask(slv_addr_mask),
    .slv_addr_base(slv_addr_base),
    .slv_hsel     (slv_hsel),
    .slv_haddr    (slv_haddr),
    .slv_hwdata   (slv_hwdata),
    .slv_hrdata   (slv_hrdata),
    .slv_hwrite   (slv_hwrite),
    .slv_hsize    (slv_hsize),
    .slv_hburst   (slv_hburst),
    .slv_hprot    (slv_hprot),
    .slv_htrans   (slv_htrans),
    .slv_hmastlock(slv_hmastlock),
    .slv_hreadyout(slv_hreadyout),
    .slv_hready   (slv_hready),
    .slv_hresp    (slv_hresp)
  );

  // Service requests mapped to the first target.
  peripheral_bfm_slave_ahb4 #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_slv0 (
    .hreset_n (hreset_n),
    .hclk     (hclk),
    .hsel     (slv_hsel[0]),
    .haddr    (slv_haddr[0]),
    .hwdata   (slv_hwdata[0]),
    .hrdata   (slv_hrdata[0]),
    .hwrite   (slv_hwrite[0]),
    .hsize    (slv_hsize[0]),
    .hburst   (slv_hburst[0]),
    .hprot    (slv_hprot[0]),
    .htrans   (slv_htrans[0]),
    .hmastlock(slv_hmastlock[0]),
    .hready   (slv_hreadyout[0]),
    .hreadyout(slv_hready[0]),
    .hresp    (slv_hresp[0])
  );

  // Service requests mapped to the second target.
  peripheral_bfm_slave_ahb4 #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_slv1 (
    .hreset_n (hreset_n),
    .hclk     (hclk),
    .hsel     (slv_hsel[1]),
    .haddr    (slv_haddr[1]),
    .hwdata   (slv_hwdata[1]),
    .hrdata   (slv_hrdata[1]),
    .hwrite   (slv_hwrite[1]),
    .hsize    (slv_hsize[1]),
    .hburst   (slv_hburst[1]),
    .hprot    (slv_hprot[1]),
    .htrans   (slv_htrans[1]),
    .hmastlock(slv_hmastlock[1]),
    .hready   (slv_hreadyout[1]),
    .hreadyout(slv_hready[1]),
    .hresp    (slv_hresp[1])
  );

  // Slave 2: default error responder
  logic slv2_err_q;
  logic unused_slv2;
  assign unused_slv2 = (^slv_haddr[2]) ^ (^slv_hwdata[2]) ^ slv_hwrite[2] ^ (^slv_hsize[2]) ^ (^slv_hburst[2]) ^
    (^slv_hprot[2]) ^ slv_hmastlock[2];
  // Track the response to an unmapped address.
  always_ff @(posedge hclk or negedge hreset_n) begin : p_decode_error
    if (!hreset_n) begin
      slv2_err_q <= 1'b0;
    end else if (slv_hreadyout[2]) begin
      slv2_err_q <= slv_hsel[2] && (slv_htrans[2] == HTRANS_NONSEQ || slv_htrans[2] == HTRANS_SEQ);
    end
  end
  assign slv_hrdata[2] = '0;
  assign slv_hready[2] = 1'b1;
  assign slv_hresp[2]  = slv2_err_q ? HRESP_ERROR : HRESP_OKAY;
endmodule
