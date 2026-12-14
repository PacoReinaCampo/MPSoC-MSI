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
//              MPSoC-RISCV CPU                                               //
//              Master Slave Interface Master Port                            //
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

module peripheral_msi_master_port_bb #(
  parameter PLEN    = 32,
  parameter XLEN    = 32,
  parameter MASTERS = 5,
  parameter SLAVES  = 5
) (
  input puc_rst,
  input mclk,

  // BackBone Initiator Port
  input  [       2:0] mst_priority,
  input  [  PLEN-1:0] mst_per_addr,
  input               mst_per_en,
  input  [XLEN/8-1:0] mst_per_we,
  input  [  XLEN-1:0] mst_per_din,
  output [  XLEN-1:0] mst_per_dout,
  output              mst_per_ready,
  output              mst_per_error,

  // Crossbar Slave-facing Ports
  input  [SLAVES-1:0][PLEN -1:0] slvADDRmask,
  input  [SLAVES-1:0][PLEN -1:0] slvADDRbase,
  output [       2:0]            slvpriority,
  output [SLAVES-1:0]            slv_per_en,
  output [  PLEN-1:0]            slv_per_addr,
  output [XLEN/8-1:0]            slv_per_we,
  output [  XLEN-1:0]            slv_per_din,
  input  [SLAVES-1:0][XLEN -1:0] slv_per_dout,

  output              can_switch,
  input  [SLAVES-1:0] master_granted
);

  //////////////////////////////////////////////////////////////////////////////
  // Constants
  //////////////////////////////////////////////////////////////////////////////

  import peripheral_bb_pkg::*;

  localparam SLAVES_BITS = SLAVES > 1 ? $clog2(SLAVES) : 1;

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  logic [SLAVES     -1:0] addr_match;
  logic                   any_match;
  logic                   is_granted;
  logic [SLAVES_BITS-1:0] slave_sel;
  logic                   unused_clk;

  genvar s;

  //////////////////////////////////////////////////////////////////////////////
  // Functions
  //////////////////////////////////////////////////////////////////////////////

  function automatic logic [SLAVES_BITS-1:0] onehot2int(input logic [SLAVES-1:0] onehot);
    onehot2int = '0;
    for (int i = 0; i < SLAVES; i++) begin
      if (onehot[i]) begin
        onehot2int = SLAVES_BITS'(i);
      end
    end
  endfunction

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  assign unused_clk = mclk ^ puc_rst;

  generate
    for (s = 0; s < SLAVES; s = s + 1) begin : gen_decode
      assign addr_match[s] = ((mst_per_addr & slvADDRmask[s]) == (slvADDRbase[s] & slvADDRmask[s]));
      assign slv_per_en[s] = mst_per_en & addr_match[s];
    end
  endgenerate

  assign any_match     = |addr_match;
  assign is_granted    = |(slv_per_en & master_granted);
  assign slave_sel     = onehot2int(slv_per_en);
  assign can_switch    = 1'b1;

  assign slvpriority   = mst_priority;
  assign slv_per_addr  = mst_per_addr;
  assign slv_per_we    = mst_per_we;
  assign slv_per_din   = mst_per_din;

  assign mst_per_dout  = (mst_per_en && is_granted) ? slv_per_dout[slave_sel] : '0;
  assign mst_per_ready = mst_per_en ? (!any_match || is_granted) : 1'b0;
  assign mst_per_error = (mst_per_en && !any_match) ? BB_RESP_ERROR : BB_RESP_OKAY;

endmodule
