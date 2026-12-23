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
//              AMBA4 APB4 Bus Interface                                      //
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

// Connect the APB4 bus functional models to the host test interface.
module peripheral_design #(
  // Bus geometry and configuration parameters.
  parameter PLEN      = 32,
  parameter XLEN      = 32,
  parameter MEM_DEPTH = 256
) (
  // Clock for APB4 transfers.
  input logic pclk,
  input logic preset_n,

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
  import peripheral_apb4_pkg::*;

  // APB selection, access controls and data.
  logic              psel;
  logic              penable;
  logic [  PLEN-1:0] paddr;
  logic [  XLEN-1:0] pwdata;
  logic [  XLEN-1:0] prdata_slv;
  logic [  XLEN-1:0] prdata;
  logic              pwrite;
  logic [XLEN/8-1:0] pstrb;
  logic [       2:0] pprot;
  logic              pready_slv;
  logic              pready;
  logic              pslverr_slv;
  logic              pslverr;

  // Address checks for requests outside the implemented memory.
  logic addr_oob;

  assign addr_oob = (paddr[PLEN-1:10] != '0);
  assign pready   = addr_oob ? 1'b1 : pready_slv;
  assign pslverr  = addr_oob ? PRESP_SLVERR : pslverr_slv;
  assign prdata   = addr_oob ? '0 : prdata_slv;

  // Translate host commands into bus transfers.
  peripheral_bfm_master_apb4 #(
    .PLEN(PLEN),
    .XLEN(XLEN)
  ) u_bfm_master (
    .preset_n (preset_n),
    .pclk     (pclk),
    .req_valid(req_valid),
    .req_write(req_write),
    .req_addr (req_addr),
    .req_wdata(req_wdata),
    .req_strb (req_strb),
    .req_ready(req_ready),
    .rsp_valid(rsp_valid),
    .rsp_rdata(rsp_rdata),
    .rsp_err  (rsp_err),
    .psel     (psel),
    .penable  (penable),
    .paddr    (paddr),
    .pwdata   (pwdata),
    .prdata   (prdata),
    .pwrite   (pwrite),
    .pstrb    (pstrb),
    .pprot    (pprot),
    .pready   (pready),
    .pslverr  (pslverr)
  );

  // Service the bus with the functional target model.
  peripheral_bfm_slave_apb4 #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_bfm_slave (
    .preset_n(preset_n),
    .pclk    (pclk),
    .psel    (psel && !addr_oob),
    .penable (penable),
    .paddr   (paddr),
    .pwdata  (pwdata),
    .prdata  (prdata_slv),
    .pwrite  (pwrite),
    .pstrb   (pstrb),
    .pprot   (pprot),
    .pready  (pready_slv),
    .pslverr (pslverr_slv)
  );
endmodule
