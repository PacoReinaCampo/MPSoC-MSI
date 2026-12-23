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
//              Master Slave Interface Master Port                            //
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

// Decode AHB4 requests from one master and route the selected response.
module peripheral_msi_master_port_ahb4 #(
  // Bus geometry and configuration parameters.
  parameter PLEN    = 64,
  parameter XLEN    = 64,
  parameter MASTERS = 5,   // number of AHB masters
  parameter SLAVES  = 5    // number of AHB slaves
) (
  // Bus clock and active-low reset.
  input hreset_n,
  input hclk,

  // AHB Slave Interfaces (receive data from AHB Masters)
  // AHB Masters connect to these ports
  input [2:0] mst_priority,

  // AHB address, data and transfer handshakes.
  input             mst_hsel,
  input  [PLEN-1:0] mst_haddr,
  input  [XLEN-1:0] mst_hwdata,
  output [XLEN-1:0] mst_hrdata,
  input             mst_hwrite,
  input  [     2:0] mst_hsize,
  input  [     2:0] mst_hburst,
  input  [     3:0] mst_hprot,
  input  [     1:0] mst_htrans,
  input             mst_hmastlock,
  output            mst_hreadyout,
  input             mst_hready,
  output            mst_hresp,

  // AHB Master Interfaces; send data to AHB slaves
  input  [SLAVES-1:0][PLEN -1:0] slv_haddr_mask,
  input  [SLAVES-1:0][PLEN -1:0] slv_haddr_base,
  output [SLAVES-1:0]            slv_hsel,
  output [ PLEN -1:0]            slv_haddr,
  output [ XLEN -1:0]            slv_hwdata,
  input  [SLAVES-1:0][XLEN -1:0] slv_hrdata,
  output                         slv_hwrite,
  output [       2:0]            slv_hsize,
  output [       2:0]            slv_hburst,
  output [       3:0]            slv_hprot,
  output [       1:0]            slv_htrans,
  output                         slv_hmastlock,
  input  [SLAVES-1:0]            slv_hready,
  output                         slv_hreadyout,
  input  [SLAVES-1:0]            slv_hresp,

  // Internal signals
  output reg              can_switch,
  output     [       2:0] slv_priority,
  input      [SLAVES-1:0] master_granted
);

  import peripheral_ahb4_pkg::*;

  // Width of a binary port index, including single-port configurations.
  localparam SLAVES_BITS = SLAVES > 1 ? $clog2(SLAVES) : 1;

  // Distinguish pending address phases from granted accesses.
  typedef enum logic [1:0] {
    STATE_NO_ACCESS,
    STATE_ACCESS_PENDING,
    STATE_ACCESS_GRANTED
    // Track requests awaiting a grant separately from active transfers.
  } access_state_t;

  // Arbitration state retained across stalled address phases.
  access_state_t access_state;

  // Status signals decoded from the current arbitration state.
  logic access_pending;
  logic access_granted;

  // Target matches for current and buffered addresses.
  logic [SLAVES     -1:0] current_hsel;
  logic [SLAVES     -1:0] pending_hsel;

  // Local response when no target owns the transfer.
  logic local_hreadyout;

  // Select the live request or the buffered address phase.
  logic                   mux_sel;
  logic [SLAVES_BITS-1:0] slave_sel;

  // Track remaining transfers for fixed-length bursts.
  logic [3:0] burst_cnt;

  // Capture priority and control fields while the bus is ready.
  logic [            2:0] saved_priority;
  logic [PLEN       -1:0] saved_haddr;
  logic [XLEN       -1:0] saved_hwdata;
  logic [            1:0] saved_htrans;
  logic                   saved_hwrite;
  logic [            2:0] saved_hsize;
  logic [            2:0] saved_hburst;
  logic [            3:0] saved_hprot;
  logic                   saved_hmastlock;

  // Elaboration indices for the replicated bus connections.
  genvar slave_index;

  // Encode the highest asserted bit as a slave index.
  function automatic logic [SLAVES_BITS-1:0] onehot2int(
    /* One bit per port. */ input logic [SLAVES-1:0] onehot);
    onehot2int = '0;
    for (int i = 0; i < SLAVES; i++) begin
      if (onehot[i]) begin
        onehot2int = SLAVES_BITS'(i);
      end
    end
  endfunction  // onehot2int

  // Register Address Phase Signals
  always @(posedge hclk, negedge hreset_n) begin : p_capture_transfer
    if (!hreset_n) begin
      saved_htrans <= HTRANS_IDLE;
    end else if (mst_hready) begin
      saved_htrans <= mst_hsel ? mst_htrans : HTRANS_IDLE;
    end
  end

  // Hold address and data fields while the transfer is stalled.
  always @(posedge hclk) begin : p_capture_payload
    if (mst_hready) begin
      saved_priority  <= mst_priority;
      saved_haddr     <= mst_haddr;
      saved_hwdata    <= mst_hwdata;
      saved_hwrite    <= mst_hwrite;
      saved_hsize     <= mst_hsize;
      saved_hburst    <= mst_hburst;
      saved_hprot     <= mst_hprot;
      saved_hmastlock <= mst_hmastlock;
    end
  end

  // Generate local HREADY response
  always @(posedge hclk, negedge hreset_n) begin : p_local_ready
    if (!hreset_n) begin
      local_hreadyout <= 1'b1;
    end else if (mst_hready) begin
      local_hreadyout <= (mst_htrans == HTRANS_IDLE) | ~mst_hsel;
    end
  end

  // Reset asynchronously to STATE_NO_ACCESS. Retain the command in STATE_ACCESS_PENDING
  // until the selected slave grants the master and completes the previous transfer.
  always @(posedge hclk, negedge hreset_n) begin : p_access_control
    if (!hreset_n) begin
      access_state <= STATE_NO_ACCESS;
    end else begin
      case (access_state)
        STATE_NO_ACCESS: begin
          if (~|current_hsel && ~|pending_hsel) begin
            access_state <= STATE_NO_ACCESS;
          end else if (|(current_hsel & master_granted)) begin
            access_state <= STATE_ACCESS_GRANTED;
          end else begin
            access_state <= STATE_ACCESS_PENDING;
          end
        end
        STATE_ACCESS_PENDING: begin
          if (|(pending_hsel & master_granted) && slv_hready[slave_sel]) begin
            access_state <= STATE_ACCESS_GRANTED;
          end
        end
        STATE_ACCESS_GRANTED: begin
          if (mst_hready && ~|current_hsel) begin
            access_state <= STATE_NO_ACCESS;
          end else if (mst_hready && ~|(current_hsel & master_granted & slv_hready)) begin
            access_state <= STATE_ACCESS_PENDING;
          end
        end
        default: begin
          access_state <= STATE_NO_ACCESS;
        end
      endcase
    end
  end

  assign access_pending = access_state == STATE_ACCESS_PENDING;
  assign access_granted = access_state == STATE_ACCESS_GRANTED;

  // Generate burst counter
  always @(posedge hclk, negedge hreset_n) begin : p_burst_count
    if (!hreset_n) begin
      burst_cnt <= 4'd0;
    end else if (mst_hready) begin
      if (mst_htrans == HTRANS_NONSEQ) begin
        case (mst_hburst)
          HBURST_WRAP4:  burst_cnt <= 4'd2;
          HBURST_INCR4:  burst_cnt <= 4'd2;
          HBURST_WRAP8:  burst_cnt <= 4'd6;
          HBURST_INCR8:  burst_cnt <= 4'd6;
          HBURST_WRAP16: burst_cnt <= 4'd14;
          HBURST_INCR16: burst_cnt <= 4'd14;
          default:       burst_cnt <= 4'd0;
        endcase
      end else if (mst_htrans == HTRANS_SEQ && burst_cnt != 4'd0) begin
        burst_cnt <= burst_cnt - 4'd1;
      end
    end
  end

  // Indicate that the slave may switch masters on the NEXT cycle
  always @(*) begin : p_switch_permission
    case (access_state)
      STATE_NO_ACCESS: can_switch = ~|(current_hsel & master_granted);
      STATE_ACCESS_PENDING: can_switch = ~|(pending_hsel & master_granted);
      STATE_ACCESS_GRANTED:
      can_switch = ~mst_hsel |
        (mst_hsel & ~mst_hmastlock & mst_hready &
         ((mst_htrans == HTRANS_IDLE) | (mst_htrans == HTRANS_NONSEQ & mst_hburst == HBURST_SINGLE) |
          (mst_htrans == HTRANS_SEQ & mst_hburst != HBURST_INCR & ~|burst_cnt)));
      default: can_switch = 1'b0;
    endcase
  end

  // Decode both addresses in parallel. The buffered match remains valid while waiting for a grant.
  // Configure nonoverlapping windows so at most one slave is selected.
  generate
    // Test the requested address against each configured target window.
    for (slave_index = 0; slave_index < SLAVES; slave_index = slave_index + 1) begin : gen_hsel
      assign current_hsel[slave_index] = (mst_htrans != HTRANS_IDLE) &
        ((mst_haddr & slv_haddr_mask[slave_index]) == (slv_haddr_base[slave_index] & slv_haddr_mask[slave_index]));
      assign pending_hsel[slave_index] = (saved_htrans != HTRANS_IDLE) &
        ((saved_haddr & slv_haddr_mask[slave_index]) == (slv_haddr_base[slave_index] & slv_haddr_mask[slave_index]));
      assign
        slv_hsel[slave_index] = access_pending ? (pending_hsel[slave_index]) : (mst_hsel & current_hsel[slave_index]);
    end
  endgenerate

  // Check if granted access
  always @(posedge hclk, negedge hreset_n) begin : p_select_slave
    if (!hreset_n) begin
      slave_sel <= 'h0;
    end else if (mst_hready) begin
      slave_sel <= onehot2int(slv_hsel);
    end
  end

  // Outgoing data (to slaves)
  assign mux_sel = ~access_pending;

  assign slv_haddr = mux_sel ? mst_haddr : saved_haddr;
  assign slv_hwdata = mux_sel ? mst_hwdata : saved_hwdata;
  assign slv_hwrite = mux_sel ? mst_hwrite : saved_hwrite;
  assign slv_hsize = mux_sel ? mst_hsize : saved_hsize;
  assign slv_hburst = mux_sel ? mst_hburst : saved_hburst;
  assign slv_hprot = mux_sel ? mst_hprot : saved_hprot;
  assign slv_htrans = mux_sel ? mst_htrans :
    saved_htrans == HTRANS_SEQ && saved_hburst == HBURST_INCR ? HTRANS_NONSEQ : saved_htrans;
  assign slv_hmastlock = mux_sel ? mst_hmastlock : saved_hmastlock;
  assign slv_hreadyout = mux_sel ? mst_hready & |(current_hsel & slv_hready) : slv_hready[slave_sel];
  assign slv_priority = mux_sel ? mst_priority : saved_priority;

  // Incoming data (to masters)
  assign mst_hrdata    = slv_hrdata[slave_sel];
  assign mst_hreadyout = access_granted ? slv_hready[slave_sel] : local_hreadyout;
  assign mst_hresp     = access_granted ? slv_hresp[slave_sel] : HRESP_OKAY;
endmodule
