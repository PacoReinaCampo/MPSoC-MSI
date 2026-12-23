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
//              AMBA4 APB Bus Interface                                       //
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

// Drive APB4 transfers from the host request interface.
module peripheral_bfm_master_apb4 #(
  // Bus geometry and configuration parameters.
  parameter PLEN = 32,
  parameter XLEN = 32
) (
  // Global Signals
  input logic preset_n,
  input logic pclk,

  // Host Command Interface
  input  logic                req_valid,
  input  logic                req_write,
  input  logic [  PLEN  -1:0] req_addr,
  input  logic [  XLEN  -1:0] req_wdata,
  input  logic [XLEN/8  -1:0] req_strb,
  output logic                req_ready,
  output logic                rsp_valid,
  output logic [  XLEN  -1:0] rsp_rdata,
  output logic                rsp_err,

  // APB4 Master Interface
  output logic                psel,
  output logic                penable,
  output logic [  PLEN  -1:0] paddr,
  output logic [  XLEN  -1:0] pwdata,
  input  logic [  XLEN  -1:0] prdata,
  output logic                pwrite,
  output logic [XLEN/8  -1:0] pstrb,
  output logic [         2:0] pprot,
  input  logic                pready,
  input  logic                pslverr
);

  import peripheral_apb4_pkg::*;

  // State encodings for transaction sequencing.
  localparam [1:0] STATE_IDLE = 2'b00;
  localparam [1:0] STATE_SETUP = 2'b01;
  localparam [1:0] STATE_ACCESS = 2'b10;

  // Current transaction phase and retained request information.
  logic [1:0] state;

  assign req_ready = (state == STATE_IDLE);

  // Sequence host requests and capture bus responses.
  always_ff @(posedge pclk or negedge preset_n) begin : p_issue_request
    if (!preset_n) begin
      state     <= STATE_IDLE;
      psel      <= 1'b0;
      penable   <= 1'b0;
      paddr     <= '0;
      pwdata    <= '0;
      pwrite    <= 1'b0;
      pstrb     <= '0;
      pprot     <= PPROT_NORMAL;
      rsp_valid <= 1'b0;
      rsp_rdata <= '0;
      rsp_err   <= 1'b0;
    end else begin
      rsp_valid <= 1'b0;

      case (state)
        STATE_IDLE: begin
          psel    <= 1'b0;
          penable <= 1'b0;
          if (req_valid) begin
            psel    <= 1'b1;
            penable <= 1'b0;
            paddr   <= req_addr;
            pwdata  <= req_wdata;
            pwrite  <= req_write;
            pstrb   <= req_write ? req_strb : '0;
            pprot   <= PPROT_NORMAL;
            state   <= STATE_SETUP;
          end
        end

        STATE_SETUP: begin
          penable <= 1'b1;
          state   <= STATE_ACCESS;
        end

        STATE_ACCESS: begin
          if (pready) begin
            psel      <= 1'b0;
            penable   <= 1'b0;
            rsp_valid <= 1'b1;
            rsp_rdata <= prdata;
            rsp_err   <= pslverr;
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
