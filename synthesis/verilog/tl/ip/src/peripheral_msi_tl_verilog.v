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
//              TileLink Bus Interface                                        //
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

module peripheral_msi_tl_verilog (
  // Common and peripheral signals
  input  wire         rst,
  input  wire         clk,
  input  wire [ 14:0] mst_priority,
  input  wire [159:0] slv_addr_mask,
  input  wire [159:0] slv_addr_base,

  // TileLink master interface 0
  output wire         m00_tl_a_valid,
  input  wire         m00_tl_a_ready,
  output wire [  2:0] m00_tl_a_opcode,
  output wire [  2:0] m00_tl_a_param,
  output wire [  2:0] m00_tl_a_size,
  output wire [  7:0] m00_tl_a_source,
  output wire [ 31:0] m00_tl_a_address,
  output wire [  3:0] m00_tl_a_mask,
  output wire [ 31:0] m00_tl_a_data,
  output wire         m00_tl_a_corrupt,
  input  wire         m00_tl_d_valid,
  output wire         m00_tl_d_ready,
  input  wire [  2:0] m00_tl_d_opcode,
  input  wire [  1:0] m00_tl_d_param,
  input  wire [  2:0] m00_tl_d_size,
  input  wire [  7:0] m00_tl_d_source,
  input  wire [  0:0] m00_tl_d_sink,
  input  wire         m00_tl_d_denied,
  input  wire [ 31:0] m00_tl_d_data,
  input  wire         m00_tl_d_corrupt,

  // TileLink master interface 1
  output wire         m01_tl_a_valid,
  input  wire         m01_tl_a_ready,
  output wire [  2:0] m01_tl_a_opcode,
  output wire [  2:0] m01_tl_a_param,
  output wire [  2:0] m01_tl_a_size,
  output wire [  7:0] m01_tl_a_source,
  output wire [ 31:0] m01_tl_a_address,
  output wire [  3:0] m01_tl_a_mask,
  output wire [ 31:0] m01_tl_a_data,
  output wire         m01_tl_a_corrupt,
  input  wire         m01_tl_d_valid,
  output wire         m01_tl_d_ready,
  input  wire [  2:0] m01_tl_d_opcode,
  input  wire [  1:0] m01_tl_d_param,
  input  wire [  2:0] m01_tl_d_size,
  input  wire [  7:0] m01_tl_d_source,
  input  wire [  0:0] m01_tl_d_sink,
  input  wire         m01_tl_d_denied,
  input  wire [ 31:0] m01_tl_d_data,
  input  wire         m01_tl_d_corrupt,

  // TileLink master interface 2
  output wire         m02_tl_a_valid,
  input  wire         m02_tl_a_ready,
  output wire [  2:0] m02_tl_a_opcode,
  output wire [  2:0] m02_tl_a_param,
  output wire [  2:0] m02_tl_a_size,
  output wire [  7:0] m02_tl_a_source,
  output wire [ 31:0] m02_tl_a_address,
  output wire [  3:0] m02_tl_a_mask,
  output wire [ 31:0] m02_tl_a_data,
  output wire         m02_tl_a_corrupt,
  input  wire         m02_tl_d_valid,
  output wire         m02_tl_d_ready,
  input  wire [  2:0] m02_tl_d_opcode,
  input  wire [  1:0] m02_tl_d_param,
  input  wire [  2:0] m02_tl_d_size,
  input  wire [  7:0] m02_tl_d_source,
  input  wire [  0:0] m02_tl_d_sink,
  input  wire         m02_tl_d_denied,
  input  wire [ 31:0] m02_tl_d_data,
  input  wire         m02_tl_d_corrupt,

  // TileLink master interface 3
  output wire         m03_tl_a_valid,
  input  wire         m03_tl_a_ready,
  output wire [  2:0] m03_tl_a_opcode,
  output wire [  2:0] m03_tl_a_param,
  output wire [  2:0] m03_tl_a_size,
  output wire [  7:0] m03_tl_a_source,
  output wire [ 31:0] m03_tl_a_address,
  output wire [  3:0] m03_tl_a_mask,
  output wire [ 31:0] m03_tl_a_data,
  output wire         m03_tl_a_corrupt,
  input  wire         m03_tl_d_valid,
  output wire         m03_tl_d_ready,
  input  wire [  2:0] m03_tl_d_opcode,
  input  wire [  1:0] m03_tl_d_param,
  input  wire [  2:0] m03_tl_d_size,
  input  wire [  7:0] m03_tl_d_source,
  input  wire [  0:0] m03_tl_d_sink,
  input  wire         m03_tl_d_denied,
  input  wire [ 31:0] m03_tl_d_data,
  input  wire         m03_tl_d_corrupt,

  // TileLink master interface 4
  output wire         m04_tl_a_valid,
  input  wire         m04_tl_a_ready,
  output wire [  2:0] m04_tl_a_opcode,
  output wire [  2:0] m04_tl_a_param,
  output wire [  2:0] m04_tl_a_size,
  output wire [  7:0] m04_tl_a_source,
  output wire [ 31:0] m04_tl_a_address,
  output wire [  3:0] m04_tl_a_mask,
  output wire [ 31:0] m04_tl_a_data,
  output wire         m04_tl_a_corrupt,
  input  wire         m04_tl_d_valid,
  output wire         m04_tl_d_ready,
  input  wire [  2:0] m04_tl_d_opcode,
  input  wire [  1:0] m04_tl_d_param,
  input  wire [  2:0] m04_tl_d_size,
  input  wire [  7:0] m04_tl_d_source,
  input  wire [  0:0] m04_tl_d_sink,
  input  wire         m04_tl_d_denied,
  input  wire [ 31:0] m04_tl_d_data,
  input  wire         m04_tl_d_corrupt,

  // TileLink slave interface 0
  input  wire         s00_tl_a_valid,
  output wire         s00_tl_a_ready,
  input  wire [  2:0] s00_tl_a_opcode,
  input  wire [  2:0] s00_tl_a_param,
  input  wire [  2:0] s00_tl_a_size,
  input  wire [  7:0] s00_tl_a_source,
  input  wire [ 31:0] s00_tl_a_address,
  input  wire [  3:0] s00_tl_a_mask,
  input  wire [ 31:0] s00_tl_a_data,
  input  wire         s00_tl_a_corrupt,
  output wire         s00_tl_d_valid,
  input  wire         s00_tl_d_ready,
  output wire [  2:0] s00_tl_d_opcode,
  output wire [  1:0] s00_tl_d_param,
  output wire [  2:0] s00_tl_d_size,
  output wire [  7:0] s00_tl_d_source,
  output wire [  0:0] s00_tl_d_sink,
  output wire         s00_tl_d_denied,
  output wire [ 31:0] s00_tl_d_data,
  output wire         s00_tl_d_corrupt,

  // TileLink slave interface 1
  input  wire         s01_tl_a_valid,
  output wire         s01_tl_a_ready,
  input  wire [  2:0] s01_tl_a_opcode,
  input  wire [  2:0] s01_tl_a_param,
  input  wire [  2:0] s01_tl_a_size,
  input  wire [  7:0] s01_tl_a_source,
  input  wire [ 31:0] s01_tl_a_address,
  input  wire [  3:0] s01_tl_a_mask,
  input  wire [ 31:0] s01_tl_a_data,
  input  wire         s01_tl_a_corrupt,
  output wire         s01_tl_d_valid,
  input  wire         s01_tl_d_ready,
  output wire [  2:0] s01_tl_d_opcode,
  output wire [  1:0] s01_tl_d_param,
  output wire [  2:0] s01_tl_d_size,
  output wire [  7:0] s01_tl_d_source,
  output wire [  0:0] s01_tl_d_sink,
  output wire         s01_tl_d_denied,
  output wire [ 31:0] s01_tl_d_data,
  output wire         s01_tl_d_corrupt,

  // TileLink slave interface 2
  input  wire         s02_tl_a_valid,
  output wire         s02_tl_a_ready,
  input  wire [  2:0] s02_tl_a_opcode,
  input  wire [  2:0] s02_tl_a_param,
  input  wire [  2:0] s02_tl_a_size,
  input  wire [  7:0] s02_tl_a_source,
  input  wire [ 31:0] s02_tl_a_address,
  input  wire [  3:0] s02_tl_a_mask,
  input  wire [ 31:0] s02_tl_a_data,
  input  wire         s02_tl_a_corrupt,
  output wire         s02_tl_d_valid,
  input  wire         s02_tl_d_ready,
  output wire [  2:0] s02_tl_d_opcode,
  output wire [  1:0] s02_tl_d_param,
  output wire [  2:0] s02_tl_d_size,
  output wire [  7:0] s02_tl_d_source,
  output wire [  0:0] s02_tl_d_sink,
  output wire         s02_tl_d_denied,
  output wire [ 31:0] s02_tl_d_data,
  output wire         s02_tl_d_corrupt,

  // TileLink slave interface 3
  input  wire         s03_tl_a_valid,
  output wire         s03_tl_a_ready,
  input  wire [  2:0] s03_tl_a_opcode,
  input  wire [  2:0] s03_tl_a_param,
  input  wire [  2:0] s03_tl_a_size,
  input  wire [  7:0] s03_tl_a_source,
  input  wire [ 31:0] s03_tl_a_address,
  input  wire [  3:0] s03_tl_a_mask,
  input  wire [ 31:0] s03_tl_a_data,
  input  wire         s03_tl_a_corrupt,
  output wire         s03_tl_d_valid,
  input  wire         s03_tl_d_ready,
  output wire [  2:0] s03_tl_d_opcode,
  output wire [  1:0] s03_tl_d_param,
  output wire [  2:0] s03_tl_d_size,
  output wire [  7:0] s03_tl_d_source,
  output wire [  0:0] s03_tl_d_sink,
  output wire         s03_tl_d_denied,
  output wire [ 31:0] s03_tl_d_data,
  output wire         s03_tl_d_corrupt,

  // TileLink slave interface 4
  input  wire         s04_tl_a_valid,
  output wire         s04_tl_a_ready,
  input  wire [  2:0] s04_tl_a_opcode,
  input  wire [  2:0] s04_tl_a_param,
  input  wire [  2:0] s04_tl_a_size,
  input  wire [  7:0] s04_tl_a_source,
  input  wire [ 31:0] s04_tl_a_address,
  input  wire [  3:0] s04_tl_a_mask,
  input  wire [ 31:0] s04_tl_a_data,
  input  wire         s04_tl_a_corrupt,
  output wire         s04_tl_d_valid,
  input  wire         s04_tl_d_ready,
  output wire [  2:0] s04_tl_d_opcode,
  output wire [  1:0] s04_tl_d_param,
  output wire [  2:0] s04_tl_d_size,
  output wire [  7:0] s04_tl_d_source,
  output wire [  0:0] s04_tl_d_sink,
  output wire         s04_tl_d_denied,
  output wire [ 31:0] s04_tl_d_data,
  output wire         s04_tl_d_corrupt
);

  peripheral_msi_interface_tl u_peripheral (
    .rst                    (rst),
    .clk                    (clk),
    .mst_priority           (mst_priority),
    .mst_a_valid            ({s04_tl_a_valid, s03_tl_a_valid, s02_tl_a_valid, s01_tl_a_valid, s00_tl_a_valid}),
    .mst_a_ready            ({s04_tl_a_ready, s03_tl_a_ready, s02_tl_a_ready, s01_tl_a_ready, s00_tl_a_ready}),
    .mst_a_opcode           ({s04_tl_a_opcode, s03_tl_a_opcode, s02_tl_a_opcode, s01_tl_a_opcode, s00_tl_a_opcode}),
    .mst_a_param            ({s04_tl_a_param, s03_tl_a_param, s02_tl_a_param, s01_tl_a_param, s00_tl_a_param}),
    .mst_a_size             ({s04_tl_a_size, s03_tl_a_size, s02_tl_a_size, s01_tl_a_size, s00_tl_a_size}),
    .mst_a_source           ({s04_tl_a_source, s03_tl_a_source, s02_tl_a_source, s01_tl_a_source, s00_tl_a_source}),
    .mst_a_address          ({s04_tl_a_address, s03_tl_a_address, s02_tl_a_address, s01_tl_a_address, s00_tl_a_address}),
    .mst_a_mask             ({s04_tl_a_mask, s03_tl_a_mask, s02_tl_a_mask, s01_tl_a_mask, s00_tl_a_mask}),
    .mst_a_data             ({s04_tl_a_data, s03_tl_a_data, s02_tl_a_data, s01_tl_a_data, s00_tl_a_data}),
    .mst_a_corrupt          ({s04_tl_a_corrupt, s03_tl_a_corrupt, s02_tl_a_corrupt, s01_tl_a_corrupt, s00_tl_a_corrupt}),
    .mst_d_valid            ({s04_tl_d_valid, s03_tl_d_valid, s02_tl_d_valid, s01_tl_d_valid, s00_tl_d_valid}),
    .mst_d_ready            ({s04_tl_d_ready, s03_tl_d_ready, s02_tl_d_ready, s01_tl_d_ready, s00_tl_d_ready}),
    .mst_d_opcode           ({s04_tl_d_opcode, s03_tl_d_opcode, s02_tl_d_opcode, s01_tl_d_opcode, s00_tl_d_opcode}),
    .mst_d_param            ({s04_tl_d_param, s03_tl_d_param, s02_tl_d_param, s01_tl_d_param, s00_tl_d_param}),
    .mst_d_size             ({s04_tl_d_size, s03_tl_d_size, s02_tl_d_size, s01_tl_d_size, s00_tl_d_size}),
    .mst_d_source           ({s04_tl_d_source, s03_tl_d_source, s02_tl_d_source, s01_tl_d_source, s00_tl_d_source}),
    .mst_d_sink             ({s04_tl_d_sink, s03_tl_d_sink, s02_tl_d_sink, s01_tl_d_sink, s00_tl_d_sink}),
    .mst_d_denied           ({s04_tl_d_denied, s03_tl_d_denied, s02_tl_d_denied, s01_tl_d_denied, s00_tl_d_denied}),
    .mst_d_data             ({s04_tl_d_data, s03_tl_d_data, s02_tl_d_data, s01_tl_d_data, s00_tl_d_data}),
    .mst_d_corrupt          ({s04_tl_d_corrupt, s03_tl_d_corrupt, s02_tl_d_corrupt, s01_tl_d_corrupt, s00_tl_d_corrupt}),
    .slv_addr_mask          (slv_addr_mask),
    .slv_addr_base          (slv_addr_base),
    .slv_a_valid            ({m04_tl_a_valid, m03_tl_a_valid, m02_tl_a_valid, m01_tl_a_valid, m00_tl_a_valid}),
    .slv_a_ready            ({m04_tl_a_ready, m03_tl_a_ready, m02_tl_a_ready, m01_tl_a_ready, m00_tl_a_ready}),
    .slv_a_opcode           ({m04_tl_a_opcode, m03_tl_a_opcode, m02_tl_a_opcode, m01_tl_a_opcode, m00_tl_a_opcode}),
    .slv_a_param            ({m04_tl_a_param, m03_tl_a_param, m02_tl_a_param, m01_tl_a_param, m00_tl_a_param}),
    .slv_a_size             ({m04_tl_a_size, m03_tl_a_size, m02_tl_a_size, m01_tl_a_size, m00_tl_a_size}),
    .slv_a_source           ({m04_tl_a_source, m03_tl_a_source, m02_tl_a_source, m01_tl_a_source, m00_tl_a_source}),
    .slv_a_address          ({m04_tl_a_address, m03_tl_a_address, m02_tl_a_address, m01_tl_a_address, m00_tl_a_address}),
    .slv_a_mask             ({m04_tl_a_mask, m03_tl_a_mask, m02_tl_a_mask, m01_tl_a_mask, m00_tl_a_mask}),
    .slv_a_data             ({m04_tl_a_data, m03_tl_a_data, m02_tl_a_data, m01_tl_a_data, m00_tl_a_data}),
    .slv_a_corrupt          ({m04_tl_a_corrupt, m03_tl_a_corrupt, m02_tl_a_corrupt, m01_tl_a_corrupt, m00_tl_a_corrupt}),
    .slv_d_valid            ({m04_tl_d_valid, m03_tl_d_valid, m02_tl_d_valid, m01_tl_d_valid, m00_tl_d_valid}),
    .slv_d_ready            ({m04_tl_d_ready, m03_tl_d_ready, m02_tl_d_ready, m01_tl_d_ready, m00_tl_d_ready}),
    .slv_d_opcode           ({m04_tl_d_opcode, m03_tl_d_opcode, m02_tl_d_opcode, m01_tl_d_opcode, m00_tl_d_opcode}),
    .slv_d_param            ({m04_tl_d_param, m03_tl_d_param, m02_tl_d_param, m01_tl_d_param, m00_tl_d_param}),
    .slv_d_size             ({m04_tl_d_size, m03_tl_d_size, m02_tl_d_size, m01_tl_d_size, m00_tl_d_size}),
    .slv_d_source           ({m04_tl_d_source, m03_tl_d_source, m02_tl_d_source, m01_tl_d_source, m00_tl_d_source}),
    .slv_d_sink             ({m04_tl_d_sink, m03_tl_d_sink, m02_tl_d_sink, m01_tl_d_sink, m00_tl_d_sink}),
    .slv_d_denied           ({m04_tl_d_denied, m03_tl_d_denied, m02_tl_d_denied, m01_tl_d_denied, m00_tl_d_denied}),
    .slv_d_data             ({m04_tl_d_data, m03_tl_d_data, m02_tl_d_data, m01_tl_d_data, m00_tl_d_data}),
    .slv_d_corrupt          ({m04_tl_d_corrupt, m03_tl_d_corrupt, m02_tl_d_corrupt, m01_tl_d_corrupt, m00_tl_d_corrupt})
  );

endmodule
