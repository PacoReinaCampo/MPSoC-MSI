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
//              Master Slave Interface Top                                    //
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

// Route TileLink transactions between multiple masters and slaves.
module peripheral_msi_interface_tl #(
  // Bus geometry and configuration parameters.
  parameter PLEN     = 32,
  parameter XLEN     = 32,
  parameter TL_SRCW  = 8,
  parameter TL_SINKW = 1,
  parameter TL_SZW   = 3,
  parameter MASTERS  = 5,
  parameter SLAVES   = 5
) (
  // Common signals
  input rst,
  input clk,

  // Master Ports; TileLink initiators connect to these
  input  [MASTERS-1:0][         2:0] mst_priority,
  input  [MASTERS-1:0]               mst_a_valid,
  output [MASTERS-1:0]               mst_a_ready,
  input  [MASTERS-1:0][         2:0] mst_a_opcode,
  input  [MASTERS-1:0][         2:0] mst_a_param,
  input  [MASTERS-1:0][  TL_SZW-1:0] mst_a_size,
  input  [MASTERS-1:0][ TL_SRCW-1:0] mst_a_source,
  input  [MASTERS-1:0][    PLEN-1:0] mst_a_address,
  input  [MASTERS-1:0][  XLEN/8-1:0] mst_a_mask,
  input  [MASTERS-1:0][    XLEN-1:0] mst_a_data,
  input  [MASTERS-1:0]               mst_a_corrupt,
  output [MASTERS-1:0]               mst_d_valid,
  input  [MASTERS-1:0]               mst_d_ready,
  output [MASTERS-1:0][         2:0] mst_d_opcode,
  output [MASTERS-1:0][         1:0] mst_d_param,
  output [MASTERS-1:0][  TL_SZW-1:0] mst_d_size,
  output [MASTERS-1:0][ TL_SRCW-1:0] mst_d_source,
  output [MASTERS-1:0][TL_SINKW-1:0] mst_d_sink,
  output [MASTERS-1:0]               mst_d_denied,
  output [MASTERS-1:0][    XLEN-1:0] mst_d_data,
  output [MASTERS-1:0]               mst_d_corrupt,

  // Slave Ports; TileLink targets connect to these
  input  [SLAVES-1:0][    PLEN-1:0] slv_addr_mask,
  input  [SLAVES-1:0][    PLEN-1:0] slv_addr_base,
  output [SLAVES-1:0]               slv_a_valid,
  input  [SLAVES-1:0]               slv_a_ready,
  output [SLAVES-1:0][         2:0] slv_a_opcode,
  output [SLAVES-1:0][         2:0] slv_a_param,
  output [SLAVES-1:0][  TL_SZW-1:0] slv_a_size,
  output [SLAVES-1:0][ TL_SRCW-1:0] slv_a_source,
  output [SLAVES-1:0][    PLEN-1:0] slv_a_address,
  output [SLAVES-1:0][  XLEN/8-1:0] slv_a_mask,
  output [SLAVES-1:0][    XLEN-1:0] slv_a_data,
  output [SLAVES-1:0]               slv_a_corrupt,
  input  [SLAVES-1:0]               slv_d_valid,
  output [SLAVES-1:0]               slv_d_ready,
  input  [SLAVES-1:0][         2:0] slv_d_opcode,
  input  [SLAVES-1:0][         1:0] slv_d_param,
  input  [SLAVES-1:0][  TL_SZW-1:0] slv_d_size,
  input  [SLAVES-1:0][ TL_SRCW-1:0] slv_d_source,
  input  [SLAVES-1:0][TL_SINKW-1:0] slv_d_sink,
  input  [SLAVES-1:0]               slv_d_denied,
  input  [SLAVES-1:0][    XLEN-1:0] slv_d_data,
  input  [SLAVES-1:0]               slv_d_corrupt
);

  // Requests and priority information indexed by master.
  logic [MASTERS-1:0][        2:0]               from_mst_priority;
  logic [MASTERS-1:0][SLAVES -1:0]               from_mst_a_req;
  logic [MASTERS-1:0]                            from_mst_a_valid;
  logic [MASTERS-1:0][SLAVES -1:0]               to_mst_a_ready;
  logic [MASTERS-1:0][        2:0]               from_mst_a_opcode;
  logic [MASTERS-1:0][        2:0]               from_mst_a_param;
  logic [MASTERS-1:0][ TL_SZW-1:0]               from_mst_a_size;
  logic [MASTERS-1:0][TL_SRCW-1:0]               from_mst_a_source;
  logic [MASTERS-1:0][   PLEN-1:0]               from_mst_a_address;
  logic [MASTERS-1:0][ XLEN/8-1:0]               from_mst_a_mask;
  logic [MASTERS-1:0][   XLEN-1:0]               from_mst_a_data;
  logic [MASTERS-1:0]                            from_mst_a_corrupt;
  logic [MASTERS-1:0][SLAVES -1:0]               to_mst_d_valid;
  logic [MASTERS-1:0]                            from_mst_d_ready;
  logic [MASTERS-1:0][SLAVES -1:0][         2:0] to_mst_d_opcode;
  logic [MASTERS-1:0][SLAVES -1:0][         1:0] to_mst_d_param;
  logic [MASTERS-1:0][SLAVES -1:0][  TL_SZW-1:0] to_mst_d_size;
  logic [MASTERS-1:0][SLAVES -1:0][ TL_SRCW-1:0] to_mst_d_source;
  logic [MASTERS-1:0][SLAVES -1:0][TL_SINKW-1:0] to_mst_d_sink;
  logic [MASTERS-1:0][SLAVES -1:0]               to_mst_d_denied;
  logic [MASTERS-1:0][SLAVES -1:0][    XLEN-1:0] to_mst_d_data;
  logic [MASTERS-1:0][SLAVES -1:0]               to_mst_d_corrupt;
  logic [MASTERS-1:0]                            from_mst_can_switch;
  logic [MASTERS-1:0][SLAVES -1:0]               to_mst_grant;

  // Requests presented to each slave in master order.
  logic [SLAVES -1:0][ MASTERS-1:0][        2:0] to_slv_priority;
  logic [SLAVES -1:0][ MASTERS-1:0]              to_slv_a_req;
  logic [SLAVES -1:0][ MASTERS-1:0]              to_slv_a_valid;
  logic [SLAVES -1:0]                            from_slv_a_ready;
  logic [SLAVES -1:0][ MASTERS-1:0][        2:0] to_slv_a_opcode;
  logic [SLAVES -1:0][ MASTERS-1:0][        2:0] to_slv_a_param;
  logic [SLAVES -1:0][ MASTERS-1:0][ TL_SZW-1:0] to_slv_a_size;
  logic [SLAVES -1:0][ MASTERS-1:0][TL_SRCW-1:0] to_slv_a_source;
  logic [SLAVES -1:0][ MASTERS-1:0][   PLEN-1:0] to_slv_a_address;
  logic [SLAVES -1:0][ MASTERS-1:0][ XLEN/8-1:0] to_slv_a_mask;
  logic [SLAVES -1:0][ MASTERS-1:0][   XLEN-1:0] to_slv_a_data;
  logic [SLAVES -1:0][ MASTERS-1:0]              to_slv_a_corrupt;
  logic [SLAVES -1:0]                            from_slv_d_valid;
  logic [SLAVES -1:0][ MASTERS-1:0]              to_slv_d_ready;
  logic [SLAVES -1:0][         2:0]              from_slv_d_opcode;
  logic [SLAVES -1:0][         1:0]              from_slv_d_param;
  logic [SLAVES -1:0][  TL_SZW-1:0]              from_slv_d_size;
  logic [SLAVES -1:0][ TL_SRCW-1:0]              from_slv_d_source;
  logic [SLAVES -1:0][TL_SINKW-1:0]              from_slv_d_sink;
  logic [SLAVES -1:0]                            from_slv_d_denied;
  logic [SLAVES -1:0][    XLEN-1:0]              from_slv_d_data;
  logic [SLAVES -1:0]                            from_slv_d_corrupt;
  logic [SLAVES -1:0][ MASTERS-1:0]              to_slv_can_switch;
  logic [SLAVES -1:0][ MASTERS-1:0]              from_slv_grant;

  // Elaboration indices for the replicated bus connections.
  genvar master_index;
  genvar slave_index;

  generate
    // Replicate the request decoder for each master.
    for (master_index = 0; master_index < MASTERS; master_index = master_index + 1) begin : gen_master_ports
      // Decode requests and select a response for this master.
      peripheral_msi_master_port_tl #(
        .PLEN    (PLEN),
        .XLEN    (XLEN),
        .TL_SRCW (TL_SRCW),
        .TL_SINKW(TL_SINKW),
        .TL_SZW  (TL_SZW),
        .MASTERS (MASTERS),
        .SLAVES  (SLAVES)
      ) u_master_port (
        .rst           (rst),
        .clk           (clk),
        .mst_priority  (mst_priority[master_index]),
        .mst_a_valid   (mst_a_valid[master_index]),
        .mst_a_ready   (mst_a_ready[master_index]),
        .mst_a_opcode  (mst_a_opcode[master_index]),
        .mst_a_param   (mst_a_param[master_index]),
        .mst_a_size    (mst_a_size[master_index]),
        .mst_a_source  (mst_a_source[master_index]),
        .mst_a_address (mst_a_address[master_index]),
        .mst_a_mask    (mst_a_mask[master_index]),
        .mst_a_data    (mst_a_data[master_index]),
        .mst_a_corrupt (mst_a_corrupt[master_index]),
        .mst_d_valid   (mst_d_valid[master_index]),
        .mst_d_ready   (mst_d_ready[master_index]),
        .mst_d_opcode  (mst_d_opcode[master_index]),
        .mst_d_param   (mst_d_param[master_index]),
        .mst_d_size    (mst_d_size[master_index]),
        .mst_d_source  (mst_d_source[master_index]),
        .mst_d_sink    (mst_d_sink[master_index]),
        .mst_d_denied  (mst_d_denied[master_index]),
        .mst_d_data    (mst_d_data[master_index]),
        .mst_d_corrupt (mst_d_corrupt[master_index]),
        .slv_addr_mask (slv_addr_mask),
        .slv_addr_base (slv_addr_base),
        .slv_priority  (from_mst_priority[master_index]),
        .slv_a_req     (from_mst_a_req[master_index]),
        .slv_a_valid   (from_mst_a_valid[master_index]),
        .slv_a_ready   (to_mst_a_ready[master_index]),
        .slv_a_opcode  (from_mst_a_opcode[master_index]),
        .slv_a_param   (from_mst_a_param[master_index]),
        .slv_a_size    (from_mst_a_size[master_index]),
        .slv_a_source  (from_mst_a_source[master_index]),
        .slv_a_address (from_mst_a_address[master_index]),
        .slv_a_mask    (from_mst_a_mask[master_index]),
        .slv_a_data    (from_mst_a_data[master_index]),
        .slv_a_corrupt (from_mst_a_corrupt[master_index]),
        .slv_d_valid   (to_mst_d_valid[master_index]),
        .slv_d_ready   (from_mst_d_ready[master_index]),
        .slv_d_opcode  (to_mst_d_opcode[master_index]),
        .slv_d_param   (to_mst_d_param[master_index]),
        .slv_d_size    (to_mst_d_size[master_index]),
        .slv_d_source  (to_mst_d_source[master_index]),
        .slv_d_sink    (to_mst_d_sink[master_index]),
        .slv_d_denied  (to_mst_d_denied[master_index]),
        .slv_d_data    (to_mst_d_data[master_index]),
        .slv_d_corrupt (to_mst_d_corrupt[master_index]),
        .can_switch    (from_mst_can_switch[master_index]),
        .master_granted(to_mst_grant[master_index])
      );
    end
  endgenerate

  // Crossbar wire mangling: Master --> Slave
  generate
    // Select the slave dimension of the routing matrix.
    for (slave_index = 0; slave_index < SLAVES; slave_index = slave_index + 1) begin : gen_m2s_slave
      // Select the master dimension of the routing matrix.
      for (master_index = 0; master_index < MASTERS; master_index = master_index + 1) begin : gen_m2s_master
        assign to_slv_priority[slave_index][master_index] = from_mst_priority[master_index];
        assign to_slv_a_req[slave_index][master_index] = from_mst_a_req[master_index][slave_index];
        assign to_slv_a_valid[slave_index][master_index] = from_mst_a_valid[master_index] &
          from_mst_a_req[master_index][slave_index];
        assign to_slv_a_opcode[slave_index][master_index] = from_mst_a_opcode[master_index];
        assign to_slv_a_param[slave_index][master_index] = from_mst_a_param[master_index];
        assign to_slv_a_size[slave_index][master_index] = from_mst_a_size[master_index];
        assign to_slv_a_source[slave_index][master_index] = from_mst_a_source[master_index];
        assign to_slv_a_address[slave_index][master_index] = from_mst_a_address[master_index];
        assign to_slv_a_mask[slave_index][master_index] = from_mst_a_mask[master_index];
        assign to_slv_a_data[slave_index][master_index] = from_mst_a_data[master_index];
        assign to_slv_a_corrupt[slave_index][master_index] = from_mst_a_corrupt[master_index];
        assign to_slv_d_ready[slave_index][master_index] = from_mst_d_ready[master_index];
        assign to_slv_can_switch[slave_index][master_index] = from_mst_can_switch[master_index];
      end
    end
  endgenerate

  // Crossbar wire mangling: Slave --> Master
  generate
    // Select the master dimension of the routing matrix.
    for (master_index = 0; master_index < MASTERS; master_index = master_index + 1) begin : gen_s2m_master
      // Select the slave dimension of the routing matrix.
      for (slave_index = 0; slave_index < SLAVES; slave_index = slave_index + 1) begin : gen_s2m_slave
        assign to_mst_grant[master_index][slave_index]     = from_slv_grant[slave_index][master_index];
        assign to_mst_a_ready[master_index][slave_index]   = from_slv_a_ready[slave_index];
        assign to_mst_d_valid[master_index][slave_index]   = from_slv_d_valid[slave_index];
        assign to_mst_d_opcode[master_index][slave_index]  = from_slv_d_opcode[slave_index];
        assign to_mst_d_param[master_index][slave_index]   = from_slv_d_param[slave_index];
        assign to_mst_d_size[master_index][slave_index]    = from_slv_d_size[slave_index];
        assign to_mst_d_source[master_index][slave_index]  = from_slv_d_source[slave_index];
        assign to_mst_d_sink[master_index][slave_index]    = from_slv_d_sink[slave_index];
        assign to_mst_d_denied[master_index][slave_index]  = from_slv_d_denied[slave_index];
        assign to_mst_d_data[master_index][slave_index]    = from_slv_d_data[slave_index];
        assign to_mst_d_corrupt[master_index][slave_index] = from_slv_d_corrupt[slave_index];
      end
    end
  endgenerate

  generate
    // Replicate the arbiter for each slave.
    for (slave_index = 0; slave_index < SLAVES; slave_index = slave_index + 1) begin : gen_slave_ports
      // Arbitrate among masters requesting this target.
      peripheral_msi_slave_port_tl #(
        .PLEN    (PLEN),
        .XLEN    (XLEN),
        .TL_SRCW (TL_SRCW),
        .TL_SINKW(TL_SINKW),
        .TL_SZW  (TL_SZW),
        .MASTERS (MASTERS),
        .SLAVES  (SLAVES)
      ) u_slave_port (
        .rst           (rst),
        .clk           (clk),
        .mst_priority  (to_slv_priority[slave_index]),
        .mst_a_req     (to_slv_a_req[slave_index]),
        .mst_a_valid   (to_slv_a_valid[slave_index]),
        .mst_a_ready   (from_slv_a_ready[slave_index]),
        .mst_a_opcode  (to_slv_a_opcode[slave_index]),
        .mst_a_param   (to_slv_a_param[slave_index]),
        .mst_a_size    (to_slv_a_size[slave_index]),
        .mst_a_source  (to_slv_a_source[slave_index]),
        .mst_a_address (to_slv_a_address[slave_index]),
        .mst_a_mask    (to_slv_a_mask[slave_index]),
        .mst_a_data    (to_slv_a_data[slave_index]),
        .mst_a_corrupt (to_slv_a_corrupt[slave_index]),
        .mst_d_valid   (from_slv_d_valid[slave_index]),
        .mst_d_ready   (to_slv_d_ready[slave_index]),
        .mst_d_opcode  (from_slv_d_opcode[slave_index]),
        .mst_d_param   (from_slv_d_param[slave_index]),
        .mst_d_size    (from_slv_d_size[slave_index]),
        .mst_d_source  (from_slv_d_source[slave_index]),
        .mst_d_sink    (from_slv_d_sink[slave_index]),
        .mst_d_denied  (from_slv_d_denied[slave_index]),
        .mst_d_data    (from_slv_d_data[slave_index]),
        .mst_d_corrupt (from_slv_d_corrupt[slave_index]),
        .slv_a_valid   (slv_a_valid[slave_index]),
        .slv_a_ready   (slv_a_ready[slave_index]),
        .slv_a_opcode  (slv_a_opcode[slave_index]),
        .slv_a_param   (slv_a_param[slave_index]),
        .slv_a_size    (slv_a_size[slave_index]),
        .slv_a_source  (slv_a_source[slave_index]),
        .slv_a_address (slv_a_address[slave_index]),
        .slv_a_mask    (slv_a_mask[slave_index]),
        .slv_a_data    (slv_a_data[slave_index]),
        .slv_a_corrupt (slv_a_corrupt[slave_index]),
        .slv_d_valid   (slv_d_valid[slave_index]),
        .slv_d_ready   (slv_d_ready[slave_index]),
        .slv_d_opcode  (slv_d_opcode[slave_index]),
        .slv_d_param   (slv_d_param[slave_index]),
        .slv_d_size    (slv_d_size[slave_index]),
        .slv_d_source  (slv_d_source[slave_index]),
        .slv_d_sink    (slv_d_sink[slave_index]),
        .slv_d_denied  (slv_d_denied[slave_index]),
        .slv_d_data    (slv_d_data[slave_index]),
        .slv_d_corrupt (slv_d_corrupt[slave_index]),
        .can_switch    (to_slv_can_switch[slave_index]),
        .granted_master(from_slv_grant[slave_index])
      );
    end
  endgenerate

endmodule
