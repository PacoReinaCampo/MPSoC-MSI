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
//              TileLink TL-UL Bus Interface                                  //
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

import peripheral_tl_pkg::*;

// Connect TileLink test routines to the bus pins.
interface peripheral_design_if (
  // Clock for TileLink transfers.
  input logic clk
);
  // TileLink bus controls with active-high reset.
  logic        rst;
  logic        a_valid;
  logic        a_ready;
  logic [ 2:0] a_opcode;
  logic [ 2:0] a_param;
  logic [ 2:0] a_size;
  logic [ 7:0] a_source;
  logic [31:0] a_address;
  logic [ 3:0] a_mask;
  logic [31:0] a_data;
  logic        a_corrupt;

  // TileLink response channel.
  logic        d_valid;
  logic        d_ready;
  logic [ 2:0] d_opcode;
  logic [ 1:0] d_param;
  logic [ 2:0] d_size;
  logic [ 7:0] d_source;
  logic        d_sink;
  logic        d_denied;
  logic [31:0] d_data;
  logic        d_corrupt;

  // Hold the bus in its idle state during reset.
  task automatic reset_bus;
    rst       = 1'b1;
    a_valid   = 1'b0;
    a_opcode  = OPCODE_TL_A_GET;
    a_param   = 3'd0;
    a_size    = 3'd2;
    a_source  = 8'd0;
    a_address = 32'h0;
    a_mask    = 4'h0;
    a_data    = 32'h0;
    a_corrupt = 1'b0;
    d_ready   = 1'b0;
    repeat (3) @(negedge clk);
    rst = 1'b0;
    repeat (2) @(negedge clk);
  endtask

  // Send a TileLink request and check the response channel.
  task automatic tl_access(input logic [31:0] addr,  // Transfer address.
                           input logic [31:0] value,  // Write data or expected readback.
                           input logic [3:0] mask,  // Enabled byte lanes.
                           input logic is_write,  // Write control.
                           /* Expected denial flag. */ input bit expect_denied);
    // Elapsed clock cycles while waiting for completion.
    int cycles;
    @(negedge clk);
    a_valid   = 1'b1;
    a_opcode  = is_write ? ((&mask) ? OPCODE_TL_A_PUT_FULL_DATA : OPCODE_TL_A_PUT_PARTIAL_DATA) : OPCODE_TL_A_GET;
    a_param   = 3'd0;
    a_size    = 3'd2;
    a_source  = 8'h03;
    a_address = addr;
    a_mask    = mask;
    a_data    = value;
    a_corrupt = 1'b0;
    cycles    = 0;
    @(posedge clk);
    while (a_ready !== 1'b1 && cycles < 16) begin
      @(posedge clk);
      cycles = cycles + 1;
    end
    if (cycles >= 16) $fatal(1, "TL Channel A timeout at %h", addr);

    @(negedge clk);
    a_valid = 1'b0;
    d_ready = 1'b1;
    cycles  = 0;
    @(posedge clk);
    while (d_valid !== 1'b1 && cycles < 16) begin
      @(posedge clk);
      cycles = cycles + 1;
    end
    if (cycles >= 16) $fatal(1, "TL Channel D timeout at %h", addr);
    if (d_denied !== expect_denied)
      $fatal(1, "TL d_denied mismatch at %h: got %b expected %b", addr, d_denied, expect_denied);
    if (!expect_denied && !is_write && d_data !== value)
      $fatal(1, "TL d_data mismatch at %h: got %h expected %h", addr, d_data, value);
    @(negedge clk);
    d_ready = 1'b0;
  endtask

  // Exercise the bus with directed requests and check the responses.
  task automatic run;
    // Establish idle bus values before issuing requests.
    reset_bus();
    tl_access(32'h0000_0004, 32'h1234_5678, 4'b1111, 1'b1, 1'b0);
    tl_access(32'h0000_0404, 32'hcafe_babe, 4'b1111, 1'b1, 1'b0);
    tl_access(32'h0000_0004, 32'h1234_5678, 4'b1111, 1'b0, 1'b0);
    tl_access(32'h0000_0404, 32'hcafe_babe, 4'b1111, 1'b0, 1'b0);
    tl_access(32'h0000_0404, 32'h00aa_00bb, 4'b0101, 1'b1, 1'b0);
    tl_access(32'h0000_0404, 32'hcaaa_babb, 4'b1111, 1'b0, 1'b0);
    tl_access(32'h0000_0800, 32'h0000_0000, 4'b1111, 1'b0, 1'b1);
  endtask
endinterface
