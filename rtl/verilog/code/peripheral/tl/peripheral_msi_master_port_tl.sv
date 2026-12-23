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

// Decode TileLink requests from one master and route the selected response.
module peripheral_msi_master_port_tl #(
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

  // TileLink Initiator-facing Port
  input  [         2:0] mst_priority,
  input                 mst_a_valid,
  output                mst_a_ready,
  input  [         2:0] mst_a_opcode,
  input  [         2:0] mst_a_param,
  input  [  TL_SZW-1:0] mst_a_size,
  input  [ TL_SRCW-1:0] mst_a_source,
  input  [    PLEN-1:0] mst_a_address,
  input  [  XLEN/8-1:0] mst_a_mask,
  input  [    XLEN-1:0] mst_a_data,
  input                 mst_a_corrupt,
  output                mst_d_valid,
  input                 mst_d_ready,
  output [         2:0] mst_d_opcode,
  output [         1:0] mst_d_param,
  output [  TL_SZW-1:0] mst_d_size,
  output [ TL_SRCW-1:0] mst_d_source,
  output [TL_SINKW-1:0] mst_d_sink,
  output                mst_d_denied,
  output [    XLEN-1:0] mst_d_data,
  output                mst_d_corrupt,

  // Crossbar Slave-facing Ports
  input  [ SLAVES-1:0][    PLEN-1:0] slv_addr_mask,
  input  [ SLAVES-1:0][    PLEN-1:0] slv_addr_base,
  output [        2:0]               slv_priority,
  output [ SLAVES-1:0]               slv_a_req,
  output                             slv_a_valid,
  input  [ SLAVES-1:0]               slv_a_ready,
  output [        2:0]               slv_a_opcode,
  output [        2:0]               slv_a_param,
  output [ TL_SZW-1:0]               slv_a_size,
  output [TL_SRCW-1:0]               slv_a_source,
  output [   PLEN-1:0]               slv_a_address,
  output [ XLEN/8-1:0]               slv_a_mask,
  output [   XLEN-1:0]               slv_a_data,
  output                             slv_a_corrupt,
  input  [ SLAVES-1:0]               slv_d_valid,
  output                             slv_d_ready,
  input  [ SLAVES-1:0][         2:0] slv_d_opcode,
  input  [ SLAVES-1:0][         1:0] slv_d_param,
  input  [ SLAVES-1:0][  TL_SZW-1:0] slv_d_size,
  input  [ SLAVES-1:0][ TL_SRCW-1:0] slv_d_source,
  input  [ SLAVES-1:0][TL_SINKW-1:0] slv_d_sink,
  input  [ SLAVES-1:0]               slv_d_denied,
  input  [ SLAVES-1:0][    XLEN-1:0] slv_d_data,
  input  [ SLAVES-1:0]               slv_d_corrupt,

  // Arbitration control exchanged with the slave ports.
  output              can_switch,
  input  [SLAVES-1:0] master_granted
);

  import peripheral_tl_pkg::*;

  // Width of a binary port index, including single-port configurations.
  localparam SLAVES_BITS = SLAVES > 1 ? $clog2(SLAVES) : 1;

  // State encodings for transaction sequencing.
  localparam [1:0] STATE_IDLE = 2'd0;
  localparam [1:0] STATE_WAIT_D = 2'd1;
  localparam [1:0] STATE_DENIED = 2'd2;

  // Current transaction phase and retained request information.
  logic [            1:0] state;
  logic [SLAVES     -1:0] addr_match;
  logic                   any_match;
  logic [SLAVES_BITS-1:0] slv_dec;
  logic [SLAVES_BITS-1:0] slv_q;
  logic [SLAVES     -1:0] req_q;
  logic                   is_granted;

  // Response fields for a denied request.
  logic [           2:0] err_opcode_q;
  logic [ TL_SZW   -1:0] err_size_q;
  logic [TL_SRCW   -1:0] err_source_q;

  // Elaboration indices for the replicated bus connections.
  genvar slave_index;

  // Encode the index of the highest asserted bit.
  function automatic logic [SLAVES_BITS-1:0] onehot2int(
    /* One bit per port. */ input logic [SLAVES-1:0] onehot);
    onehot2int = '0;
    for (int i = 0; i < SLAVES; i++) begin
      if (onehot[i]) begin
        onehot2int = SLAVES_BITS'(i);
      end
    end
  endfunction

  generate
    // Test the requested address against each configured target window.
    for (slave_index = 0; slave_index < SLAVES; slave_index = slave_index + 1) begin : gen_decode
      assign addr_match[slave_index] = ((mst_a_address & slv_addr_mask[slave_index]) ==
                                        (slv_addr_base[slave_index] & slv_addr_mask[slave_index]));
    end
  endgenerate

  assign any_match = |addr_match;
  assign slv_dec   = onehot2int(addr_match);

  assign
    slv_a_req = (state == STATE_IDLE) ? ({SLAVES{mst_a_valid}} & addr_match) : (state == STATE_WAIT_D) ? req_q : '0;
  assign is_granted = |(slv_a_req & master_granted);

  // Hold the selection until the response is accepted.
  always_ff @(posedge clk or posedge rst) begin : p_track_request
    if (rst) begin
      state        <= STATE_IDLE;
      slv_q        <= '0;
      req_q        <= '0;
      err_opcode_q <= '0;
      err_size_q   <= '0;
      err_source_q <= '0;
    end else begin
      case (state)
        STATE_IDLE: begin
          if (mst_a_valid) begin
            if (!any_match) begin
              err_opcode_q <= mst_a_opcode;
              err_size_q   <= mst_a_size;
              err_source_q <= mst_a_source;
              state        <= STATE_DENIED;
            end else if (is_granted && slv_a_ready[slv_dec]) begin
              slv_q <= slv_dec;
              req_q <= addr_match;
              state <= STATE_WAIT_D;
            end
          end
        end

        STATE_WAIT_D: begin
          if (slv_d_valid[slv_q] && mst_d_ready) begin
            req_q <= '0;
            state <= STATE_IDLE;
          end
        end

        STATE_DENIED: begin
          if (mst_d_ready) begin
            state <= STATE_IDLE;
          end
        end

        default: begin
          state <= STATE_IDLE;
        end
      endcase
    end
  end

  assign can_switch = (state == STATE_IDLE && !is_granted) ||
    (state == STATE_WAIT_D && slv_d_valid[slv_q] && mst_d_ready) || (state == STATE_DENIED);

  // Outgoing Channel A
  assign slv_priority  = mst_priority;
  assign slv_a_valid   = (state == STATE_IDLE) ? (mst_a_valid & any_match) : 1'b0;
  assign slv_a_opcode  = mst_a_opcode;
  assign slv_a_param   = mst_a_param;
  assign slv_a_size    = mst_a_size;
  assign slv_a_source  = mst_a_source;
  assign slv_a_address = mst_a_address;
  assign slv_a_mask    = mst_a_mask;
  assign slv_a_data    = mst_a_data;
  assign slv_a_corrupt = mst_a_corrupt;
  assign slv_d_ready   = (state == STATE_WAIT_D) ? mst_d_ready : 1'b0;

  // Incoming Channel A ready & Channel D response
  assign mst_a_ready = (state == STATE_IDLE) ? (!any_match ? 1'b1 : (is_granted & slv_a_ready[slv_dec])) : 1'b0;

  assign mst_d_valid = (state == STATE_WAIT_D) ? slv_d_valid[slv_q] : (state == STATE_DENIED) ? 1'b1 : 1'b0;
  assign mst_d_opcode = (state == STATE_DENIED) ?
    ((err_opcode_q == OPCODE_TL_A_GET) ? OPCODE_TL_D_ACCESS_ACK_DATA : OPCODE_TL_D_ACCESS_ACK) : slv_d_opcode[slv_q];
  assign mst_d_param = (state == STATE_DENIED) ? 2'd0 : slv_d_param[slv_q];
  assign mst_d_size = (state == STATE_DENIED) ? err_size_q : slv_d_size[slv_q];
  assign mst_d_source = (state == STATE_DENIED) ? err_source_q : slv_d_source[slv_q];
  assign mst_d_sink = (state == STATE_DENIED) ? '0 : slv_d_sink[slv_q];
  assign mst_d_denied = (state == STATE_DENIED) ? 1'b1 : slv_d_denied[slv_q];
  assign mst_d_data = (state == STATE_DENIED) ? '0 : slv_d_data[slv_q];
  assign mst_d_corrupt = (state == STATE_DENIED) ? (err_opcode_q == OPCODE_TL_A_GET) : slv_d_corrupt[slv_q];

endmodule
