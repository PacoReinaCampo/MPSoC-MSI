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
//              WishBone Bus Interface                                        //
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

// Drive Wishbone transfers from the host request interface.
module peripheral_bfm_master_wb #(
  // Bus geometry and configuration parameters.
  parameter PLEN = 32,
  parameter XLEN = 32
) (
  // Global Signals
  input logic wb_rst_i,
  input logic wb_clk_i,

  // Host Command Interface
  input  logic              req_valid,
  input  logic              req_write,
  input  logic [  PLEN-1:0] req_addr,
  input  logic [  XLEN-1:0] req_wdata,
  input  logic [XLEN/8-1:0] req_sel,
  output logic              req_ready,
  output logic              rsp_valid,
  output logic [  XLEN-1:0] rsp_rdata,
  output logic              rsp_err,

  // Wishbone Master Interface
  output logic [  PLEN-1:0] wb_adr_o,
  output logic [  XLEN-1:0] wb_dat_o,
  input  logic [  XLEN-1:0] wb_dat_i,
  output logic [XLEN/8-1:0] wb_sel_o,
  output logic              wb_we_o,
  output logic              wb_cyc_o,
  output logic              wb_stb_o,
  output logic [       2:0] wb_cti_o,
  output logic [       1:0] wb_bte_o,
  input  logic              wb_ack_i,
  input  logic              wb_err_i,
  input  logic              wb_rty_i
);

  import peripheral_wb_pkg::*;

  // State encodings for transaction sequencing.
  localparam [1:0] STATE_IDLE = 2'd0;
  localparam [1:0] STATE_ACTIVE = 2'd1;
  localparam [1:0] STATE_RETRY = 2'd2;

  // Current transaction phase and retained request information.
  logic [1:0] state;

  assign req_ready = (state == STATE_IDLE);

  // Sequence host requests and capture bus responses.
  always_ff @(posedge wb_clk_i or posedge wb_rst_i) begin : p_issue_request
    if (wb_rst_i) begin
      state     <= STATE_IDLE;
      wb_adr_o  <= '0;
      wb_dat_o  <= '0;
      wb_sel_o  <= '0;
      wb_we_o   <= 1'b0;
      wb_cyc_o  <= 1'b0;
      wb_stb_o  <= 1'b0;
      wb_cti_o  <= CTI_CLASSIC;
      wb_bte_o  <= BTE_LINEAR;
      rsp_valid <= 1'b0;
      rsp_rdata <= '0;
      rsp_err   <= 1'b0;
    end else begin
      rsp_valid <= 1'b0;

      case (state)
        STATE_IDLE: begin
          if (req_valid) begin
            wb_adr_o <= req_addr;
            wb_dat_o <= req_wdata;
            wb_sel_o <= req_sel;
            wb_we_o  <= req_write;
            wb_cyc_o <= 1'b1;
            wb_stb_o <= 1'b1;
            wb_cti_o <= CTI_CLASSIC;
            wb_bte_o <= BTE_LINEAR;
            state    <= STATE_ACTIVE;
          end
        end

        STATE_ACTIVE: begin
          if (wb_ack_i || wb_err_i) begin
            wb_cyc_o  <= 1'b0;
            wb_stb_o  <= 1'b0;
            rsp_valid <= 1'b1;
            rsp_rdata <= wb_dat_i;
            rsp_err   <= wb_err_i;
            state     <= STATE_IDLE;
          end else if (wb_rty_i) begin
            wb_stb_o <= 1'b0;
            state    <= STATE_RETRY;
          end
        end

        STATE_RETRY: begin
          wb_stb_o <= 1'b1;
          state    <= STATE_ACTIVE;
        end

        default: begin
          wb_cyc_o <= 1'b0;
          wb_stb_o <= 1'b0;
          state    <= STATE_IDLE;
        end
      endcase
    end
  end

endmodule
