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
//              BackBone Bus Interface                                        //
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

// Arbitrate BB transfers to a single slave.
module peripheral_msi_slave_port_bb #(
  // Bus geometry and configuration parameters.
  parameter PLEN    = 14,
  parameter XLEN    = 16,
  parameter MASTERS = 5,
  parameter SLAVES  = 5
) (
  // BB bus controls with active-high reset.
  input puc_rst,
  input mclk,

  // Crossbar Master-facing Ports
  input  [MASTERS-1:0][       2:0] mst_priority,
  input  [MASTERS-1:0]             mst_per_en,
  input  [MASTERS-1:0][  PLEN-1:0] mst_per_addr,
  input  [MASTERS-1:0][XLEN/8-1:0] mst_per_we,
  input  [MASTERS-1:0][  XLEN-1:0] mst_per_din,
  output [   XLEN-1:0]             mst_per_dout,

  // BackBone Bus Target Port
  output              slv_per_en,
  output [  PLEN-1:0] slv_per_addr,
  output [XLEN/8-1:0] slv_per_we,
  output [  XLEN-1:0] slv_per_din,
  input  [  XLEN-1:0] slv_per_dout,

  // Arbitration control exchanged with the slave ports.
  input  [MASTERS-1:0] can_switch,
  output [MASTERS-1:0] granted_master
);

  // Width of a binary port index, including single-port configurations.
  localparam MASTER_BITS = MASTERS > 1 ? $clog2(MASTERS) : 1;

  // Selected priority and round-robin grant history.
  logic [            2:0]              requested_priority_lvl;
  logic [MASTERS    -1:0]              priority_masters;
  logic [MASTERS    -1:0]              winner_onehot;
  logic [            7:0][MASTERS-1:0] last_granted_masters;
  logic [MASTER_BITS-1:0]              winner_idx;
  logic                                unused_cs;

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
    /* Last winner at this priority. */ input logic [MASTERS-1:0] last_master);
    // Starting point and duplicated request vector for wraparound arbitration.
    int                   offset;
    logic [MASTERS*2-1:0] sr;

    nxt_master = '0;
    offset     = int'(onehot2int(last_master)) + 1;
    sr         = {pending_masters, pending_masters};
    for (int n = 0; n < MASTERS; n++) begin
      if (sr[n+offset]) begin
        return (MASTERS'(1) << ((n + offset) % MASTERS));
      end
    end
  endfunction

  assign unused_cs              = ^can_switch;
  assign requested_priority_lvl = highest_requested_priority(mst_per_en, mst_priority);
  assign priority_masters       = requesters(mst_per_en, mst_priority, requested_priority_lvl);
  assign winner_onehot          = nxt_master(priority_masters, last_granted_masters[requested_priority_lvl]);
  assign winner_idx             = onehot2int(winner_onehot);

  // Remember the last winner at each priority.
  always_ff @(posedge mclk or posedge puc_rst) begin : p_rotate_priority
    if (puc_rst) begin
      for (int p = 0; p < 8; p++) begin
        last_granted_masters[p] <= MASTERS'(1);
      end
    end else if (|winner_onehot) begin
      last_granted_masters[requested_priority_lvl] <= winner_onehot;
    end
  end

  assign granted_master = winner_onehot;
  assign slv_per_en     = |winner_onehot;
  assign slv_per_addr   = mst_per_addr[winner_idx];
  assign slv_per_we     = mst_per_we[winner_idx];
  assign slv_per_din    = mst_per_din[winner_idx];
  assign mst_per_dout   = slv_per_dout;

endmodule
