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
//              Bus Functional Model Master                                   //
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

// Drive AHB4 transfers from the host request interface.
module peripheral_bfm_master_ahb4 #(
  // Bus geometry and configuration parameters.
  parameter PLEN = 64,
  parameter XLEN = 64
) (
  // Global Signals
  input logic hreset_n,
  input logic hclk,

  // Host Command Interface
  input  logic            req_valid,
  input  logic            req_write,
  input  logic [PLEN-1:0] req_addr,
  input  logic [XLEN-1:0] req_wdata,
  input  logic [     2:0] req_size,
  output logic            req_ready,
  output logic            rsp_valid,
  output logic [XLEN-1:0] rsp_rdata,
  output logic            rsp_err,

  // AHB4 Master Interface
  output logic            hsel,
  output logic [PLEN-1:0] haddr,
  output logic [XLEN-1:0] hwdata,
  input  logic [XLEN-1:0] hrdata,
  output logic            hwrite,
  output logic [     2:0] hsize,
  output logic [     2:0] hburst,
  output logic [     3:0] hprot,
  output logic [     1:0] htrans,
  output logic            hmastlock,
  input  logic            hready,
  input  logic            hresp
);

  import peripheral_ahb4_pkg::*;

  // State encodings for transaction sequencing.
  localparam [1:0] STATE_IDLE = 2'b00;
  localparam [1:0] STATE_ADDR = 2'b01;
  localparam [1:0] STATE_DATA = 2'b10;

  // Current transaction phase and retained request information.
  logic [     1:0] state;
  logic [XLEN-1:0] wdata_q;

  assign req_ready = (state == STATE_IDLE);

  // Sequence host requests and capture bus responses.
  always_ff @(posedge hclk or negedge hreset_n) begin : p_issue_request
    if (!hreset_n) begin
      state     <= STATE_IDLE;
      hsel      <= 1'b0;
      haddr     <= '0;
      hwdata    <= '0;
      hwrite    <= 1'b0;
      hsize     <= HSIZE_WORD;
      hburst    <= HBURST_SINGLE;
      hprot     <= HPROT_DATA | HPROT_PRIVILEGED;
      htrans    <= HTRANS_IDLE;
      hmastlock <= 1'b0;
      wdata_q   <= '0;
      rsp_valid <= 1'b0;
      rsp_rdata <= '0;
      rsp_err   <= 1'b0;
    end else begin
      rsp_valid <= 1'b0;

      case (state)
        STATE_IDLE: begin
          hsel   <= 1'b0;
          htrans <= HTRANS_IDLE;
          if (req_valid) begin
            hsel    <= 1'b1;
            haddr   <= req_addr;
            hwrite  <= req_write;
            hsize   <= req_size;
            hburst  <= HBURST_SINGLE;
            hprot   <= HPROT_DATA | HPROT_PRIVILEGED;
            htrans  <= HTRANS_NONSEQ;
            wdata_q <= req_wdata;
            state   <= STATE_ADDR;
          end
        end

        STATE_ADDR: begin
          if (hready) begin
            hsel   <= 1'b0;
            htrans <= HTRANS_IDLE;
            hwdata <= wdata_q;
            state  <= STATE_DATA;
          end
        end

        STATE_DATA: begin
          if (hready) begin
            rsp_valid <= 1'b1;
            rsp_rdata <= hrdata;
            rsp_err   <= hresp;
            state     <= STATE_IDLE;
          end
        end

        default: begin
          state <= STATE_IDLE;
        end
      endcase
    end
  end

endmodule
