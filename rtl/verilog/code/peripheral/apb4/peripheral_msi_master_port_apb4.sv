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

// Decode APB4 requests from one master and route the selected response.
module peripheral_msi_master_port_apb4 #(
  // Bus geometry and configuration parameters.
  parameter PLEN    = 32,
  parameter XLEN    = 32,
  parameter MASTERS = 5,
  parameter SLAVES  = 5
) (
  // Common signals
  input preset_n,
  input pclk,

  // APB Slave Interface (connects to APB Master)
  input  [         2:0] mst_priority,
  input                 mst_psel,
  input                 mst_penable,
  input  [  PLEN  -1:0] mst_paddr,
  input  [  XLEN  -1:0] mst_pwdata,
  output [  XLEN  -1:0] mst_prdata,
  input                 mst_pwrite,
  input  [XLEN/8  -1:0] mst_pstrb,
  input  [         2:0] mst_pprot,
  output                mst_pready,
  output                mst_pslverr,

  // APB Master Interfaces (connect to APB Slave Ports)
  input  [SLAVES-1:0][PLEN -1:0] slv_paddr_mask,
  input  [SLAVES-1:0][PLEN -1:0] slv_paddr_base,
  output [SLAVES-1:0]            slv_psel,
  output                         slv_penable,
  output [ PLEN -1:0]            slv_paddr,
  output [ XLEN -1:0]            slv_pwdata,
  input  [SLAVES-1:0][XLEN -1:0] slv_prdata,
  output                         slv_pwrite,
  output [XLEN/8-1:0]            slv_pstrb,
  output [       2:0]            slv_pprot,
  input  [SLAVES-1:0]            slv_pready,
  input  [SLAVES-1:0]            slv_pslverr,

  // Internal signals
  output              can_switch,
  output [       2:0] slv_priority,
  input  [SLAVES-1:0] master_granted
);

  import peripheral_apb4_pkg::*;

  // Width of a binary port index, including single-port configurations.
  localparam SLAVES_BITS = SLAVES > 1 ? $clog2(SLAVES) : 1;

  // Decode each slave window independently.
  logic [SLAVES     -1:0] addr_match;
  logic                   any_match;
  logic                   is_granted;
  logic                   access_phase;
  logic [SLAVES_BITS-1:0] slave_sel;

  // Elaboration indices for the replicated bus connections.
  genvar slave_index;

  // Encode the index of the highest asserted bit.
  function automatic logic [SLAVES_BITS-1:0] onehot2int(
    /* One bit per port. */ input logic [SLAVES-1:0] onehot);
    onehot2int = '0;
    for (int i = 0; i < SLAVES; i++) begin
      if (onehot[i]) begin
        onehot2int = SLAVES_BITS'(i);
      end
    end
  endfunction

  generate
    // Test the requested address against each configured target window.
    for (slave_index = 0; slave_index < SLAVES; slave_index = slave_index + 1) begin : gen_psel
      assign addr_match[slave_index] = ((mst_paddr & slv_paddr_mask[slave_index]) ==
                                        (slv_paddr_base[slave_index] & slv_paddr_mask[slave_index]));
      assign slv_psel[slave_index] = mst_psel & addr_match[slave_index];
    end
  endgenerate

  assign any_match  = |addr_match;
  assign is_granted = |(slv_psel & master_granted);
  assign slave_sel  = onehot2int(slv_psel);

  // Track downstream SETUP -> ACCESS phase once granted
  always_ff @(posedge pclk or negedge preset_n) begin : p_track_access
    if (!preset_n) begin
      access_phase <= 1'b0;
    end else if (!mst_psel || !is_granted) begin
      access_phase <= 1'b0;
    end else if (!access_phase) begin
      access_phase <= 1'b1;
    end else if (mst_penable && slv_pready[slave_sel]) begin
      access_phase <= 1'b0;
    end
  end

  assign can_switch = !is_granted || (access_phase && mst_penable && slv_pready[slave_sel]);

  // Outgoing signals to slave ports
  assign slv_penable  = access_phase & mst_penable;
  assign slv_paddr    = mst_paddr;
  assign slv_pwdata   = mst_pwdata;
  assign slv_pwrite   = mst_pwrite;
  assign slv_pstrb    = mst_pstrb;
  assign slv_pprot    = mst_pprot;
  assign slv_priority = mst_priority;

  // Incoming response to master (decode error if no slave matches)
  assign mst_prdata = any_match ? slv_prdata[slave_sel] : '0;
  assign mst_pready = !mst_psel ? 1'b1 :
    !any_match ? mst_penable : (access_phase & mst_penable & is_granted & slv_pready[slave_sel]);
  assign mst_pslverr = !mst_psel ? PRESP_OKAY : !any_match ? PRESP_SLVERR : slv_pslverr[slave_sel];

endmodule
