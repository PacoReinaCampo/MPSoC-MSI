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
//              Classes BFM Design Wrapper                                    //
//              BackBone Bus Interface                                        //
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

module peripheral_design #(
  parameter PLEN      = 32,
  parameter XLEN      = 32,
  parameter MEM_DEPTH = 256
) (
  input  logic              mclk,
  input  logic              puc_rst,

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
  import peripheral_bb_pkg::*;

  logic [  PLEN-1:0] per_addr;
  logic              per_en;
  logic [XLEN/8-1:0] per_we;
  logic [  XLEN-1:0] per_din;
  logic [  XLEN-1:0] per_dout_slv;
  logic [  XLEN-1:0] per_dout;
  logic              per_ready;
  logic              per_error;
  logic              addr_oob;

  assign addr_oob  = (per_addr[PLEN-1:10] != '0);
  assign per_ready = 1'b1;
  assign per_error = (per_en && addr_oob) ? BB_RESP_ERROR : BB_RESP_OKAY;
  assign per_dout  = addr_oob ? '0 : per_dout_slv;

  peripheral_bfm_master_bb #(
    .PLEN(PLEN),
    .XLEN(XLEN)
  ) u_bfm_master (
    .puc_rst  (puc_rst),
    .mclk     (mclk),
    .req_valid(req_valid),
    .req_write(req_write),
    .req_addr (req_addr),
    .req_wdata(req_wdata),
    .req_strb (req_strb),
    .req_ready(req_ready),
    .rsp_valid(rsp_valid),
    .rsp_rdata(rsp_rdata),
    .rsp_err  (rsp_err),
    .per_addr (per_addr),
    .per_en   (per_en),
    .per_we   (per_we),
    .per_din  (per_din),
    .per_dout (per_dout),
    .per_ready(per_ready),
    .per_error(per_error)
  );

  peripheral_bfm_slave_bb #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_bfm_slave (
    .puc_rst (puc_rst),
    .mclk    (mclk),
    .per_addr(per_addr),
    .per_en  (per_en && !addr_oob),
    .per_we  (per_we),
    .per_din (per_din),
    .per_dout(per_dout_slv)
  );
endmodule
