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
//              TileLink Bus Interface                                        //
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

// Arbitrate TileLink transfers to a single slave.
module peripheral_msi_slave_port_tl #(
  // Bus geometry and configuration parameters.
  parameter PLEN     = 32,
  parameter XLEN     = 32,
  parameter TL_SRCW  = 8,
  parameter TL_SINKW = 1,
  parameter TL_SZW   = 3,
  parameter MASTERS  = 5,
  parameter SLAVES   = 5
) (
  // TileLink bus controls with active-high reset.
  input rst,
  input clk,

  // Crossbar Master-facing Ports
  input  [ MASTERS-1:0][        2:0] mst_priority,
  input  [ MASTERS-1:0]              mst_a_req,
  input  [ MASTERS-1:0]              mst_a_valid,
  output                             mst_a_ready,
  input  [ MASTERS-1:0][        2:0] mst_a_opcode,
  input  [ MASTERS-1:0][        2:0] mst_a_param,
  input  [ MASTERS-1:0][ TL_SZW-1:0] mst_a_size,
  input  [ MASTERS-1:0][TL_SRCW-1:0] mst_a_source,
  input  [ MASTERS-1:0][   PLEN-1:0] mst_a_address,
  input  [ MASTERS-1:0][ XLEN/8-1:0] mst_a_mask,
  input  [ MASTERS-1:0][   XLEN-1:0] mst_a_data,
  input  [ MASTERS-1:0]              mst_a_corrupt,
  output                             mst_d_valid,
  input  [ MASTERS-1:0]              mst_d_ready,
  output [         2:0]              mst_d_opcode,
  output [         1:0]              mst_d_param,
  output [  TL_SZW-1:0]              mst_d_size,
  output [ TL_SRCW-1:0]              mst_d_source,
  output [TL_SINKW-1:0]              mst_d_sink,
  output                             mst_d_denied,
  output [    XLEN-1:0]              mst_d_data,
  output                             mst_d_corrupt,

  // TileLink Target-facing Port
  output                slv_a_valid,
  input                 slv_a_ready,
  output [         2:0] slv_a_opcode,
  output [         2:0] slv_a_param,
  output [  TL_SZW-1:0] slv_a_size,
  output [ TL_SRCW-1:0] slv_a_source,
  output [    PLEN-1:0] slv_a_address,
  output [  XLEN/8-1:0] slv_a_mask,
  output [    XLEN-1:0] slv_a_data,
  output                slv_a_corrupt,
  input                 slv_d_valid,
  output                slv_d_ready,
  input  [         2:0] slv_d_opcode,
  input  [         1:0] slv_d_param,
  input  [  TL_SZW-1:0] slv_d_size,
  input  [ TL_SRCW-1:0] slv_d_source,
  input  [TL_SINKW-1:0] slv_d_sink,
  input                 slv_d_denied,
  input  [    XLEN-1:0] slv_d_data,
  input                 slv_d_corrupt,

  // Arbitration control exchanged with the slave ports.
  input      [MASTERS-1:0] can_switch,
  output reg [MASTERS-1:0] granted_master
);

  // Width of a binary port index, including single-port configurations.
  localparam MASTER_BITS = MASTERS > 1 ? $clog2(MASTERS) : 1;

  // Selected priority and round-robin grant history.
  logic [            2:0]              requested_priority_lvl;
  logic [MASTERS    -1:0]              priority_masters;
  logic [MASTERS    -1:0]              pending_master;
  logic [            7:0][MASTERS-1:0] last_granted_masters;
  logic [MASTER_BITS-1:0]              granted_master_idx;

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

  assign requested_priority_lvl = highest_requested_priority(mst_a_req, mst_priority);
  assign priority_masters = requesters(mst_a_req, mst_priority, requested_priority_lvl);
  assign pending_master = nxt_master(priority_masters, last_granted_masters[requested_priority_lvl], granted_master);

  // Update the selected master and arbitration history.
  always_ff @(posedge clk or posedge rst) begin : p_arbitrate
    if (rst) begin
      granted_master     <= MASTERS'(1);
      granted_master_idx <= '0;
      for (int p = 0; p < 8; p++) begin
        last_granted_masters[p] <= MASTERS'(1);
      end
    end else if (can_switch[granted_master_idx]) begin
      granted_master                               <= pending_master;
      granted_master_idx                           <= onehot2int(pending_master);
      last_granted_masters[requested_priority_lvl] <= pending_master;
    end
  end

  assign slv_a_valid   = mst_a_valid[granted_master_idx];
  assign mst_a_ready   = slv_a_ready;
  assign slv_a_opcode  = mst_a_opcode[granted_master_idx];
  assign slv_a_param   = mst_a_param[granted_master_idx];
  assign slv_a_size    = mst_a_size[granted_master_idx];
  assign slv_a_source  = mst_a_source[granted_master_idx];
  assign slv_a_address = mst_a_address[granted_master_idx];
  assign slv_a_mask    = mst_a_mask[granted_master_idx];
  assign slv_a_data    = mst_a_data[granted_master_idx];
  assign slv_a_corrupt = mst_a_corrupt[granted_master_idx];

  assign mst_d_valid   = slv_d_valid;
  assign slv_d_ready   = mst_d_ready[granted_master_idx];
  assign mst_d_opcode  = slv_d_opcode;
  assign mst_d_param   = slv_d_param;
  assign mst_d_size    = slv_d_size;
  assign mst_d_source  = slv_d_source;
  assign mst_d_sink    = slv_d_sink;
  assign mst_d_denied  = slv_d_denied;
  assign mst_d_data    = slv_d_data;
  assign mst_d_corrupt = slv_d_corrupt;

endmodule
