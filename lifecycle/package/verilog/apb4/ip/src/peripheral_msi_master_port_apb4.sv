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

module peripheral_msi_master_port_apb4 #(
  parameter PLEN    = 32,
  parameter XLEN    = 32,
  parameter MASTERS = 5,
  parameter SLAVES  = 5
) (
  // Common signals
  input PRESETn,
  input PCLK,

  // APB Slave Interface (connects to APB Master)
  input  [         2:0] mst_priority,
  input                 mst_PSEL,
  input                 mst_PENABLE,
  input  [  PLEN  -1:0] mst_PADDR,
  input  [  XLEN  -1:0] mst_PWDATA,
  output [  XLEN  -1:0] mst_PRDATA,
  input                 mst_PWRITE,
  input  [XLEN/8  -1:0] mst_PSTRB,
  input  [         2:0] mst_PPROT,
  output                mst_PREADY,
  output                mst_PSLVERR,

  // APB Master Interfaces (connect to APB Slave Ports)
  input  [SLAVES-1:0][PLEN -1:0] slvPADDRmask,
  input  [SLAVES-1:0][PLEN -1:0] slvPADDRbase,
  output [SLAVES-1:0]            slvPSEL,
  output                         slvPENABLE,
  output [ PLEN -1:0]            slvPADDR,
  output [ XLEN -1:0]            slvPWDATA,
  input  [SLAVES-1:0][XLEN -1:0] slvPRDATA,
  output                         slvPWRITE,
  output [XLEN/8-1:0]            slvPSTRB,
  output [       2:0]            slvPPROT,
  input  [SLAVES-1:0]            slvPREADY,
  input  [SLAVES-1:0]            slvPSLVERR,

  // Internal signals
  output              can_switch,
  output [       2:0] slvpriority,
  input  [SLAVES-1:0] master_granted
);

  //////////////////////////////////////////////////////////////////////////////
  // Constants
  //////////////////////////////////////////////////////////////////////////////

  import peripheral_apb4_pkg::*;

  localparam SLAVES_BITS = SLAVES > 1 ? $clog2(SLAVES) : 1;

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  logic [SLAVES     -1:0] addr_match;
  logic                   any_match;
  logic                   is_granted;
  logic                   access_phase;
  logic [SLAVES_BITS-1:0] slave_sel;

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

  generate
    for (s = 0; s < SLAVES; s = s + 1) begin : gen_PSEL
      assign addr_match[s] = ((mst_PADDR & slvPADDRmask[s]) == (slvPADDRbase[s] & slvPADDRmask[s]));
      assign slvPSEL[s]    = mst_PSEL & addr_match[s];
    end
  endgenerate

  assign any_match  = |addr_match;
  assign is_granted = |(slvPSEL & master_granted);
  assign slave_sel  = onehot2int(slvPSEL);

  // Track downstream SETUP -> ACCESS phase once granted
  always_ff @(posedge PCLK or negedge PRESETn) begin
    if (!PRESETn) begin
      access_phase <= 1'b0;
    end else if (!mst_PSEL || !is_granted) begin
      access_phase <= 1'b0;
    end else if (!access_phase) begin
      access_phase <= 1'b1;
    end else if (mst_PENABLE && slvPREADY[slave_sel]) begin
      access_phase <= 1'b0;
    end
  end

  assign can_switch  = !is_granted || (access_phase && mst_PENABLE && slvPREADY[slave_sel]);

  // Outgoing signals to slave ports
  assign slvPENABLE  = access_phase & mst_PENABLE;
  assign slvPADDR    = mst_PADDR;
  assign slvPWDATA   = mst_PWDATA;
  assign slvPWRITE   = mst_PWRITE;
  assign slvPSTRB    = mst_PSTRB;
  assign slvPPROT    = mst_PPROT;
  assign slvpriority = mst_priority;

  // Incoming response to master (decode error if no slave matches)
  assign mst_PRDATA  = any_match ? slvPRDATA[slave_sel] : '0;
  assign mst_PREADY  = !mst_PSEL ? 1'b1 :
                       !any_match ? mst_PENABLE :
                       (access_phase & mst_PENABLE & is_granted & slvPREADY[slave_sel]);
  assign mst_PSLVERR = !mst_PSEL ? PRESP_OKAY :
                       !any_match ? PRESP_SLVERR :
                       slvPSLVERR[slave_sel];

endmodule
