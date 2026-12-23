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
//              AMBA4 AHB-Lite Bus Interface                                  //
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

// Arbitrate AHB4 transfers to a single slave.
module peripheral_msi_slave_port_ahb4 #(
  // Bus geometry and configuration parameters.
  parameter PLEN    = 64,
  parameter XLEN    = 64,
  parameter MASTERS = 5,   // number of slave-ports
  parameter SLAVES  = 5    // number of master-ports
) (
  // AHB4 bus controls with active-low reset.
  input hreset_n,
  input hclk,

  // AHB Slave Interfaces (receive data from AHB Masters)
  // AHB Masters connect to these ports
  input  [MASTERS-1:0][      2:0] mst_priority,
  input  [MASTERS-1:0]            mst_hsel,
  input  [MASTERS-1:0][PLEN -1:0] mst_haddr,
  input  [MASTERS-1:0][XLEN -1:0] mst_hwdata,
  output [  XLEN -1:0]            mst_hrdata,
  input  [MASTERS-1:0]            mst_hwrite,
  input  [MASTERS-1:0][      2:0] mst_hsize,
  input  [MASTERS-1:0][      2:0] mst_hburst,
  input  [MASTERS-1:0][      3:0] mst_hprot,
  input  [MASTERS-1:0][      1:0] mst_htrans,
  input  [MASTERS-1:0]            mst_hmastlock,
  input  [MASTERS-1:0]            mst_hready,     // HREADY input from master-bus
  output                          mst_hreadyout,  // HREADYOUT output to master-bus
  output                          mst_hresp,

  // AHB Master Interfaces (send data to AHB slaves)
  // AHB Slaves connect to these ports
  output            slv_hsel,
  output [PLEN-1:0] slv_haddr,
  output [XLEN-1:0] slv_hwdata,
  input  [XLEN-1:0] slv_hrdata,
  output            slv_hwrite,
  output [     2:0] slv_hsize,
  output [     2:0] slv_hburst,
  output [     3:0] slv_hprot,
  output [     1:0] slv_htrans,
  output            slv_hmastlock,
  output            slv_hreadyout,
  input             slv_hready,
  input             slv_hresp,

  // Arbitration control exchanged with the slave ports.
  input      [MASTERS-1:0] can_switch,
  output reg [MASTERS-1:0] granted_master
);

  // Width of a binary port index, including single-port configurations.
  localparam MASTER_BITS = MASTERS > 1 ? $clog2(MASTERS) : 1;

  logic [            2:0] requested_priority_lvl;  // requested priority level
  logic [MASTERS    -1:0] priority_masters;  // all masters at this priority level

  logic [MASTERS    -1:0]              pending_master;  // next master waiting to be served
  logic [MASTERS    -1:0]              last_granted_master;  // for requested priority level
  logic [            7:0][MASTERS-1:0] last_granted_masters;  // per priority level, for round-robin

  logic [MASTER_BITS-1:0] granted_master_idx;  // granted master as index
  logic [MASTER_BITS-1:0] granted_master_idx_dly;  // delayed granted master index (for HWDATA)

  logic can_switch_master;  // Slave may switch to a new master

  function automatic logic [MASTER_BITS-1:0] onehot2int(
    /* One bit per port. */ input logic [MASTERS-1:0] onehot);
    onehot2int = '0;
    for (int i = 0; i < MASTERS; i++) begin
      if (onehot[i]) begin
        onehot2int = MASTER_BITS'(i);
      end
    end
  endfunction  // onehot2int

  function automatic logic [2:0] highest_requested_priority(
    input logic [MASTERS-1:0] hsel,  // Requesting masters.
    /* Per-master priorities. */ input logic [MASTERS-1:0][2:0] priorities);
    highest_requested_priority = 3'd0;
    for (int n = 0; n < MASTERS; n++) begin
      if (hsel[n] && priorities[n] > highest_requested_priority) begin
        highest_requested_priority = priorities[n];
      end
    end
  endfunction  // highest_requested_priority

  // Return the active requests at the selected priority.
  function automatic logic [MASTERS-1:0] requesters(
    input logic [MASTERS-1:0] hsel,  // Requesting masters.
    input logic [MASTERS-1:0][2:0] priorities,  // Per-master priorities.
    /* Selected priority level. */ input logic [2:0] priority_select);
    for (int n = 0; n < MASTERS; n++) begin
      requesters[n] = (priorities[n] == priority_select) & hsel[n];  // Consider only pending requests.
    end
  endfunction  // requesters

  // Search cyclically after the last winner at this priority.
  function automatic logic [MASTERS-1:0] nxt_master(
    input logic [MASTERS-1:0] pending_masters,  // pending masters for the requested priority level
    input logic [MASTERS-1:0] last_master,  // last granted master for the priority level
    input logic [MASTERS-1:0] current_master  // current granted master (independent of priority level)
      );
    // Starting point and duplicated request vector for wraparound arbitration.
    int                   offset;
    logic [MASTERS*2-1:0] sr;

    // default value, don't switch if not needed
    nxt_master = current_master;

    // implement round-robin
    offset = int'(onehot2int(last_master)) + 1;

    sr = {pending_masters, pending_masters};
    for (int n = 0; n < MASTERS; n++) begin
      if (sr[n+offset]) begin
        return (MASTERS'(1) << ((n + offset) % MASTERS));
      end
    end
  endfunction

  // Select which master to service
  // 1. Priority
  // 2. Round-Robin

  // get highest priority from selected masters
  assign requested_priority_lvl = highest_requested_priority(mst_hsel, mst_priority);

  // get pending masters for the highest priority requested
  assign priority_masters = requesters(mst_hsel, mst_priority, requested_priority_lvl);

  // get last granted master for the priority requested
  assign last_granted_master = last_granted_masters[requested_priority_lvl];

  // get next master to serve
  assign pending_master = nxt_master(priority_masters, last_granted_master, granted_master);

  // Master port signals when it can be switched
  assign can_switch_master = can_switch[granted_master_idx];

  // select new master
  always @(posedge hclk, negedge hreset_n) begin : p_grant_master
    if (!hreset_n) begin
      granted_master <= 'h1;
    end else if (slv_hready) begin
      if (can_switch_master) begin
        granted_master <= pending_master;
      end
    end
  end

  // store current master (for this priority level)
  always @(posedge hclk, negedge hreset_n) begin : p_rotate_priority
    if (!hreset_n) begin
      for (int p = 0; p < 8; p++) begin
        last_granted_masters[p] <= MASTERS'(1);
      end
    end else if (slv_hready) begin
      if (can_switch_master) begin
        last_granted_masters[requested_priority_lvl] <= pending_master;
      end
    end
  end

  // Get signals from current requester
  always @(posedge hclk, negedge hreset_n) begin : p_select_master
    if (!hreset_n) begin
      granted_master_idx <= 'h0;
    end else if (slv_hready) begin
      granted_master_idx <= onehot2int(can_switch_master ? pending_master : granted_master);
    end
  end

  // Preserve the address-phase owner for the following write data phase.
  always @(posedge hclk) begin : p_delay_selection
    if (slv_hready) begin
      granted_master_idx_dly <= granted_master_idx;
    end
  end

  // Start a new burst when a sequential transfer crosses into this target.
  // Keep the grant stable for locked transfers.

  assign slv_hsel      = mst_hsel[granted_master_idx];
  assign slv_haddr     = mst_haddr[granted_master_idx];
  assign slv_hwdata    = mst_hwdata[granted_master_idx_dly];
  assign slv_hwrite    = mst_hwrite[granted_master_idx];
  assign slv_hsize     = mst_hsize[granted_master_idx];
  assign slv_hburst    = mst_hburst[granted_master_idx];
  assign slv_hprot     = mst_hprot[granted_master_idx];
  assign slv_htrans    = mst_htrans[granted_master_idx];
  assign slv_hreadyout = mst_hready[granted_master_idx];  // Slave Ports HREADYOUT connects to Master Port's HREADY
  assign slv_hmastlock = mst_hmastlock[granted_master_idx];

  assign mst_hrdata    = slv_hrdata;
  assign mst_hreadyout = slv_hready;  // Master Port's HREADYOUT is driven by Slave Port's (local) HREADY signal
  assign mst_hresp     = slv_hresp;
endmodule
