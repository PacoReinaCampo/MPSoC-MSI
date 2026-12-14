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

interface peripheral_design_if (
  input logic ACLK
);
  logic        ARESETn;
  logic [ 3:0] AWID;
  logic [31:0] AWADDR;
  logic [ 7:0] AWLEN;
  logic [ 2:0] AWSIZE;
  logic [ 1:0] AWBURST;
  logic        AWLOCK;
  logic [ 3:0] AWCACHE;
  logic [ 2:0] AWPROT;
  logic [ 3:0] AWQOS;
  logic [ 3:0] AWREGION;
  logic        AWVALID;
  logic        AWREADY;

  logic [31:0] WDATA;
  logic [ 3:0] WSTRB;
  logic        WLAST;
  logic        WVALID;
  logic        WREADY;

  logic [ 3:0] BID;
  logic [ 1:0] BRESP;
  logic        BVALID;
  logic        BREADY;

  logic [ 3:0] ARID;
  logic [31:0] ARADDR;
  logic [ 7:0] ARLEN;
  logic [ 2:0] ARSIZE;
  logic [ 1:0] ARBURST;
  logic        ARLOCK;
  logic [ 3:0] ARCACHE;
  logic [ 2:0] ARPROT;
  logic [ 3:0] ARQOS;
  logic [ 3:0] ARREGION;
  logic        ARVALID;
  logic        ARREADY;

  logic [ 3:0] RID;
  logic [31:0] RDATA;
  logic [ 1:0] RRESP;
  logic        RLAST;
  logic        RVALID;
  logic        RREADY;

  task automatic reset_bus;
    ARESETn  = 1'b0;
    AWID     = 4'h0;
    AWADDR   = 32'h0;
    AWLEN    = 8'd0;
    AWSIZE   = AXI_BURST_SIZE_WORD;
    AWBURST  = AXI_BURST_TYPE_INCR;
    AWLOCK   = 1'b0;
    AWCACHE  = 4'h0;
    AWPROT   = AXI_PROTECTION_NORMAL;
    AWQOS    = 4'h0;
    AWREGION = 4'h0;
    AWVALID  = 1'b0;
    WDATA    = 32'h0;
    WSTRB    = 4'h0;
    WLAST    = 1'b0;
    WVALID   = 1'b0;
    BREADY   = 1'b0;
    ARID     = 4'h0;
    ARADDR   = 32'h0;
    ARLEN    = 8'd0;
    ARSIZE   = AXI_BURST_SIZE_WORD;
    ARBURST  = AXI_BURST_TYPE_INCR;
    ARLOCK   = 1'b0;
    ARCACHE  = 4'h0;
    ARPROT   = AXI_PROTECTION_NORMAL;
    ARQOS    = 4'h0;
    ARREGION = 4'h0;
    ARVALID  = 1'b0;
    RREADY   = 1'b0;
    repeat (3) @(negedge ACLK);
    ARESETn  = 1'b1;
    repeat (2) @(negedge ACLK);
  endtask

  task automatic axi_write(
    input logic [31:0] addr,
    input logic [31:0] data,
    input logic [ 3:0] strb,
    input logic [ 1:0] exp_resp
  );
    int cycles;
    @(negedge ACLK);
    AWID    = 4'h1;
    AWADDR  = addr;
    AWLEN   = 8'd0;
    AWSIZE  = AXI_BURST_SIZE_WORD;
    AWBURST = AXI_BURST_TYPE_INCR;
    AWVALID = 1'b1;
    cycles  = 0;
    @(posedge ACLK);
    while (AWREADY !== 1'b1 && cycles < 16) begin
      @(posedge ACLK);
      cycles = cycles + 1;
    end
    if (cycles >= 16) $fatal(1, "AXI4 AW timeout at %h", addr);
    @(negedge ACLK);
    AWVALID = 1'b0;

    WDATA  = data;
    WSTRB  = strb;
    WLAST  = 1'b1;
    WVALID = 1'b1;
    cycles = 0;
    @(posedge ACLK);
    while (WREADY !== 1'b1 && cycles < 16) begin
      @(posedge ACLK);
      cycles = cycles + 1;
    end
    if (cycles >= 16) $fatal(1, "AXI4 W timeout at %h", addr);
    @(negedge ACLK);
    WVALID = 1'b0;
    WLAST  = 1'b0;
    BREADY = 1'b1;

    cycles = 0;
    @(posedge ACLK);
    while (BVALID !== 1'b1 && cycles < 16) begin
      @(posedge ACLK);
      cycles = cycles + 1;
    end
    if (cycles >= 16) $fatal(1, "AXI4 B timeout at %h", addr);
    if (BRESP !== exp_resp)
      $fatal(1, "AXI4 BRESP mismatch at %h: got %b expected %b", addr, BRESP, exp_resp);
    @(negedge ACLK);
    BREADY = 1'b0;
  endtask

  task automatic axi_read(
    input logic [31:0] addr,
    input logic [31:0] exp_data,
    input logic [ 1:0] exp_resp
  );
    int cycles;
    @(negedge ACLK);
    ARID    = 4'h2;
    ARADDR  = addr;
    ARLEN   = 8'd0;
    ARSIZE  = AXI_BURST_SIZE_WORD;
    ARBURST = AXI_BURST_TYPE_INCR;
    ARVALID = 1'b1;
    cycles  = 0;
    @(posedge ACLK);
    while (ARREADY !== 1'b1 && cycles < 16) begin
      @(posedge ACLK);
      cycles = cycles + 1;
    end
    if (cycles >= 16) $fatal(1, "AXI4 AR timeout at %h", addr);
    @(negedge ACLK);
    ARVALID = 1'b0;
    RREADY  = 1'b1;

    cycles = 0;
    @(posedge ACLK);
    while (RVALID !== 1'b1 && cycles < 16) begin
      @(posedge ACLK);
      cycles = cycles + 1;
    end
    if (cycles >= 16) $fatal(1, "AXI4 R timeout at %h", addr);
    if (RRESP !== exp_resp)
      $fatal(1, "AXI4 RRESP mismatch at %h: got %b expected %b", addr, RRESP, exp_resp);
    if (exp_resp == AXI_RESPONSE_OKAY && RDATA !== exp_data)
      $fatal(1, "AXI4 RDATA mismatch at %h: got %h expected %h", addr, RDATA, exp_data);
    @(negedge ACLK);
    RREADY = 1'b0;
  endtask

  task automatic run;
    reset_bus();
    axi_write(32'h0000_0004, 32'h1234_5678, 4'b1111, AXI_RESPONSE_OKAY);
    axi_write(32'h0000_0404, 32'hcafe_babe, 4'b1111, AXI_RESPONSE_OKAY);
    axi_read (32'h0000_0004, 32'h1234_5678, AXI_RESPONSE_OKAY);
    axi_read (32'h0000_0404, 32'hcafe_babe, AXI_RESPONSE_OKAY);
    axi_write(32'h0000_0404, 32'h00aa_00bb, 4'b0101, AXI_RESPONSE_OKAY);
    axi_read (32'h0000_0404, 32'hcaaa_babb, AXI_RESPONSE_OKAY);
    axi_read (32'h0000_0800, 32'h0000_0000, AXI_RESPONSE_DECODE_ERROR);
  endtask
endinterface
