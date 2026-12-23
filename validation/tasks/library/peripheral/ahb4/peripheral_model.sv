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

// Connect AHB4 test routines to the bus pins.
interface peripheral_design_if (
  // Clock for AHB4 transfers.
  input logic hclk
);
  // AHB4 bus controls with active-low reset.
  logic        hreset_n;
  logic        hsel;
  logic [31:0] haddr;
  logic [31:0] hwdata;
  logic [31:0] hrdata;
  logic        hwrite;
  logic [ 2:0] hsize;
  logic [ 2:0] hburst;
  logic [ 3:0] hprot;
  logic [ 1:0] htrans;
  logic        hmastlock;
  logic        hready;
  logic        hreadyout;
  logic        hresp;

  assign hready = hreadyout;

  // Hold the bus in its idle state during reset.
  task automatic reset_bus;
    hreset_n  = 1'b0;
    hsel      = 1'b0;
    haddr     = 32'h0;
    hwdata    = 32'h0;
    hwrite    = 1'b0;
    hsize     = HSIZE_WORD;
    hburst    = HBURST_SINGLE;
    hprot     = HPROT_DATA | HPROT_PRIVILEGED;
    htrans    = HTRANS_IDLE;
    hmastlock = 1'b0;
    repeat (3) @(negedge hclk);
    hreset_n = 1'b1;
    repeat (2) @(negedge hclk);
  endtask

  // Drive the address and data phases and check the AHB response.
  task automatic ahb_access(input logic [31:0] addr,  // Transfer address.
                            input logic [31:0] value,  // Write data or expected readback.
                            input logic is_write,  // Write control.
                            /* Expected error indication. */ input bit expect_err);
    // Elapsed clock cycles while waiting for completion.
    int cycles;
    // Address phase
    @(negedge hclk);
    hsel   = 1'b1;
    haddr  = addr;
    hwrite = is_write;
    hsize  = HSIZE_WORD;
    hburst = HBURST_SINGLE;
    htrans = HTRANS_NONSEQ;
    @(posedge hclk);
    cycles = 0;
    while (hreadyout !== 1'b1 && cycles < 16) begin
      @(posedge hclk);
      cycles = cycles + 1;
    end
    if (cycles >= 16) $fatal(1, "AHB4 addr timeout at %h", addr);

    // Data phase: sample HRESP/HRDATA on posedge before NBA update of IDLE cycle
    @(negedge hclk);
    hsel   = 1'b0;
    htrans = HTRANS_IDLE;
    hwdata = value;
    @(posedge hclk);
    cycles = 0;
    while (hreadyout !== 1'b1 && cycles < 16) begin
      @(posedge hclk);
      cycles = cycles + 1;
    end
    if (hresp !== expect_err) $fatal(1, "AHB4 HRESP mismatch at %h: got %b expected %b", addr, hresp, expect_err);
    if (!expect_err && !is_write && hrdata !== value)
      $fatal(1, "AHB4 HRDATA mismatch at %h: got %h expected %h", addr, hrdata, value);
  endtask

  // Exercise the bus with directed requests and check the responses.
  task automatic run;
    // Establish idle bus values before issuing requests.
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
