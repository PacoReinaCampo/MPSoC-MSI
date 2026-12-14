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

interface peripheral_design_if (
  input logic PCLK
);
  logic        PRESETn;
  logic        PSEL;
  logic        PENABLE;
  logic [31:0] PADDR;
  logic [31:0] PWDATA;
  logic [31:0] PRDATA;
  logic        PWRITE;
  logic [ 3:0] PSTRB;
  logic [ 2:0] PPROT;
  logic        PREADY;
  logic        PSLVERR;

  task automatic reset_bus;
    PRESETn = 1'b0;
    PSEL    = 1'b0;
    PENABLE = 1'b0;
    PADDR   = 32'h0;
    PWDATA  = 32'h0;
    PWRITE  = 1'b0;
    PSTRB   = 4'h0;
    PPROT   = PPROT_NORMAL;
    repeat (3) @(negedge PCLK);
    PRESETn = 1'b1;
    repeat (2) @(negedge PCLK);
  endtask

  task automatic apb_access(
    input logic [31:0] addr,
    input logic [31:0] value,
    input logic [ 3:0] strb,
    input logic        is_write,
    input bit          expect_err
  );
    int cycles;
    // SETUP phase
    @(negedge PCLK);
    PSEL    = 1'b1;
    PENABLE = 1'b0;
    PADDR   = addr;
    PWDATA  = value;
    PWRITE  = is_write;
    PSTRB   = strb;
    PPROT   = PPROT_NORMAL;
    @(posedge PCLK);

    // ACCESS phase
    @(negedge PCLK);
    PENABLE = 1'b1;
    cycles  = 0;
    @(posedge PCLK);
    #1;
    while (PREADY !== 1'b1 && cycles < 16) begin
      @(posedge PCLK);
      #1;
      cycles = cycles + 1;
    end
    if (cycles >= 16) $fatal(1, "APB4 timeout at %h", addr);
    if (PSLVERR !== expect_err)
      $fatal(1, "APB4 PSLVERR mismatch at %h: got %b expected %b", addr, PSLVERR, expect_err);
    if (!expect_err && !is_write && PRDATA !== value)
      $fatal(1, "APB4 PRDATA mismatch at %h: got %h expected %h", addr, PRDATA, value);

    @(negedge PCLK);
    PSEL    = 1'b0;
    PENABLE = 1'b0;
  endtask

  task automatic run;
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
