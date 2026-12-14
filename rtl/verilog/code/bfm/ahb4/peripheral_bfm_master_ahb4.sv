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

module peripheral_bfm_master_ahb4 #(
  parameter PLEN = 64,
  parameter XLEN = 64
) (
  // Global Signals
  input logic HRESETn,
  input logic HCLK,

  // Host Command Interface
  input  logic              req_valid,
  input  logic              req_write,
  input  logic [PLEN-1:0]   req_addr,
  input  logic [XLEN-1:0]   req_wdata,
  input  logic [       2:0] req_size,
  output logic              req_ready,
  output logic              rsp_valid,
  output logic [XLEN-1:0]   rsp_rdata,
  output logic              rsp_err,

  // AHB4 Master Interface
  output logic              HSEL,
  output logic [PLEN-1:0]   HADDR,
  output logic [XLEN-1:0]   HWDATA,
  input  logic [XLEN-1:0]   HRDATA,
  output logic              HWRITE,
  output logic [       2:0] HSIZE,
  output logic [       2:0] HBURST,
  output logic [       3:0] HPROT,
  output logic [       1:0] HTRANS,
  output logic              HMASTLOCK,
  input  logic              HREADY,
  input  logic              HRESP
);

  //////////////////////////////////////////////////////////////////////////////
  // Constants
  //////////////////////////////////////////////////////////////////////////////

  import peripheral_ahb4_pkg::*;

  localparam [1:0] ST_IDLE = 2'b00;
  localparam [1:0] ST_ADDR = 2'b01;
  localparam [1:0] ST_DATA = 2'b10;

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  logic [     1:0] state;
  logic [XLEN-1:0] wdata_q;

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  assign req_ready = (state == ST_IDLE);

  always_ff @(posedge HCLK or negedge HRESETn) begin
    if (!HRESETn) begin
      state     <= ST_IDLE;
      HSEL      <= 1'b0;
      HADDR     <= '0;
      HWDATA    <= '0;
      HWRITE    <= 1'b0;
      HSIZE     <= HSIZE_WORD;
      HBURST    <= HBURST_SINGLE;
      HPROT     <= HPROT_DATA | HPROT_PRIVILEGED;
      HTRANS    <= HTRANS_IDLE;
      HMASTLOCK <= 1'b0;
      wdata_q   <= '0;
      rsp_valid <= 1'b0;
      rsp_rdata <= '0;
      rsp_err   <= 1'b0;
    end else begin
      rsp_valid <= 1'b0;

      case (state)
        ST_IDLE: begin
          HSEL   <= 1'b0;
          HTRANS <= HTRANS_IDLE;
          if (req_valid) begin
            HSEL    <= 1'b1;
            HADDR   <= req_addr;
            HWRITE  <= req_write;
            HSIZE   <= req_size;
            HBURST  <= HBURST_SINGLE;
            HPROT   <= HPROT_DATA | HPROT_PRIVILEGED;
            HTRANS  <= HTRANS_NONSEQ;
            wdata_q <= req_wdata;
            state   <= ST_ADDR;
          end
        end

        ST_ADDR: begin
          if (HREADY) begin
            HSEL   <= 1'b0;
            HTRANS <= HTRANS_IDLE;
            HWDATA <= wdata_q;
            state  <= ST_DATA;
          end
        end

        ST_DATA: begin
          if (HREADY) begin
            rsp_valid <= 1'b1;
            rsp_rdata <= HRDATA;
            rsp_err   <= HRESP;
            state     <= ST_IDLE;
          end
        end

        default: begin
          state <= ST_IDLE;
        end
      endcase
    end
  end

endmodule
