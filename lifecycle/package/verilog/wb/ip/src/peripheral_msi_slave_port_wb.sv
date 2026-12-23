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
//              WishBone Bus Interface                                        //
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

// Arbitrate Wishbone transfers to a single slave.
module peripheral_msi_slave_port_wb #(
  // Bus geometry and configuration parameters.
  parameter PLEN    = 32,
  parameter XLEN    = 32,
  parameter MASTERS = 5,
  parameter SLAVES  = 5
) (
  // Common signals
  input wb_rst_i,
  input wb_clk_i,

  // WB Slave Interfaces (receive from WB Master Ports)
  input  [MASTERS-1:0][       2:0] mst_priority,
  input  [MASTERS-1:0]             mst_cyc,
  input  [MASTERS-1:0]             mst_stb,
  input  [MASTERS-1:0][  PLEN-1:0] mst_adr,
  input  [MASTERS-1:0][  XLEN-1:0] mst_dat_i,
  output [   XLEN-1:0]             mst_dat_o,
  input  [MASTERS-1:0][XLEN/8-1:0] mst_sel,
  input  [MASTERS-1:0]             mst_we,
  input  [MASTERS-1:0][       2:0] mst_cti,
  input  [MASTERS-1:0][       1:0] mst_bte,
  output                           mst_ack,
  output                           mst_err,
  output                           mst_rty,

  // WB Master Interface (connects to WB Slave)
  output [  PLEN-1:0] slv_adr_o,
  output [  XLEN-1:0] slv_dat_o,
  input  [  XLEN-1:0] slv_dat_i,
  output [XLEN/8-1:0] slv_sel_o,
  output              slv_we_o,
  output              slv_cyc_o,
  output              slv_stb_o,
  output [       2:0] slv_cti_o,
  output [       1:0] slv_bte_o,
  input               slv_ack_i,
  input               slv_err_i,
  input               slv_rty_i,

  // Internal signals
  input      [MASTERS-1:0] can_switch,
  output reg [MASTERS-1:0] granted_master
);

  // Width of a binary port index, including single-port configurations.
  localparam MASTER_BITS = MASTERS > 1 ? $clog2(MASTERS) : 1;

  // Selected priority and round-robin grant history.
  logic [            2:0]              requested_priority_lvl;
  logic [MASTERS    -1:0]              priority_masters;
  logic [MASTERS    -1:0]              pending_master;
  logic [MASTERS    -1:0]              last_granted_master;
  logic [            7:0][MASTERS-1:0] last_granted_masters;
  logic [MASTER_BITS-1:0]              granted_master_idx;
  logic                                can_switch_master;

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
    input logic [MASTERS-1:0] sel,  // Selected masters.
    /* Per-master priorities. */ input logic [MASTERS-1:0][2:0] priorities);
    highest_requested_priority = 3'd0;
    for (int n = 0; n < MASTERS; n++) begin
      if (sel[n] && priorities[n] > highest_requested_priority) begin
        highest_requested_priority = priorities[n];
      end
    end
  endfunction

  // Return the active requests at the selected priority.
  function automatic logic [MASTERS-1:0] requesters(
    input logic [MASTERS-1:0] sel,  // Selected masters.
    input logic [MASTERS-1:0][2:0] priorities,  // Per-master priorities.
    /* Selected priority level. */ input logic [2:0] priority_select);
    for (int n = 0; n < MASTERS; n++) begin
      requesters[n] = (priorities[n] == priority_select) & sel[n];  // Consider only pending requests.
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

  assign requested_priority_lvl = highest_requested_priority(mst_cyc, mst_priority);
  assign priority_masters       = requesters(mst_cyc, mst_priority, requested_priority_lvl);
  assign last_granted_master    = last_granted_masters[requested_priority_lvl];
  assign pending_master         = nxt_master(priority_masters, last_granted_master, granted_master);
  assign can_switch_master      = can_switch[granted_master_idx];

  // Update the selected master and arbitration history.
  always_ff @(posedge wb_clk_i or posedge wb_rst_i) begin : p_arbitrate
    if (wb_rst_i) begin
      granted_master     <= MASTERS'(1);
      granted_master_idx <= '0;
      for (int p = 0; p < 8; p++) begin
        last_granted_masters[p] <= MASTERS'(1);
      end
    end else if (can_switch_master) begin
      granted_master                               <= pending_master;
      granted_master_idx                           <= onehot2int(pending_master);
      last_granted_masters[requested_priority_lvl] <= pending_master;
    end
  end

  assign slv_adr_o = mst_adr[granted_master_idx];
  assign slv_dat_o = mst_dat_i[granted_master_idx];
  assign slv_sel_o = mst_sel[granted_master_idx];
  assign slv_we_o  = mst_we[granted_master_idx];
  assign slv_cyc_o = mst_cyc[granted_master_idx];
  assign slv_stb_o = mst_stb[granted_master_idx] & mst_cyc[granted_master_idx];
  assign slv_cti_o = mst_cti[granted_master_idx];
  assign slv_bte_o = mst_bte[granted_master_idx];

  assign mst_dat_o = slv_dat_i;
  assign mst_ack   = slv_ack_i;
  assign mst_err   = slv_err_i;
  assign mst_rty   = slv_rty_i;

endmodule
