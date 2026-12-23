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
//              AMBA4 AXI4 Bus Interface                                      //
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

// Connect the AXI4 interconnect to the verification targets.
module peripheral_design #(
  // Bus geometry and configuration parameters.
  parameter PLEN      = 32,
  parameter XLEN      = 32,
  parameter ID_WIDTH  = 4,
  parameter MEM_DEPTH = 256
) (
  // Clock for AXI4 transfers.
  input logic aclk,
  input logic areset_n,

  // AXI write address and burst attributes.
  input  logic [ID_WIDTH-1:0] awid,
  input  logic [    PLEN-1:0] awaddr,
  input  logic [         7:0] awlen,
  input  logic [         2:0] awsize,
  input  logic [         1:0] awburst,
  input  logic                awlock,
  input  logic [         3:0] awcache,
  input  logic [         2:0] awprot,
  input  logic [         3:0] awqos,
  input  logic [         3:0] awregion,
  input  logic                awvalid,
  output logic                awready,

  // Write data and byte lane strobes.
  input  logic [  XLEN-1:0] wdata,
  input  logic [XLEN/8-1:0] wstrb,
  input  logic              wlast,
  input  logic              wvalid,
  output logic              wready,

  // Write response from the target.
  output logic [ID_WIDTH-1:0] bid,
  output logic [         1:0] bresp,
  output logic                bvalid,
  input  logic                bready,

  // AXI read address and burst attributes.
  input  logic [ID_WIDTH-1:0] arid,
  input  logic [    PLEN-1:0] araddr,
  input  logic [         7:0] arlen,
  input  logic [         2:0] arsize,
  input  logic [         1:0] arburst,
  input  logic                arlock,
  input  logic [         3:0] arcache,
  input  logic [         2:0] arprot,
  input  logic [         3:0] arqos,
  input  logic [         3:0] arregion,
  input  logic                arvalid,
  output logic                arready,

  // Read response and returned data.
  output logic [ID_WIDTH-1:0] rid,
  output logic [    XLEN-1:0] rdata,
  output logic [         1:0] rresp,
  output logic                rlast,
  output logic                rvalid,
  input  logic                rready
);
  // Number of initiator and target ports.
  localparam MASTERS = 2;
  localparam SLAVES = 2;

  // Priorities and signals for each master connected to the interconnect.
  logic [MASTERS-1:0][         2:0] mst_priority;
  logic [MASTERS-1:0][ID_WIDTH-1:0] mst_awid;
  logic [MASTERS-1:0][    PLEN-1:0] mst_awaddr;
  logic [MASTERS-1:0][         7:0] mst_awlen;
  logic [MASTERS-1:0][         2:0] mst_awsize;
  logic [MASTERS-1:0][         1:0] mst_awburst;
  logic [MASTERS-1:0]               mst_awlock;
  logic [MASTERS-1:0][         3:0] mst_awcache;
  logic [MASTERS-1:0][         2:0] mst_awprot;
  logic [MASTERS-1:0][         3:0] mst_awqos;
  logic [MASTERS-1:0][         3:0] mst_awregion;
  logic [MASTERS-1:0]               mst_awvalid;
  logic [MASTERS-1:0]               mst_awready;
  logic [MASTERS-1:0][    XLEN-1:0] mst_wdata;
  logic [MASTERS-1:0][  XLEN/8-1:0] mst_wstrb;
  logic [MASTERS-1:0]               mst_wlast;
  logic [MASTERS-1:0]               mst_wvalid;
  logic [MASTERS-1:0]               mst_wready;
  logic [MASTERS-1:0][ID_WIDTH-1:0] mst_bid;
  logic [MASTERS-1:0][         1:0] mst_bresp;
  logic [MASTERS-1:0]               mst_bvalid;
  logic [MASTERS-1:0]               mst_bready;
  logic [MASTERS-1:0][ID_WIDTH-1:0] mst_arid;
  logic [MASTERS-1:0][    PLEN-1:0] mst_araddr;
  logic [MASTERS-1:0][         7:0] mst_arlen;
  logic [MASTERS-1:0][         2:0] mst_arsize;
  logic [MASTERS-1:0][         1:0] mst_arburst;
  logic [MASTERS-1:0]               mst_arlock;
  logic [MASTERS-1:0][         3:0] mst_arcache;
  logic [MASTERS-1:0][         2:0] mst_arprot;
  logic [MASTERS-1:0][         3:0] mst_arqos;
  logic [MASTERS-1:0][         3:0] mst_arregion;
  logic [MASTERS-1:0]               mst_arvalid;
  logic [MASTERS-1:0]               mst_arready;
  logic [MASTERS-1:0][ID_WIDTH-1:0] mst_rid;
  logic [MASTERS-1:0][    XLEN-1:0] mst_rdata;
  logic [MASTERS-1:0][         1:0] mst_rresp;
  logic [MASTERS-1:0]               mst_rlast;
  logic [MASTERS-1:0]               mst_rvalid;
  logic [MASTERS-1:0]               mst_rready;

  // Slave decode windows and target-side connections.
  logic [SLAVES-1:0][    PLEN-1:0] slv_addr_mask;
  logic [SLAVES-1:0][    PLEN-1:0] slv_addr_base;
  logic [SLAVES-1:0][ID_WIDTH-1:0] slv_awid;
  logic [SLAVES-1:0][    PLEN-1:0] slv_awaddr;
  logic [SLAVES-1:0][         7:0] slv_awlen;
  logic [SLAVES-1:0][         2:0] slv_awsize;
  logic [SLAVES-1:0][         1:0] slv_awburst;
  logic [SLAVES-1:0]               slv_awlock;
  logic [SLAVES-1:0][         3:0] slv_awcache;
  logic [SLAVES-1:0][         2:0] slv_awprot;
  logic [SLAVES-1:0][         3:0] slv_awqos;
  logic [SLAVES-1:0][         3:0] slv_awregion;
  logic [SLAVES-1:0]               slv_awvalid;
  logic [SLAVES-1:0]               slv_awready;
  logic [SLAVES-1:0][    XLEN-1:0] slv_wdata;
  logic [SLAVES-1:0][  XLEN/8-1:0] slv_wstrb;
  logic [SLAVES-1:0]               slv_wlast;
  logic [SLAVES-1:0]               slv_wvalid;
  logic [SLAVES-1:0]               slv_wready;
  logic [SLAVES-1:0][ID_WIDTH-1:0] slv_bid;
  logic [SLAVES-1:0][         1:0] slv_bresp;
  logic [SLAVES-1:0]               slv_bvalid;
  logic [SLAVES-1:0]               slv_bready;
  logic [SLAVES-1:0][ID_WIDTH-1:0] slv_arid;
  logic [SLAVES-1:0][    PLEN-1:0] slv_araddr;
  logic [SLAVES-1:0][         7:0] slv_arlen;
  logic [SLAVES-1:0][         2:0] slv_arsize;
  logic [SLAVES-1:0][         1:0] slv_arburst;
  logic [SLAVES-1:0]               slv_arlock;
  logic [SLAVES-1:0][         3:0] slv_arcache;
  logic [SLAVES-1:0][         2:0] slv_arprot;
  logic [SLAVES-1:0][         3:0] slv_arqos;
  logic [SLAVES-1:0][         3:0] slv_arregion;
  logic [SLAVES-1:0]               slv_arvalid;
  logic [SLAVES-1:0]               slv_arready;
  logic [SLAVES-1:0][ID_WIDTH-1:0] slv_rid;
  logic [SLAVES-1:0][    XLEN-1:0] slv_rdata;
  logic [SLAVES-1:0][         1:0] slv_rresp;
  logic [SLAVES-1:0]               slv_rlast;
  logic [SLAVES-1:0]               slv_rvalid;
  logic [SLAVES-1:0]               slv_rready;

  // Status of the auxiliary master.
  logic            m1_req_ready;
  logic            m1_rsp_valid;
  logic [XLEN-1:0] m1_rsp_rdata;
  logic [     1:0] m1_rsp_resp;
  logic            unused_m1;

  assign unused_m1 = m1_req_ready ^ m1_rsp_valid ^ (^m1_rsp_rdata) ^ (^m1_rsp_resp);

  assign mst_priority[0] = 3'd7;
  assign mst_awid[0]     = awid;
  assign mst_awaddr[0]   = awaddr;
  assign mst_awlen[0]    = awlen;
  assign mst_awsize[0]   = awsize;
  assign mst_awburst[0]  = awburst;
  assign mst_awlock[0]   = awlock;
  assign mst_awcache[0]  = awcache;
  assign mst_awprot[0]   = awprot;
  assign mst_awqos[0]    = awqos;
  assign mst_awregion[0] = awregion;
  assign mst_awvalid[0]  = awvalid;
  assign awready         = mst_awready[0];
  assign mst_wdata[0]    = wdata;
  assign mst_wstrb[0]    = wstrb;
  assign mst_wlast[0]    = wlast;
  assign mst_wvalid[0]   = wvalid;
  assign wready          = mst_wready[0];
  assign bid             = mst_bid[0];
  assign bresp           = mst_bresp[0];
  assign bvalid          = mst_bvalid[0];
  assign mst_bready[0]   = bready;
  assign mst_arid[0]     = arid;
  assign mst_araddr[0]   = araddr;
  assign mst_arlen[0]    = arlen;
  assign mst_arsize[0]   = arsize;
  assign mst_arburst[0]  = arburst;
  assign mst_arlock[0]   = arlock;
  assign mst_arcache[0]  = arcache;
  assign mst_arprot[0]   = arprot;
  assign mst_arqos[0]    = arqos;
  assign mst_arregion[0] = arregion;
  assign mst_arvalid[0]  = arvalid;
  assign arready         = mst_arready[0];
  assign rid             = mst_rid[0];
  assign rdata           = mst_rdata[0];
  assign rresp           = mst_rresp[0];
  assign rlast           = mst_rlast[0];
  assign rvalid          = mst_rvalid[0];
  assign mst_rready[0]   = rready;

  assign mst_priority[1] = 3'd1;

  // Keep the auxiliary initiator connected but idle.
  peripheral_bfm_master_axi4 #(
    .PLEN    (PLEN),
    .XLEN    (XLEN),
    .ID_WIDTH(ID_WIDTH)
  ) u_mst1 (
    .areset_n (areset_n),
    .aclk     (aclk),
    .req_valid(1'b0),
    .req_write(1'b0),
    .req_id   ({ID_WIDTH{1'b0}}),
    .req_addr ({PLEN{1'b0}}),
    .req_wdata({XLEN{1'b0}}),
    .req_strb ({(XLEN / 8) {1'b0}}),
    .req_ready(m1_req_ready),
    .rsp_valid(m1_rsp_valid),
    .rsp_rdata(m1_rsp_rdata),
    .rsp_resp (m1_rsp_resp),
    .awid     (mst_awid[1]),
    .awaddr   (mst_awaddr[1]),
    .awlen    (mst_awlen[1]),
    .awsize   (mst_awsize[1]),
    .awburst  (mst_awburst[1]),
    .awlock   (mst_awlock[1]),
    .awcache  (mst_awcache[1]),
    .awprot   (mst_awprot[1]),
    .awqos    (mst_awqos[1]),
    .awregion (mst_awregion[1]),
    .awvalid  (mst_awvalid[1]),
    .awready  (mst_awready[1]),
    .wdata    (mst_wdata[1]),
    .wstrb    (mst_wstrb[1]),
    .wlast    (mst_wlast[1]),
    .wvalid   (mst_wvalid[1]),
    .wready   (mst_wready[1]),
    .bid      (mst_bid[1]),
    .bresp    (mst_bresp[1]),
    .bvalid   (mst_bvalid[1]),
    .bready   (mst_bready[1]),
    .arid     (mst_arid[1]),
    .araddr   (mst_araddr[1]),
    .arlen    (mst_arlen[1]),
    .arsize   (mst_arsize[1]),
    .arburst  (mst_arburst[1]),
    .arlock   (mst_arlock[1]),
    .arcache  (mst_arcache[1]),
    .arprot   (mst_arprot[1]),
    .arqos    (mst_arqos[1]),
    .arregion (mst_arregion[1]),
    .arvalid  (mst_arvalid[1]),
    .arready  (mst_arready[1]),
    .rid      (mst_rid[1]),
    .rdata    (mst_rdata[1]),
    .rresp    (mst_rresp[1]),
    .rlast    (mst_rlast[1]),
    .rvalid   (mst_rvalid[1]),
    .rready   (mst_rready[1])
  );

  assign slv_addr_base[0] = 32'h0000_0000;
  assign slv_addr_mask[0] = 32'hFFFF_FC00;
  assign slv_addr_base[1] = 32'h0000_0400;
  assign slv_addr_mask[1] = 32'hFFFF_FC00;

  // Route AXI4 accesses between initiators and targets.
  peripheral_msi_interface_axi4 #(
    .PLEN    (PLEN),
    .XLEN    (XLEN),
    .ID_WIDTH(ID_WIDTH),
    .MASTERS (MASTERS),
    .SLAVES  (SLAVES)
  ) u_msi_axi4 (
    .areset_n     (areset_n),
    .aclk         (aclk),
    .mst_priority (mst_priority),
    .mst_awid     (mst_awid),
    .mst_awaddr   (mst_awaddr),
    .mst_awlen    (mst_awlen),
    .mst_awsize   (mst_awsize),
    .mst_awburst  (mst_awburst),
    .mst_awlock   (mst_awlock),
    .mst_awcache  (mst_awcache),
    .mst_awprot   (mst_awprot),
    .mst_awqos    (mst_awqos),
    .mst_awregion (mst_awregion),
    .mst_awvalid  (mst_awvalid),
    .mst_awready  (mst_awready),
    .mst_wdata    (mst_wdata),
    .mst_wstrb    (mst_wstrb),
    .mst_wlast    (mst_wlast),
    .mst_wvalid   (mst_wvalid),
    .mst_wready   (mst_wready),
    .mst_bid      (mst_bid),
    .mst_bresp    (mst_bresp),
    .mst_bvalid   (mst_bvalid),
    .mst_bready   (mst_bready),
    .mst_arid     (mst_arid),
    .mst_araddr   (mst_araddr),
    .mst_arlen    (mst_arlen),
    .mst_arsize   (mst_arsize),
    .mst_arburst  (mst_arburst),
    .mst_arlock   (mst_arlock),
    .mst_arcache  (mst_arcache),
    .mst_arprot   (mst_arprot),
    .mst_arqos    (mst_arqos),
    .mst_arregion (mst_arregion),
    .mst_arvalid  (mst_arvalid),
    .mst_arready  (mst_arready),
    .mst_rid      (mst_rid),
    .mst_rdata    (mst_rdata),
    .mst_rresp    (mst_rresp),
    .mst_rlast    (mst_rlast),
    .mst_rvalid   (mst_rvalid),
    .mst_rready   (mst_rready),
    .slv_addr_mask(slv_addr_mask),
    .slv_addr_base(slv_addr_base),
    .slv_awid     (slv_awid),
    .slv_awaddr   (slv_awaddr),
    .slv_awlen    (slv_awlen),
    .slv_awsize   (slv_awsize),
    .slv_awburst  (slv_awburst),
    .slv_awlock   (slv_awlock),
    .slv_awcache  (slv_awcache),
    .slv_awprot   (slv_awprot),
    .slv_awqos    (slv_awqos),
    .slv_awregion (slv_awregion),
    .slv_awvalid  (slv_awvalid),
    .slv_awready  (slv_awready),
    .slv_wdata    (slv_wdata),
    .slv_wstrb    (slv_wstrb),
    .slv_wlast    (slv_wlast),
    .slv_wvalid   (slv_wvalid),
    .slv_wready   (slv_wready),
    .slv_bid      (slv_bid),
    .slv_bresp    (slv_bresp),
    .slv_bvalid   (slv_bvalid),
    .slv_bready   (slv_bready),
    .slv_arid     (slv_arid),
    .slv_araddr   (slv_araddr),
    .slv_arlen    (slv_arlen),
    .slv_arsize   (slv_arsize),
    .slv_arburst  (slv_arburst),
    .slv_arlock   (slv_arlock),
    .slv_arcache  (slv_arcache),
    .slv_arprot   (slv_arprot),
    .slv_arqos    (slv_arqos),
    .slv_arregion (slv_arregion),
    .slv_arvalid  (slv_arvalid),
    .slv_arready  (slv_arready),
    .slv_rid      (slv_rid),
    .slv_rdata    (slv_rdata),
    .slv_rresp    (slv_rresp),
    .slv_rlast    (slv_rlast),
    .slv_rvalid   (slv_rvalid),
    .slv_rready   (slv_rready)
  );

  // Service requests mapped to the first target.
  peripheral_bfm_slave_axi4 #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .ID_WIDTH (ID_WIDTH),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_slv0 (
    .areset_n(areset_n),
    .aclk    (aclk),
    .awid    (slv_awid[0]),
    .awaddr  (slv_awaddr[0]),
    .awlen   (slv_awlen[0]),
    .awsize  (slv_awsize[0]),
    .awburst (slv_awburst[0]),
    .awlock  (slv_awlock[0]),
    .awcache (slv_awcache[0]),
    .awprot  (slv_awprot[0]),
    .awqos   (slv_awqos[0]),
    .awregion(slv_awregion[0]),
    .awvalid (slv_awvalid[0]),
    .awready (slv_awready[0]),
    .wdata   (slv_wdata[0]),
    .wstrb   (slv_wstrb[0]),
    .wlast   (slv_wlast[0]),
    .wvalid  (slv_wvalid[0]),
    .wready  (slv_wready[0]),
    .bid     (slv_bid[0]),
    .bresp   (slv_bresp[0]),
    .bvalid  (slv_bvalid[0]),
    .bready  (slv_bready[0]),
    .arid    (slv_arid[0]),
    .araddr  (slv_araddr[0]),
    .arlen   (slv_arlen[0]),
    .arsize  (slv_arsize[0]),
    .arburst (slv_arburst[0]),
    .arlock  (slv_arlock[0]),
    .arcache (slv_arcache[0]),
    .arprot  (slv_arprot[0]),
    .arqos   (slv_arqos[0]),
    .arregion(slv_arregion[0]),
    .arvalid (slv_arvalid[0]),
    .arready (slv_arready[0]),
    .rid     (slv_rid[0]),
    .rdata   (slv_rdata[0]),
    .rresp   (slv_rresp[0]),
    .rlast   (slv_rlast[0]),
    .rvalid  (slv_rvalid[0]),
    .rready  (slv_rready[0])
  );

  // Service requests mapped to the second target.
  peripheral_bfm_slave_axi4 #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .ID_WIDTH (ID_WIDTH),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_slv1 (
    .areset_n(areset_n),
    .aclk    (aclk),
    .awid    (slv_awid[1]),
    .awaddr  (slv_awaddr[1]),
    .awlen   (slv_awlen[1]),
    .awsize  (slv_awsize[1]),
    .awburst (slv_awburst[1]),
    .awlock  (slv_awlock[1]),
    .awcache (slv_awcache[1]),
    .awprot  (slv_awprot[1]),
    .awqos   (slv_awqos[1]),
    .awregion(slv_awregion[1]),
    .awvalid (slv_awvalid[1]),
    .awready (slv_awready[1]),
    .wdata   (slv_wdata[1]),
    .wstrb   (slv_wstrb[1]),
    .wlast   (slv_wlast[1]),
    .wvalid  (slv_wvalid[1]),
    .wready  (slv_wready[1]),
    .bid     (slv_bid[1]),
    .bresp   (slv_bresp[1]),
    .bvalid  (slv_bvalid[1]),
    .bready  (slv_bready[1]),
    .arid    (slv_arid[1]),
    .araddr  (slv_araddr[1]),
    .arlen   (slv_arlen[1]),
    .arsize  (slv_arsize[1]),
    .arburst (slv_arburst[1]),
    .arlock  (slv_arlock[1]),
    .arcache (slv_arcache[1]),
    .arprot  (slv_arprot[1]),
    .arqos   (slv_arqos[1]),
    .arregion(slv_arregion[1]),
    .arvalid (slv_arvalid[1]),
    .arready (slv_arready[1]),
    .rid     (slv_rid[1]),
    .rdata   (slv_rdata[1]),
    .rresp   (slv_rresp[1]),
    .rlast   (slv_rlast[1]),
    .rvalid  (slv_rvalid[1]),
    .rready  (slv_rready[1])
  );
endmodule
