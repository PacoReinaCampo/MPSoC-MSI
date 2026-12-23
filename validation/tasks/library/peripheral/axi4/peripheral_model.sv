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

import peripheral_axi4_pkg::*;

// Connect AXI4 test routines to the bus pins.
interface peripheral_design_if (
  // Clock for AXI4 transfers.
  input logic aclk
);
  // AXI4 bus controls with active-low reset.
  logic        areset_n;
  logic [ 3:0] awid;
  logic [31:0] awaddr;
  logic [ 7:0] awlen;
  logic [ 2:0] awsize;
  logic [ 1:0] awburst;
  logic        awlock;
  logic [ 3:0] awcache;
  logic [ 2:0] awprot;
  logic [ 3:0] awqos;
  logic [ 3:0] awregion;
  logic        awvalid;
  logic        awready;

  // Write data and byte lane strobes.
  logic [31:0] wdata;
  logic [ 3:0] wstrb;
  logic        wlast;
  logic        wvalid;
  logic        wready;

  // Write response from the target.
  logic [3:0] bid;
  logic [1:0] bresp;
  logic       bvalid;
  logic       bready;

  // AXI read address and burst attributes.
  logic [ 3:0] arid;
  logic [31:0] araddr;
  logic [ 7:0] arlen;
  logic [ 2:0] arsize;
  logic [ 1:0] arburst;
  logic        arlock;
  logic [ 3:0] arcache;
  logic [ 2:0] arprot;
  logic [ 3:0] arqos;
  logic [ 3:0] arregion;
  logic        arvalid;
  logic        arready;

  // Read response and returned data.
  logic [ 3:0] rid;
  logic [31:0] rdata;
  logic [ 1:0] rresp;
  logic        rlast;
  logic        rvalid;
  logic        rready;

  // Hold the bus in its idle state during reset.
  task automatic reset_bus;
    areset_n = 1'b0;
    awid     = 4'h0;
    awaddr   = 32'h0;
    awlen    = 8'd0;
    awsize   = AXI_BURST_SIZE_WORD;
    awburst  = AXI_BURST_TYPE_INCR;
    awlock   = 1'b0;
    awcache  = 4'h0;
    awprot   = AXI_PROTECTION_NORMAL;
    awqos    = 4'h0;
    awregion = 4'h0;
    awvalid  = 1'b0;
    wdata    = 32'h0;
    wstrb    = 4'h0;
    wlast    = 1'b0;
    wvalid   = 1'b0;
    bready   = 1'b0;
    arid     = 4'h0;
    araddr   = 32'h0;
    arlen    = 8'd0;
    arsize   = AXI_BURST_SIZE_WORD;
    arburst  = AXI_BURST_TYPE_INCR;
    arlock   = 1'b0;
    arcache  = 4'h0;
    arprot   = AXI_PROTECTION_NORMAL;
    arqos    = 4'h0;
    arregion = 4'h0;
    arvalid  = 1'b0;
    rready   = 1'b0;
    repeat (3) @(negedge aclk);
    areset_n = 1'b1;
    repeat (2) @(negedge aclk);
  endtask

  // Check the response after issuing write address and data.
  task automatic axi_write(input logic [31:0] addr,  // Transfer address.
                           input logic [31:0] data,  // Write payload.
                           input logic [3:0] strb,  // Enabled byte lanes.
                           /* Expected response code. */ input logic [1:0] exp_resp);
    // Elapsed clock cycles while waiting for completion.
    int cycles;
    @(negedge aclk);
    awid    = 4'h1;
    awaddr  = addr;
    awlen   = 8'd0;
    awsize  = AXI_BURST_SIZE_WORD;
    awburst = AXI_BURST_TYPE_INCR;
    awvalid = 1'b1;
    cycles  = 0;
    @(posedge aclk);
    while (awready !== 1'b1 && cycles < 16) begin
      @(posedge aclk);
      cycles = cycles + 1;
    end
    if (cycles >= 16) $fatal(1, "AXI4 AW timeout at %h", addr);
    @(negedge aclk);
    awvalid = 1'b0;

    wdata  = data;
    wstrb  = strb;
    wlast  = 1'b1;
    wvalid = 1'b1;
    cycles = 0;
    @(posedge aclk);
    while (wready !== 1'b1 && cycles < 16) begin
      @(posedge aclk);
      cycles = cycles + 1;
    end
    if (cycles >= 16) $fatal(1, "AXI4 W timeout at %h", addr);
    @(negedge aclk);
    wvalid = 1'b0;
    wlast  = 1'b0;
    bready = 1'b1;

    cycles = 0;
    @(posedge aclk);
    while (bvalid !== 1'b1 && cycles < 16) begin
      @(posedge aclk);
      cycles = cycles + 1;
    end
    if (cycles >= 16) $fatal(1, "AXI4 B timeout at %h", addr);
    if (bresp !== exp_resp) $fatal(1, "AXI4 BRESP mismatch at %h: got %b expected %b", addr, bresp, exp_resp);
    @(negedge aclk);
    bready = 1'b0;
  endtask

  // Compare the read data and response with the expected values.
  task automatic axi_read(input logic [31:0] addr,  // Transfer address.
                          input logic [31:0] exp_data,  // Expected read data.
                          /* Expected response code. */ input logic [1:0] exp_resp);
    // Elapsed clock cycles while waiting for completion.
    int cycles;
    @(negedge aclk);
    arid    = 4'h2;
    araddr  = addr;
    arlen   = 8'd0;
    arsize  = AXI_BURST_SIZE_WORD;
    arburst = AXI_BURST_TYPE_INCR;
    arvalid = 1'b1;
    cycles  = 0;
    @(posedge aclk);
    while (arready !== 1'b1 && cycles < 16) begin
      @(posedge aclk);
      cycles = cycles + 1;
    end
    if (cycles >= 16) $fatal(1, "AXI4 AR timeout at %h", addr);
    @(negedge aclk);
    arvalid = 1'b0;
    rready  = 1'b1;

    cycles = 0;
    @(posedge aclk);
    while (rvalid !== 1'b1 && cycles < 16) begin
      @(posedge aclk);
      cycles = cycles + 1;
    end
    if (cycles >= 16) $fatal(1, "AXI4 R timeout at %h", addr);
    if (rresp !== exp_resp) $fatal(1, "AXI4 RRESP mismatch at %h: got %b expected %b", addr, rresp, exp_resp);
    if (exp_resp == AXI_RESPONSE_OKAY && rdata !== exp_data)
      $fatal(1, "AXI4 RDATA mismatch at %h: got %h expected %h", addr, rdata, exp_data);
    @(negedge aclk);
    rready = 1'b0;
  endtask

  // Exercise the bus with directed requests and check the responses.
  task automatic run;
    // Establish idle bus values before issuing requests.
    reset_bus();
    axi_write(32'h0000_0004, 32'h1234_5678, 4'b1111, AXI_RESPONSE_OKAY);
    axi_write(32'h0000_0404, 32'hcafe_babe, 4'b1111, AXI_RESPONSE_OKAY);
    axi_read(32'h0000_0004, 32'h1234_5678, AXI_RESPONSE_OKAY);
    axi_read(32'h0000_0404, 32'hcafe_babe, AXI_RESPONSE_OKAY);
    axi_write(32'h0000_0404, 32'h00aa_00bb, 4'b0101, AXI_RESPONSE_OKAY);
    axi_read(32'h0000_0404, 32'hcaaa_babb, AXI_RESPONSE_OKAY);
    axi_read(32'h0000_0800, 32'h0000_0000, AXI_RESPONSE_DECODE_ERROR);
  endtask
endinterface
