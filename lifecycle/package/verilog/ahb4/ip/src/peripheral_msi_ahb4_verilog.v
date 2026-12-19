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
//              AHB4 Bus Interface                                            //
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

module peripheral_msi_ahb4_verilog (
  // Common and peripheral signals
  input  wire         HRESETn,
  input  wire         HCLK,
  input  wire [ 14:0] mst_priority,
  input  wire [319:0] slv_addr_mask,
  input  wire [319:0] slv_addr_base,

  // AHB4 master interface 0
  output wire         m00_ahb4_hsel,
  output wire [ 63:0] m00_ahb4_haddr,
  output wire [ 63:0] m00_ahb4_hwdata,
  input  wire [ 63:0] m00_ahb4_hrdata,
  output wire         m00_ahb4_hwrite,
  output wire [  2:0] m00_ahb4_hsize,
  output wire [  2:0] m00_ahb4_hburst,
  output wire [  3:0] m00_ahb4_hprot,
  output wire [  1:0] m00_ahb4_htrans,
  output wire         m00_ahb4_hmastlock,
  input  wire         m00_ahb4_hready,
  output wire         m00_ahb4_hreadyout,
  input  wire         m00_ahb4_hresp,

  // AHB4 master interface 1
  output wire         m01_ahb4_hsel,
  output wire [ 63:0] m01_ahb4_haddr,
  output wire [ 63:0] m01_ahb4_hwdata,
  input  wire [ 63:0] m01_ahb4_hrdata,
  output wire         m01_ahb4_hwrite,
  output wire [  2:0] m01_ahb4_hsize,
  output wire [  2:0] m01_ahb4_hburst,
  output wire [  3:0] m01_ahb4_hprot,
  output wire [  1:0] m01_ahb4_htrans,
  output wire         m01_ahb4_hmastlock,
  input  wire         m01_ahb4_hready,
  output wire         m01_ahb4_hreadyout,
  input  wire         m01_ahb4_hresp,

  // AHB4 master interface 2
  output wire         m02_ahb4_hsel,
  output wire [ 63:0] m02_ahb4_haddr,
  output wire [ 63:0] m02_ahb4_hwdata,
  input  wire [ 63:0] m02_ahb4_hrdata,
  output wire         m02_ahb4_hwrite,
  output wire [  2:0] m02_ahb4_hsize,
  output wire [  2:0] m02_ahb4_hburst,
  output wire [  3:0] m02_ahb4_hprot,
  output wire [  1:0] m02_ahb4_htrans,
  output wire         m02_ahb4_hmastlock,
  input  wire         m02_ahb4_hready,
  output wire         m02_ahb4_hreadyout,
  input  wire         m02_ahb4_hresp,

  // AHB4 master interface 3
  output wire         m03_ahb4_hsel,
  output wire [ 63:0] m03_ahb4_haddr,
  output wire [ 63:0] m03_ahb4_hwdata,
  input  wire [ 63:0] m03_ahb4_hrdata,
  output wire         m03_ahb4_hwrite,
  output wire [  2:0] m03_ahb4_hsize,
  output wire [  2:0] m03_ahb4_hburst,
  output wire [  3:0] m03_ahb4_hprot,
  output wire [  1:0] m03_ahb4_htrans,
  output wire         m03_ahb4_hmastlock,
  input  wire         m03_ahb4_hready,
  output wire         m03_ahb4_hreadyout,
  input  wire         m03_ahb4_hresp,

  // AHB4 master interface 4
  output wire         m04_ahb4_hsel,
  output wire [ 63:0] m04_ahb4_haddr,
  output wire [ 63:0] m04_ahb4_hwdata,
  input  wire [ 63:0] m04_ahb4_hrdata,
  output wire         m04_ahb4_hwrite,
  output wire [  2:0] m04_ahb4_hsize,
  output wire [  2:0] m04_ahb4_hburst,
  output wire [  3:0] m04_ahb4_hprot,
  output wire [  1:0] m04_ahb4_htrans,
  output wire         m04_ahb4_hmastlock,
  input  wire         m04_ahb4_hready,
  output wire         m04_ahb4_hreadyout,
  input  wire         m04_ahb4_hresp,

  // AHB4 slave interface 0
  input  wire         s00_ahb4_hsel,
  input  wire [ 63:0] s00_ahb4_haddr,
  input  wire [ 63:0] s00_ahb4_hwdata,
  output wire [ 63:0] s00_ahb4_hrdata,
  input  wire         s00_ahb4_hwrite,
  input  wire [  2:0] s00_ahb4_hsize,
  input  wire [  2:0] s00_ahb4_hburst,
  input  wire [  3:0] s00_ahb4_hprot,
  input  wire [  1:0] s00_ahb4_htrans,
  input  wire         s00_ahb4_hmastlock,
  input  wire         s00_ahb4_hready,
  output wire         s00_ahb4_hreadyout,
  output wire         s00_ahb4_hresp,

  // AHB4 slave interface 1
  input  wire         s01_ahb4_hsel,
  input  wire [ 63:0] s01_ahb4_haddr,
  input  wire [ 63:0] s01_ahb4_hwdata,
  output wire [ 63:0] s01_ahb4_hrdata,
  input  wire         s01_ahb4_hwrite,
  input  wire [  2:0] s01_ahb4_hsize,
  input  wire [  2:0] s01_ahb4_hburst,
  input  wire [  3:0] s01_ahb4_hprot,
  input  wire [  1:0] s01_ahb4_htrans,
  input  wire         s01_ahb4_hmastlock,
  input  wire         s01_ahb4_hready,
  output wire         s01_ahb4_hreadyout,
  output wire         s01_ahb4_hresp,

  // AHB4 slave interface 2
  input  wire         s02_ahb4_hsel,
  input  wire [ 63:0] s02_ahb4_haddr,
  input  wire [ 63:0] s02_ahb4_hwdata,
  output wire [ 63:0] s02_ahb4_hrdata,
  input  wire         s02_ahb4_hwrite,
  input  wire [  2:0] s02_ahb4_hsize,
  input  wire [  2:0] s02_ahb4_hburst,
  input  wire [  3:0] s02_ahb4_hprot,
  input  wire [  1:0] s02_ahb4_htrans,
  input  wire         s02_ahb4_hmastlock,
  input  wire         s02_ahb4_hready,
  output wire         s02_ahb4_hreadyout,
  output wire         s02_ahb4_hresp,

  // AHB4 slave interface 3
  input  wire         s03_ahb4_hsel,
  input  wire [ 63:0] s03_ahb4_haddr,
  input  wire [ 63:0] s03_ahb4_hwdata,
  output wire [ 63:0] s03_ahb4_hrdata,
  input  wire         s03_ahb4_hwrite,
  input  wire [  2:0] s03_ahb4_hsize,
  input  wire [  2:0] s03_ahb4_hburst,
  input  wire [  3:0] s03_ahb4_hprot,
  input  wire [  1:0] s03_ahb4_htrans,
  input  wire         s03_ahb4_hmastlock,
  input  wire         s03_ahb4_hready,
  output wire         s03_ahb4_hreadyout,
  output wire         s03_ahb4_hresp,

  // AHB4 slave interface 4
  input  wire         s04_ahb4_hsel,
  input  wire [ 63:0] s04_ahb4_haddr,
  input  wire [ 63:0] s04_ahb4_hwdata,
  output wire [ 63:0] s04_ahb4_hrdata,
  input  wire         s04_ahb4_hwrite,
  input  wire [  2:0] s04_ahb4_hsize,
  input  wire [  2:0] s04_ahb4_hburst,
  input  wire [  3:0] s04_ahb4_hprot,
  input  wire [  1:0] s04_ahb4_htrans,
  input  wire         s04_ahb4_hmastlock,
  input  wire         s04_ahb4_hready,
  output wire         s04_ahb4_hreadyout,
  output wire         s04_ahb4_hresp
);

  peripheral_msi_interface_ahb4 u_peripheral (
    .HRESETn                (HRESETn),
    .HCLK                   (HCLK),
    .mst_priority           (mst_priority),
    .mst_HSEL               ({s04_ahb4_hsel, s03_ahb4_hsel, s02_ahb4_hsel, s01_ahb4_hsel, s00_ahb4_hsel}),
    .mst_HADDR              ({s04_ahb4_haddr, s03_ahb4_haddr, s02_ahb4_haddr, s01_ahb4_haddr, s00_ahb4_haddr}),
    .mst_HWDATA             ({s04_ahb4_hwdata, s03_ahb4_hwdata, s02_ahb4_hwdata, s01_ahb4_hwdata, s00_ahb4_hwdata}),
    .mst_HRDATA             ({s04_ahb4_hrdata, s03_ahb4_hrdata, s02_ahb4_hrdata, s01_ahb4_hrdata, s00_ahb4_hrdata}),
    .mst_HWRITE             ({s04_ahb4_hwrite, s03_ahb4_hwrite, s02_ahb4_hwrite, s01_ahb4_hwrite, s00_ahb4_hwrite}),
    .mst_HSIZE              ({s04_ahb4_hsize, s03_ahb4_hsize, s02_ahb4_hsize, s01_ahb4_hsize, s00_ahb4_hsize}),
    .mst_HBURST             ({s04_ahb4_hburst, s03_ahb4_hburst, s02_ahb4_hburst, s01_ahb4_hburst, s00_ahb4_hburst}),
    .mst_HPROT              ({s04_ahb4_hprot, s03_ahb4_hprot, s02_ahb4_hprot, s01_ahb4_hprot, s00_ahb4_hprot}),
    .mst_HTRANS             ({s04_ahb4_htrans, s03_ahb4_htrans, s02_ahb4_htrans, s01_ahb4_htrans, s00_ahb4_htrans}),
    .mst_HMASTLOCK          ({s04_ahb4_hmastlock, s03_ahb4_hmastlock, s02_ahb4_hmastlock, s01_ahb4_hmastlock, s00_ahb4_hmastlock}),
    .mst_HREADY             ({s04_ahb4_hready, s03_ahb4_hready, s02_ahb4_hready, s01_ahb4_hready, s00_ahb4_hready}),
    .mst_HREADYOUT          ({s04_ahb4_hreadyout, s03_ahb4_hreadyout, s02_ahb4_hreadyout, s01_ahb4_hreadyout, s00_ahb4_hreadyout}),
    .mst_HRESP              ({s04_ahb4_hresp, s03_ahb4_hresp, s02_ahb4_hresp, s01_ahb4_hresp, s00_ahb4_hresp}),
    .slv_addr_mask          (slv_addr_mask),
    .slv_addr_base          (slv_addr_base),
    .slv_HSEL               ({m04_ahb4_hsel, m03_ahb4_hsel, m02_ahb4_hsel, m01_ahb4_hsel, m00_ahb4_hsel}),
    .slv_HADDR              ({m04_ahb4_haddr, m03_ahb4_haddr, m02_ahb4_haddr, m01_ahb4_haddr, m00_ahb4_haddr}),
    .slv_HWDATA             ({m04_ahb4_hwdata, m03_ahb4_hwdata, m02_ahb4_hwdata, m01_ahb4_hwdata, m00_ahb4_hwdata}),
    .slv_HRDATA             ({m04_ahb4_hrdata, m03_ahb4_hrdata, m02_ahb4_hrdata, m01_ahb4_hrdata, m00_ahb4_hrdata}),
    .slv_HWRITE             ({m04_ahb4_hwrite, m03_ahb4_hwrite, m02_ahb4_hwrite, m01_ahb4_hwrite, m00_ahb4_hwrite}),
    .slv_HSIZE              ({m04_ahb4_hsize, m03_ahb4_hsize, m02_ahb4_hsize, m01_ahb4_hsize, m00_ahb4_hsize}),
    .slv_HBURST             ({m04_ahb4_hburst, m03_ahb4_hburst, m02_ahb4_hburst, m01_ahb4_hburst, m00_ahb4_hburst}),
    .slv_HPROT              ({m04_ahb4_hprot, m03_ahb4_hprot, m02_ahb4_hprot, m01_ahb4_hprot, m00_ahb4_hprot}),
    .slv_HTRANS             ({m04_ahb4_htrans, m03_ahb4_htrans, m02_ahb4_htrans, m01_ahb4_htrans, m00_ahb4_htrans}),
    .slv_HMASTLOCK          ({m04_ahb4_hmastlock, m03_ahb4_hmastlock, m02_ahb4_hmastlock, m01_ahb4_hmastlock, m00_ahb4_hmastlock}),
    .slv_HREADY             ({m04_ahb4_hready, m03_ahb4_hready, m02_ahb4_hready, m01_ahb4_hready, m00_ahb4_hready}),
    .slv_HREADYOUT          ({m04_ahb4_hreadyout, m03_ahb4_hreadyout, m02_ahb4_hreadyout, m01_ahb4_hreadyout, m00_ahb4_hreadyout}),
    .slv_HRESP              ({m04_ahb4_hresp, m03_ahb4_hresp, m02_ahb4_hresp, m01_ahb4_hresp, m00_ahb4_hresp})
  );

endmodule
