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
//              Tasks PERIPHERAL Model Interface                              //
//              AMBA4 AHB-Lite Bus Interface                                  //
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

import peripheral_ahb4_pkg::*;

interface peripheral_design_if (
  input logic HCLK
);
  logic        HRESETn;
  logic        HSEL;
  logic [31:0] HADDR;
  logic [31:0] HWDATA;
  logic [31:0] HRDATA;
  logic        HWRITE;
  logic [ 2:0] HSIZE;
  logic [ 2:0] HBURST;
  logic [ 3:0] HPROT;
  logic [ 1:0] HTRANS;
  logic        HMASTLOCK;
  logic        HREADY;
  logic        HREADYOUT;
  logic        HRESP;

  assign HREADY = HREADYOUT;

  task automatic reset_bus;
    HRESETn   = 1'b0;
    HSEL      = 1'b0;
    HADDR     = 32'h0;
    HWDATA    = 32'h0;
    HWRITE    = 1'b0;
    HSIZE     = HSIZE_WORD;
    HBURST    = HBURST_SINGLE;
    HPROT     = HPROT_DATA | HPROT_PRIVILEGED;
    HTRANS    = HTRANS_IDLE;
    HMASTLOCK = 1'b0;
    repeat (3) @(negedge HCLK);
    HRESETn   = 1'b1;
    repeat (2) @(negedge HCLK);
  endtask

  task automatic ahb_access(
    input logic [31:0] addr,
    input logic [31:0] value,
    input logic        is_write,
    input bit          expect_err
  );
    int cycles;
    // Address phase
    @(negedge HCLK);
    HSEL   = 1'b1;
    HADDR  = addr;
    HWRITE = is_write;
    HSIZE  = HSIZE_WORD;
    HBURST = HBURST_SINGLE;
    HTRANS = HTRANS_NONSEQ;
    @(posedge HCLK);
    cycles = 0;
    while (HREADYOUT !== 1'b1 && cycles < 16) begin
      @(posedge HCLK);
      cycles = cycles + 1;
    end
    if (cycles >= 16) $fatal(1, "AHB4 addr timeout at %h", addr);

    // Data phase: sample HRESP/HRDATA on posedge before NBA update of IDLE cycle
    @(negedge HCLK);
    HSEL   = 1'b0;
    HTRANS = HTRANS_IDLE;
    HWDATA = value;
    @(posedge HCLK);
    cycles = 0;
    while (HREADYOUT !== 1'b1 && cycles < 16) begin
      @(posedge HCLK);
      cycles = cycles + 1;
    end
    if (HRESP !== expect_err)
      $fatal(1, "AHB4 HRESP mismatch at %h: got %b expected %b", addr, HRESP, expect_err);
    if (!expect_err && !is_write && HRDATA !== value)
      $fatal(1, "AHB4 HRDATA mismatch at %h: got %h expected %h", addr, HRDATA, value);
  endtask

  task automatic run;
    reset_bus();
    // Slave 0 accesses
    ahb_access(32'h0000_0004, 32'h1234_5678, 1'b1, 1'b0);
    ahb_access(32'h0000_0008, 32'h96a5_5a69, 1'b1, 1'b0);
    // Slave 1 accesses (crossbar routing)
    ahb_access(32'h0000_0404, 32'hcafe_babe, 1'b1, 1'b0);
    ahb_access(32'h0000_0408, 32'hdead_beef, 1'b1, 1'b0);
    // Readback both slaves (verify no aliasing)
    ahb_access(32'h0000_0004, 32'h1234_5678, 1'b0, 1'b0);
    ahb_access(32'h0000_0008, 32'h96a5_5a69, 1'b0, 1'b0);
    ahb_access(32'h0000_0404, 32'hcafe_babe, 1'b0, 1'b0);
    ahb_access(32'h0000_0408, 32'hdead_beef, 1'b0, 1'b0);
    // Error slave check
    ahb_access(32'h0000_0800, 32'h0000_0000, 1'b0, 1'b1);
  endtask
endinterface
