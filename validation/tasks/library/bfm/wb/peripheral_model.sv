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
//              WishBone B4 Bus Interface                                     //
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

// Connect Wishbone test routines to the bus pins.
interface peripheral_design_if (
  // Clock for Wishbone transfers.
  input logic wb_clk_i
);
  // Wishbone bus controls with active-high reset.
  logic        wb_rst_i;
  logic        req_valid;
  logic        req_write;
  logic [31:0] req_addr;
  logic [31:0] req_wdata;
  logic [ 3:0] req_strb;
  logic        req_ready;
  logic        rsp_valid;
  logic [31:0] rsp_rdata;
  logic        rsp_err;

  // Hold the bus in its idle state during reset.
  task automatic reset_bus;
    wb_rst_i  = 1'b1;
    req_valid = 1'b0;
    req_write = 1'b0;
    req_addr  = 32'h0;
    req_wdata = 32'h0;
    req_strb  = 4'h0;
    repeat (3) @(negedge wb_clk_i);
    wb_rst_i = 1'b0;
    repeat (2) @(negedge wb_clk_i);
  endtask

  // Issue a host command and check the returned data or status.
  task automatic host_access(input logic [31:0] addr,  // Transfer address.
                             input logic [31:0] value,  // Write data or expected readback.
                             input logic [3:0] strb,  // Enabled byte lanes.
                             input logic is_write,  // Write control.
                             /* Expected error indication. */ input bit expect_err);
    // Elapsed clock cycles while waiting for completion.
    int cycles;
    bit done;

    @(negedge wb_clk_i);
    while (req_ready !== 1'b1) @(negedge wb_clk_i);
    req_valid = 1'b1;
    req_write = is_write;
    req_addr  = addr;
    req_wdata = value;
    req_strb  = strb;
    @(posedge wb_clk_i);
    @(negedge wb_clk_i);
    req_valid = 1'b0;

    done = 1'b0;
    for (cycles = 0; cycles < 32 && !done; cycles = cycles + 1) begin
      @(posedge wb_clk_i);
      #1;
      if (rsp_valid === 1'b1) begin
        done = 1'b1;
        if (rsp_err !== expect_err)
          $fatal(1, "BFM WB err mismatch at %h: got %b expected %b", addr, rsp_err, expect_err);
        if (!expect_err && !is_write && rsp_rdata !== value)
          $fatal(1, "BFM WB read mismatch at %h: got %h expected %h", addr, rsp_rdata, value);
      end
    end
    if (!done) $fatal(1, "BFM WB timeout at %h", addr);
  endtask

  // Exercise the bus with directed requests and check the responses.
  task automatic run;
    // Establish idle bus values before issuing requests.
    reset_bus();
    host_access(32'h0000_0004, 32'h1234_5678, 4'b1111, 1'b1, 1'b0);
    host_access(32'h0000_0008, 32'h96a5_5a69, 4'b1111, 1'b1, 1'b0);
    host_access(32'h0000_0004, 32'h1234_5678, 4'b1111, 1'b0, 1'b0);
    host_access(32'h0000_0008, 32'h96a5_5a69, 4'b1111, 1'b0, 1'b0);
    // Partial byte-lane write & readback
    host_access(32'h0000_0004, 32'h00de_ad00, 4'b0110, 1'b1, 1'b0);
    host_access(32'h0000_0004, 32'h12de_ad78, 4'b1111, 1'b0, 1'b0);
    // Out-of-range error check
    host_access(32'h0000_0400, 32'h0000_0000, 4'b1111, 1'b0, 1'b1);
  endtask
endinterface
