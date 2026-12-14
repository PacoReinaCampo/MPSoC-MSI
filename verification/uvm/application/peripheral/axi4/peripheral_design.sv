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

module peripheral_design #(
  parameter PLEN      = 32,
  parameter XLEN      = 32,
  parameter ID_WIDTH  = 4,
  parameter MEM_DEPTH = 256
) (
  input  logic                ACLK,
  input  logic                ARESETn,

  input  logic [ID_WIDTH-1:0] AWID,
  input  logic [    PLEN-1:0] AWADDR,
  input  logic [         7:0] AWLEN,
  input  logic [         2:0] AWSIZE,
  input  logic [         1:0] AWBURST,
  input  logic                AWLOCK,
  input  logic [         3:0] AWCACHE,
  input  logic [         2:0] AWPROT,
  input  logic [         3:0] AWQOS,
  input  logic [         3:0] AWREGION,
  input  logic                AWVALID,
  output logic                AWREADY,

  input  logic [    XLEN-1:0] WDATA,
  input  logic [  XLEN/8-1:0] WSTRB,
  input  logic                WLAST,
  input  logic                WVALID,
  output logic                WREADY,

  output logic [ID_WIDTH-1:0] BID,
  output logic [         1:0] BRESP,
  output logic                BVALID,
  input  logic                BREADY,

  input  logic [ID_WIDTH-1:0] ARID,
  input  logic [    PLEN-1:0] ARADDR,
  input  logic [         7:0] ARLEN,
  input  logic [         2:0] ARSIZE,
  input  logic [         1:0] ARBURST,
  input  logic                ARLOCK,
  input  logic [         3:0] ARCACHE,
  input  logic [         2:0] ARPROT,
  input  logic [         3:0] ARQOS,
  input  logic [         3:0] ARREGION,
  input  logic                ARVALID,
  output logic                ARREADY,

  output logic [ID_WIDTH-1:0] RID,
  output logic [    XLEN-1:0] RDATA,
  output logic [         1:0] RRESP,
  output logic                RLAST,
  output logic                RVALID,
  input  logic                RREADY
);
  localparam MASTERS = 2;
  localparam SLAVES  = 2;

  logic [MASTERS-1:0][         2:0] mst_priority;
  logic [MASTERS-1:0][ID_WIDTH-1:0] mst_AWID;
  logic [MASTERS-1:0][    PLEN-1:0] mst_AWADDR;
  logic [MASTERS-1:0][         7:0] mst_AWLEN;
  logic [MASTERS-1:0][         2:0] mst_AWSIZE;
  logic [MASTERS-1:0][         1:0] mst_AWBURST;
  logic [MASTERS-1:0]               mst_AWLOCK;
  logic [MASTERS-1:0][         3:0] mst_AWCACHE;
  logic [MASTERS-1:0][         2:0] mst_AWPROT;
  logic [MASTERS-1:0][         3:0] mst_AWQOS;
  logic [MASTERS-1:0][         3:0] mst_AWREGION;
  logic [MASTERS-1:0]               mst_AWVALID;
  logic [MASTERS-1:0]               mst_AWREADY;
  logic [MASTERS-1:0][    XLEN-1:0] mst_WDATA;
  logic [MASTERS-1:0][  XLEN/8-1:0] mst_WSTRB;
  logic [MASTERS-1:0]               mst_WLAST;
  logic [MASTERS-1:0]               mst_WVALID;
  logic [MASTERS-1:0]               mst_WREADY;
  logic [MASTERS-1:0][ID_WIDTH-1:0] mst_BID;
  logic [MASTERS-1:0][         1:0] mst_BRESP;
  logic [MASTERS-1:0]               mst_BVALID;
  logic [MASTERS-1:0]               mst_BREADY;
  logic [MASTERS-1:0][ID_WIDTH-1:0] mst_ARID;
  logic [MASTERS-1:0][    PLEN-1:0] mst_ARADDR;
  logic [MASTERS-1:0][         7:0] mst_ARLEN;
  logic [MASTERS-1:0][         2:0] mst_ARSIZE;
  logic [MASTERS-1:0][         1:0] mst_ARBURST;
  logic [MASTERS-1:0]               mst_ARLOCK;
  logic [MASTERS-1:0][         3:0] mst_ARCACHE;
  logic [MASTERS-1:0][         2:0] mst_ARPROT;
  logic [MASTERS-1:0][         3:0] mst_ARQOS;
  logic [MASTERS-1:0][         3:0] mst_ARREGION;
  logic [MASTERS-1:0]               mst_ARVALID;
  logic [MASTERS-1:0]               mst_ARREADY;
  logic [MASTERS-1:0][ID_WIDTH-1:0] mst_RID;
  logic [MASTERS-1:0][    XLEN-1:0] mst_RDATA;
  logic [MASTERS-1:0][         1:0] mst_RRESP;
  logic [MASTERS-1:0]               mst_RLAST;
  logic [MASTERS-1:0]               mst_RVALID;
  logic [MASTERS-1:0]               mst_RREADY;

  logic [ SLAVES-1:0][    PLEN-1:0] slv_addr_mask;
  logic [ SLAVES-1:0][    PLEN-1:0] slv_addr_base;
  logic [ SLAVES-1:0][ID_WIDTH-1:0] slv_AWID;
  logic [ SLAVES-1:0][    PLEN-1:0] slv_AWADDR;
  logic [ SLAVES-1:0][         7:0] slv_AWLEN;
  logic [ SLAVES-1:0][         2:0] slv_AWSIZE;
  logic [ SLAVES-1:0][         1:0] slv_AWBURST;
  logic [ SLAVES-1:0]               slv_AWLOCK;
  logic [ SLAVES-1:0][         3:0] slv_AWCACHE;
  logic [ SLAVES-1:0][         2:0] slv_AWPROT;
  logic [ SLAVES-1:0][         3:0] slv_AWQOS;
  logic [ SLAVES-1:0][         3:0] slv_AWREGION;
  logic [ SLAVES-1:0]               slv_AWVALID;
  logic [ SLAVES-1:0]               slv_AWREADY;
  logic [ SLAVES-1:0][    XLEN-1:0] slv_WDATA;
  logic [ SLAVES-1:0][  XLEN/8-1:0] slv_WSTRB;
  logic [ SLAVES-1:0]               slv_WLAST;
  logic [ SLAVES-1:0]               slv_WVALID;
  logic [ SLAVES-1:0]               slv_WREADY;
  logic [ SLAVES-1:0][ID_WIDTH-1:0] slv_BID;
  logic [ SLAVES-1:0][         1:0] slv_BRESP;
  logic [ SLAVES-1:0]               slv_BVALID;
  logic [ SLAVES-1:0]               slv_BREADY;
  logic [ SLAVES-1:0][ID_WIDTH-1:0] slv_ARID;
  logic [ SLAVES-1:0][    PLEN-1:0] slv_ARADDR;
  logic [ SLAVES-1:0][         7:0] slv_ARLEN;
  logic [ SLAVES-1:0][         2:0] slv_ARSIZE;
  logic [ SLAVES-1:0][         1:0] slv_ARBURST;
  logic [ SLAVES-1:0]               slv_ARLOCK;
  logic [ SLAVES-1:0][         3:0] slv_ARCACHE;
  logic [ SLAVES-1:0][         2:0] slv_ARPROT;
  logic [ SLAVES-1:0][         3:0] slv_ARQOS;
  logic [ SLAVES-1:0][         3:0] slv_ARREGION;
  logic [ SLAVES-1:0]               slv_ARVALID;
  logic [ SLAVES-1:0]               slv_ARREADY;
  logic [ SLAVES-1:0][ID_WIDTH-1:0] slv_RID;
  logic [ SLAVES-1:0][    XLEN-1:0] slv_RDATA;
  logic [ SLAVES-1:0][         1:0] slv_RRESP;
  logic [ SLAVES-1:0]               slv_RLAST;
  logic [ SLAVES-1:0]               slv_RVALID;
  logic [ SLAVES-1:0]               slv_RREADY;

  logic                             m1_req_ready;
  logic                             m1_rsp_valid;
  logic [   XLEN-1:0]               m1_rsp_rdata;
  logic [        1:0]               m1_rsp_resp;
  logic                             unused_m1;

  assign unused_m1 = m1_req_ready ^ m1_rsp_valid ^ (^m1_rsp_rdata) ^ (^m1_rsp_resp);

  assign mst_priority[0] = 3'd7;
  assign mst_AWID[0]     = AWID;
  assign mst_AWADDR[0]   = AWADDR;
  assign mst_AWLEN[0]    = AWLEN;
  assign mst_AWSIZE[0]   = AWSIZE;
  assign mst_AWBURST[0]  = AWBURST;
  assign mst_AWLOCK[0]   = AWLOCK;
  assign mst_AWCACHE[0]  = AWCACHE;
  assign mst_AWPROT[0]   = AWPROT;
  assign mst_AWQOS[0]    = AWQOS;
  assign mst_AWREGION[0] = AWREGION;
  assign mst_AWVALID[0]  = AWVALID;
  assign AWREADY         = mst_AWREADY[0];
  assign mst_WDATA[0]    = WDATA;
  assign mst_WSTRB[0]    = WSTRB;
  assign mst_WLAST[0]    = WLAST;
  assign mst_WVALID[0]   = WVALID;
  assign WREADY          = mst_WREADY[0];
  assign BID             = mst_BID[0];
  assign BRESP           = mst_BRESP[0];
  assign BVALID          = mst_BVALID[0];
  assign mst_BREADY[0]   = BREADY;
  assign mst_ARID[0]     = ARID;
  assign mst_ARADDR[0]   = ARADDR;
  assign mst_ARLEN[0]    = ARLEN;
  assign mst_ARSIZE[0]   = ARSIZE;
  assign mst_ARBURST[0]  = ARBURST;
  assign mst_ARLOCK[0]   = ARLOCK;
  assign mst_ARCACHE[0]  = ARCACHE;
  assign mst_ARPROT[0]   = ARPROT;
  assign mst_ARQOS[0]    = ARQOS;
  assign mst_ARREGION[0] = ARREGION;
  assign mst_ARVALID[0]  = ARVALID;
  assign ARREADY         = mst_ARREADY[0];
  assign RID             = mst_RID[0];
  assign RDATA           = mst_RDATA[0];
  assign RRESP           = mst_RRESP[0];
  assign RLAST           = mst_RLAST[0];
  assign RVALID          = mst_RVALID[0];
  assign mst_RREADY[0]   = RREADY;

  assign mst_priority[1] = 3'd1;

  peripheral_bfm_master_axi4 #(
    .PLEN    (PLEN),
    .XLEN    (XLEN),
    .ID_WIDTH(ID_WIDTH)
  ) u_mst1 (
    .ARESETn  (ARESETn),
    .ACLK     (ACLK),
    .req_valid(1'b0),
    .req_write(1'b0),
    .req_id   ({ID_WIDTH{1'b0}}),
    .req_addr ({PLEN{1'b0}}),
    .req_wdata({XLEN{1'b0}}),
    .req_strb ({(XLEN/8){1'b0}}),
    .req_ready(m1_req_ready),
    .rsp_valid(m1_rsp_valid),
    .rsp_rdata(m1_rsp_rdata),
    .rsp_resp (m1_rsp_resp),
    .AWID     (mst_AWID[1]),
    .AWADDR   (mst_AWADDR[1]),
    .AWLEN    (mst_AWLEN[1]),
    .AWSIZE   (mst_AWSIZE[1]),
    .AWBURST  (mst_AWBURST[1]),
    .AWLOCK   (mst_AWLOCK[1]),
    .AWCACHE  (mst_AWCACHE[1]),
    .AWPROT   (mst_AWPROT[1]),
    .AWQOS    (mst_AWQOS[1]),
    .AWREGION (mst_AWREGION[1]),
    .AWVALID  (mst_AWVALID[1]),
    .AWREADY  (mst_AWREADY[1]),
    .WDATA    (mst_WDATA[1]),
    .WSTRB    (mst_WSTRB[1]),
    .WLAST    (mst_WLAST[1]),
    .WVALID   (mst_WVALID[1]),
    .WREADY   (mst_WREADY[1]),
    .BID      (mst_BID[1]),
    .BRESP    (mst_BRESP[1]),
    .BVALID   (mst_BVALID[1]),
    .BREADY   (mst_BREADY[1]),
    .ARID     (mst_ARID[1]),
    .ARADDR   (mst_ARADDR[1]),
    .ARLEN    (mst_ARLEN[1]),
    .ARSIZE   (mst_ARSIZE[1]),
    .ARBURST  (mst_ARBURST[1]),
    .ARLOCK   (mst_ARLOCK[1]),
    .ARCACHE  (mst_ARCACHE[1]),
    .ARPROT   (mst_ARPROT[1]),
    .ARQOS    (mst_ARQOS[1]),
    .ARREGION (mst_ARREGION[1]),
    .ARVALID  (mst_ARVALID[1]),
    .ARREADY  (mst_ARREADY[1]),
    .RID      (mst_RID[1]),
    .RDATA    (mst_RDATA[1]),
    .RRESP    (mst_RRESP[1]),
    .RLAST    (mst_RLAST[1]),
    .RVALID   (mst_RVALID[1]),
    .RREADY   (mst_RREADY[1])
  );

  assign slv_addr_base[0] = 32'h0000_0000;
  assign slv_addr_mask[0] = 32'hFFFF_FC00;
  assign slv_addr_base[1] = 32'h0000_0400;
  assign slv_addr_mask[1] = 32'hFFFF_FC00;

  peripheral_msi_interface_axi4 #(
    .PLEN    (PLEN),
    .XLEN    (XLEN),
    .ID_WIDTH(ID_WIDTH),
    .MASTERS (MASTERS),
    .SLAVES  (SLAVES)
  ) u_msi_axi4 (
    .ARESETn      (ARESETn),
    .ACLK         (ACLK),
    .mst_priority (mst_priority),
    .mst_AWID     (mst_AWID),
    .mst_AWADDR   (mst_AWADDR),
    .mst_AWLEN    (mst_AWLEN),
    .mst_AWSIZE   (mst_AWSIZE),
    .mst_AWBURST  (mst_AWBURST),
    .mst_AWLOCK   (mst_AWLOCK),
    .mst_AWCACHE  (mst_AWCACHE),
    .mst_AWPROT   (mst_AWPROT),
    .mst_AWQOS    (mst_AWQOS),
    .mst_AWREGION (mst_AWREGION),
    .mst_AWVALID  (mst_AWVALID),
    .mst_AWREADY  (mst_AWREADY),
    .mst_WDATA    (mst_WDATA),
    .mst_WSTRB    (mst_WSTRB),
    .mst_WLAST    (mst_WLAST),
    .mst_WVALID   (mst_WVALID),
    .mst_WREADY   (mst_WREADY),
    .mst_BID      (mst_BID),
    .mst_BRESP    (mst_BRESP),
    .mst_BVALID   (mst_BVALID),
    .mst_BREADY   (mst_BREADY),
    .mst_ARID     (mst_ARID),
    .mst_ARADDR   (mst_ARADDR),
    .mst_ARLEN    (mst_ARLEN),
    .mst_ARSIZE   (mst_ARSIZE),
    .mst_ARBURST  (mst_ARBURST),
    .mst_ARLOCK   (mst_ARLOCK),
    .mst_ARCACHE  (mst_ARCACHE),
    .mst_ARPROT   (mst_ARPROT),
    .mst_ARQOS    (mst_ARQOS),
    .mst_ARREGION (mst_ARREGION),
    .mst_ARVALID  (mst_ARVALID),
    .mst_ARREADY  (mst_ARREADY),
    .mst_RID      (mst_RID),
    .mst_RDATA    (mst_RDATA),
    .mst_RRESP    (mst_RRESP),
    .mst_RLAST    (mst_RLAST),
    .mst_RVALID   (mst_RVALID),
    .mst_RREADY   (mst_RREADY),
    .slv_addr_mask(slv_addr_mask),
    .slv_addr_base(slv_addr_base),
    .slv_AWID     (slv_AWID),
    .slv_AWADDR   (slv_AWADDR),
    .slv_AWLEN    (slv_AWLEN),
    .slv_AWSIZE   (slv_AWSIZE),
    .slv_AWBURST  (slv_AWBURST),
    .slv_AWLOCK   (slv_AWLOCK),
    .slv_AWCACHE  (slv_AWCACHE),
    .slv_AWPROT   (slv_AWPROT),
    .slv_AWQOS    (slv_AWQOS),
    .slv_AWREGION (slv_AWREGION),
    .slv_AWVALID  (slv_AWVALID),
    .slv_AWREADY  (slv_AWREADY),
    .slv_WDATA    (slv_WDATA),
    .slv_WSTRB    (slv_WSTRB),
    .slv_WLAST    (slv_WLAST),
    .slv_WVALID   (slv_WVALID),
    .slv_WREADY   (slv_WREADY),
    .slv_BID      (slv_BID),
    .slv_BRESP    (slv_BRESP),
    .slv_BVALID   (slv_BVALID),
    .slv_BREADY   (slv_BREADY),
    .slv_ARID     (slv_ARID),
    .slv_ARADDR   (slv_ARADDR),
    .slv_ARLEN    (slv_ARLEN),
    .slv_ARSIZE   (slv_ARSIZE),
    .slv_ARBURST  (slv_ARBURST),
    .slv_ARLOCK   (slv_ARLOCK),
    .slv_ARCACHE  (slv_ARCACHE),
    .slv_ARPROT   (slv_ARPROT),
    .slv_ARQOS    (slv_ARQOS),
    .slv_ARREGION (slv_ARREGION),
    .slv_ARVALID  (slv_ARVALID),
    .slv_ARREADY  (slv_ARREADY),
    .slv_RID      (slv_RID),
    .slv_RDATA    (slv_RDATA),
    .slv_RRESP    (slv_RRESP),
    .slv_RLAST    (slv_RLAST),
    .slv_RVALID   (slv_RVALID),
    .slv_RREADY   (slv_RREADY)
  );

  peripheral_bfm_slave_axi4 #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .ID_WIDTH (ID_WIDTH),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_slv0 (
    .ARESETn (ARESETn),
    .ACLK    (ACLK),
    .AWID    (slv_AWID[0]),
    .AWADDR  (slv_AWADDR[0]),
    .AWLEN   (slv_AWLEN[0]),
    .AWSIZE  (slv_AWSIZE[0]),
    .AWBURST (slv_AWBURST[0]),
    .AWLOCK  (slv_AWLOCK[0]),
    .AWCACHE (slv_AWCACHE[0]),
    .AWPROT  (slv_AWPROT[0]),
    .AWQOS   (slv_AWQOS[0]),
    .AWREGION(slv_AWREGION[0]),
    .AWVALID (slv_AWVALID[0]),
    .AWREADY (slv_AWREADY[0]),
    .WDATA   (slv_WDATA[0]),
    .WSTRB   (slv_WSTRB[0]),
    .WLAST   (slv_WLAST[0]),
    .WVALID  (slv_WVALID[0]),
    .WREADY  (slv_WREADY[0]),
    .BID     (slv_BID[0]),
    .BRESP   (slv_BRESP[0]),
    .BVALID  (slv_BVALID[0]),
    .BREADY  (slv_BREADY[0]),
    .ARID    (slv_ARID[0]),
    .ARADDR  (slv_ARADDR[0]),
    .ARLEN   (slv_ARLEN[0]),
    .ARSIZE  (slv_ARSIZE[0]),
    .ARBURST (slv_ARBURST[0]),
    .ARLOCK  (slv_ARLOCK[0]),
    .ARCACHE (slv_ARCACHE[0]),
    .ARPROT  (slv_ARPROT[0]),
    .ARQOS   (slv_ARQOS[0]),
    .ARREGION(slv_ARREGION[0]),
    .ARVALID (slv_ARVALID[0]),
    .ARREADY (slv_ARREADY[0]),
    .RID     (slv_RID[0]),
    .RDATA   (slv_RDATA[0]),
    .RRESP   (slv_RRESP[0]),
    .RLAST   (slv_RLAST[0]),
    .RVALID  (slv_RVALID[0]),
    .RREADY  (slv_RREADY[0])
  );

  peripheral_bfm_slave_axi4 #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .ID_WIDTH (ID_WIDTH),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_slv1 (
    .ARESETn (ARESETn),
    .ACLK    (ACLK),
    .AWID    (slv_AWID[1]),
    .AWADDR  (slv_AWADDR[1]),
    .AWLEN   (slv_AWLEN[1]),
    .AWSIZE  (slv_AWSIZE[1]),
    .AWBURST (slv_AWBURST[1]),
    .AWLOCK  (slv_AWLOCK[1]),
    .AWCACHE (slv_AWCACHE[1]),
    .AWPROT  (slv_AWPROT[1]),
    .AWQOS   (slv_AWQOS[1]),
    .AWREGION(slv_AWREGION[1]),
    .AWVALID (slv_AWVALID[1]),
    .AWREADY (slv_AWREADY[1]),
    .WDATA   (slv_WDATA[1]),
    .WSTRB   (slv_WSTRB[1]),
    .WLAST   (slv_WLAST[1]),
    .WVALID  (slv_WVALID[1]),
    .WREADY  (slv_WREADY[1]),
    .BID     (slv_BID[1]),
    .BRESP   (slv_BRESP[1]),
    .BVALID  (slv_BVALID[1]),
    .BREADY  (slv_BREADY[1]),
    .ARID    (slv_ARID[1]),
    .ARADDR  (slv_ARADDR[1]),
    .ARLEN   (slv_ARLEN[1]),
    .ARSIZE  (slv_ARSIZE[1]),
    .ARBURST (slv_ARBURST[1]),
    .ARLOCK  (slv_ARLOCK[1]),
    .ARCACHE (slv_ARCACHE[1]),
    .ARPROT  (slv_ARPROT[1]),
    .ARQOS   (slv_ARQOS[1]),
    .ARREGION(slv_ARREGION[1]),
    .ARVALID (slv_ARVALID[1]),
    .ARREADY (slv_ARREADY[1]),
    .RID     (slv_RID[1]),
    .RDATA   (slv_RDATA[1]),
    .RRESP   (slv_RRESP[1]),
    .RLAST   (slv_RLAST[1]),
    .RVALID  (slv_RVALID[1]),
    .RREADY  (slv_RREADY[1])
  );
endmodule
