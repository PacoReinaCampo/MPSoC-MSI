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
//              MPSoC-RISCV CPU                                               //
//              Master Slave Interface Top                                    //
//              AMBA4 AXI4 Bus Interface                                      //
//                                                                            //
////////////////////////////////////////////////////////////////////////////////
// Copyright (c) 2018-2019 by the author(s)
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

// Route AXI4 transactions between multiple masters and slaves.
module peripheral_msi_interface_axi4 #(
  // Bus geometry and configuration parameters.
  parameter PLEN     = 64,
  parameter XLEN     = 64,
  parameter ID_WIDTH = 4,
  parameter MASTERS  = 5,
  parameter SLAVES   = 5
) (
  // Common signals
  input areset_n,
  input aclk,

  // Master Ports; AXI4 masters connect to these
  input [MASTERS-1:0][2:0] mst_priority,

  // Write Address Channel (Masters)
  input  [MASTERS-1:0][ID_WIDTH-1:0] mst_awid,
  input  [MASTERS-1:0][    PLEN-1:0] mst_awaddr,
  input  [MASTERS-1:0][         7:0] mst_awlen,
  input  [MASTERS-1:0][         2:0] mst_awsize,
  input  [MASTERS-1:0][         1:0] mst_awburst,
  input  [MASTERS-1:0]               mst_awlock,
  input  [MASTERS-1:0][         3:0] mst_awcache,
  input  [MASTERS-1:0][         2:0] mst_awprot,
  input  [MASTERS-1:0][         3:0] mst_awqos,
  input  [MASTERS-1:0][         3:0] mst_awregion,
  input  [MASTERS-1:0]               mst_awvalid,
  output [MASTERS-1:0]               mst_awready,

  // Write Data Channel (Masters)
  input  [MASTERS-1:0][  XLEN  -1:0] mst_wdata,
  input  [MASTERS-1:0][XLEN/8  -1:0] mst_wstrb,
  input  [MASTERS-1:0]               mst_wlast,
  input  [MASTERS-1:0]               mst_wvalid,
  output [MASTERS-1:0]               mst_wready,

  // Write Response Channel (Masters)
  output [MASTERS-1:0][ID_WIDTH-1:0] mst_bid,
  output [MASTERS-1:0][         1:0] mst_bresp,
  output [MASTERS-1:0]               mst_bvalid,
  input  [MASTERS-1:0]               mst_bready,

  // Read Address Channel (Masters)
  input  [MASTERS-1:0][ID_WIDTH-1:0] mst_arid,
  input  [MASTERS-1:0][    PLEN-1:0] mst_araddr,
  input  [MASTERS-1:0][         7:0] mst_arlen,
  input  [MASTERS-1:0][         2:0] mst_arsize,
  input  [MASTERS-1:0][         1:0] mst_arburst,
  input  [MASTERS-1:0]               mst_arlock,
  input  [MASTERS-1:0][         3:0] mst_arcache,
  input  [MASTERS-1:0][         2:0] mst_arprot,
  input  [MASTERS-1:0][         3:0] mst_arqos,
  input  [MASTERS-1:0][         3:0] mst_arregion,
  input  [MASTERS-1:0]               mst_arvalid,
  output [MASTERS-1:0]               mst_arready,

  // Read Data Channel (Masters)
  output [MASTERS-1:0][ID_WIDTH-1:0] mst_rid,
  output [MASTERS-1:0][    XLEN-1:0] mst_rdata,
  output [MASTERS-1:0][         1:0] mst_rresp,
  output [MASTERS-1:0]               mst_rlast,
  output [MASTERS-1:0]               mst_rvalid,
  input  [MASTERS-1:0]               mst_rready,

  // Slave Ports; AXI4 slaves connect to these
  input [SLAVES-1:0][PLEN-1:0] slv_addr_mask,
  input [SLAVES-1:0][PLEN-1:0] slv_addr_base,

  // Write Address Channel (Slaves)
  output [SLAVES-1:0][ID_WIDTH-1:0] slv_awid,
  output [SLAVES-1:0][    PLEN-1:0] slv_awaddr,
  output [SLAVES-1:0][         7:0] slv_awlen,
  output [SLAVES-1:0][         2:0] slv_awsize,
  output [SLAVES-1:0][         1:0] slv_awburst,
  output [SLAVES-1:0]               slv_awlock,
  output [SLAVES-1:0][         3:0] slv_awcache,
  output [SLAVES-1:0][         2:0] slv_awprot,
  output [SLAVES-1:0][         3:0] slv_awqos,
  output [SLAVES-1:0][         3:0] slv_awregion,
  output [SLAVES-1:0]               slv_awvalid,
  input  [SLAVES-1:0]               slv_awready,

  // Write Data Channel (Slaves)
  output [SLAVES-1:0][  XLEN  -1:0] slv_wdata,
  output [SLAVES-1:0][XLEN/8  -1:0] slv_wstrb,
  output [SLAVES-1:0]               slv_wlast,
  output [SLAVES-1:0]               slv_wvalid,
  input  [SLAVES-1:0]               slv_wready,

  // Write Response Channel (Slaves)
  input  [SLAVES-1:0][ID_WIDTH-1:0] slv_bid,
  input  [SLAVES-1:0][         1:0] slv_bresp,
  input  [SLAVES-1:0]               slv_bvalid,
  output [SLAVES-1:0]               slv_bready,

  // Read Address Channel (Slaves)
  output [SLAVES-1:0][ID_WIDTH-1:0] slv_arid,
  output [SLAVES-1:0][    PLEN-1:0] slv_araddr,
  output [SLAVES-1:0][         7:0] slv_arlen,
  output [SLAVES-1:0][         2:0] slv_arsize,
  output [SLAVES-1:0][         1:0] slv_arburst,
  output [SLAVES-1:0]               slv_arlock,
  output [SLAVES-1:0][         3:0] slv_arcache,
  output [SLAVES-1:0][         2:0] slv_arprot,
  output [SLAVES-1:0][         3:0] slv_arqos,
  output [SLAVES-1:0][         3:0] slv_arregion,
  output [SLAVES-1:0]               slv_arvalid,
  input  [SLAVES-1:0]               slv_arready,

  // Read Data Channel (Slaves)
  input  [SLAVES-1:0][ID_WIDTH-1:0] slv_rid,
  input  [SLAVES-1:0][    XLEN-1:0] slv_rdata,
  input  [SLAVES-1:0][         1:0] slv_rresp,
  input  [SLAVES-1:0]               slv_rlast,
  input  [SLAVES-1:0]               slv_rvalid,
  output [SLAVES-1:0]               slv_rready
);

  // Requests and priority information indexed by master.
  logic [MASTERS-1:0][         2:0] from_mst_priority;
  logic [MASTERS-1:0][ SLAVES -1:0] from_mst_awreq;
  logic [MASTERS-1:0][ID_WIDTH-1:0] from_mst_awid;
  logic [MASTERS-1:0][    PLEN-1:0] from_mst_awaddr;
  logic [MASTERS-1:0][         7:0] from_mst_awlen;
  logic [MASTERS-1:0][         2:0] from_mst_awsize;
  logic [MASTERS-1:0][         1:0] from_mst_awburst;
  logic [MASTERS-1:0]               from_mst_awlock;
  logic [MASTERS-1:0][         3:0] from_mst_awcache;
  logic [MASTERS-1:0][         2:0] from_mst_awprot;
  logic [MASTERS-1:0][         3:0] from_mst_awqos;
  logic [MASTERS-1:0][         3:0] from_mst_awregion;
  logic [MASTERS-1:0]               from_mst_awvalid;
  logic [MASTERS-1:0][ SLAVES -1:0] to_mst_awready;

  // AXI write data and byte enables.
  logic [MASTERS-1:0][   XLEN-1:0] from_mst_wdata;
  logic [MASTERS-1:0][ XLEN/8-1:0] from_mst_wstrb;
  logic [MASTERS-1:0]              from_mst_wlast;
  logic [MASTERS-1:0]              from_mst_wvalid;
  logic [MASTERS-1:0][SLAVES -1:0] to_mst_wready;

  // Write response identifiers, status and handshake.
  logic [MASTERS-1:0][SLAVES -1:0][ID_WIDTH-1:0] to_mst_bid;
  logic [MASTERS-1:0][SLAVES -1:0][         1:0] to_mst_bresp;
  logic [MASTERS-1:0][SLAVES -1:0]               to_mst_bvalid;
  logic [MASTERS-1:0]                            from_mst_bready;

  // Read requests and address attributes.
  logic [MASTERS-1:0][ SLAVES -1:0] from_mst_arreq;
  logic [MASTERS-1:0][ID_WIDTH-1:0] from_mst_arid;
  logic [MASTERS-1:0][    PLEN-1:0] from_mst_araddr;
  logic [MASTERS-1:0][         7:0] from_mst_arlen;
  logic [MASTERS-1:0][         2:0] from_mst_arsize;
  logic [MASTERS-1:0][         1:0] from_mst_arburst;
  logic [MASTERS-1:0]               from_mst_arlock;
  logic [MASTERS-1:0][         3:0] from_mst_arcache;
  logic [MASTERS-1:0][         2:0] from_mst_arprot;
  logic [MASTERS-1:0][         3:0] from_mst_arqos;
  logic [MASTERS-1:0][         3:0] from_mst_arregion;
  logic [MASTERS-1:0]               from_mst_arvalid;
  logic [MASTERS-1:0][ SLAVES -1:0] to_mst_arready;

  // Read data, response status and burst completion.
  logic [MASTERS-1:0][SLAVES -1:0][ID_WIDTH-1:0] to_mst_rid;
  logic [MASTERS-1:0][SLAVES -1:0][    XLEN-1:0] to_mst_rdata;
  logic [MASTERS-1:0][SLAVES -1:0][         1:0] to_mst_rresp;
  logic [MASTERS-1:0][SLAVES -1:0]               to_mst_rlast;
  logic [MASTERS-1:0][SLAVES -1:0]               to_mst_rvalid;
  logic [MASTERS-1:0]                            from_mst_rready;

  // Per-channel arbitration and handover controls.
  logic [MASTERS-1:0]              from_mst_can_switch_wr;
  logic [MASTERS-1:0]              from_mst_can_switch_rd;
  logic [MASTERS-1:0][SLAVES -1:0] to_mst_grant_wr;
  logic [MASTERS-1:0][SLAVES -1:0] to_mst_grant_rd;

  // Requests presented to each slave in master order.
  logic [SLAVES -1:0][MASTERS-1:0][         2:0] to_slv_priority;
  logic [SLAVES -1:0][MASTERS-1:0]               to_slv_awreq;
  logic [SLAVES -1:0][MASTERS-1:0][ID_WIDTH-1:0] to_slv_awid;
  logic [SLAVES -1:0][MASTERS-1:0][    PLEN-1:0] to_slv_awaddr;
  logic [SLAVES -1:0][MASTERS-1:0][         7:0] to_slv_awlen;
  logic [SLAVES -1:0][MASTERS-1:0][         2:0] to_slv_awsize;
  logic [SLAVES -1:0][MASTERS-1:0][         1:0] to_slv_awburst;
  logic [SLAVES -1:0][MASTERS-1:0]               to_slv_awlock;
  logic [SLAVES -1:0][MASTERS-1:0][         3:0] to_slv_awcache;
  logic [SLAVES -1:0][MASTERS-1:0][         2:0] to_slv_awprot;
  logic [SLAVES -1:0][MASTERS-1:0][         3:0] to_slv_awqos;
  logic [SLAVES -1:0][MASTERS-1:0][         3:0] to_slv_awregion;
  logic [SLAVES -1:0][MASTERS-1:0]               to_slv_awvalid;
  logic [SLAVES -1:0]                            from_slv_awready;

  // AXI write data and byte enables.
  logic [SLAVES -1:0][MASTERS-1:0][  XLEN-1:0] to_slv_wdata;
  logic [SLAVES -1:0][MASTERS-1:0][XLEN/8-1:0] to_slv_wstrb;
  logic [SLAVES -1:0][MASTERS-1:0]             to_slv_wlast;
  logic [SLAVES -1:0][MASTERS-1:0]             to_slv_wvalid;
  logic [SLAVES -1:0]                          from_slv_wready;

  // Write response identifiers, status and handshake.
  logic [SLAVES -1:0][ID_WIDTH-1:0] from_slv_bid;
  logic [SLAVES -1:0][         1:0] from_slv_bresp;
  logic [SLAVES -1:0]               from_slv_bvalid;
  logic [SLAVES -1:0][ MASTERS-1:0] to_slv_bready;

  // Read requests and address attributes.
  logic [SLAVES -1:0][MASTERS-1:0]               to_slv_arreq;
  logic [SLAVES -1:0][MASTERS-1:0][ID_WIDTH-1:0] to_slv_arid;
  logic [SLAVES -1:0][MASTERS-1:0][    PLEN-1:0] to_slv_araddr;
  logic [SLAVES -1:0][MASTERS-1:0][         7:0] to_slv_arlen;
  logic [SLAVES -1:0][MASTERS-1:0][         2:0] to_slv_arsize;
  logic [SLAVES -1:0][MASTERS-1:0][         1:0] to_slv_arburst;
  logic [SLAVES -1:0][MASTERS-1:0]               to_slv_arlock;
  logic [SLAVES -1:0][MASTERS-1:0][         3:0] to_slv_arcache;
  logic [SLAVES -1:0][MASTERS-1:0][         2:0] to_slv_arprot;
  logic [SLAVES -1:0][MASTERS-1:0][         3:0] to_slv_arqos;
  logic [SLAVES -1:0][MASTERS-1:0][         3:0] to_slv_arregion;
  logic [SLAVES -1:0][MASTERS-1:0]               to_slv_arvalid;
  logic [SLAVES -1:0]                            from_slv_arready;

  // Read data, response status and burst completion.
  logic [SLAVES -1:0][ID_WIDTH-1:0] from_slv_rid;
  logic [SLAVES -1:0][    XLEN-1:0] from_slv_rdata;
  logic [SLAVES -1:0][         1:0] from_slv_rresp;
  logic [SLAVES -1:0]               from_slv_rlast;
  logic [SLAVES -1:0]               from_slv_rvalid;
  logic [SLAVES -1:0][ MASTERS-1:0] to_slv_rready;

  // Per-channel arbitration and handover controls.
  logic [SLAVES -1:0][MASTERS-1:0] to_slv_can_switch_wr;
  logic [SLAVES -1:0][MASTERS-1:0] to_slv_can_switch_rd;
  logic [SLAVES -1:0][MASTERS-1:0] from_slv_grant_wr;
  logic [SLAVES -1:0][MASTERS-1:0] from_slv_grant_rd;

  // Elaboration indices for the replicated bus connections.
  genvar master_index;
  genvar slave_index;

  generate
    // Replicate the request decoder for each master.
    for (master_index = 0; master_index < MASTERS; master_index = master_index + 1) begin : gen_master_ports
      // Decode requests and select a response for this master.
      peripheral_msi_master_port_axi4 #(
        .PLEN    (PLEN),
        .XLEN    (XLEN),
        .ID_WIDTH(ID_WIDTH),
        .MASTERS (MASTERS),
        .SLAVES  (SLAVES)
      ) u_master_port (
        .areset_n(areset_n),
        .aclk    (aclk),

        .mst_priority(mst_priority[master_index]),
        .mst_awid    (mst_awid[master_index]),
        .mst_awaddr  (mst_awaddr[master_index]),
        .mst_awlen   (mst_awlen[master_index]),
        .mst_awsize  (mst_awsize[master_index]),
        .mst_awburst (mst_awburst[master_index]),
        .mst_awlock  (mst_awlock[master_index]),
        .mst_awcache (mst_awcache[master_index]),
        .mst_awprot  (mst_awprot[master_index]),
        .mst_awqos   (mst_awqos[master_index]),
        .mst_awregion(mst_awregion[master_index]),
        .mst_awvalid (mst_awvalid[master_index]),
        .mst_awready (mst_awready[master_index]),
        .mst_wdata   (mst_wdata[master_index]),
        .mst_wstrb   (mst_wstrb[master_index]),
        .mst_wlast   (mst_wlast[master_index]),
        .mst_wvalid  (mst_wvalid[master_index]),
        .mst_wready  (mst_wready[master_index]),
        .mst_bid     (mst_bid[master_index]),
        .mst_bresp   (mst_bresp[master_index]),
        .mst_bvalid  (mst_bvalid[master_index]),
        .mst_bready  (mst_bready[master_index]),
        .mst_arid    (mst_arid[master_index]),
        .mst_araddr  (mst_araddr[master_index]),
        .mst_arlen   (mst_arlen[master_index]),
        .mst_arsize  (mst_arsize[master_index]),
        .mst_arburst (mst_arburst[master_index]),
        .mst_arlock  (mst_arlock[master_index]),
        .mst_arcache (mst_arcache[master_index]),
        .mst_arprot  (mst_arprot[master_index]),
        .mst_arqos   (mst_arqos[master_index]),
        .mst_arregion(mst_arregion[master_index]),
        .mst_arvalid (mst_arvalid[master_index]),
        .mst_arready (mst_arready[master_index]),
        .mst_rid     (mst_rid[master_index]),
        .mst_rdata   (mst_rdata[master_index]),
        .mst_rresp   (mst_rresp[master_index]),
        .mst_rlast   (mst_rlast[master_index]),
        .mst_rvalid  (mst_rvalid[master_index]),
        .mst_rready  (mst_rready[master_index]),

        .slv_addr_mask(slv_addr_mask),
        .slv_addr_base(slv_addr_base),
        .slv_priority (from_mst_priority[master_index]),
        .slv_awreq    (from_mst_awreq[master_index]),
        .slv_awid     (from_mst_awid[master_index]),
        .slv_awaddr   (from_mst_awaddr[master_index]),
        .slv_awlen    (from_mst_awlen[master_index]),
        .slv_awsize   (from_mst_awsize[master_index]),
        .slv_awburst  (from_mst_awburst[master_index]),
        .slv_awlock   (from_mst_awlock[master_index]),
        .slv_awcache  (from_mst_awcache[master_index]),
        .slv_awprot   (from_mst_awprot[master_index]),
        .slv_awqos    (from_mst_awqos[master_index]),
        .slv_awregion (from_mst_awregion[master_index]),
        .slv_awvalid  (from_mst_awvalid[master_index]),
        .slv_awready  (to_mst_awready[master_index]),
        .slv_wdata    (from_mst_wdata[master_index]),
        .slv_wstrb    (from_mst_wstrb[master_index]),
        .slv_wlast    (from_mst_wlast[master_index]),
        .slv_wvalid   (from_mst_wvalid[master_index]),
        .slv_wready   (to_mst_wready[master_index]),
        .slv_bid      (to_mst_bid[master_index]),
        .slv_bresp    (to_mst_bresp[master_index]),
        .slv_bvalid   (to_mst_bvalid[master_index]),
        .slv_bready   (from_mst_bready[master_index]),
        .slv_arreq    (from_mst_arreq[master_index]),
        .slv_arid     (from_mst_arid[master_index]),
        .slv_araddr   (from_mst_araddr[master_index]),
        .slv_arlen    (from_mst_arlen[master_index]),
        .slv_arsize   (from_mst_arsize[master_index]),
        .slv_arburst  (from_mst_arburst[master_index]),
        .slv_arlock   (from_mst_arlock[master_index]),
        .slv_arcache  (from_mst_arcache[master_index]),
        .slv_arprot   (from_mst_arprot[master_index]),
        .slv_arqos    (from_mst_arqos[master_index]),
        .slv_arregion (from_mst_arregion[master_index]),
        .slv_arvalid  (from_mst_arvalid[master_index]),
        .slv_arready  (to_mst_arready[master_index]),
        .slv_rid      (to_mst_rid[master_index]),
        .slv_rdata    (to_mst_rdata[master_index]),
        .slv_rresp    (to_mst_rresp[master_index]),
        .slv_rlast    (to_mst_rlast[master_index]),
        .slv_rvalid   (to_mst_rvalid[master_index]),
        .slv_rready   (from_mst_rready[master_index]),

        .can_switch_wr    (from_mst_can_switch_wr[master_index]),
        .can_switch_rd    (from_mst_can_switch_rd[master_index]),
        .master_granted_wr(to_mst_grant_wr[master_index]),
        .master_granted_rd(to_mst_grant_rd[master_index])
      );
    end
  endgenerate

  // Crossbar wire mangling: Master --> Slave
  generate
    // Select the slave dimension of the routing matrix.
    for (slave_index = 0; slave_index < SLAVES; slave_index = slave_index + 1) begin : gen_m2s_slave
      // Select the master dimension of the routing matrix.
      for (master_index = 0; master_index < MASTERS; master_index = master_index + 1) begin : gen_m2s_master
        assign to_slv_priority[slave_index][master_index] = from_mst_priority[master_index];
        assign to_slv_awreq[slave_index][master_index] = from_mst_awreq[master_index][slave_index];
        assign to_slv_awid[slave_index][master_index] = from_mst_awid[master_index];
        assign to_slv_awaddr[slave_index][master_index] = from_mst_awaddr[master_index];
        assign to_slv_awlen[slave_index][master_index] = from_mst_awlen[master_index];
        assign to_slv_awsize[slave_index][master_index] = from_mst_awsize[master_index];
        assign to_slv_awburst[slave_index][master_index] = from_mst_awburst[master_index];
        assign to_slv_awlock[slave_index][master_index] = from_mst_awlock[master_index];
        assign to_slv_awcache[slave_index][master_index] = from_mst_awcache[master_index];
        assign to_slv_awprot[slave_index][master_index] = from_mst_awprot[master_index];
        assign to_slv_awqos[slave_index][master_index] = from_mst_awqos[master_index];
        assign to_slv_awregion[slave_index][master_index] = from_mst_awregion[master_index];
        assign to_slv_awvalid[slave_index][master_index] = from_mst_awvalid[master_index] &
          from_mst_awreq[master_index][slave_index];
        assign to_slv_wdata[slave_index][master_index] = from_mst_wdata[master_index];
        assign to_slv_wstrb[slave_index][master_index] = from_mst_wstrb[master_index];
        assign to_slv_wlast[slave_index][master_index] = from_mst_wlast[master_index];
        assign to_slv_wvalid[slave_index][master_index] = from_mst_wvalid[master_index] &
          from_mst_awreq[master_index][slave_index];
        assign to_slv_bready[slave_index][master_index] = from_mst_bready[master_index] &
          from_mst_awreq[master_index][slave_index];
        assign to_slv_arreq[slave_index][master_index] = from_mst_arreq[master_index][slave_index];
        assign to_slv_arid[slave_index][master_index] = from_mst_arid[master_index];
        assign to_slv_araddr[slave_index][master_index] = from_mst_araddr[master_index];
        assign to_slv_arlen[slave_index][master_index] = from_mst_arlen[master_index];
        assign to_slv_arsize[slave_index][master_index] = from_mst_arsize[master_index];
        assign to_slv_arburst[slave_index][master_index] = from_mst_arburst[master_index];
        assign to_slv_arlock[slave_index][master_index] = from_mst_arlock[master_index];
        assign to_slv_arcache[slave_index][master_index] = from_mst_arcache[master_index];
        assign to_slv_arprot[slave_index][master_index] = from_mst_arprot[master_index];
        assign to_slv_arqos[slave_index][master_index] = from_mst_arqos[master_index];
        assign to_slv_arregion[slave_index][master_index] = from_mst_arregion[master_index];
        assign to_slv_arvalid[slave_index][master_index] = from_mst_arvalid[master_index] &
          from_mst_arreq[master_index][slave_index];
        assign to_slv_rready[slave_index][master_index] = from_mst_rready[master_index] &
          from_mst_arreq[master_index][slave_index];
        assign to_slv_can_switch_wr[slave_index][master_index] =
          from_mst_can_switch_wr[master_index] | ~from_mst_awreq[master_index][slave_index];
        assign to_slv_can_switch_rd[slave_index][master_index] =
          from_mst_can_switch_rd[master_index] | ~from_mst_arreq[master_index][slave_index];
      end
    end
  endgenerate

  // Crossbar wire mangling: Slave --> Master
  generate
    // Select the master dimension of the routing matrix.
    for (master_index = 0; master_index < MASTERS; master_index = master_index + 1) begin : gen_s2m_master
      // Select the slave dimension of the routing matrix.
      for (slave_index = 0; slave_index < SLAVES; slave_index = slave_index + 1) begin : gen_s2m_slave
        assign to_mst_grant_wr[master_index][slave_index] = from_slv_grant_wr[slave_index][master_index];
        assign to_mst_grant_rd[master_index][slave_index] = from_slv_grant_rd[slave_index][master_index];
        assign to_mst_awready[master_index][slave_index]  = from_slv_awready[slave_index];
        assign to_mst_wready[master_index][slave_index]   = from_slv_wready[slave_index];
        assign to_mst_bid[master_index][slave_index]      = from_slv_bid[slave_index];
        assign to_mst_bresp[master_index][slave_index]    = from_slv_bresp[slave_index];
        assign to_mst_bvalid[master_index][slave_index]   = from_slv_bvalid[slave_index];
        assign to_mst_arready[master_index][slave_index]  = from_slv_arready[slave_index];
        assign to_mst_rid[master_index][slave_index]      = from_slv_rid[slave_index];
        assign to_mst_rdata[master_index][slave_index]    = from_slv_rdata[slave_index];
        assign to_mst_rresp[master_index][slave_index]    = from_slv_rresp[slave_index];
        assign to_mst_rlast[master_index][slave_index]    = from_slv_rlast[slave_index];
        assign to_mst_rvalid[master_index][slave_index]   = from_slv_rvalid[slave_index];
      end
    end
  endgenerate

  generate
    // Replicate the arbiter for each slave.
    for (slave_index = 0; slave_index < SLAVES; slave_index = slave_index + 1) begin : gen_slave_ports
      // Arbitrate among masters requesting this target.
      peripheral_msi_slave_port_axi4 #(
        .PLEN    (PLEN),
        .XLEN    (XLEN),
        .ID_WIDTH(ID_WIDTH),
        .MASTERS (MASTERS),
        .SLAVES  (SLAVES)
      ) u_slave_port (
        .areset_n(areset_n),
        .aclk    (aclk),

        .mst_priority(to_slv_priority[slave_index]),
        .mst_awreq   (to_slv_awreq[slave_index]),
        .mst_awid    (to_slv_awid[slave_index]),
        .mst_awaddr  (to_slv_awaddr[slave_index]),
        .mst_awlen   (to_slv_awlen[slave_index]),
        .mst_awsize  (to_slv_awsize[slave_index]),
        .mst_awburst (to_slv_awburst[slave_index]),
        .mst_awlock  (to_slv_awlock[slave_index]),
        .mst_awcache (to_slv_awcache[slave_index]),
        .mst_awprot  (to_slv_awprot[slave_index]),
        .mst_awqos   (to_slv_awqos[slave_index]),
        .mst_awregion(to_slv_awregion[slave_index]),
        .mst_awvalid (to_slv_awvalid[slave_index]),
        .mst_awready (from_slv_awready[slave_index]),
        .mst_wdata   (to_slv_wdata[slave_index]),
        .mst_wstrb   (to_slv_wstrb[slave_index]),
        .mst_wlast   (to_slv_wlast[slave_index]),
        .mst_wvalid  (to_slv_wvalid[slave_index]),
        .mst_wready  (from_slv_wready[slave_index]),
        .mst_bid     (from_slv_bid[slave_index]),
        .mst_bresp   (from_slv_bresp[slave_index]),
        .mst_bvalid  (from_slv_bvalid[slave_index]),
        .mst_bready  (to_slv_bready[slave_index]),
        .mst_arreq   (to_slv_arreq[slave_index]),
        .mst_arid    (to_slv_arid[slave_index]),
        .mst_araddr  (to_slv_araddr[slave_index]),
        .mst_arlen   (to_slv_arlen[slave_index]),
        .mst_arsize  (to_slv_arsize[slave_index]),
        .mst_arburst (to_slv_arburst[slave_index]),
        .mst_arlock  (to_slv_arlock[slave_index]),
        .mst_arcache (to_slv_arcache[slave_index]),
        .mst_arprot  (to_slv_arprot[slave_index]),
        .mst_arqos   (to_slv_arqos[slave_index]),
        .mst_arregion(to_slv_arregion[slave_index]),
        .mst_arvalid (to_slv_arvalid[slave_index]),
        .mst_arready (from_slv_arready[slave_index]),
        .mst_rid     (from_slv_rid[slave_index]),
        .mst_rdata   (from_slv_rdata[slave_index]),
        .mst_rresp   (from_slv_rresp[slave_index]),
        .mst_rlast   (from_slv_rlast[slave_index]),
        .mst_rvalid  (from_slv_rvalid[slave_index]),
        .mst_rready  (to_slv_rready[slave_index]),

        .slv_awid    (slv_awid[slave_index]),
        .slv_awaddr  (slv_awaddr[slave_index]),
        .slv_awlen   (slv_awlen[slave_index]),
        .slv_awsize  (slv_awsize[slave_index]),
        .slv_awburst (slv_awburst[slave_index]),
        .slv_awlock  (slv_awlock[slave_index]),
        .slv_awcache (slv_awcache[slave_index]),
        .slv_awprot  (slv_awprot[slave_index]),
        .slv_awqos   (slv_awqos[slave_index]),
        .slv_awregion(slv_awregion[slave_index]),
        .slv_awvalid (slv_awvalid[slave_index]),
        .slv_awready (slv_awready[slave_index]),
        .slv_wdata   (slv_wdata[slave_index]),
        .slv_wstrb   (slv_wstrb[slave_index]),
        .slv_wlast   (slv_wlast[slave_index]),
        .slv_wvalid  (slv_wvalid[slave_index]),
        .slv_wready  (slv_wready[slave_index]),
        .slv_bid     (slv_bid[slave_index]),
        .slv_bresp   (slv_bresp[slave_index]),
        .slv_bvalid  (slv_bvalid[slave_index]),
        .slv_bready  (slv_bready[slave_index]),
        .slv_arid    (slv_arid[slave_index]),
        .slv_araddr  (slv_araddr[slave_index]),
        .slv_arlen   (slv_arlen[slave_index]),
        .slv_arsize  (slv_arsize[slave_index]),
        .slv_arburst (slv_arburst[slave_index]),
        .slv_arlock  (slv_arlock[slave_index]),
        .slv_arcache (slv_arcache[slave_index]),
        .slv_arprot  (slv_arprot[slave_index]),
        .slv_arqos   (slv_arqos[slave_index]),
        .slv_arregion(slv_arregion[slave_index]),
        .slv_arvalid (slv_arvalid[slave_index]),
        .slv_arready (slv_arready[slave_index]),
        .slv_rid     (slv_rid[slave_index]),
        .slv_rdata   (slv_rdata[slave_index]),
        .slv_rresp   (slv_rresp[slave_index]),
        .slv_rlast   (slv_rlast[slave_index]),
        .slv_rvalid  (slv_rvalid[slave_index]),
        .slv_rready  (slv_rready[slave_index]),

        .can_switch_wr    (to_slv_can_switch_wr[slave_index]),
        .can_switch_rd    (to_slv_can_switch_rd[slave_index]),
        .granted_master_wr(from_slv_grant_wr[slave_index]),
        .granted_master_rd(from_slv_grant_rd[slave_index])
      );
    end
  endgenerate

endmodule
