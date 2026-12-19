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
//              AMBA4 APB Bus Interface                                       //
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

module peripheral_msi_slave_port_apb4 #(
  parameter PLEN    = 32,
  parameter XLEN    = 32,
  parameter MASTERS = 5,
  parameter SLAVES  = 5
) (
  input PRESETn,
  input PCLK,

  // APB Slave Interfaces (receive from APB Master Ports)
  input  [MASTERS-1:0][       2:0] mstpriority,
  input  [MASTERS-1:0]             mstPSEL,
  input  [MASTERS-1:0]             mstPENABLE,
  input  [MASTERS-1:0][  PLEN-1:0] mstPADDR,
  input  [MASTERS-1:0][  XLEN-1:0] mstPWDATA,
  output [   XLEN-1:0]             mstPRDATA,
  input  [MASTERS-1:0]             mstPWRITE,
  input  [MASTERS-1:0][XLEN/8-1:0] mstPSTRB,
  input  [MASTERS-1:0][       2:0] mstPPROT,
  output                           mstPREADY,
  output                           mstPSLVERR,

  // APB Master Interface (connects to APB Slave)
  output              slv_PSEL,
  output              slv_PENABLE,
  output [  PLEN-1:0] slv_PADDR,
  output [  XLEN-1:0] slv_PWDATA,
  input  [  XLEN-1:0] slv_PRDATA,
  output              slv_PWRITE,
  output [XLEN/8-1:0] slv_PSTRB,
  output [       2:0] slv_PPROT,
  input               slv_PREADY,
  input               slv_PSLVERR,

  input      [MASTERS-1:0] can_switch,
  output reg [MASTERS-1:0] granted_master
);

  //////////////////////////////////////////////////////////////////////////////
  // Constants
  //////////////////////////////////////////////////////////////////////////////

  localparam MASTER_BITS = MASTERS > 1 ? $clog2(MASTERS) : 1;

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  logic [            2:0]              requested_priority_lvl;
  logic [MASTERS    -1:0]              priority_masters;
  logic [MASTERS    -1:0]              pending_master;
  logic [MASTERS    -1:0]              last_granted_master;
  logic [            7:0][MASTERS-1:0] last_granted_masters;
  logic [MASTER_BITS-1:0]              granted_master_idx;
  logic                                can_switch_master;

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
    input logic [MASTERS-1:0]      sel,
    input logic [MASTERS-1:0][2:0] priorities
  );
    highest_requested_priority = 3'd0;
    for (int n = 0; n < MASTERS; n++) begin
      if (sel[n] && priorities[n] > highest_requested_priority) begin
        highest_requested_priority = priorities[n];
      end
    end
  endfunction

  function automatic logic [MASTERS-1:0] requesters(
    input logic [MASTERS-1:0]      sel,
    input logic [MASTERS-1:0][2:0] priorities,
    input logic [        2:0]      priority_select
  );
    for (int n = 0; n < MASTERS; n++) begin
      requesters[n] = (priorities[n] == priority_select) & sel[n];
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

  assign requested_priority_lvl = highest_requested_priority(mstPSEL, mstpriority);
  assign priority_masters       = requesters(mstPSEL, mstpriority, requested_priority_lvl);
  assign last_granted_master    = last_granted_masters[requested_priority_lvl];
  assign pending_master         = nxt_master(priority_masters, last_granted_master, granted_master);
  assign can_switch_master      = can_switch[granted_master_idx];

  always_ff @(posedge PCLK or negedge PRESETn) begin
    if (!PRESETn) begin
      granted_master <= MASTERS'(1);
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

  assign slv_PSEL    = mstPSEL[granted_master_idx];
  assign slv_PENABLE = mstPENABLE[granted_master_idx];
  assign slv_PADDR   = mstPADDR[granted_master_idx];
  assign slv_PWDATA  = mstPWDATA[granted_master_idx];
  assign slv_PWRITE  = mstPWRITE[granted_master_idx];
  assign slv_PSTRB   = mstPSTRB[granted_master_idx];
  assign slv_PPROT   = mstPPROT[granted_master_idx];

  assign mstPRDATA   = slv_PRDATA;
  assign mstPREADY   = slv_PREADY;
  assign mstPSLVERR  = slv_PSLVERR;

endmodule
