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
//              AMBA4 APB4 Bus Interface                                      //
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

import peripheral_apb4_pkg::*;

// Connect APB4 test routines to the bus pins.
interface peripheral_design_if (
  // Clock for APB4 transfers.
  input logic pclk
);
  // APB4 bus controls with active-low reset.
  logic        preset_n;
  logic        psel;
  logic        penable;
  logic [31:0] paddr;
  logic [31:0] pwdata;
  logic [31:0] prdata;
  logic        pwrite;
  logic [ 3:0] pstrb;
  logic [ 2:0] pprot;
  logic        pready;
  logic        pslverr;

  // Hold the bus in its idle state during reset.
  task automatic reset_bus;
    preset_n = 1'b0;
    psel     = 1'b0;
    penable  = 1'b0;
    paddr    = 32'h0;
    pwdata   = 32'h0;
    pwrite   = 1'b0;
    pstrb    = 4'h0;
    pprot    = PPROT_NORMAL;
    repeat (3) @(negedge pclk);
    preset_n = 1'b1;
    repeat (2) @(negedge pclk);
  endtask

  // Drive setup and access phases and check the APB response.
  task automatic apb_access(input logic [31:0] addr,  // Transfer address.
                            input logic [31:0] value,  // Write data or expected readback.
                            input logic [3:0] strb,  // Enabled byte lanes.
                            input logic is_write,  // Write control.
                            /* Expected error indication. */ input bit expect_err);
    // Elapsed clock cycles while waiting for completion.
    int cycles;
    // SETUP phase
    @(negedge pclk);
    psel    = 1'b1;
    penable = 1'b0;
    paddr   = addr;
    pwdata  = value;
    pwrite  = is_write;
    pstrb   = strb;
    pprot   = PPROT_NORMAL;
    @(posedge pclk);

    // ACCESS phase
    @(negedge pclk);
    penable = 1'b1;
    cycles  = 0;
    @(posedge pclk);
    #1;
    while (pready !== 1'b1 && cycles < 16) begin
      @(posedge pclk);
      #1;
      cycles = cycles + 1;
    end
    if (cycles >= 16) $fatal(1, "APB4 timeout at %h", addr);
    if (pslverr !== expect_err) $fatal(1, "APB4 PSLVERR mismatch at %h: got %b expected %b", addr, pslverr, expect_err);
    if (!expect_err && !is_write && prdata !== value)
      $fatal(1, "APB4 PRDATA mismatch at %h: got %h expected %h", addr, prdata, value);

    @(negedge pclk);
    psel    = 1'b0;
    penable = 1'b0;
  endtask

  // Exercise the bus with directed requests and check the responses.
  task automatic run;
    // Establish idle bus values before issuing requests.
    reset_bus();
    // Slave 0 & Slave 1 writes
    apb_access(32'h0000_0004, 32'h1234_5678, 4'b1111, 1'b1, 1'b0);
    apb_access(32'h0000_0404, 32'hcafe_babe, 4'b1111, 1'b1, 1'b0);
    // Readback
    apb_access(32'h0000_0004, 32'h1234_5678, 4'b1111, 1'b0, 1'b0);
    apb_access(32'h0000_0404, 32'hcafe_babe, 4'b1111, 1'b0, 1'b0);
    // Partial byte-lane write on Slave 1
    apb_access(32'h0000_0404, 32'h00aa_00bb, 4'b0101, 1'b1, 1'b0);
    apb_access(32'h0000_0404, 32'hcaaa_babb, 4'b1111, 1'b0, 1'b0);
    // Unmapped decode error check
    apb_access(32'h0000_0800, 32'h0000_0000, 4'b1111, 1'b0, 1'b1);
  endtask
endinterface
