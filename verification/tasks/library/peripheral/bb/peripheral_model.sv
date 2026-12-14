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
//              BackBone Bus Interface                                        //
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

import peripheral_bb_pkg::*;

interface peripheral_design_if (
  input logic mclk
);
  logic        puc_rst;
  logic [31:0] per_addr;
  logic        per_en;
  logic [ 3:0] per_we;
  logic [31:0] per_din;
  logic [31:0] per_dout;
  logic        per_ready;
  logic        per_error;

  task automatic reset_bus;
    puc_rst  = 1'b1;
    per_addr = 32'h0;
    per_en   = 1'b0;
    per_we   = 4'h0;
    per_din  = 32'h0;
    repeat (3) @(negedge mclk);
    puc_rst  = 1'b0;
    repeat (2) @(negedge mclk);
  endtask

  task automatic bb_access(
    input logic [31:0] addr,
    input logic [31:0] value,
    input logic [ 3:0] we,
    input bit          expect_err
  );
    int cycles;
    @(negedge mclk);
    per_addr = addr;
    per_en   = 1'b1;
    per_we   = we;
    per_din  = value;
    cycles   = 0;
    @(posedge mclk);
    #1;
    while (per_ready !== 1'b1 && cycles < 16) begin
      @(posedge mclk);
      #1;
      cycles = cycles + 1;
    end
    if (cycles >= 16) $fatal(1, "BB timeout at %h", addr);
    if (per_error !== expect_err)
      $fatal(1, "BB per_error mismatch at %h: got %b expected %b", addr, per_error, expect_err);
    if (!expect_err && (we == 4'h0) && per_dout !== value)
      $fatal(1, "BB per_dout mismatch at %h: got %h expected %h", addr, per_dout, value);
    @(negedge mclk);
    per_en = 1'b0;
    per_we = 4'h0;
  endtask

  task automatic run;
    reset_bus();
    bb_access(32'h0000_0004, 32'h1234_5678, 4'b1111, 1'b0);
    bb_access(32'h0000_0404, 32'hcafe_babe, 4'b1111, 1'b0);
    bb_access(32'h0000_0004, 32'h1234_5678, 4'b0000, 1'b0);
    bb_access(32'h0000_0404, 32'hcafe_babe, 4'b0000, 1'b0);
    bb_access(32'h0000_0404, 32'h00aa_00bb, 4'b0101, 1'b0);
    bb_access(32'h0000_0404, 32'hcaaa_babb, 4'b0000, 1'b0);
    bb_access(32'h0000_0800, 32'h0000_0000, 4'b0000, 1'b1);
  endtask
endinterface
