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

module peripheral_msi_interface_bb #(
  parameter PLEN    = 32,
  parameter XLEN    = 32,
  parameter MASTERS = 5,
  parameter SLAVES  = 5
) (
  // Common signals
  input puc_rst,
  input mclk,

  // Master Ports; BackBone initiators connect to these
  input  [MASTERS-1:0][       2:0] mst_priority,
  input  [MASTERS-1:0][  PLEN-1:0] mst_per_addr,
  input  [MASTERS-1:0]             mst_per_en,
  input  [MASTERS-1:0][XLEN/8-1:0] mst_per_we,
  input  [MASTERS-1:0][  XLEN-1:0] mst_per_din,
  output [MASTERS-1:0][  XLEN-1:0] mst_per_dout,
  output [MASTERS-1:0]             mst_per_ready,
  output [MASTERS-1:0]             mst_per_error,

  // Slave Ports; BackBone targets connect to these
  input  [SLAVES-1:0][  PLEN-1:0] slv_addr_mask,
  input  [SLAVES-1:0][  PLEN-1:0] slv_addr_base,
  output [SLAVES-1:0][  PLEN-1:0] slv_per_addr,
  output [SLAVES-1:0]             slv_per_en,
  output [SLAVES-1:0][XLEN/8-1:0] slv_per_we,
  output [SLAVES-1:0][  XLEN-1:0] slv_per_din,
  input  [SLAVES-1:0][  XLEN-1:0] slv_per_dout
);

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  logic [MASTERS-1:0][        2:0]             frommstpriority;
  logic [MASTERS-1:0][SLAVES -1:0]             frommst_en;
  logic [MASTERS-1:0][   PLEN-1:0]             frommst_addr;
  logic [MASTERS-1:0][ XLEN/8-1:0]             frommst_we;
  logic [MASTERS-1:0][   XLEN-1:0]             frommst_din;
  logic [MASTERS-1:0][SLAVES -1:0][  XLEN-1:0] tomst_dout;
  logic [MASTERS-1:0]                          frommst_canswitch;
  logic [MASTERS-1:0][SLAVES -1:0]             tomstgrant;

  logic [SLAVES -1:0][MASTERS-1:0][       2:0] toslvpriority;
  logic [SLAVES -1:0][MASTERS-1:0]             toslv_en;
  logic [SLAVES -1:0][MASTERS-1:0][  PLEN-1:0] toslv_addr;
  logic [SLAVES -1:0][MASTERS-1:0][XLEN/8-1:0] toslv_we;
  logic [SLAVES -1:0][MASTERS-1:0][  XLEN-1:0] toslv_din;
  logic [SLAVES -1:0][   XLEN-1:0]             fromslv_dout;
  logic [SLAVES -1:0][MASTERS-1:0]             toslv_canswitch;
  logic [SLAVES -1:0][MASTERS-1:0]             fromslvgrant;

  genvar m, s;

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  generate
    for (m = 0; m < MASTERS; m = m + 1) begin : gen_master_ports
      peripheral_msi_master_port_bb #(
        .PLEN   (PLEN),
        .XLEN   (XLEN),
        .MASTERS(MASTERS),
        .SLAVES (SLAVES)
      ) master_port (
        .puc_rst      (puc_rst),
        .mclk         (mclk),
        .mst_priority (mst_priority[m]),
        .mst_per_addr (mst_per_addr[m]),
        .mst_per_en   (mst_per_en[m]),
        .mst_per_we   (mst_per_we[m]),
        .mst_per_din  (mst_per_din[m]),
        .mst_per_dout (mst_per_dout[m]),
        .mst_per_ready(mst_per_ready[m]),
        .mst_per_error(mst_per_error[m]),

        .slvADDRmask   (slv_addr_mask),
        .slvADDRbase   (slv_addr_base),
        .slvpriority   (frommstpriority[m]),
        .slv_per_en    (frommst_en[m]),
        .slv_per_addr  (frommst_addr[m]),
        .slv_per_we    (frommst_we[m]),
        .slv_per_din   (frommst_din[m]),
        .slv_per_dout  (tomst_dout[m]),
        .can_switch    (frommst_canswitch[m]),
        .master_granted(tomstgrant[m])
      );
    end
  endgenerate

  // Crossbar wire mangling: Master --> Slave
  generate
    for (s = 0; s < SLAVES; s = s + 1) begin : gen_m2s_slave
      for (m = 0; m < MASTERS; m = m + 1) begin : gen_m2s_master
        assign toslvpriority[s][m]   = frommstpriority[m];
        assign toslv_en[s][m]        = frommst_en[m][s];
        assign toslv_addr[s][m]      = frommst_addr[m];
        assign toslv_we[s][m]        = frommst_we[m];
        assign toslv_din[s][m]       = frommst_din[m];
        assign toslv_canswitch[s][m] = frommst_canswitch[m];
      end
    end
  endgenerate

  // Crossbar wire mangling: Slave --> Master
  generate
    for (m = 0; m < MASTERS; m = m + 1) begin : gen_s2m_master
      for (s = 0; s < SLAVES; s = s + 1) begin : gen_s2m_slave
        assign tomstgrant[m][s] = fromslvgrant[s][m];
        assign tomst_dout[m][s] = fromslv_dout[s];
      end
    end
  endgenerate

  generate
    for (s = 0; s < SLAVES; s = s + 1) begin : gen_slave_ports
      peripheral_msi_slave_port_bb #(
        .PLEN   (PLEN),
        .XLEN   (XLEN),
        .MASTERS(MASTERS),
        .SLAVES (SLAVES)
      ) slave_port (
        .puc_rst       (puc_rst),
        .mclk          (mclk),
        .mstpriority   (toslvpriority[s]),
        .mst_per_en    (toslv_en[s]),
        .mst_per_addr  (toslv_addr[s]),
        .mst_per_we    (toslv_we[s]),
        .mst_per_din   (toslv_din[s]),
        .mst_per_dout  (fromslv_dout[s]),
        .slv_per_en    (slv_per_en[s]),
        .slv_per_addr  (slv_per_addr[s]),
        .slv_per_we    (slv_per_we[s]),
        .slv_per_din   (slv_per_din[s]),
        .slv_per_dout  (slv_per_dout[s]),
        .can_switch    (toslv_canswitch[s]),
        .granted_master(fromslvgrant[s])
      );
    end
  endgenerate

endmodule
