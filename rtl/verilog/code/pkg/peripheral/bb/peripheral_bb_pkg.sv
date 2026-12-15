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
//              Package                                                       //
//              Bus Functional Model                                          //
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

package peripheral_bb_pkg;

  //////////////////////////////////////////////////////////////////////////////
  // Constants
  //////////////////////////////////////////////////////////////////////////////

  // BackBone Bus 16-bit peripheral parameters
  localparam        BB_ADDR_WIDTH = 14;
  localparam        BB_DATA_WIDTH = 16;
  localparam        BB_WE_WIDTH   = 2;
  localparam [14:0] BB_BASE_ADDR  = 15'h0190;
  localparam [13:0] BB_BASE_WORD  = BB_BASE_ADDR[14:1];
  localparam        BB_DEC_WD     = 3;

  // Register word offsets (0..3 -> byte offsets 0x0, 0x2, 0x4, 0x6)
  localparam [1:0]  BB_CNTRL1     = 2'd0;
  localparam [1:0]  BB_CNTRL2     = 2'd1;
  localparam [1:0]  BB_CNTRL3     = 2'd2;
  localparam [1:0]  BB_CNTRL4     = 2'd3;

  // Address bus (14-bit word address)
  localparam        AW            = BB_ADDR_WIDTH;

  // Data bus (16-bit word data)
  localparam        DW            = BB_DATA_WIDTH;

  // Peripheral address space size in 16-bit words (16384 words = 32 KB)
  localparam [13:0] MEMORY_SIZE   = 14'h3FFF;

endpackage
