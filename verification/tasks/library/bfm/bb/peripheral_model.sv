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
//              Tasks BFM Model Interface                                     //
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
  logic                     req_valid;
  logic                     req_write;
  logic [BB_ADDR_WIDTH-1:0] req_addr;
  logic [BB_DATA_WIDTH-1:0] req_wdata;
  logic [  BB_WE_WIDTH-1:0] req_strb;
  logic                     req_ready;
  logic                     rsp_valid;
  logic [BB_DATA_WIDTH-1:0] rsp_rdata;

  // Hold the bus in its idle state during reset.
  task automatic reset_bus;
    puc_rst   = 1'b1;
    req_valid = 1'b0;
    req_write = 1'b0;
    req_addr  = 14'h0000;
    req_wdata = 16'h0000;
    req_strb  = 2'b00;
    repeat (3) @(negedge mclk);
    puc_rst = 1'b0;
    repeat (2) @(negedge mclk);
  endtask

  // Issue a host command and check the returned data or status.
  task automatic host_access(input logic [BB_ADDR_WIDTH-1:0] addr,  // Transfer address.
                             input logic [BB_DATA_WIDTH-1:0] value,  // Write data or expected readback.
                             input logic [BB_WE_WIDTH-1:0] strb,  // Enabled byte lanes.
                             /* Write control. */ input logic is_write);
    // Elapsed clock cycles while waiting for completion.
    int cycles;
    bit done;

    @(negedge mclk);
    while (req_ready !== 1'b1) @(negedge mclk);
    req_valid = 1'b1;
    req_write = is_write;
    req_addr  = addr;
    req_wdata = value;
    req_strb  = strb;
    @(posedge mclk);
    @(negedge mclk);
    req_valid = 1'b0;

    done = 1'b0;
    for (cycles = 0; cycles < 32 && !done; cycles = cycles + 1) begin
      @(posedge mclk);
      #1;
      if (rsp_valid === 1'b1) begin
        done = 1'b1;
        if (is_write && rsp_rdata !== 16'h0000)
          $fatal(1, "BFM BB OR-bus per_dout must be 0x0000 during write at %h, got %h", addr, rsp_rdata);
        if (!is_write && rsp_rdata !== value)
          $fatal(1, "BFM BB read mismatch at %h: got %h expected %h", addr, rsp_rdata, value);
      end
    end
    if (!done) $fatal(1, "BFM BB timeout at %h", addr);
  endtask

  // Exercise the bus with directed requests and check the responses.
  task automatic run;
    // Establish idle bus values before issuing requests.
    reset_bus();
    // Verify reset values (CNTRL1..CNTRL4)
    host_access(BB_BASE_WORD + 14'd0, 16'h0000, 2'b00, 1'b0);
    host_access(BB_BASE_WORD + 14'd1, 16'h0000, 2'b00, 1'b0);
    // 16-bit full writes and readbacks (CNTRL1..CNTRL4)
    host_access(BB_BASE_WORD + 14'd0, 16'h1234, 2'b11, 1'b1);
    host_access(BB_BASE_WORD + 14'd1, 16'h96a5, 2'b11, 1'b1);
    host_access(BB_BASE_WORD + 14'd2, 16'h5a69, 2'b11, 1'b1);
    host_access(BB_BASE_WORD + 14'd3, 16'habcd, 2'b11, 1'b1);
    host_access(BB_BASE_WORD + 14'd0, 16'h1234, 2'b00, 1'b0);
    host_access(BB_BASE_WORD + 14'd1, 16'h96a5, 2'b00, 1'b0);
    host_access(BB_BASE_WORD + 14'd2, 16'h5a69, 2'b00, 1'b0);
    host_access(BB_BASE_WORD + 14'd3, 16'habcd, 2'b00, 1'b0);
    // Byte-lane writes (per_we[0] low byte, per_we[1] high byte)
    host_access(BB_BASE_WORD + 14'd0, 16'h00ef, 2'b01, 1'b1);
    host_access(BB_BASE_WORD + 14'd0, 16'h12ef, 2'b00, 1'b0);
    host_access(BB_BASE_WORD + 14'd1, 16'hbe00, 2'b10, 1'b1);
    host_access(BB_BASE_WORD + 14'd1, 16'hbea5, 2'b00, 1'b0);
    // Unselected address must return 0x0000 (BackBone Bus OR-bus)
    host_access(14'h0010, 16'h0000, 2'b00, 1'b0);
  endtask
endinterface
