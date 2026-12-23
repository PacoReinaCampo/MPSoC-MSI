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
//              Master Slave Interface Slave Port                             //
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

// Arbitrate AXI4 transfers to a single slave.
module peripheral_msi_slave_port_axi4 #(
  // Bus geometry and configuration parameters.
  parameter PLEN     = 64,
  parameter XLEN     = 64,
  parameter ID_WIDTH = 4,
  parameter MASTERS  = 5,
  parameter SLAVES   = 5
) (
  // AXI4 bus controls with active-low reset.
  input areset_n,
  input aclk,

  // AXI4 Slave Interfaces (from Master Ports)
  input  [ MASTERS-1:0][         2:0] mst_priority,
  input  [ MASTERS-1:0]               mst_awreq,
  input  [ MASTERS-1:0][ID_WIDTH-1:0] mst_awid,
  input  [ MASTERS-1:0][    PLEN-1:0] mst_awaddr,
  input  [ MASTERS-1:0][         7:0] mst_awlen,
  input  [ MASTERS-1:0][         2:0] mst_awsize,
  input  [ MASTERS-1:0][         1:0] mst_awburst,
  input  [ MASTERS-1:0]               mst_awlock,
  input  [ MASTERS-1:0][         3:0] mst_awcache,
  input  [ MASTERS-1:0][         2:0] mst_awprot,
  input  [ MASTERS-1:0][         3:0] mst_awqos,
  input  [ MASTERS-1:0][         3:0] mst_awregion,
  input  [ MASTERS-1:0]               mst_awvalid,
  output                              mst_awready,
  input  [ MASTERS-1:0][  XLEN  -1:0] mst_wdata,
  input  [ MASTERS-1:0][XLEN/8  -1:0] mst_wstrb,
  input  [ MASTERS-1:0]               mst_wlast,
  input  [ MASTERS-1:0]               mst_wvalid,
  output                              mst_wready,
  output [ID_WIDTH-1:0]               mst_bid,
  output [         1:0]               mst_bresp,
  output                              mst_bvalid,
  input  [ MASTERS-1:0]               mst_bready,
  input  [ MASTERS-1:0]               mst_arreq,
  input  [ MASTERS-1:0][ID_WIDTH-1:0] mst_arid,
  input  [ MASTERS-1:0][    PLEN-1:0] mst_araddr,
  input  [ MASTERS-1:0][         7:0] mst_arlen,
  input  [ MASTERS-1:0][         2:0] mst_arsize,
  input  [ MASTERS-1:0][         1:0] mst_arburst,
  input  [ MASTERS-1:0]               mst_arlock,
  input  [ MASTERS-1:0][         3:0] mst_arcache,
  input  [ MASTERS-1:0][         2:0] mst_arprot,
  input  [ MASTERS-1:0][         3:0] mst_arqos,
  input  [ MASTERS-1:0][         3:0] mst_arregion,
  input  [ MASTERS-1:0]               mst_arvalid,
  output                              mst_arready,
  output [ID_WIDTH-1:0]               mst_rid,
  output [    XLEN-1:0]               mst_rdata,
  output [         1:0]               mst_rresp,
  output                              mst_rlast,
  output                              mst_rvalid,
  input  [ MASTERS-1:0]               mst_rready,

  // AXI4 Master Interface (connects to AXI4 Slave)
  output [ID_WIDTH-1:0] slv_awid,
  output [    PLEN-1:0] slv_awaddr,
  output [         7:0] slv_awlen,
  output [         2:0] slv_awsize,
  output [         1:0] slv_awburst,
  output                slv_awlock,
  output [         3:0] slv_awcache,
  output [         2:0] slv_awprot,
  output [         3:0] slv_awqos,
  output [         3:0] slv_awregion,
  output                slv_awvalid,
  input                 slv_awready,
  output [  XLEN  -1:0] slv_wdata,
  output [XLEN/8  -1:0] slv_wstrb,
  output                slv_wlast,
  output                slv_wvalid,
  input                 slv_wready,
  input  [ID_WIDTH-1:0] slv_bid,
  input  [         1:0] slv_bresp,
  input                 slv_bvalid,
  output                slv_bready,
  output [ID_WIDTH-1:0] slv_arid,
  output [    PLEN-1:0] slv_araddr,
  output [         7:0] slv_arlen,
  output [         2:0] slv_arsize,
  output [         1:0] slv_arburst,
  output                slv_arlock,
  output [         3:0] slv_arcache,
  output [         2:0] slv_arprot,
  output [         3:0] slv_arqos,
  output [         3:0] slv_arregion,
  output                slv_arvalid,
  input                 slv_arready,
  input  [ID_WIDTH-1:0] slv_rid,
  input  [    XLEN-1:0] slv_rdata,
  input  [         1:0] slv_rresp,
  input                 slv_rlast,
  input                 slv_rvalid,
  output                slv_rready,

  // Arbitration control exchanged with the slave ports.
  input      [MASTERS-1:0] can_switch_wr,
  input      [MASTERS-1:0] can_switch_rd,
  output reg [MASTERS-1:0] granted_master_wr,
  output reg [MASTERS-1:0] granted_master_rd
);

  // Width of a binary port index, including single-port configurations.
  localparam MASTER_BITS = MASTERS > 1 ? $clog2(MASTERS) : 1;

  // Write arbitration priority and grant selection.
  logic [            2:0]              wr_prio_lvl;
  logic [MASTERS    -1:0]              wr_prio_msts;
  logic [MASTERS    -1:0]              wr_pending_mst;
  logic [            7:0][MASTERS-1:0] wr_last_granted;
  logic [MASTER_BITS-1:0]              wr_idx;

  // Read arbitration priority and grant selection.
  logic [            2:0]              rd_prio_lvl;
  logic [MASTERS    -1:0]              rd_prio_msts;
  logic [MASTERS    -1:0]              rd_pending_mst;
  logic [            7:0][MASTERS-1:0] rd_last_granted;
  logic [MASTER_BITS-1:0]              rd_idx;

  // Encode the index of the highest asserted bit.
  function automatic logic [MASTER_BITS-1:0] onehot2int(
    /* One bit per port. */ input logic [MASTERS-1:0] onehot);
    onehot2int = '0;
    for (int i = 0; i < MASTERS; i++) begin
      if (onehot[i]) begin
        onehot2int = MASTER_BITS'(i);
      end
    end
  endfunction

  // Find the highest priority among requesting masters.
  function automatic logic [2:0] highest_requested_priority(
    input logic [MASTERS-1:0] req,  // Requesting masters.
    /* Per-master priorities. */ input logic [MASTERS-1:0][2:0] priorities);
    highest_requested_priority = 3'd0;
    for (int n = 0; n < MASTERS; n++) begin
      if (req[n] && priorities[n] > highest_requested_priority) begin
        highest_requested_priority = priorities[n];
      end
    end
  endfunction

  // Return the active requests at the selected priority.
  function automatic logic [MASTERS-1:0] requesters(
    input logic [MASTERS-1:0] req,  // Requesting masters.
    input logic [MASTERS-1:0][2:0] priorities,  // Per-master priorities.
    /* Selected priority level. */ input logic [2:0] priority_select);
    for (int n = 0; n < MASTERS; n++) begin
      requesters[n] = (priorities[n] == priority_select) & req[n];  // Consider only pending requests.
    end
  endfunction

  // Search cyclically after the last winner at this priority.
  function automatic logic [MASTERS-1:0] nxt_master(
    input logic [MASTERS-1:0] pending_masters,  // Eligible masters.
    input logic [MASTERS-1:0] last_master,  // Last winner at this priority.
    /* Current grant vector. */ input logic [MASTERS-1:0] current_master);
    // Starting point and duplicated request vector for wraparound arbitration.
    int                   offset;
    logic [MASTERS*2-1:0] sr;

    nxt_master = current_master;
    offset     = int'(onehot2int(last_master)) + 1;
    sr         = {pending_masters, pending_masters};
    for (int n = 0; n < MASTERS; n++) begin
      if (sr[n+offset]) begin
        return (MASTERS'(1) << ((n + offset) % MASTERS));
      end
    end
  endfunction

  // Write channel arbiter
  assign wr_prio_lvl    = highest_requested_priority(mst_awreq, mst_priority);
  assign wr_prio_msts   = requesters(mst_awreq, mst_priority, wr_prio_lvl);
  assign wr_pending_mst = nxt_master(wr_prio_msts, wr_last_granted[wr_prio_lvl], granted_master_wr);

  // Arbitrate write requests independently of reads.
  always_ff @(posedge aclk or negedge areset_n) begin : p_grant_write
    if (!areset_n) begin
      granted_master_wr <= MASTERS'(1);
      wr_idx            <= '0;
      for (int p = 0; p < 8; p++) begin
        wr_last_granted[p] <= MASTERS'(1);
      end
    end else if (can_switch_wr[wr_idx]) begin
      granted_master_wr            <= wr_pending_mst;
      wr_idx                       <= onehot2int(wr_pending_mst);
      wr_last_granted[wr_prio_lvl] <= wr_pending_mst;
    end
  end

  // Read channel arbiter
  assign rd_prio_lvl    = highest_requested_priority(mst_arreq, mst_priority);
  assign rd_prio_msts   = requesters(mst_arreq, mst_priority, rd_prio_lvl);
  assign rd_pending_mst = nxt_master(rd_prio_msts, rd_last_granted[rd_prio_lvl], granted_master_rd);

  // Arbitrate read requests independently of writes.
  always_ff @(posedge aclk or negedge areset_n) begin : p_grant_read
    if (!areset_n) begin
      granted_master_rd <= MASTERS'(1);
      rd_idx            <= '0;
      for (int p = 0; p < 8; p++) begin
        rd_last_granted[p] <= MASTERS'(1);
      end
    end else if (can_switch_rd[rd_idx]) begin
      granted_master_rd            <= rd_pending_mst;
      rd_idx                       <= onehot2int(rd_pending_mst);
      rd_last_granted[rd_prio_lvl] <= rd_pending_mst;
    end
  end

  // Write mux
  assign slv_awid     = mst_awid[wr_idx];
  assign slv_awaddr   = mst_awaddr[wr_idx];
  assign slv_awlen    = mst_awlen[wr_idx];
  assign slv_awsize   = mst_awsize[wr_idx];
  assign slv_awburst  = mst_awburst[wr_idx];
  assign slv_awlock   = mst_awlock[wr_idx];
  assign slv_awcache  = mst_awcache[wr_idx];
  assign slv_awprot   = mst_awprot[wr_idx];
  assign slv_awqos    = mst_awqos[wr_idx];
  assign slv_awregion = mst_awregion[wr_idx];
  assign slv_awvalid  = mst_awvalid[wr_idx];
  assign mst_awready  = slv_awready;

  assign slv_wdata  = mst_wdata[wr_idx];
  assign slv_wstrb  = mst_wstrb[wr_idx];
  assign slv_wlast  = mst_wlast[wr_idx];
  assign slv_wvalid = mst_wvalid[wr_idx];
  assign mst_wready = slv_wready;

  assign mst_bid    = slv_bid;
  assign mst_bresp  = slv_bresp;
  assign mst_bvalid = slv_bvalid;
  assign slv_bready = mst_bready[wr_idx];

  // Read mux
  assign slv_arid     = mst_arid[rd_idx];
  assign slv_araddr   = mst_araddr[rd_idx];
  assign slv_arlen    = mst_arlen[rd_idx];
  assign slv_arsize   = mst_arsize[rd_idx];
  assign slv_arburst  = mst_arburst[rd_idx];
  assign slv_arlock   = mst_arlock[rd_idx];
  assign slv_arcache  = mst_arcache[rd_idx];
  assign slv_arprot   = mst_arprot[rd_idx];
  assign slv_arqos    = mst_arqos[rd_idx];
  assign slv_arregion = mst_arregion[rd_idx];
  assign slv_arvalid  = mst_arvalid[rd_idx];
  assign mst_arready  = slv_arready;

  assign mst_rid    = slv_rid;
  assign mst_rdata  = slv_rdata;
  assign mst_rresp  = slv_rresp;
  assign mst_rlast  = slv_rlast;
  assign mst_rvalid = slv_rvalid;
  assign slv_rready = mst_rready[rd_idx];

endmodule
