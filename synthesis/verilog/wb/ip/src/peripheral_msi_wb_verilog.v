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
//              Peripheral-MSI for MPSoC                                      //
//              Network on Chip for MPSoC                                     //
//              Wishbone Bus Interface                                        //
//                                                                            //
////////////////////////////////////////////////////////////////////////////////
// Copyright (c) 2018-2026 by the author(s)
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

module peripheral_msi_wb_verilog (
  // Common and peripheral signals
  input  wire         wb_rst_i,
  input  wire         wb_clk_i,
  input  wire [ 14:0] mst_priority,
  input  wire [159:0] slv_addr_mask,
  input  wire [159:0] slv_addr_base,

  // Wishbone master interface 0
  output wire [ 31:0] m00_wb_adr,
  output wire [ 31:0] m00_wb_dat_mosi,
  input  wire [ 31:0] m00_wb_dat_miso,
  output wire [  3:0] m00_wb_sel,
  output wire         m00_wb_we,
  output wire         m00_wb_cyc,
  output wire         m00_wb_stb,
  output wire [  2:0] m00_wb_cti,
  output wire [  1:0] m00_wb_bte,
  input  wire         m00_wb_ack,
  input  wire         m00_wb_err,
  input  wire         m00_wb_rty,

  // Wishbone master interface 1
  output wire [ 31:0] m01_wb_adr,
  output wire [ 31:0] m01_wb_dat_mosi,
  input  wire [ 31:0] m01_wb_dat_miso,
  output wire [  3:0] m01_wb_sel,
  output wire         m01_wb_we,
  output wire         m01_wb_cyc,
  output wire         m01_wb_stb,
  output wire [  2:0] m01_wb_cti,
  output wire [  1:0] m01_wb_bte,
  input  wire         m01_wb_ack,
  input  wire         m01_wb_err,
  input  wire         m01_wb_rty,

  // Wishbone master interface 2
  output wire [ 31:0] m02_wb_adr,
  output wire [ 31:0] m02_wb_dat_mosi,
  input  wire [ 31:0] m02_wb_dat_miso,
  output wire [  3:0] m02_wb_sel,
  output wire         m02_wb_we,
  output wire         m02_wb_cyc,
  output wire         m02_wb_stb,
  output wire [  2:0] m02_wb_cti,
  output wire [  1:0] m02_wb_bte,
  input  wire         m02_wb_ack,
  input  wire         m02_wb_err,
  input  wire         m02_wb_rty,

  // Wishbone master interface 3
  output wire [ 31:0] m03_wb_adr,
  output wire [ 31:0] m03_wb_dat_mosi,
  input  wire [ 31:0] m03_wb_dat_miso,
  output wire [  3:0] m03_wb_sel,
  output wire         m03_wb_we,
  output wire         m03_wb_cyc,
  output wire         m03_wb_stb,
  output wire [  2:0] m03_wb_cti,
  output wire [  1:0] m03_wb_bte,
  input  wire         m03_wb_ack,
  input  wire         m03_wb_err,
  input  wire         m03_wb_rty,

  // Wishbone master interface 4
  output wire [ 31:0] m04_wb_adr,
  output wire [ 31:0] m04_wb_dat_mosi,
  input  wire [ 31:0] m04_wb_dat_miso,
  output wire [  3:0] m04_wb_sel,
  output wire         m04_wb_we,
  output wire         m04_wb_cyc,
  output wire         m04_wb_stb,
  output wire [  2:0] m04_wb_cti,
  output wire [  1:0] m04_wb_bte,
  input  wire         m04_wb_ack,
  input  wire         m04_wb_err,
  input  wire         m04_wb_rty,

  // Wishbone slave interface 0
  input  wire [ 31:0] s00_wb_adr,
  input  wire [ 31:0] s00_wb_dat_mosi,
  output wire [ 31:0] s00_wb_dat_miso,
  input  wire [  3:0] s00_wb_sel,
  input  wire         s00_wb_we,
  input  wire         s00_wb_cyc,
  input  wire         s00_wb_stb,
  input  wire [  2:0] s00_wb_cti,
  input  wire [  1:0] s00_wb_bte,
  output wire         s00_wb_ack,
  output wire         s00_wb_err,
  output wire         s00_wb_rty,

  // Wishbone slave interface 1
  input  wire [ 31:0] s01_wb_adr,
  input  wire [ 31:0] s01_wb_dat_mosi,
  output wire [ 31:0] s01_wb_dat_miso,
  input  wire [  3:0] s01_wb_sel,
  input  wire         s01_wb_we,
  input  wire         s01_wb_cyc,
  input  wire         s01_wb_stb,
  input  wire [  2:0] s01_wb_cti,
  input  wire [  1:0] s01_wb_bte,
  output wire         s01_wb_ack,
  output wire         s01_wb_err,
  output wire         s01_wb_rty,

  // Wishbone slave interface 2
  input  wire [ 31:0] s02_wb_adr,
  input  wire [ 31:0] s02_wb_dat_mosi,
  output wire [ 31:0] s02_wb_dat_miso,
  input  wire [  3:0] s02_wb_sel,
  input  wire         s02_wb_we,
  input  wire         s02_wb_cyc,
  input  wire         s02_wb_stb,
  input  wire [  2:0] s02_wb_cti,
  input  wire [  1:0] s02_wb_bte,
  output wire         s02_wb_ack,
  output wire         s02_wb_err,
  output wire         s02_wb_rty,

  // Wishbone slave interface 3
  input  wire [ 31:0] s03_wb_adr,
  input  wire [ 31:0] s03_wb_dat_mosi,
  output wire [ 31:0] s03_wb_dat_miso,
  input  wire [  3:0] s03_wb_sel,
  input  wire         s03_wb_we,
  input  wire         s03_wb_cyc,
  input  wire         s03_wb_stb,
  input  wire [  2:0] s03_wb_cti,
  input  wire [  1:0] s03_wb_bte,
  output wire         s03_wb_ack,
  output wire         s03_wb_err,
  output wire         s03_wb_rty,

  // Wishbone slave interface 4
  input  wire [ 31:0] s04_wb_adr,
  input  wire [ 31:0] s04_wb_dat_mosi,
  output wire [ 31:0] s04_wb_dat_miso,
  input  wire [  3:0] s04_wb_sel,
  input  wire         s04_wb_we,
  input  wire         s04_wb_cyc,
  input  wire         s04_wb_stb,
  input  wire [  2:0] s04_wb_cti,
  input  wire [  1:0] s04_wb_bte,
  output wire         s04_wb_ack,
  output wire         s04_wb_err,
  output wire         s04_wb_rty
);

  peripheral_msi_interface_wb u_peripheral (
    .wb_rst_i               (wb_rst_i),
    .wb_clk_i               (wb_clk_i),
    .mst_priority           (mst_priority),
    .mst_adr_i              ({s04_wb_adr, s03_wb_adr, s02_wb_adr, s01_wb_adr, s00_wb_adr}),
    .mst_dat_i              ({s04_wb_dat_mosi, s03_wb_dat_mosi, s02_wb_dat_mosi, s01_wb_dat_mosi, s00_wb_dat_mosi}),
    .mst_dat_o              ({s04_wb_dat_miso, s03_wb_dat_miso, s02_wb_dat_miso, s01_wb_dat_miso, s00_wb_dat_miso}),
    .mst_sel_i              ({s04_wb_sel, s03_wb_sel, s02_wb_sel, s01_wb_sel, s00_wb_sel}),
    .mst_we_i               ({s04_wb_we, s03_wb_we, s02_wb_we, s01_wb_we, s00_wb_we}),
    .mst_cyc_i              ({s04_wb_cyc, s03_wb_cyc, s02_wb_cyc, s01_wb_cyc, s00_wb_cyc}),
    .mst_stb_i              ({s04_wb_stb, s03_wb_stb, s02_wb_stb, s01_wb_stb, s00_wb_stb}),
    .mst_cti_i              ({s04_wb_cti, s03_wb_cti, s02_wb_cti, s01_wb_cti, s00_wb_cti}),
    .mst_bte_i              ({s04_wb_bte, s03_wb_bte, s02_wb_bte, s01_wb_bte, s00_wb_bte}),
    .mst_ack_o              ({s04_wb_ack, s03_wb_ack, s02_wb_ack, s01_wb_ack, s00_wb_ack}),
    .mst_err_o              ({s04_wb_err, s03_wb_err, s02_wb_err, s01_wb_err, s00_wb_err}),
    .mst_rty_o              ({s04_wb_rty, s03_wb_rty, s02_wb_rty, s01_wb_rty, s00_wb_rty}),
    .slv_addr_mask          (slv_addr_mask),
    .slv_addr_base          (slv_addr_base),
    .slv_adr_o              ({m04_wb_adr, m03_wb_adr, m02_wb_adr, m01_wb_adr, m00_wb_adr}),
    .slv_dat_o              ({m04_wb_dat_mosi, m03_wb_dat_mosi, m02_wb_dat_mosi, m01_wb_dat_mosi, m00_wb_dat_mosi}),
    .slv_dat_i              ({m04_wb_dat_miso, m03_wb_dat_miso, m02_wb_dat_miso, m01_wb_dat_miso, m00_wb_dat_miso}),
    .slv_sel_o              ({m04_wb_sel, m03_wb_sel, m02_wb_sel, m01_wb_sel, m00_wb_sel}),
    .slv_we_o               ({m04_wb_we, m03_wb_we, m02_wb_we, m01_wb_we, m00_wb_we}),
    .slv_cyc_o              ({m04_wb_cyc, m03_wb_cyc, m02_wb_cyc, m01_wb_cyc, m00_wb_cyc}),
    .slv_stb_o              ({m04_wb_stb, m03_wb_stb, m02_wb_stb, m01_wb_stb, m00_wb_stb}),
    .slv_cti_o              ({m04_wb_cti, m03_wb_cti, m02_wb_cti, m01_wb_cti, m00_wb_cti}),
    .slv_bte_o              ({m04_wb_bte, m03_wb_bte, m02_wb_bte, m01_wb_bte, m00_wb_bte}),
    .slv_ack_i              ({m04_wb_ack, m03_wb_ack, m02_wb_ack, m01_wb_ack, m00_wb_ack}),
    .slv_err_i              ({m04_wb_err, m03_wb_err, m02_wb_err, m01_wb_err, m00_wb_err}),
    .slv_rty_i              ({m04_wb_rty, m03_wb_rty, m02_wb_rty, m01_wb_rty, m00_wb_rty})
  );

endmodule
