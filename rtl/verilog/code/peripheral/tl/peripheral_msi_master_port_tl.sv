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

module peripheral_msi_master_port_tl #(
  parameter PLEN     = 32,
  parameter XLEN     = 32,
  parameter TL_SRCW  = 8,
  parameter TL_SINKW = 1,
  parameter TL_SZW   = 3,
  parameter MASTERS  = 5,
  parameter SLAVES   = 5
) (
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
  input  [SLAVES-1:0][    PLEN-1:0] slvADDRmask,
  input  [SLAVES-1:0][    PLEN-1:0] slvADDRbase,
  output [       2:0]               slvpriority,
  output [SLAVES-1:0]               slv_a_req,
  output                            slv_a_valid,
  input  [SLAVES-1:0]               slv_a_ready,
  output [         2:0]             slv_a_opcode,
  output [         2:0]             slv_a_param,
  output [  TL_SZW-1:0]             slv_a_size,
  output [ TL_SRCW-1:0]             slv_a_source,
  output [    PLEN-1:0]             slv_a_address,
  output [  XLEN/8-1:0]             slv_a_mask,
  output [    XLEN-1:0]             slv_a_data,
  output                            slv_a_corrupt,
  input  [SLAVES-1:0]               slv_d_valid,
  output                            slv_d_ready,
  input  [SLAVES-1:0][         2:0] slv_d_opcode,
  input  [SLAVES-1:0][         1:0] slv_d_param,
  input  [SLAVES-1:0][  TL_SZW-1:0] slv_d_size,
  input  [SLAVES-1:0][ TL_SRCW-1:0] slv_d_source,
  input  [SLAVES-1:0][TL_SINKW-1:0] slv_d_sink,
  input  [SLAVES-1:0]               slv_d_denied,
  input  [SLAVES-1:0][    XLEN-1:0] slv_d_data,
  input  [SLAVES-1:0]               slv_d_corrupt,

  output              can_switch,
  input  [SLAVES-1:0] master_granted
);

  //////////////////////////////////////////////////////////////////////////////
  // Constants
  //////////////////////////////////////////////////////////////////////////////

  import peripheral_tl_pkg::*;

  localparam SLAVES_BITS = SLAVES > 1 ? $clog2(SLAVES) : 1;

  localparam [1:0] ST_IDLE   = 2'd0;
  localparam [1:0] ST_WAIT_D = 2'd1;
  localparam [1:0] ST_DENIED = 2'd2;

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  logic [            1:0] state;
  logic [SLAVES     -1:0] addr_match;
  logic                   any_match;
  logic [SLAVES_BITS-1:0] slv_dec;
  logic [SLAVES_BITS-1:0] slv_q;
  logic [SLAVES     -1:0] req_q;
  logic                   is_granted;

  logic [            2:0] err_opcode_q;
  logic [  TL_SZW   -1:0] err_size_q;
  logic [ TL_SRCW   -1:0] err_source_q;

  genvar s;

  //////////////////////////////////////////////////////////////////////////////
  // Functions
  //////////////////////////////////////////////////////////////////////////////

  function automatic logic [SLAVES_BITS-1:0] onehot2int(input logic [SLAVES-1:0] onehot);
    onehot2int = '0;
    for (int i = 0; i < SLAVES; i++) begin
      if (onehot[i]) begin
        onehot2int = SLAVES_BITS'(i);
      end
    end
  endfunction

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  generate
    for (s = 0; s < SLAVES; s = s + 1) begin : gen_decode
      assign addr_match[s] = ((mst_a_address & slvADDRmask[s]) == (slvADDRbase[s] & slvADDRmask[s]));
    end
  endgenerate

  assign any_match  = |addr_match;
  assign slv_dec    = onehot2int(addr_match);

  assign slv_a_req  = (state == ST_IDLE)   ? ({SLAVES{mst_a_valid}} & addr_match) :
                      (state == ST_WAIT_D) ? req_q : '0;
  assign is_granted = |(slv_a_req & master_granted);

  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      state        <= ST_IDLE;
      slv_q        <= '0;
      req_q        <= '0;
      err_opcode_q <= '0;
      err_size_q   <= '0;
      err_source_q <= '0;
    end else begin
      case (state)
        ST_IDLE: begin
          if (mst_a_valid) begin
            if (!any_match) begin
              err_opcode_q <= mst_a_opcode;
              err_size_q   <= mst_a_size;
              err_source_q <= mst_a_source;
              state        <= ST_DENIED;
            end else if (is_granted && slv_a_ready[slv_dec]) begin
              slv_q <= slv_dec;
              req_q <= addr_match;
              state <= ST_WAIT_D;
            end
          end
        end

        ST_WAIT_D: begin
          if (slv_d_valid[slv_q] && mst_d_ready) begin
            req_q <= '0;
            state <= ST_IDLE;
          end
        end

        ST_DENIED: begin
          if (mst_d_ready) begin
            state <= ST_IDLE;
          end
        end

        default: begin
          state <= ST_IDLE;
        end
      endcase
    end
  end

  assign can_switch = (state == ST_IDLE && !is_granted) ||
                      (state == ST_WAIT_D && slv_d_valid[slv_q] && mst_d_ready) ||
                      (state == ST_DENIED);

  // Outgoing Channel A
  assign slvpriority   = mst_priority;
  assign slv_a_valid   = (state == ST_IDLE) ? (mst_a_valid & any_match) : 1'b0;
  assign slv_a_opcode  = mst_a_opcode;
  assign slv_a_param   = mst_a_param;
  assign slv_a_size    = mst_a_size;
  assign slv_a_source  = mst_a_source;
  assign slv_a_address = mst_a_address;
  assign slv_a_mask    = mst_a_mask;
  assign slv_a_data    = mst_a_data;
  assign slv_a_corrupt = mst_a_corrupt;
  assign slv_d_ready   = (state == ST_WAIT_D) ? mst_d_ready : 1'b0;

  // Incoming Channel A ready & Channel D response
  assign mst_a_ready   = (state == ST_IDLE) ? (!any_match ? 1'b1 : (is_granted & slv_a_ready[slv_dec])) : 1'b0;

  assign mst_d_valid   = (state == ST_WAIT_D) ? slv_d_valid[slv_q] :
                         (state == ST_DENIED) ? 1'b1 : 1'b0;
  assign mst_d_opcode  = (state == ST_DENIED) ? ((err_opcode_q == TL_A_GET) ? TL_D_ACCESSACKDATA : TL_D_ACCESSACK) : slv_d_opcode[slv_q];
  assign mst_d_param   = (state == ST_DENIED) ? 2'd0 : slv_d_param[slv_q];
  assign mst_d_size    = (state == ST_DENIED) ? err_size_q : slv_d_size[slv_q];
  assign mst_d_source  = (state == ST_DENIED) ? err_source_q : slv_d_source[slv_q];
  assign mst_d_sink    = (state == ST_DENIED) ? '0 : slv_d_sink[slv_q];
  assign mst_d_denied  = (state == ST_DENIED) ? 1'b1 : slv_d_denied[slv_q];
  assign mst_d_data    = (state == ST_DENIED) ? '0 : slv_d_data[slv_q];
  assign mst_d_corrupt = (state == ST_DENIED) ? (err_opcode_q == TL_A_GET) : slv_d_corrupt[slv_q];

endmodule
