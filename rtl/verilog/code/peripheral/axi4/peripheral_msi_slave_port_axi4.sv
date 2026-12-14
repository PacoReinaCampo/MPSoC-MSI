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

module peripheral_msi_slave_port_axi4 #(
  parameter PLEN     = 64,
  parameter XLEN     = 64,
  parameter ID_WIDTH = 4,
  parameter MASTERS  = 5,
  parameter SLAVES   = 5
) (
  input ARESETn,
  input ACLK,

  // AXI4 Slave Interfaces (from Master Ports)
  input  [MASTERS-1:0][       2:0] mstpriority,
  input  [MASTERS-1:0]             mstAWREQ,
  input  [MASTERS-1:0][ID_WIDTH-1:0] mstAWID,
  input  [MASTERS-1:0][    PLEN-1:0] mstAWADDR,
  input  [MASTERS-1:0][         7:0] mstAWLEN,
  input  [MASTERS-1:0][         2:0] mstAWSIZE,
  input  [MASTERS-1:0][         1:0] mstAWBURST,
  input  [MASTERS-1:0]               mstAWLOCK,
  input  [MASTERS-1:0][         3:0] mstAWCACHE,
  input  [MASTERS-1:0][         2:0] mstAWPROT,
  input  [MASTERS-1:0][         3:0] mstAWQOS,
  input  [MASTERS-1:0][         3:0] mstAWREGION,
  input  [MASTERS-1:0]               mstAWVALID,
  output                             mstAWREADY,
  input  [MASTERS-1:0][  XLEN  -1:0] mstWDATA,
  input  [MASTERS-1:0][XLEN/8  -1:0] mstWSTRB,
  input  [MASTERS-1:0]               mstWLAST,
  input  [MASTERS-1:0]               mstWVALID,
  output                             mstWREADY,
  output [ID_WIDTH-1:0]              mstBID,
  output [         1:0]              mstBRESP,
  output                             mstBVALID,
  input  [MASTERS-1:0]               mstBREADY,
  input  [MASTERS-1:0]               mstARREQ,
  input  [MASTERS-1:0][ID_WIDTH-1:0] mstARID,
  input  [MASTERS-1:0][    PLEN-1:0] mstARADDR,
  input  [MASTERS-1:0][         7:0] mstARLEN,
  input  [MASTERS-1:0][         2:0] mstARSIZE,
  input  [MASTERS-1:0][         1:0] mstARBURST,
  input  [MASTERS-1:0]               mstARLOCK,
  input  [MASTERS-1:0][         3:0] mstARCACHE,
  input  [MASTERS-1:0][         2:0] mstARPROT,
  input  [MASTERS-1:0][         3:0] mstARQOS,
  input  [MASTERS-1:0][         3:0] mstARREGION,
  input  [MASTERS-1:0]               mstARVALID,
  output                             mstARREADY,
  output [ID_WIDTH-1:0]              mstRID,
  output [    XLEN-1:0]              mstRDATA,
  output [         1:0]              mstRRESP,
  output                             mstRLAST,
  output                             mstRVALID,
  input  [MASTERS-1:0]               mstRREADY,

  // AXI4 Master Interface (connects to AXI4 Slave)
  output [ID_WIDTH-1:0] slv_AWID,
  output [    PLEN-1:0] slv_AWADDR,
  output [         7:0] slv_AWLEN,
  output [         2:0] slv_AWSIZE,
  output [         1:0] slv_AWBURST,
  output                slv_AWLOCK,
  output [         3:0] slv_AWCACHE,
  output [         2:0] slv_AWPROT,
  output [         3:0] slv_AWQOS,
  output [         3:0] slv_AWREGION,
  output                slv_AWVALID,
  input                 slv_AWREADY,
  output [  XLEN  -1:0] slv_WDATA,
  output [XLEN/8  -1:0] slv_WSTRB,
  output                slv_WLAST,
  output                slv_WVALID,
  input                 slv_WREADY,
  input  [ID_WIDTH-1:0] slv_BID,
  input  [         1:0] slv_BRESP,
  input                 slv_BVALID,
  output                slv_BREADY,
  output [ID_WIDTH-1:0] slv_ARID,
  output [    PLEN-1:0] slv_ARADDR,
  output [         7:0] slv_ARLEN,
  output [         2:0] slv_ARSIZE,
  output [         1:0] slv_ARBURST,
  output                slv_ARLOCK,
  output [         3:0] slv_ARCACHE,
  output [         2:0] slv_ARPROT,
  output [         3:0] slv_ARQOS,
  output [         3:0] slv_ARREGION,
  output                slv_ARVALID,
  input                 slv_ARREADY,
  input  [ID_WIDTH-1:0] slv_RID,
  input  [    XLEN-1:0] slv_RDATA,
  input  [         1:0] slv_RRESP,
  input                 slv_RLAST,
  input                 slv_RVALID,
  output                slv_RREADY,

  input      [MASTERS-1:0] can_switch_wr,
  input      [MASTERS-1:0] can_switch_rd,
  output reg [MASTERS-1:0] granted_master_wr,
  output reg [MASTERS-1:0] granted_master_rd
);

  //////////////////////////////////////////////////////////////////////////////
  // Constants
  //////////////////////////////////////////////////////////////////////////////

  localparam MASTER_BITS = MASTERS > 1 ? $clog2(MASTERS) : 1;

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  logic [            2:0]              wr_prio_lvl;
  logic [MASTERS    -1:0]              wr_prio_msts;
  logic [MASTERS    -1:0]              wr_pending_mst;
  logic [            7:0][MASTERS-1:0] wr_last_granted;
  logic [MASTER_BITS-1:0]              wr_idx;

  logic [            2:0]              rd_prio_lvl;
  logic [MASTERS    -1:0]              rd_prio_msts;
  logic [MASTERS    -1:0]              rd_pending_mst;
  logic [            7:0][MASTERS-1:0] rd_last_granted;
  logic [MASTER_BITS-1:0]              rd_idx;

  //////////////////////////////////////////////////////////////////////////////
  // Functions
  //////////////////////////////////////////////////////////////////////////////

  function automatic logic [MASTER_BITS-1:0] onehot2int(input logic [MASTERS-1:0] onehot);
    onehot2int = '0;
    for (int i = 0; i < MASTERS; i++) begin
      if (onehot[i]) begin
        onehot2int = MASTER_BITS'(i);
      end
    end
  endfunction

  function automatic logic [2:0] highest_requested_priority(
    input logic [MASTERS-1:0]      req,
    input logic [MASTERS-1:0][2:0] priorities
  );
    highest_requested_priority = 3'd0;
    for (int n = 0; n < MASTERS; n++) begin
      if (req[n] && priorities[n] > highest_requested_priority) begin
        highest_requested_priority = priorities[n];
      end
    end
  endfunction

  function automatic logic [MASTERS-1:0] requesters(
    input logic [MASTERS-1:0]      req,
    input logic [MASTERS-1:0][2:0] priorities,
    input logic [        2:0]      priority_select
  );
    for (int n = 0; n < MASTERS; n++) begin
      requesters[n] = (priorities[n] == priority_select) & req[n];
    end
  endfunction

  function automatic logic [MASTERS-1:0] nxt_master(
    input logic [MASTERS-1:0] pending_masters,
    input logic [MASTERS-1:0] last_master,
    input logic [MASTERS-1:0] current_master
  );
    int                   offset;
    logic [MASTERS*2-1:0] sr;

    nxt_master = current_master;
    offset     = int'(onehot2int(last_master)) + 1;
    sr         = {pending_masters, pending_masters};
    for (int n = 0; n < MASTERS; n++) begin
      if (sr[n + offset]) begin
        return (MASTERS'(1) << ((n + offset) % MASTERS));
      end
    end
  endfunction

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  // Write channel arbiter
  assign wr_prio_lvl    = highest_requested_priority(mstAWREQ, mstpriority);
  assign wr_prio_msts   = requesters(mstAWREQ, mstpriority, wr_prio_lvl);
  assign wr_pending_mst = nxt_master(wr_prio_msts, wr_last_granted[wr_prio_lvl], granted_master_wr);

  always_ff @(posedge ACLK or negedge ARESETn) begin
    if (!ARESETn) begin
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
  assign rd_prio_lvl    = highest_requested_priority(mstARREQ, mstpriority);
  assign rd_prio_msts   = requesters(mstARREQ, mstpriority, rd_prio_lvl);
  assign rd_pending_mst = nxt_master(rd_prio_msts, rd_last_granted[rd_prio_lvl], granted_master_rd);

  always_ff @(posedge ACLK or negedge ARESETn) begin
    if (!ARESETn) begin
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
  assign slv_AWID     = mstAWID[wr_idx];
  assign slv_AWADDR   = mstAWADDR[wr_idx];
  assign slv_AWLEN    = mstAWLEN[wr_idx];
  assign slv_AWSIZE   = mstAWSIZE[wr_idx];
  assign slv_AWBURST  = mstAWBURST[wr_idx];
  assign slv_AWLOCK   = mstAWLOCK[wr_idx];
  assign slv_AWCACHE  = mstAWCACHE[wr_idx];
  assign slv_AWPROT   = mstAWPROT[wr_idx];
  assign slv_AWQOS    = mstAWQOS[wr_idx];
  assign slv_AWREGION = mstAWREGION[wr_idx];
  assign slv_AWVALID  = mstAWVALID[wr_idx];
  assign mstAWREADY   = slv_AWREADY;

  assign slv_WDATA    = mstWDATA[wr_idx];
  assign slv_WSTRB    = mstWSTRB[wr_idx];
  assign slv_WLAST    = mstWLAST[wr_idx];
  assign slv_WVALID   = mstWVALID[wr_idx];
  assign mstWREADY    = slv_WREADY;

  assign mstBID       = slv_BID;
  assign mstBRESP     = slv_BRESP;
  assign mstBVALID    = slv_BVALID;
  assign slv_BREADY   = mstBREADY[wr_idx];

  // Read mux
  assign slv_ARID     = mstARID[rd_idx];
  assign slv_ARADDR   = mstARADDR[rd_idx];
  assign slv_ARLEN    = mstARLEN[rd_idx];
  assign slv_ARSIZE   = mstARSIZE[rd_idx];
  assign slv_ARBURST  = mstARBURST[rd_idx];
  assign slv_ARLOCK   = mstARLOCK[rd_idx];
  assign slv_ARCACHE  = mstARCACHE[rd_idx];
  assign slv_ARPROT   = mstARPROT[rd_idx];
  assign slv_ARQOS    = mstARQOS[rd_idx];
  assign slv_ARREGION = mstARREGION[rd_idx];
  assign slv_ARVALID  = mstARVALID[rd_idx];
  assign mstARREADY   = slv_ARREADY;

  assign mstRID       = slv_RID;
  assign mstRDATA     = slv_RDATA;
  assign mstRRESP     = slv_RRESP;
  assign mstRLAST     = slv_RLAST;
  assign mstRVALID    = slv_RVALID;
  assign slv_RREADY   = mstRREADY[rd_idx];

endmodule
