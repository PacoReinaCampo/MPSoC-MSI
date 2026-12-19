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
//              Master Slave Interface                                        //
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

module peripheral_msi_interface_wb #(
  parameter PLEN    = 32,
  parameter XLEN    = 32,
  parameter MASTERS = 5,  // number of WB masters
  parameter SLAVES  = 5   // number of WB slaves
) (
  // Common signals
  input wb_rst_i,
  input wb_clk_i,

  // Master Ports (connect to WB Masters)
  input  [MASTERS-1:0][       2:0] mst_priority,
  input  [MASTERS-1:0][  PLEN-1:0] mst_adr_i,
  input  [MASTERS-1:0][  XLEN-1:0] mst_dat_i,
  output [MASTERS-1:0][  XLEN-1:0] mst_dat_o,
  input  [MASTERS-1:0][XLEN/8-1:0] mst_sel_i,
  input  [MASTERS-1:0]             mst_we_i,
  input  [MASTERS-1:0]             mst_cyc_i,
  input  [MASTERS-1:0]             mst_stb_i,
  input  [MASTERS-1:0][       2:0] mst_cti_i,
  input  [MASTERS-1:0][       1:0] mst_bte_i,
  output [MASTERS-1:0]             mst_ack_o,
  output [MASTERS-1:0]             mst_err_o,
  output [MASTERS-1:0]             mst_rty_o,

  // Slave Ports (connect to WB Slaves)
  input  [SLAVES-1:0][  PLEN-1:0] slv_addr_mask,
  input  [SLAVES-1:0][  PLEN-1:0] slv_addr_base,
  output [SLAVES-1:0][  PLEN-1:0] slv_adr_o,
  output [SLAVES-1:0][  XLEN-1:0] slv_dat_o,
  input  [SLAVES-1:0][  XLEN-1:0] slv_dat_i,
  output [SLAVES-1:0][XLEN/8-1:0] slv_sel_o,
  output [SLAVES-1:0]             slv_we_o,
  output [SLAVES-1:0]             slv_cyc_o,
  output [SLAVES-1:0]             slv_stb_o,
  output [SLAVES-1:0][       2:0] slv_cti_o,
  output [SLAVES-1:0][       1:0] slv_bte_o,
  input  [SLAVES-1:0]             slv_ack_i,
  input  [SLAVES-1:0]             slv_err_i,
  input  [SLAVES-1:0]             slv_rty_i
);

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  // From Master Port
  logic [MASTERS-1:0][       2:0] from_mst_priority;
  logic [MASTERS-1:0][SLAVES-1:0] from_mst_cyc;
  logic [MASTERS-1:0]             from_mst_stb;
  logic [MASTERS-1:0][  PLEN-1:0] from_mst_adr;
  logic [MASTERS-1:0][  XLEN-1:0] from_mst_dat;
  logic [MASTERS-1:0][XLEN/8-1:0] from_mst_sel;
  logic [MASTERS-1:0]             from_mst_we;
  logic [MASTERS-1:0][       2:0] from_mst_cti;
  logic [MASTERS-1:0][       1:0] from_mst_bte;
  logic [MASTERS-1:0]             from_mst_can_switch;

  // To Master Port
  logic [MASTERS-1:0][SLAVES-1:0] to_mst_master_granted;

  // From Slave Port
  logic [SLAVES-1:0][   XLEN-1:0] from_slv_dat;
  logic [SLAVES-1:0]              from_slv_ack;
  logic [SLAVES-1:0]              from_slv_err;
  logic [SLAVES-1:0]              from_slv_rty;
  logic [SLAVES-1:0][MASTERS-1:0] from_slv_granted_master;

  // To Slave Port
  logic [SLAVES-1:0][MASTERS-1:0] to_slv_cyc;

  genvar m, s;

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  // Hookup Master Ports
  generate
    for (m = 0; m < MASTERS; m = m + 1) begin : gen_master_ports
      peripheral_msi_master_port_wb #(
        .PLEN   (PLEN),
        .XLEN   (XLEN),
        .MASTERS(MASTERS),
        .SLAVES (SLAVES)
      ) master_port (
        .wb_rst_i(wb_rst_i),
        .wb_clk_i(wb_clk_i),

        // WB Master connections
        .mst_priority(mst_priority[m]),
        .mst_adr_i   (mst_adr_i   [m]),
        .mst_dat_i   (mst_dat_i   [m]),
        .mst_dat_o   (mst_dat_o   [m]),
        .mst_sel_i   (mst_sel_i   [m]),
        .mst_we_i    (mst_we_i    [m]),
        .mst_cyc_i   (mst_cyc_i   [m]),
        .mst_stb_i   (mst_stb_i   [m]),
        .mst_cti_i   (mst_cti_i   [m]),
        .mst_bte_i   (mst_bte_i   [m]),
        .mst_ack_o   (mst_ack_o   [m]),
        .mst_err_o   (mst_err_o   [m]),
        .mst_rty_o   (mst_rty_o   [m]),

        // WB Slave Port connections
        .slv_addr_mask(slv_addr_mask),
        .slv_addr_base(slv_addr_base),
        .slv_cyc      (from_mst_cyc[m]),
        .slv_stb      (from_mst_stb[m]),
        .slv_adr      (from_mst_adr[m]),
        .slv_dat_o    (from_mst_dat[m]),
        .slv_dat_i    (from_slv_dat),
        .slv_sel      (from_mst_sel[m]),
        .slv_we       (from_mst_we [m]),
        .slv_cti      (from_mst_cti[m]),
        .slv_bte      (from_mst_bte[m]),
        .slv_ack      (from_slv_ack),
        .slv_err      (from_slv_err),
        .slv_rty      (from_slv_rty),

        // Internal signals
        .can_switch    (from_mst_can_switch  [m]),
        .slv_priority  (from_mst_priority    [m]),
        .master_granted(to_mst_master_granted[m])
      );

      for (s = 0; s < SLAVES; s = s + 1) begin : gen_master_granted
        assign to_mst_master_granted[m][s] = from_slv_granted_master[s][m];
      end
    end
  endgenerate

  // Hookup Slave Ports
  generate
    for (s = 0; s < SLAVES; s = s + 1) begin : gen_slave_ports
      for (m = 0; m < MASTERS; m = m + 1) begin : gen_slv_cyc
        assign to_slv_cyc[s][m] = from_mst_cyc[m][s];
      end

      peripheral_msi_slave_port_wb #(
        .PLEN   (PLEN),
        .XLEN   (XLEN),
        .MASTERS(MASTERS),
        .SLAVES (SLAVES)
      ) slave_port (
        .wb_rst_i(wb_rst_i),
        .wb_clk_i(wb_clk_i),

        // WB Master Port connections
        .mst_priority(from_mst_priority),
        .mst_cyc     (to_slv_cyc[s]),
        .mst_stb     (from_mst_stb),
        .mst_adr     (from_mst_adr),
        .mst_dat_i   (from_mst_dat),
        .mst_dat_o   (from_slv_dat[s]),
        .mst_sel     (from_mst_sel),
        .mst_we      (from_mst_we),
        .mst_cti     (from_mst_cti),
        .mst_bte     (from_mst_bte),
        .mst_ack     (from_slv_ack[s]),
        .mst_err     (from_slv_err[s]),
        .mst_rty     (from_slv_rty[s]),

        // WB Slave connections
        .slv_adr_o(slv_adr_o[s]),
        .slv_dat_o(slv_dat_o[s]),
        .slv_dat_i(slv_dat_i[s]),
        .slv_sel_o(slv_sel_o[s]),
        .slv_we_o (slv_we_o [s]),
        .slv_cyc_o(slv_cyc_o[s]),
        .slv_stb_o(slv_stb_o[s]),
        .slv_cti_o(slv_cti_o[s]),
        .slv_bte_o(slv_bte_o[s]),
        .slv_ack_i(slv_ack_i[s]),
        .slv_err_i(slv_err_i[s]),
        .slv_rty_i(slv_rty_i[s]),

        // Internal signals
        .can_switch    (from_mst_can_switch),
        .granted_master(from_slv_granted_master[s])
      );
    end
  endgenerate

endmodule
