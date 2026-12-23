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
//              Tasks BFM Design Wrapper                                      //
//              WishBone B4 Bus Interface                                     //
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

// Connect the Wishbone bus functional models to the host test interface.
module peripheral_design #(
  // Bus geometry and configuration parameters.
  parameter PLEN      = 32,
  parameter XLEN      = 32,
  parameter MEM_DEPTH = 256
) (
  // Clock for Wishbone transfers.
  input logic wb_clk_i,
  input logic wb_rst_i,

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
  // Wishbone request and completion signals.
  logic [  PLEN-1:0] wb_adr;
  logic [  XLEN-1:0] wb_dat_m2s;
  logic [  XLEN-1:0] wb_dat_s2m;
  logic [XLEN/8-1:0] wb_sel;
  logic              wb_we;
  logic              wb_cyc;
  logic              wb_stb;
  logic [       2:0] wb_cti;
  logic [       1:0] wb_bte;
  logic              wb_ack_slv;
  logic              wb_err_slv;
  logic              wb_rty_slv;
  logic              addr_oob;
  logic              oob_err_q;

  assign addr_oob = (wb_adr[PLEN-1:10] != '0);

  // Track the response to an unmapped address.
  always_ff @(posedge wb_clk_i or posedge wb_rst_i) begin : p_decode_error
    if (wb_rst_i) begin
      oob_err_q <= 1'b0;
    end else if (wb_cyc && wb_stb && addr_oob && !oob_err_q) begin
      oob_err_q <= 1'b1;
    end else begin
      oob_err_q <= 1'b0;
    end
  end

  // Translate host commands into bus transfers.
  peripheral_bfm_master_wb #(
    .PLEN(PLEN),
    .XLEN(XLEN)
  ) u_bfm_master (
    .wb_rst_i (wb_rst_i),
    .wb_clk_i (wb_clk_i),
    .req_valid(req_valid),
    .req_write(req_write),
    .req_addr (req_addr),
    .req_wdata(req_wdata),
    .req_sel  (req_strb),
    .req_ready(req_ready),
    .rsp_valid(rsp_valid),
    .rsp_rdata(rsp_rdata),
    .rsp_err  (rsp_err),
    .wb_adr_o (wb_adr),
    .wb_dat_o (wb_dat_m2s),
    .wb_dat_i (addr_oob ? '0 : wb_dat_s2m),
    .wb_sel_o (wb_sel),
    .wb_we_o  (wb_we),
    .wb_cyc_o (wb_cyc),
    .wb_stb_o (wb_stb),
    .wb_cti_o (wb_cti),
    .wb_bte_o (wb_bte),
    .wb_ack_i (!addr_oob && wb_ack_slv),
    .wb_err_i (oob_err_q || wb_err_slv),
    .wb_rty_i (wb_rty_slv)
  );

  // Service the bus with the functional target model.
  peripheral_bfm_slave_wb #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_bfm_slave (
    .wb_rst_i(wb_rst_i),
    .wb_clk_i(wb_clk_i),
    .wb_adr_i(wb_adr),
    .wb_dat_i(wb_dat_m2s),
    .wb_dat_o(wb_dat_s2m),
    .wb_sel_i(wb_sel),
    .wb_we_i (wb_we),
    .wb_cyc_i(wb_cyc && !addr_oob),
    .wb_stb_i(wb_stb && !addr_oob),
    .wb_cti_i(wb_cti),
    .wb_bte_i(wb_bte),
    .wb_ack_o(wb_ack_slv),
    .wb_err_o(wb_err_slv),
    .wb_rty_o(wb_rty_slv)
  );
endmodule
