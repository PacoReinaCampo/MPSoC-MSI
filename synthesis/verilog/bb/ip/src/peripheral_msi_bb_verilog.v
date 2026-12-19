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
//              BB Bus Interface                                              //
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

module peripheral_msi_bb_verilog (
  // Common and peripheral signals
  input  wire         puc_rst,
  input  wire         mclk,
  input  wire [ 14:0] mst_priority,
  input  wire [ 69:0] slv_addr_mask,
  input  wire [ 69:0] slv_addr_base,

  // BB master interface 0
  output wire [ 13:0] m00_bb_addr,
  output wire         m00_bb_en,
  output wire [  1:0] m00_bb_we,
  output wire [ 15:0] m00_bb_din,
  input  wire [ 15:0] m00_bb_dout,

  // BB master interface 1
  output wire [ 13:0] m01_bb_addr,
  output wire         m01_bb_en,
  output wire [  1:0] m01_bb_we,
  output wire [ 15:0] m01_bb_din,
  input  wire [ 15:0] m01_bb_dout,

  // BB master interface 2
  output wire [ 13:0] m02_bb_addr,
  output wire         m02_bb_en,
  output wire [  1:0] m02_bb_we,
  output wire [ 15:0] m02_bb_din,
  input  wire [ 15:0] m02_bb_dout,

  // BB master interface 3
  output wire [ 13:0] m03_bb_addr,
  output wire         m03_bb_en,
  output wire [  1:0] m03_bb_we,
  output wire [ 15:0] m03_bb_din,
  input  wire [ 15:0] m03_bb_dout,

  // BB master interface 4
  output wire [ 13:0] m04_bb_addr,
  output wire         m04_bb_en,
  output wire [  1:0] m04_bb_we,
  output wire [ 15:0] m04_bb_din,
  input  wire [ 15:0] m04_bb_dout,

  // BB slave interface 0
  input  wire [ 13:0] s00_bb_addr,
  input  wire         s00_bb_en,
  input  wire [  1:0] s00_bb_we,
  input  wire [ 15:0] s00_bb_din,
  output wire [ 15:0] s00_bb_dout,

  // BB slave interface 1
  input  wire [ 13:0] s01_bb_addr,
  input  wire         s01_bb_en,
  input  wire [  1:0] s01_bb_we,
  input  wire [ 15:0] s01_bb_din,
  output wire [ 15:0] s01_bb_dout,

  // BB slave interface 2
  input  wire [ 13:0] s02_bb_addr,
  input  wire         s02_bb_en,
  input  wire [  1:0] s02_bb_we,
  input  wire [ 15:0] s02_bb_din,
  output wire [ 15:0] s02_bb_dout,

  // BB slave interface 3
  input  wire [ 13:0] s03_bb_addr,
  input  wire         s03_bb_en,
  input  wire [  1:0] s03_bb_we,
  input  wire [ 15:0] s03_bb_din,
  output wire [ 15:0] s03_bb_dout,

  // BB slave interface 4
  input  wire [ 13:0] s04_bb_addr,
  input  wire         s04_bb_en,
  input  wire [  1:0] s04_bb_we,
  input  wire [ 15:0] s04_bb_din,
  output wire [ 15:0] s04_bb_dout
);

  peripheral_msi_interface_bb u_peripheral (
    .puc_rst                (puc_rst),
    .mclk                   (mclk),
    .mst_priority           (mst_priority),
    .mst_per_addr           ({s04_bb_addr, s03_bb_addr, s02_bb_addr, s01_bb_addr, s00_bb_addr}),
    .mst_per_en             ({s04_bb_en, s03_bb_en, s02_bb_en, s01_bb_en, s00_bb_en}),
    .mst_per_we             ({s04_bb_we, s03_bb_we, s02_bb_we, s01_bb_we, s00_bb_we}),
    .mst_per_din            ({s04_bb_din, s03_bb_din, s02_bb_din, s01_bb_din, s00_bb_din}),
    .mst_per_dout           ({s04_bb_dout, s03_bb_dout, s02_bb_dout, s01_bb_dout, s00_bb_dout}),
    .slv_addr_mask          (slv_addr_mask),
    .slv_addr_base          (slv_addr_base),
    .slv_per_addr           ({m04_bb_addr, m03_bb_addr, m02_bb_addr, m01_bb_addr, m00_bb_addr}),
    .slv_per_en             ({m04_bb_en, m03_bb_en, m02_bb_en, m01_bb_en, m00_bb_en}),
    .slv_per_we             ({m04_bb_we, m03_bb_we, m02_bb_we, m01_bb_we, m00_bb_we}),
    .slv_per_din            ({m04_bb_din, m03_bb_din, m02_bb_din, m01_bb_din, m00_bb_din}),
    .slv_per_dout           ({m04_bb_dout, m03_bb_dout, m02_bb_dout, m01_bb_dout, m00_bb_dout})
  );

endmodule
