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
//              Peripheral-BFM for MPSoC                                      //
//              Bus Functional Model Slave                                    //
//              AMBA4 AHB-Lite Bus Interface                                  //
//                                                                            //
////////////////////////////////////////////////////////////////////////////////
// Copyright (c) 2018-2019 by the author(s)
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

// Service AHB4 transactions using local storage.
module peripheral_bfm_slave_ahb4 #(
  // Bus geometry and configuration parameters.
  parameter PLEN      = 64,
  parameter XLEN      = 64,
  parameter MEM_DEPTH = 256
) (
  // Global Signals
  input logic hreset_n,
  input logic hclk,

  // AHB4 Slave Interface
  input  logic            hsel,
  input  logic [PLEN-1:0] haddr,
  input  logic [XLEN-1:0] hwdata,
  output logic [XLEN-1:0] hrdata,
  input  logic            hwrite,
  input  logic [     2:0] hsize,
  input  logic [     2:0] hburst,
  input  logic [     3:0] hprot,
  input  logic [     1:0] htrans,
  input  logic            hmastlock,
  input  logic            hready,
  output logic            hreadyout,
  output logic            hresp
);

  import peripheral_ahb4_pkg::*;

  // Address geometry of the word array.
  localparam BYTES_PER_WORD = XLEN / 8;
  localparam WORD_SHIFT = $clog2(BYTES_PER_WORD);  // Omit byte offset bits.
  localparam IDX_BITS = $clog2(MEM_DEPTH);  // Bits per word index.

  // Storage indexed by the decoded word address.
  logic [XLEN    -1:0] mem      [0:MEM_DEPTH-1];
  logic                active_q;
  logic                write_q;
  logic [IDX_BITS-1:0] idx_q;

  // Unused request attributes retained for interface compatibility.
  logic unused_ctrl;

  assign unused_ctrl = (^haddr) ^ (^hsize) ^ (^hburst) ^ (^hprot) ^ hmastlock;

  assign hreadyout = 1'b1;
  assign hresp     = HRESP_OKAY;

  // Update the target response when servicing a bus transfer.
  always_ff @(posedge hclk or negedge hreset_n) begin : p_service_request
    if (!hreset_n) begin
      active_q <= 1'b0;
      write_q  <= 1'b0;
      idx_q    <= '0;
      hrdata   <= '0;
    end else if (hready) begin
      if (active_q && write_q) begin
        mem[idx_q] <= hwdata;
      end

      if (hsel && (htrans == HTRANS_NONSEQ || htrans == HTRANS_SEQ)) begin
        active_q <= 1'b1;
        write_q  <= hwrite;
        idx_q    <= haddr[WORD_SHIFT+:IDX_BITS];
        if (!hwrite) begin
          hrdata <= mem[haddr[WORD_SHIFT+:IDX_BITS]];
        end
      end else begin
        active_q <= 1'b0;
        write_q  <= 1'b0;
      end
    end
  end

endmodule
