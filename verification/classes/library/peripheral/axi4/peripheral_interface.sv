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
//              MPSoC-MSI Verification                                        //
//              Classes PERIPHERAL Interface                                  //
//              AMBA4 AXI4 Bus Interface                                      //
//                                                                            //
////////////////////////////////////////////////////////////////////////////////
// Copyright (c) 2022-2025 by the author(s)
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

interface peripheral_design_if (
  input logic ACLK
);
  logic        ARESETn;
  logic [ 3:0] AWID;
  logic [31:0] AWADDR;
  logic [ 7:0] AWLEN;
  logic [ 2:0] AWSIZE;
  logic [ 1:0] AWBURST;
  logic        AWLOCK;
  logic [ 3:0] AWCACHE;
  logic [ 2:0] AWPROT;
  logic [ 3:0] AWQOS;
  logic [ 3:0] AWREGION;
  logic        AWVALID;
  logic        AWREADY;

  logic [31:0] WDATA;
  logic [ 3:0] WSTRB;
  logic        WLAST;
  logic        WVALID;
  logic        WREADY;

  logic [ 3:0] BID;
  logic [ 1:0] BRESP;
  logic        BVALID;
  logic        BREADY;

  logic [ 3:0] ARID;
  logic [31:0] ARADDR;
  logic [ 7:0] ARLEN;
  logic [ 2:0] ARSIZE;
  logic [ 1:0] ARBURST;
  logic        ARLOCK;
  logic [ 3:0] ARCACHE;
  logic [ 2:0] ARPROT;
  logic [ 3:0] ARQOS;
  logic [ 3:0] ARREGION;
  logic        ARVALID;
  logic        ARREADY;

  logic [ 3:0] RID;
  logic [31:0] RDATA;
  logic [ 1:0] RRESP;
  logic        RLAST;
  logic        RVALID;
  logic        RREADY;
endinterface
