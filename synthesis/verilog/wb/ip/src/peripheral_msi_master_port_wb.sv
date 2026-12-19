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

module peripheral_msi_master_port_wb #(
  parameter PLEN    = 32,
  parameter XLEN    = 32,
  parameter MASTERS = 5,
  parameter SLAVES  = 5
) (
  // Common signals
  input wb_rst_i,
  input wb_clk_i,

  // WB Slave Interface (connects to WB Master)
  input  [       2:0] mst_priority,
  input  [  PLEN-1:0] mst_adr_i,
  input  [  XLEN-1:0] mst_dat_i,
  output [  XLEN-1:0] mst_dat_o,
  input  [XLEN/8-1:0] mst_sel_i,
  input               mst_we_i,
  input               mst_cyc_i,
  input               mst_stb_i,
  input  [       2:0] mst_cti_i,
  input  [       1:0] mst_bte_i,
  output              mst_ack_o,
  output              mst_err_o,
  output              mst_rty_o,

  // WB Master Interfaces (connect to WB Slave Ports)
  input  [SLAVES-1:0][  PLEN-1:0] slv_addr_mask,
  input  [SLAVES-1:0][  PLEN-1:0] slv_addr_base,
  output [SLAVES-1:0]             slv_cyc,
  output                          slv_stb,
  output [  PLEN-1:0]             slv_adr,
  output [  XLEN-1:0]             slv_dat_o,
  input  [SLAVES-1:0][  XLEN-1:0] slv_dat_i,
  output [XLEN/8-1:0]             slv_sel,
  output                          slv_we,
  output [       2:0]             slv_cti,
  output [       1:0]             slv_bte,
  input  [SLAVES-1:0]             slv_ack,
  input  [SLAVES-1:0]             slv_err,
  input  [SLAVES-1:0]             slv_rty,

  // Internal signals
  output              can_switch,
  output [       2:0] slv_priority,
  input  [SLAVES-1:0] master_granted
);

  //////////////////////////////////////////////////////////////////////////////
  // Constants
  //////////////////////////////////////////////////////////////////////////////

  import peripheral_wb_pkg::*;

  localparam SLAVES_BITS = SLAVES > 1 ? $clog2(SLAVES) : 1;

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  logic [SLAVES     -1:0] addr_match;
  logic                   any_match;
  logic                   is_granted;
  logic                   err_rsp;
  logic [SLAVES_BITS-1:0] slave_sel;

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
    for (s = 0; s < SLAVES; s = s + 1) begin : gen_slv_cyc
      assign addr_match[s] = ((mst_adr_i & slv_addr_mask[s]) == (slv_addr_base[s] & slv_addr_mask[s]));
      assign slv_cyc[s]    = mst_cyc_i & addr_match[s];
    end
  endgenerate

  assign any_match  = |addr_match;
  assign is_granted = |(slv_cyc & master_granted);
  assign slave_sel  = onehot2int(slv_cyc);

  // Synchronous decode-error response when no slave matches the address
  always_ff @(posedge wb_clk_i or posedge wb_rst_i) begin
    if (wb_rst_i) begin
      err_rsp <= 1'b0;
    end else if (mst_cyc_i && mst_stb_i && !any_match && !err_rsp) begin
      err_rsp <= 1'b1;
    end else begin
      err_rsp <= 1'b0;
    end
  end

  assign can_switch   = !is_granted || !mst_cyc_i ||
                        (mst_stb_i && wb_is_last(mst_cti_i) && (slv_ack[slave_sel] || slv_err[slave_sel] || slv_rty[slave_sel]));

  // Outgoing signals to slave ports
  assign slv_stb      = mst_stb_i & is_granted;
  assign slv_adr      = mst_adr_i;
  assign slv_dat_o    = mst_dat_i;
  assign slv_sel      = mst_sel_i;
  assign slv_we       = mst_we_i;
  assign slv_cti      = mst_cti_i;
  assign slv_bte      = mst_bte_i;
  assign slv_priority = mst_priority;

  // Incoming response to master
  assign mst_dat_o    = (is_granted && any_match) ? slv_dat_i[slave_sel] : '0;
  assign mst_ack_o    = is_granted & any_match & slv_ack[slave_sel];
  assign mst_err_o    = !any_match ? err_rsp : (is_granted & slv_err[slave_sel]);
  assign mst_rty_o    = is_granted & any_match & slv_rty[slave_sel];

endmodule
