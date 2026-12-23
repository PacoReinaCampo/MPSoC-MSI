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

// Connect BB test routines to the bus pins.
interface peripheral_design_if (
  // Clock for BB transfers.
  input logic mclk
);
  // BB bus controls with active-high reset.
  logic                     puc_rst;
  logic [BB_ADDR_WIDTH-1:0] per_addr;
  logic                     per_en;
  logic [  BB_WE_WIDTH-1:0] per_we;
  logic [BB_DATA_WIDTH-1:0] per_din;
  logic [BB_DATA_WIDTH-1:0] per_dout;

  // Hold the bus in its idle state during reset.
  task automatic reset_bus;
    puc_rst  = 1'b1;
    per_addr = 14'h0000;
    per_en   = 1'b0;
    per_we   = 2'b00;
    per_din  = 16'h0000;
    repeat (3) @(negedge mclk);
    puc_rst = 1'b0;
    repeat (2) @(negedge mclk);
  endtask

  // Drive a register write with the requested byte enables.
  task automatic write_reg(input logic [BB_ADDR_WIDTH-1:0] addr,  // Transfer address.
                           input logic [BB_DATA_WIDTH-1:0] value,  // Write data or expected readback.
                           /* Write control. */ input logic [BB_WE_WIDTH-1:0] we);
    @(negedge mclk);
    per_addr = addr;
    per_din  = value;
    per_en   = 1'b1;
    per_we   = we;
    #1;
    if (per_dout !== 16'h0000) $fatal(1, "BB per_dout must be 0x0000 during write at %h, got %h", addr, per_dout);
    @(posedge mclk);
    @(negedge mclk);
    per_en = 1'b0;
    per_we = 2'b00;
    #1;
    if (per_dout !== 16'h0000) $fatal(1, "BB per_dout must be 0x0000 when idle, got %h", per_dout);
  endtask

  // Read the selected register and check its value.
  task automatic read_reg(input logic [BB_ADDR_WIDTH-1:0] addr,  // Transfer address.
                          /* Expected read data. */ input logic [BB_DATA_WIDTH-1:0] expected);
    @(negedge mclk);
    per_addr = addr;
    per_din  = 16'h0000;
    per_en   = 1'b1;
    per_we   = 2'b00;
    #1;
    if (per_dout !== expected) $fatal(1, "BB read at %h returned %h, expected %h", addr, per_dout, expected);
    @(posedge mclk);
    @(negedge mclk);
    per_en = 1'b0;
    #1;
    if (per_dout !== 16'h0000) $fatal(1, "BB per_dout must be 0x0000 when idle, got %h", per_dout);
  endtask

  // Exercise the bus with directed requests and check the responses.
  task automatic run;
    // Establish idle bus values before issuing requests.
    reset_bus();
    // Reset value checks (Slave 0 & Slave 1)
    read_reg(BB_BASE_WORD + 14'd0, 16'h0000);
    read_reg(BB_BASE_WORD + 14'd4, 16'h0000);
    // Full 16-bit writes across Slave 0 (CNTRL1..CNTRL4) and Slave 1
    write_reg(BB_BASE_WORD + 14'd0, 16'h1234, 2'b11);
    write_reg(BB_BASE_WORD + 14'd1, 16'h96a5, 2'b11);
    write_reg(BB_BASE_WORD + 14'd4, 16'hcafe, 2'b11);
    write_reg(BB_BASE_WORD + 14'd5, 16'hbabe, 2'b11);
    read_reg(BB_BASE_WORD + 14'd0, 16'h1234);
    read_reg(BB_BASE_WORD + 14'd1, 16'h96a5);
    read_reg(BB_BASE_WORD + 14'd4, 16'hcafe);
    read_reg(BB_BASE_WORD + 14'd5, 16'hbabe);
    // Byte-lane writes (per_we[0] low byte, per_we[1] high byte)
    write_reg(BB_BASE_WORD + 14'd0, 16'h00ef, 2'b01);
    read_reg(BB_BASE_WORD + 14'd0, 16'h12ef);
    write_reg(BB_BASE_WORD + 14'd4, 16'h5a00, 2'b10);
    read_reg(BB_BASE_WORD + 14'd4, 16'h5afe);
    // Unselected address must drive 0x0000 (BackBone Bus OR-bus)
    read_reg(14'h0010, 16'h0000);
  endtask
endinterface
