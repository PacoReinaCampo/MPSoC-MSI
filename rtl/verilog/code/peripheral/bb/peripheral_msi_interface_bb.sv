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

// Route BB transactions between multiple masters and slaves.
module peripheral_msi_interface_bb #(
  // Bus geometry and configuration parameters.
  parameter PLEN    = 14,
  parameter XLEN    = 16,
  parameter MASTERS = 5,
  parameter SLAVES  = 5
) (
  // Common signals
  input puc_rst,
  input mclk,

  // Master Ports; BackBone Bus initiators connect to these
  input  [MASTERS-1:0][       2:0] mst_priority,
  input  [MASTERS-1:0][  PLEN-1:0] mst_per_addr,
  input  [MASTERS-1:0]             mst_per_en,
  input  [MASTERS-1:0][XLEN/8-1:0] mst_per_we,
  input  [MASTERS-1:0][  XLEN-1:0] mst_per_din,
  output [MASTERS-1:0][  XLEN-1:0] mst_per_dout,

  // Slave Ports; BackBone Bus targets connect to these
  input  [SLAVES-1:0][  PLEN-1:0] slv_addr_mask,
  input  [SLAVES-1:0][  PLEN-1:0] slv_addr_base,
  output [SLAVES-1:0][  PLEN-1:0] slv_per_addr,
  output [SLAVES-1:0]             slv_per_en,
  output [SLAVES-1:0][XLEN/8-1:0] slv_per_we,
  output [SLAVES-1:0][  XLEN-1:0] slv_per_din,
  input  [SLAVES-1:0][  XLEN-1:0] slv_per_dout
);

  // Requests and priority information indexed by master.
  logic [MASTERS-1:0][        2:0]           from_mst_priority;
  logic [MASTERS-1:0][SLAVES -1:0]           from_mst_en;
  logic [MASTERS-1:0][   PLEN-1:0]           from_mst_addr;
  logic [MASTERS-1:0][ XLEN/8-1:0]           from_mst_we;
  logic [MASTERS-1:0][   XLEN-1:0]           from_mst_din;
  logic [MASTERS-1:0][SLAVES -1:0][XLEN-1:0] to_mst_dout;
  logic [MASTERS-1:0]                        from_mst_can_switch;
  logic [MASTERS-1:0][SLAVES -1:0]           to_mst_grant;

  // Requests presented to each slave in master order.
  logic [SLAVES -1:0][MASTERS-1:0][       2:0] to_slv_priority;
  logic [SLAVES -1:0][MASTERS-1:0]             to_slv_en;
  logic [SLAVES -1:0][MASTERS-1:0][  PLEN-1:0] to_slv_addr;
  logic [SLAVES -1:0][MASTERS-1:0][XLEN/8-1:0] to_slv_we;
  logic [SLAVES -1:0][MASTERS-1:0][  XLEN-1:0] to_slv_din;
  logic [SLAVES -1:0][   XLEN-1:0]             from_slv_dout;
  logic [SLAVES -1:0][MASTERS-1:0]             to_slv_can_switch;
  logic [SLAVES -1:0][MASTERS-1:0]             from_slv_grant;

  // Elaboration indices for the replicated bus connections.
  genvar master_index;
  genvar slave_index;

  generate
    // Replicate the request decoder for each master.
    for (master_index = 0; master_index < MASTERS; master_index = master_index + 1) begin : gen_master_ports
      // Decode requests and select a response for this master.
      peripheral_msi_master_port_bb #(
        .PLEN   (PLEN),
        .XLEN   (XLEN),
        .MASTERS(MASTERS),
        .SLAVES (SLAVES)
      ) u_master_port (
        .puc_rst     (puc_rst),
        .mclk        (mclk),
        .mst_priority(mst_priority[master_index]),
        .mst_per_addr(mst_per_addr[master_index]),
        .mst_per_en  (mst_per_en[master_index]),
        .mst_per_we  (mst_per_we[master_index]),
        .mst_per_din (mst_per_din[master_index]),
        .mst_per_dout(mst_per_dout[master_index]),

        .slv_addr_mask (slv_addr_mask),
        .slv_addr_base (slv_addr_base),
        .slv_priority  (from_mst_priority[master_index]),
        .slv_per_en    (from_mst_en[master_index]),
        .slv_per_addr  (from_mst_addr[master_index]),
        .slv_per_we    (from_mst_we[master_index]),
        .slv_per_din   (from_mst_din[master_index]),
        .slv_per_dout  (to_mst_dout[master_index]),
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
        assign to_slv_priority[slave_index][master_index]   = from_mst_priority[master_index];
        assign to_slv_en[slave_index][master_index]         = from_mst_en[master_index][slave_index];
        assign to_slv_addr[slave_index][master_index]       = from_mst_addr[master_index];
        assign to_slv_we[slave_index][master_index]         = from_mst_we[master_index];
        assign to_slv_din[slave_index][master_index]        = from_mst_din[master_index];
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
        assign to_mst_grant[master_index][slave_index] = from_slv_grant[slave_index][master_index];
        assign to_mst_dout[master_index][slave_index]  = from_slv_dout[slave_index];
      end
    end
  endgenerate

  generate
    // Replicate the arbiter for each slave.
    for (slave_index = 0; slave_index < SLAVES; slave_index = slave_index + 1) begin : gen_slave_ports
      // Arbitrate among masters requesting this target.
      peripheral_msi_slave_port_bb #(
        .PLEN   (PLEN),
        .XLEN   (XLEN),
        .MASTERS(MASTERS),
        .SLAVES (SLAVES)
      ) u_slave_port (
        .puc_rst       (puc_rst),
        .mclk          (mclk),
        .mst_priority  (to_slv_priority[slave_index]),
        .mst_per_en    (to_slv_en[slave_index]),
        .mst_per_addr  (to_slv_addr[slave_index]),
        .mst_per_we    (to_slv_we[slave_index]),
        .mst_per_din   (to_slv_din[slave_index]),
        .mst_per_dout  (from_slv_dout[slave_index]),
        .slv_per_en    (slv_per_en[slave_index]),
        .slv_per_addr  (slv_per_addr[slave_index]),
        .slv_per_we    (slv_per_we[slave_index]),
        .slv_per_din   (slv_per_din[slave_index]),
        .slv_per_dout  (slv_per_dout[slave_index]),
        .can_switch    (to_slv_can_switch[slave_index]),
        .granted_master(from_slv_grant[slave_index])
      );
    end
  endgenerate

endmodule
