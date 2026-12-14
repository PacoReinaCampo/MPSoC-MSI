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
//              BackBone Bus Interface                                        //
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

module peripheral_bfm_master_bb #(
  parameter PLEN = 32,
  parameter XLEN = 32
) (
  // Global Signals
  input logic puc_rst,
  input logic mclk,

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

  // BackBone Initiator Interface
  output logic [  PLEN  -1:0] per_addr,
  output logic                per_en,
  output logic [XLEN/8  -1:0] per_we,
  output logic [  XLEN  -1:0] per_din,
  input  logic [  XLEN  -1:0] per_dout,
  input  logic                per_ready,
  input  logic                per_error
);

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  import peripheral_bb_pkg::*;

  logic busy_q;

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  assign req_ready = !busy_q;

  always_ff @(posedge mclk or posedge puc_rst) begin
    if (puc_rst) begin
      busy_q    <= 1'b0;
      per_en    <= 1'b0;
      per_addr  <= '0;
      per_we    <= '0;
      per_din   <= '0;
      rsp_valid <= 1'b0;
      rsp_rdata <= '0;
      rsp_err   <= BB_RESP_OKAY;
    end else begin
      rsp_valid <= 1'b0;

      if (!busy_q) begin
        if (req_valid) begin
          busy_q   <= 1'b1;
          per_en   <= 1'b1;
          per_addr <= req_addr;
          per_we   <= req_write ? req_strb : '0;
          per_din  <= req_wdata;
        end
      end else if (per_ready) begin
        busy_q    <= 1'b0;
        per_en    <= 1'b0;
        per_we    <= '0;
        rsp_valid <= 1'b1;
        rsp_rdata <= per_dout;
        rsp_err   <= per_error;
      end
    end
  end

endmodule
