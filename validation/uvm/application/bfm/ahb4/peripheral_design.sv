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
//              UVM BFM Design Wrapper                                        //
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

// Connect the AHB4 bus functional models to the host test interface.
module peripheral_design #(
  // Bus geometry and configuration parameters.
  parameter PLEN      = 32,
  parameter XLEN      = 32,
  parameter MEM_DEPTH = 256
) (
  // Clock for AHB4 transfers.
  input logic hclk,
  input logic hreset_n,

  // Host command and response handshakes.
  input  logic              req_valid,
  input  logic              req_write,
  input  logic [  PLEN-1:0] req_addr,
  input  logic [  XLEN-1:0] req_wdata,
  input  logic [XLEN/8-1:0] req_strb,
  output logic              req_ready,
  output logic              rsp_valid,
  output logic [  XLEN-1:0] rsp_rdata,
  output logic              rsp_err
);
  import peripheral_ahb4_pkg::*;

  // AHB address, data and transfer handshakes.
  logic            hsel;
  logic [PLEN-1:0] haddr;
  logic [XLEN-1:0] hwdata;
  logic [XLEN-1:0] hrdata_slv;
  logic [XLEN-1:0] hrdata;
  logic            hwrite;
  logic [     2:0] hsize;
  logic [     2:0] hburst;
  logic [     3:0] hprot;
  logic [     1:0] htrans;
  logic            hmastlock;
  logic            hready;
  logic            hreadyout_slv;
  logic            hresp_slv;
  logic            hresp;

  // Address checks for requests outside the implemented memory.
  logic addr_oob;
  logic oob_q;
  logic unused_strb;

  assign unused_strb = ^req_strb;
  assign addr_oob    = (haddr[PLEN-1:10] != '0);
  assign hready      = oob_q ? 1'b1 : hreadyout_slv;
  assign hresp       = oob_q ? HRESP_ERROR : hresp_slv;
  assign hrdata      = oob_q ? '0 : hrdata_slv;

  // Track the response to an unmapped address.
  always_ff @(posedge hclk or negedge hreset_n) begin : p_decode_error
    if (!hreset_n) begin
      oob_q <= 1'b0;
    end else if (hready) begin
      oob_q <= hsel && (htrans == HTRANS_NONSEQ || htrans == HTRANS_SEQ) && addr_oob;
    end
  end

  // Translate host commands into bus transfers.
  peripheral_bfm_master_ahb4 #(
    .PLEN(PLEN),
    .XLEN(XLEN)
  ) u_bfm_master (
    .hreset_n (hreset_n),
    .hclk     (hclk),
    .req_valid(req_valid),
    .req_write(req_write),
    .req_addr (req_addr),
    .req_wdata(req_wdata),
    .req_size (3'b010),
    .req_ready(req_ready),
    .rsp_valid(rsp_valid),
    .rsp_rdata(rsp_rdata),
    .rsp_err  (rsp_err),
    .hsel     (hsel),
    .haddr    (haddr),
    .hwdata   (hwdata),
    .hrdata   (hrdata),
    .hwrite   (hwrite),
    .hsize    (hsize),
    .hburst   (hburst),
    .hprot    (hprot),
    .htrans   (htrans),
    .hmastlock(hmastlock),
    .hready   (hready),
    .hresp    (hresp)
  );

  // Service the bus with the functional target model.
  peripheral_bfm_slave_ahb4 #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_bfm_slave (
    .hreset_n (hreset_n),
    .hclk     (hclk),
    .hsel     (hsel && !addr_oob),
    .haddr    (haddr),
    .hwdata   (hwdata),
    .hrdata   (hrdata_slv),
    .hwrite   (hwrite),
    .hsize    (hsize),
    .hburst   (hburst),
    .hprot    (hprot),
    .htrans   (htrans),
    .hmastlock(hmastlock),
    .hready   (hready),
    .hreadyout(hreadyout_slv),
    .hresp    (hresp_slv)
  );
endmodule
