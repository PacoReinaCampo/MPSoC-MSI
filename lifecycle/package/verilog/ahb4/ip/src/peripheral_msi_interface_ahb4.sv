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

// Route AHB4 transactions between multiple masters and slaves.
module peripheral_msi_interface_ahb4 #(
  // Bus geometry and configuration parameters.
  parameter PLEN    = 64,
  parameter XLEN    = 64,
  parameter MASTERS = 5,   // number of AHB Masters
  parameter SLAVES  = 5    // number of AHB slaves
) (
  // Bus clock and active-low reset.
  input hreset_n,
  input hclk,

  // Master Ports; AHB masters connect to these
  // thus these are actually AHB Slave Interfaces
  input [MASTERS-1:0][2:0] mst_priority,

  // AHB address, data and transfer handshakes.
  input  [MASTERS-1:0]           mst_hsel,
  input  [MASTERS-1:0][PLEN-1:0] mst_haddr,
  input  [MASTERS-1:0][XLEN-1:0] mst_hwdata,
  output [MASTERS-1:0][XLEN-1:0] mst_hrdata,
  input  [MASTERS-1:0]           mst_hwrite,
  input  [MASTERS-1:0][     2:0] mst_hsize,
  input  [MASTERS-1:0][     2:0] mst_hburst,
  input  [MASTERS-1:0][     3:0] mst_hprot,
  input  [MASTERS-1:0][     1:0] mst_htrans,
  input  [MASTERS-1:0]           mst_hmastlock,
  output [MASTERS-1:0]           mst_hreadyout,
  input  [MASTERS-1:0]           mst_hready,
  output [MASTERS-1:0]           mst_hresp,

  // Slave Ports; AHB Slaves connect to these
  //  thus these are actually AHB Master Interfaces
  input [SLAVES-1:0][PLEN-1:0] slv_addr_mask,
  input [SLAVES-1:0][PLEN-1:0] slv_addr_base,

  // AHB address, data and transfer handshakes.
  output [SLAVES-1:0]           slv_hsel,
  output [SLAVES-1:0][PLEN-1:0] slv_haddr,
  output [SLAVES-1:0][XLEN-1:0] slv_hwdata,
  input  [SLAVES-1:0][XLEN-1:0] slv_hrdata,
  output [SLAVES-1:0]           slv_hwrite,
  output [SLAVES-1:0][     2:0] slv_hsize,
  output [SLAVES-1:0][     2:0] slv_hburst,
  output [SLAVES-1:0][     3:0] slv_hprot,
  output [SLAVES-1:0][     1:0] slv_htrans,
  output [SLAVES-1:0]           slv_hmastlock,
  output [SLAVES-1:0]           slv_hreadyout,  // HREADYOUT to slave-decoder; generates HREADY to all connected slaves
  input  [SLAVES-1:0]           slv_hready,     // combinatorial HREADY from all connected slaves
  input  [SLAVES-1:0]           slv_hresp
);

  // Requests and priority information indexed by master.
  logic [MASTERS-1:0][        2:0]           from_mst_priority;
  logic [MASTERS-1:0][SLAVES -1:0]           from_mst_hsel;
  logic [MASTERS-1:0][   PLEN-1:0]           from_mst_haddr;
  logic [MASTERS-1:0][   XLEN-1:0]           from_mst_hwdata;
  logic [MASTERS-1:0][SLAVES -1:0][XLEN-1:0] to_mst_hrdata;
  logic [MASTERS-1:0]                        from_mst_hwrite;
  logic [MASTERS-1:0][        2:0]           from_mst_hsize;
  logic [MASTERS-1:0][        2:0]           from_mst_hburst;
  logic [MASTERS-1:0][        3:0]           from_mst_hprot;
  logic [MASTERS-1:0][        1:0]           from_mst_htrans;
  logic [MASTERS-1:0]                        from_mst_hmastlock;
  logic [MASTERS-1:0]                        from_mst_hreadyout;
  logic [MASTERS-1:0]                        from_mst_can_switch;
  logic [MASTERS-1:0][SLAVES -1:0]           to_mst_hready;
  logic [MASTERS-1:0][SLAVES -1:0]           to_mst_hresp;
  logic [MASTERS-1:0][SLAVES -1:0]           to_mst_grant;

  // Requests presented to each slave in master order.
  logic [SLAVES -1:0][MASTERS-1:0][     2:0] to_slv_priority;
  logic [SLAVES -1:0][MASTERS-1:0]           to_slv_hsel;
  logic [SLAVES -1:0][MASTERS-1:0][PLEN-1:0] to_slv_haddr;
  logic [SLAVES -1:0][MASTERS-1:0][XLEN-1:0] to_slv_hwdata;
  logic [SLAVES -1:0][   XLEN-1:0]           from_slv_hrdata;
  logic [SLAVES -1:0][MASTERS-1:0]           to_slv_hwrite;
  logic [SLAVES -1:0][MASTERS-1:0][     2:0] to_slv_hsize;
  logic [SLAVES -1:0][MASTERS-1:0][     2:0] to_slv_hburst;
  logic [SLAVES -1:0][MASTERS-1:0][     3:0] to_slv_hprot;
  logic [SLAVES -1:0][MASTERS-1:0][     1:0] to_slv_htrans;
  logic [SLAVES -1:0][MASTERS-1:0]           to_slv_hmastlock;
  logic [SLAVES -1:0][MASTERS-1:0]           to_slv_hready;
  logic [SLAVES -1:0][MASTERS-1:0]           to_slv_can_switch;
  logic [SLAVES -1:0]                        from_slv_hreadyout;
  logic [SLAVES -1:0]                        from_slv_hresp;
  logic [SLAVES -1:0][MASTERS-1:0]           from_slv_grant;

  // Elaboration indices for the replicated bus connections.
  genvar master_index;
  genvar slave_index;

  generate
    // Replicate the request decoder for each master.
    for (master_index = 0; master_index < MASTERS; master_index = master_index + 1) begin : gen_master_ports
      // Decode requests and select a response for this master.
      peripheral_msi_master_port_ahb4 #(
        .PLEN   (PLEN),
        .XLEN   (XLEN),
        .MASTERS(MASTERS),
        .SLAVES (SLAVES)
      ) u_master_port (
        .hreset_n(hreset_n),
        .hclk    (hclk),

        // AHB Slave Interfaces (receive data from AHB Masters)
        // AHB Masters connect to these ports
        .mst_priority (mst_priority[master_index]),
        .mst_hsel     (mst_hsel[master_index]),
        .mst_haddr    (mst_haddr[master_index]),
        .mst_hwdata   (mst_hwdata[master_index]),
        .mst_hrdata   (mst_hrdata[master_index]),
        .mst_hwrite   (mst_hwrite[master_index]),
        .mst_hsize    (mst_hsize[master_index]),
        .mst_hburst   (mst_hburst[master_index]),
        .mst_hprot    (mst_hprot[master_index]),
        .mst_htrans   (mst_htrans[master_index]),
        .mst_hmastlock(mst_hmastlock[master_index]),
        .mst_hreadyout(mst_hreadyout[master_index]),
        .mst_hready   (mst_hready[master_index]),
        .mst_hresp    (mst_hresp[master_index]),

        // AHB Master Interfaces (send data to AHB slaves)
        // AHB Slaves connect to these ports
        .slv_haddr_mask(slv_addr_mask),
        .slv_haddr_base(slv_addr_base),
        .slv_priority  (from_mst_priority[master_index]),
        .slv_hsel      (from_mst_hsel[master_index]),
        .slv_haddr     (from_mst_haddr[master_index]),
        .slv_hwdata    (from_mst_hwdata[master_index]),
        .slv_hrdata    (to_mst_hrdata[master_index]),
        .slv_hwrite    (from_mst_hwrite[master_index]),
        .slv_hsize     (from_mst_hsize[master_index]),
        .slv_hburst    (from_mst_hburst[master_index]),
        .slv_hprot     (from_mst_hprot[master_index]),
        .slv_htrans    (from_mst_htrans[master_index]),
        .slv_hmastlock (from_mst_hmastlock[master_index]),
        .slv_hready    (to_mst_hready[master_index]),
        .slv_hreadyout (from_mst_hreadyout[master_index]),
        .slv_hresp     (to_mst_hresp[master_index]),

        .can_switch    (from_mst_can_switch[master_index]),
        .master_granted(to_mst_grant[master_index])
      );
    end
  endgenerate

  // Fan each master request out to the addressed slave ports.
  generate
    // Select the slave dimension of the routing matrix.
    for (slave_index = 0; slave_index < SLAVES; slave_index = slave_index + 1) begin : gen_slave
      // Select the master dimension of the routing matrix.
      for (master_index = 0; master_index < MASTERS; master_index = master_index + 1) begin : gen_master
        assign to_slv_priority[slave_index][master_index] = from_mst_priority[master_index];
        assign to_slv_hsel[slave_index][master_index] = from_mst_hsel[master_index][slave_index];
        assign to_slv_haddr[slave_index][master_index] = from_mst_haddr[master_index];
        assign to_slv_hwdata[slave_index][master_index] = from_mst_hwdata[master_index];
        assign to_slv_hwrite[slave_index][master_index] = from_mst_hwrite[master_index];
        assign to_slv_hsize[slave_index][master_index] = from_mst_hsize[master_index];
        assign to_slv_hburst[slave_index][master_index] = from_mst_hburst[master_index];
        assign to_slv_hprot[slave_index][master_index] = from_mst_hprot[master_index];
        assign to_slv_htrans[slave_index][master_index] = from_mst_htrans[master_index];
        assign to_slv_hmastlock[slave_index][master_index] = from_mst_hmastlock[master_index];
        assign to_slv_hready[slave_index][master_index] =
          from_mst_hreadyout[master_index];  // feed Masters's HREADY signal to slave port
        assign to_slv_can_switch[slave_index][master_index] = from_mst_can_switch[master_index];
      end
    end
  endgenerate

  // Route slave responses and grants back to each master.
  generate
    // Select the master dimension of the routing matrix.
    for (master_index = 0; master_index < MASTERS; master_index = master_index + 1) begin : gen_master
      // Select the slave dimension of the routing matrix.
      for (slave_index = 0; slave_index < SLAVES; slave_index = slave_index + 1) begin : gen_slave
        assign to_mst_grant[master_index][slave_index]  = from_slv_grant[slave_index][master_index];
        assign to_mst_hrdata[master_index][slave_index] = from_slv_hrdata[slave_index];
        assign to_mst_hready[master_index][slave_index] = from_slv_hreadyout[slave_index];
        assign to_mst_hresp[master_index][slave_index]  = from_slv_hresp[slave_index];
      end
    end
  endgenerate

  generate
    // Replicate the arbiter for each slave.
    for (slave_index = 0; slave_index < SLAVES; slave_index = slave_index + 1) begin : gen_slave_ports
      // Arbitrate among masters requesting this target.
      peripheral_msi_slave_port_ahb4 #(
        .PLEN   (PLEN),
        .XLEN   (XLEN),
        .MASTERS(MASTERS),
        .SLAVES (SLAVES)
      ) u_slave_port (
        .hreset_n(hreset_n),
        .hclk    (hclk),

        // AHB Slave Interfaces (receive data from AHB Masters)
        // AHB Masters connect to these ports
        .mst_priority (to_slv_priority[slave_index]),
        .mst_hsel     (to_slv_hsel[slave_index]),
        .mst_haddr    (to_slv_haddr[slave_index]),
        .mst_hwdata   (to_slv_hwdata[slave_index]),
        .mst_hrdata   (from_slv_hrdata[slave_index]),
        .mst_hwrite   (to_slv_hwrite[slave_index]),
        .mst_hsize    (to_slv_hsize[slave_index]),
        .mst_hburst   (to_slv_hburst[slave_index]),
        .mst_hprot    (to_slv_hprot[slave_index]),
        .mst_htrans   (to_slv_htrans[slave_index]),
        .mst_hmastlock(to_slv_hmastlock[slave_index]),
        .mst_hready   (to_slv_hready[slave_index]),
        .mst_hreadyout(from_slv_hreadyout[slave_index]),
        .mst_hresp    (from_slv_hresp[slave_index]),

        // AHB Master Interfaces (send data to AHB slaves)
        // AHB Slaves connect to these ports
        .slv_hsel     (slv_hsel[slave_index]),
        .slv_haddr    (slv_haddr[slave_index]),
        .slv_hwdata   (slv_hwdata[slave_index]),
        .slv_hrdata   (slv_hrdata[slave_index]),
        .slv_hwrite   (slv_hwrite[slave_index]),
        .slv_hsize    (slv_hsize[slave_index]),
        .slv_hburst   (slv_hburst[slave_index]),
        .slv_hprot    (slv_hprot[slave_index]),
        .slv_htrans   (slv_htrans[slave_index]),
        .slv_hmastlock(slv_hmastlock[slave_index]),
        .slv_hreadyout(slv_hreadyout[slave_index]),
        .slv_hready   (slv_hready[slave_index]),
        .slv_hresp    (slv_hresp[slave_index]),

        // Internal signals
        .can_switch    (to_slv_can_switch[slave_index]),
        .granted_master(from_slv_grant[slave_index])
      );
    end
  endgenerate
endmodule
