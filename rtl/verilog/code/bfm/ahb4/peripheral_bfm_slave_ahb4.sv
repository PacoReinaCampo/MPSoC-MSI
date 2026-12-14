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

module peripheral_bfm_slave_ahb4 #(
  parameter PLEN      = 64,
  parameter XLEN      = 64,
  parameter MEM_DEPTH = 256
) (
  // Global Signals
  input logic HRESETn,
  input logic HCLK,

  // AHB4 Slave Interface
  input  logic              HSEL,
  input  logic [PLEN-1:0]   HADDR,
  input  logic [XLEN-1:0]   HWDATA,
  output logic [XLEN-1:0]   HRDATA,
  input  logic              HWRITE,
  input  logic [       2:0] HSIZE,
  input  logic [       2:0] HBURST,
  input  logic [       3:0] HPROT,
  input  logic [       1:0] HTRANS,
  input  logic              HMASTLOCK,
  input  logic              HREADY,
  output logic              HREADYOUT,
  output logic              HRESP
);

  //////////////////////////////////////////////////////////////////////////////
  // Constants
  //////////////////////////////////////////////////////////////////////////////

  import peripheral_ahb4_pkg::*;

  localparam BYTES_PER_WORD = XLEN / 8;
  localparam WORD_SHIFT     = $clog2(BYTES_PER_WORD);
  localparam IDX_BITS       = $clog2(MEM_DEPTH);

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  logic [XLEN    -1:0] mem [0:MEM_DEPTH-1];
  logic                active_q;
  logic                write_q;
  logic [IDX_BITS-1:0] idx_q;

  logic                unused_ctrl;

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  assign unused_ctrl = (^HADDR) ^ (^HSIZE) ^ (^HBURST) ^ (^HPROT) ^ HMASTLOCK;

  assign HREADYOUT = 1'b1;
  assign HRESP     = HRESP_OKAY;

  always_ff @(posedge HCLK or negedge HRESETn) begin
    if (!HRESETn) begin
      active_q <= 1'b0;
      write_q  <= 1'b0;
      idx_q    <= '0;
      HRDATA   <= '0;
    end else if (HREADY) begin
      if (active_q && write_q) begin
        mem[idx_q] <= HWDATA;
      end

      if (HSEL && (HTRANS == HTRANS_NONSEQ || HTRANS == HTRANS_SEQ)) begin
        active_q <= 1'b1;
        write_q  <= HWRITE;
        idx_q    <= HADDR[WORD_SHIFT +: IDX_BITS];
        if (!HWRITE) begin
          HRDATA <= mem[HADDR[WORD_SHIFT +: IDX_BITS]];
        end
      end else begin
        active_q <= 1'b0;
        write_q  <= 1'b0;
      end
    end
  end

endmodule
