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

// Route APB4 transactions between multiple masters and slaves.
module peripheral_msi_interface_apb4 #(
  // Bus geometry and configuration parameters.
  parameter PLEN    = 32,
  parameter XLEN    = 32,
  parameter MASTERS = 5,   // number of APB Masters
  parameter SLAVES  = 5    // number of APB Slaves
) (
  // Common signals
  input preset_n,
  input pclk,

  // Master Ports; APB masters connect to these
  input [MASTERS-1:0][2:0] mst_priority,

  // APB selection, access controls and data.
  input  [MASTERS-1:0]               mst_psel,
  input  [MASTERS-1:0]               mst_penable,
  input  [MASTERS-1:0][  PLEN  -1:0] mst_paddr,
  input  [MASTERS-1:0][  XLEN  -1:0] mst_pwdata,
  output [MASTERS-1:0][  XLEN  -1:0] mst_prdata,
  input  [MASTERS-1:0]               mst_pwrite,
  input  [MASTERS-1:0][XLEN/8  -1:0] mst_pstrb,
  input  [MASTERS-1:0][         2:0] mst_pprot,
  output [MASTERS-1:0]               mst_pready,
  output [MASTERS-1:0]               mst_pslverr,

  // Slave Ports; APB Slaves connect to these
  input [SLAVES-1:0][PLEN-1:0] slv_addr_mask,
  input [SLAVES-1:0][PLEN-1:0] slv_addr_base,

  // APB selection, access controls and data.
  output [SLAVES-1:0]               slv_psel,
  output [SLAVES-1:0]               slv_penable,
  output [SLAVES-1:0][  PLEN  -1:0] slv_paddr,
  output [SLAVES-1:0][  XLEN  -1:0] slv_pwdata,
  input  [SLAVES-1:0][  XLEN  -1:0] slv_prdata,
  output [SLAVES-1:0]               slv_pwrite,
  output [SLAVES-1:0][XLEN/8  -1:0] slv_pstrb,
  output [SLAVES-1:0][         2:0] slv_pprot,
  input  [SLAVES-1:0]               slv_pready,
  input  [SLAVES-1:0]               slv_pslverr
);

  // Requests and priority information indexed by master.
  logic [MASTERS-1:0][        2:0]           from_mst_priority;
  logic [MASTERS-1:0][SLAVES -1:0]           from_mst_psel;
  logic [MASTERS-1:0]                        from_mst_penable;
  logic [MASTERS-1:0][   PLEN-1:0]           from_mst_paddr;
  logic [MASTERS-1:0][   XLEN-1:0]           from_mst_pwdata;
  logic [MASTERS-1:0][SLAVES -1:0][XLEN-1:0] to_mst_prdata;
  logic [MASTERS-1:0]                        from_mst_pwrite;
  logic [MASTERS-1:0][ XLEN/8-1:0]           from_mst_pstrb;
  logic [MASTERS-1:0][        2:0]           from_mst_pprot;
  logic [MASTERS-1:0]                        from_mst_can_switch;
  logic [MASTERS-1:0][SLAVES -1:0]           to_mst_pready;
  logic [MASTERS-1:0][SLAVES -1:0]           to_mst_pslverr;
  logic [MASTERS-1:0][SLAVES -1:0]           to_mst_grant;

  // Requests presented to each slave in master order.
  logic [SLAVES -1:0][MASTERS-1:0][       2:0] to_slv_priority;
  logic [SLAVES -1:0][MASTERS-1:0]             to_slv_psel;
  logic [SLAVES -1:0][MASTERS-1:0]             to_slv_penable;
  logic [SLAVES -1:0][MASTERS-1:0][  PLEN-1:0] to_slv_paddr;
  logic [SLAVES -1:0][MASTERS-1:0][  XLEN-1:0] to_slv_pwdata;
  logic [SLAVES -1:0][   XLEN-1:0]             from_slv_prdata;
  logic [SLAVES -1:0][MASTERS-1:0]             to_slv_pwrite;
  logic [SLAVES -1:0][MASTERS-1:0][XLEN/8-1:0] to_slv_pstrb;
  logic [SLAVES -1:0][MASTERS-1:0][       2:0] to_slv_pprot;
  logic [SLAVES -1:0][MASTERS-1:0]             to_slv_can_switch;
  logic [SLAVES -1:0]                          from_slv_pready;
  logic [SLAVES -1:0]                          from_slv_pslverr;
  logic [SLAVES -1:0][MASTERS-1:0]             from_slv_grant;

  // Elaboration indices for the replicated bus connections.
  genvar master_index;
  genvar slave_index;

  generate
    // Replicate the request decoder for each master.
    for (master_index = 0; master_index < MASTERS; master_index = master_index + 1) begin : gen_master_ports
      // Decode requests and select a response for this master.
      peripheral_msi_master_port_apb4 #(
        .PLEN   (PLEN),
        .XLEN   (XLEN),
        .MASTERS(MASTERS),
        .SLAVES (SLAVES)
      ) u_master_port (
        .preset_n(preset_n),
        .pclk    (pclk),

        .mst_priority(mst_priority[master_index]),
        .mst_psel    (mst_psel[master_index]),
        .mst_penable (mst_penable[master_index]),
        .mst_paddr   (mst_paddr[master_index]),
        .mst_pwdata  (mst_pwdata[master_index]),
        .mst_prdata  (mst_prdata[master_index]),
        .mst_pwrite  (mst_pwrite[master_index]),
        .mst_pstrb   (mst_pstrb[master_index]),
        .mst_pprot   (mst_pprot[master_index]),
        .mst_pready  (mst_pready[master_index]),
        .mst_pslverr (mst_pslverr[master_index]),

        .slv_paddr_mask(slv_addr_mask),
        .slv_paddr_base(slv_addr_base),
        .slv_priority  (from_mst_priority[master_index]),
        .slv_psel      (from_mst_psel[master_index]),
        .slv_penable   (from_mst_penable[master_index]),
        .slv_paddr     (from_mst_paddr[master_index]),
        .slv_pwdata    (from_mst_pwdata[master_index]),
        .slv_prdata    (to_mst_prdata[master_index]),
        .slv_pwrite    (from_mst_pwrite[master_index]),
        .slv_pstrb     (from_mst_pstrb[master_index]),
        .slv_pprot     (from_mst_pprot[master_index]),
        .slv_pready    (to_mst_pready[master_index]),
        .slv_pslverr   (to_mst_pslverr[master_index]),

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
        assign to_slv_psel[slave_index][master_index]       = from_mst_psel[master_index][slave_index];
        assign to_slv_penable[slave_index][master_index]    = from_mst_penable[master_index];
        assign to_slv_paddr[slave_index][master_index]      = from_mst_paddr[master_index];
        assign to_slv_pwdata[slave_index][master_index]     = from_mst_pwdata[master_index];
        assign to_slv_pwrite[slave_index][master_index]     = from_mst_pwrite[master_index];
        assign to_slv_pstrb[slave_index][master_index]      = from_mst_pstrb[master_index];
        assign to_slv_pprot[slave_index][master_index]      = from_mst_pprot[master_index];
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
        assign to_mst_grant[master_index][slave_index]   = from_slv_grant[slave_index][master_index];
        assign to_mst_prdata[master_index][slave_index]  = from_slv_prdata[slave_index];
        assign to_mst_pready[master_index][slave_index]  = from_slv_pready[slave_index];
        assign to_mst_pslverr[master_index][slave_index] = from_slv_pslverr[slave_index];
      end
    end
  endgenerate

  generate
    // Replicate the arbiter for each slave.
    for (slave_index = 0; slave_index < SLAVES; slave_index = slave_index + 1) begin : gen_slave_ports
      // Arbitrate among masters requesting this target.
      peripheral_msi_slave_port_apb4 #(
        .PLEN   (PLEN),
        .XLEN   (XLEN),
        .MASTERS(MASTERS),
        .SLAVES (SLAVES)
      ) u_slave_port (
        .preset_n(preset_n),
        .pclk    (pclk),

        .mst_priority(to_slv_priority[slave_index]),
        .mst_psel    (to_slv_psel[slave_index]),
        .mst_penable (to_slv_penable[slave_index]),
        .mst_paddr   (to_slv_paddr[slave_index]),
        .mst_pwdata  (to_slv_pwdata[slave_index]),
        .mst_prdata  (from_slv_prdata[slave_index]),
        .mst_pwrite  (to_slv_pwrite[slave_index]),
        .mst_pstrb   (to_slv_pstrb[slave_index]),
        .mst_pprot   (to_slv_pprot[slave_index]),
        .mst_pready  (from_slv_pready[slave_index]),
        .mst_pslverr (from_slv_pslverr[slave_index]),

        .slv_psel   (slv_psel[slave_index]),
        .slv_penable(slv_penable[slave_index]),
        .slv_paddr  (slv_paddr[slave_index]),
        .slv_pwdata (slv_pwdata[slave_index]),
        .slv_prdata (slv_prdata[slave_index]),
        .slv_pwrite (slv_pwrite[slave_index]),
        .slv_pstrb  (slv_pstrb[slave_index]),
        .slv_pprot  (slv_pprot[slave_index]),
        .slv_pready (slv_pready[slave_index]),
        .slv_pslverr(slv_pslverr[slave_index]),

        .can_switch    (to_slv_can_switch[slave_index]),
        .granted_master(from_slv_grant[slave_index])
      );
    end
  endgenerate

endmodule
