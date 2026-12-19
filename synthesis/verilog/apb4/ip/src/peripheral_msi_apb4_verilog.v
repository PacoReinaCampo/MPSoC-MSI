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
//              APB4 Bus Interface                                            //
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

module peripheral_msi_apb4_verilog (
  // Common and peripheral signals
  input  wire         PRESETn,
  input  wire         PCLK,
  input  wire [ 14:0] mst_priority,
  input  wire [159:0] slv_addr_mask,
  input  wire [159:0] slv_addr_base,

  // APB4 master interface 0
  output wire         m00_apb4_psel,
  output wire         m00_apb4_penable,
  output wire [ 31:0] m00_apb4_paddr,
  output wire [ 31:0] m00_apb4_pwdata,
  input  wire [ 31:0] m00_apb4_prdata,
  output wire         m00_apb4_pwrite,
  output wire [  3:0] m00_apb4_pstrb,
  output wire [  2:0] m00_apb4_pprot,
  input  wire         m00_apb4_pready,
  input  wire         m00_apb4_pslverr,

  // APB4 master interface 1
  output wire         m01_apb4_psel,
  output wire         m01_apb4_penable,
  output wire [ 31:0] m01_apb4_paddr,
  output wire [ 31:0] m01_apb4_pwdata,
  input  wire [ 31:0] m01_apb4_prdata,
  output wire         m01_apb4_pwrite,
  output wire [  3:0] m01_apb4_pstrb,
  output wire [  2:0] m01_apb4_pprot,
  input  wire         m01_apb4_pready,
  input  wire         m01_apb4_pslverr,

  // APB4 master interface 2
  output wire         m02_apb4_psel,
  output wire         m02_apb4_penable,
  output wire [ 31:0] m02_apb4_paddr,
  output wire [ 31:0] m02_apb4_pwdata,
  input  wire [ 31:0] m02_apb4_prdata,
  output wire         m02_apb4_pwrite,
  output wire [  3:0] m02_apb4_pstrb,
  output wire [  2:0] m02_apb4_pprot,
  input  wire         m02_apb4_pready,
  input  wire         m02_apb4_pslverr,

  // APB4 master interface 3
  output wire         m03_apb4_psel,
  output wire         m03_apb4_penable,
  output wire [ 31:0] m03_apb4_paddr,
  output wire [ 31:0] m03_apb4_pwdata,
  input  wire [ 31:0] m03_apb4_prdata,
  output wire         m03_apb4_pwrite,
  output wire [  3:0] m03_apb4_pstrb,
  output wire [  2:0] m03_apb4_pprot,
  input  wire         m03_apb4_pready,
  input  wire         m03_apb4_pslverr,

  // APB4 master interface 4
  output wire         m04_apb4_psel,
  output wire         m04_apb4_penable,
  output wire [ 31:0] m04_apb4_paddr,
  output wire [ 31:0] m04_apb4_pwdata,
  input  wire [ 31:0] m04_apb4_prdata,
  output wire         m04_apb4_pwrite,
  output wire [  3:0] m04_apb4_pstrb,
  output wire [  2:0] m04_apb4_pprot,
  input  wire         m04_apb4_pready,
  input  wire         m04_apb4_pslverr,

  // APB4 slave interface 0
  input  wire         s00_apb4_psel,
  input  wire         s00_apb4_penable,
  input  wire [ 31:0] s00_apb4_paddr,
  input  wire [ 31:0] s00_apb4_pwdata,
  output wire [ 31:0] s00_apb4_prdata,
  input  wire         s00_apb4_pwrite,
  input  wire [  3:0] s00_apb4_pstrb,
  input  wire [  2:0] s00_apb4_pprot,
  output wire         s00_apb4_pready,
  output wire         s00_apb4_pslverr,

  // APB4 slave interface 1
  input  wire         s01_apb4_psel,
  input  wire         s01_apb4_penable,
  input  wire [ 31:0] s01_apb4_paddr,
  input  wire [ 31:0] s01_apb4_pwdata,
  output wire [ 31:0] s01_apb4_prdata,
  input  wire         s01_apb4_pwrite,
  input  wire [  3:0] s01_apb4_pstrb,
  input  wire [  2:0] s01_apb4_pprot,
  output wire         s01_apb4_pready,
  output wire         s01_apb4_pslverr,

  // APB4 slave interface 2
  input  wire         s02_apb4_psel,
  input  wire         s02_apb4_penable,
  input  wire [ 31:0] s02_apb4_paddr,
  input  wire [ 31:0] s02_apb4_pwdata,
  output wire [ 31:0] s02_apb4_prdata,
  input  wire         s02_apb4_pwrite,
  input  wire [  3:0] s02_apb4_pstrb,
  input  wire [  2:0] s02_apb4_pprot,
  output wire         s02_apb4_pready,
  output wire         s02_apb4_pslverr,

  // APB4 slave interface 3
  input  wire         s03_apb4_psel,
  input  wire         s03_apb4_penable,
  input  wire [ 31:0] s03_apb4_paddr,
  input  wire [ 31:0] s03_apb4_pwdata,
  output wire [ 31:0] s03_apb4_prdata,
  input  wire         s03_apb4_pwrite,
  input  wire [  3:0] s03_apb4_pstrb,
  input  wire [  2:0] s03_apb4_pprot,
  output wire         s03_apb4_pready,
  output wire         s03_apb4_pslverr,

  // APB4 slave interface 4
  input  wire         s04_apb4_psel,
  input  wire         s04_apb4_penable,
  input  wire [ 31:0] s04_apb4_paddr,
  input  wire [ 31:0] s04_apb4_pwdata,
  output wire [ 31:0] s04_apb4_prdata,
  input  wire         s04_apb4_pwrite,
  input  wire [  3:0] s04_apb4_pstrb,
  input  wire [  2:0] s04_apb4_pprot,
  output wire         s04_apb4_pready,
  output wire         s04_apb4_pslverr
);

  peripheral_msi_interface_apb4 u_peripheral (
    .PRESETn                (PRESETn),
    .PCLK                   (PCLK),
    .mst_priority           (mst_priority),
    .mst_PSEL               ({s04_apb4_psel, s03_apb4_psel, s02_apb4_psel, s01_apb4_psel, s00_apb4_psel}),
    .mst_PENABLE            ({s04_apb4_penable, s03_apb4_penable, s02_apb4_penable, s01_apb4_penable, s00_apb4_penable}),
    .mst_PADDR              ({s04_apb4_paddr, s03_apb4_paddr, s02_apb4_paddr, s01_apb4_paddr, s00_apb4_paddr}),
    .mst_PWDATA             ({s04_apb4_pwdata, s03_apb4_pwdata, s02_apb4_pwdata, s01_apb4_pwdata, s00_apb4_pwdata}),
    .mst_PRDATA             ({s04_apb4_prdata, s03_apb4_prdata, s02_apb4_prdata, s01_apb4_prdata, s00_apb4_prdata}),
    .mst_PWRITE             ({s04_apb4_pwrite, s03_apb4_pwrite, s02_apb4_pwrite, s01_apb4_pwrite, s00_apb4_pwrite}),
    .mst_PSTRB              ({s04_apb4_pstrb, s03_apb4_pstrb, s02_apb4_pstrb, s01_apb4_pstrb, s00_apb4_pstrb}),
    .mst_PPROT              ({s04_apb4_pprot, s03_apb4_pprot, s02_apb4_pprot, s01_apb4_pprot, s00_apb4_pprot}),
    .mst_PREADY             ({s04_apb4_pready, s03_apb4_pready, s02_apb4_pready, s01_apb4_pready, s00_apb4_pready}),
    .mst_PSLVERR            ({s04_apb4_pslverr, s03_apb4_pslverr, s02_apb4_pslverr, s01_apb4_pslverr, s00_apb4_pslverr}),
    .slv_addr_mask          (slv_addr_mask),
    .slv_addr_base          (slv_addr_base),
    .slv_PSEL               ({m04_apb4_psel, m03_apb4_psel, m02_apb4_psel, m01_apb4_psel, m00_apb4_psel}),
    .slv_PENABLE            ({m04_apb4_penable, m03_apb4_penable, m02_apb4_penable, m01_apb4_penable, m00_apb4_penable}),
    .slv_PADDR              ({m04_apb4_paddr, m03_apb4_paddr, m02_apb4_paddr, m01_apb4_paddr, m00_apb4_paddr}),
    .slv_PWDATA             ({m04_apb4_pwdata, m03_apb4_pwdata, m02_apb4_pwdata, m01_apb4_pwdata, m00_apb4_pwdata}),
    .slv_PRDATA             ({m04_apb4_prdata, m03_apb4_prdata, m02_apb4_prdata, m01_apb4_prdata, m00_apb4_prdata}),
    .slv_PWRITE             ({m04_apb4_pwrite, m03_apb4_pwrite, m02_apb4_pwrite, m01_apb4_pwrite, m00_apb4_pwrite}),
    .slv_PSTRB              ({m04_apb4_pstrb, m03_apb4_pstrb, m02_apb4_pstrb, m01_apb4_pstrb, m00_apb4_pstrb}),
    .slv_PPROT              ({m04_apb4_pprot, m03_apb4_pprot, m02_apb4_pprot, m01_apb4_pprot, m00_apb4_pprot}),
    .slv_PREADY             ({m04_apb4_pready, m03_apb4_pready, m02_apb4_pready, m01_apb4_pready, m00_apb4_pready}),
    .slv_PSLVERR            ({m04_apb4_pslverr, m03_apb4_pslverr, m02_apb4_pslverr, m01_apb4_pslverr, m00_apb4_pslverr})
  );

endmodule
