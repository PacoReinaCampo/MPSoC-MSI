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

// Decode BB requests from one master and route the selected response.
module peripheral_msi_master_port_bb #(
  // Bus geometry and configuration parameters.
  parameter PLEN    = 14,
  parameter XLEN    = 16,
  parameter MASTERS = 5,
  parameter SLAVES  = 5
) (
  // BB bus controls with active-high reset.
  input puc_rst,
  input mclk,

  // BackBone Bus Initiator Port
  input  [       2:0] mst_priority,
  input  [  PLEN-1:0] mst_per_addr,
  input               mst_per_en,
  input  [XLEN/8-1:0] mst_per_we,
  input  [  XLEN-1:0] mst_per_din,
  output [  XLEN-1:0] mst_per_dout,

  // Crossbar Slave-facing Ports
  input  [SLAVES-1:0][PLEN -1:0] slv_addr_mask,
  input  [SLAVES-1:0][PLEN -1:0] slv_addr_base,
  output [       2:0]            slv_priority,
  output [SLAVES-1:0]            slv_per_en,
  output [  PLEN-1:0]            slv_per_addr,
  output [XLEN/8-1:0]            slv_per_we,
  output [  XLEN-1:0]            slv_per_din,
  input  [SLAVES-1:0][XLEN -1:0] slv_per_dout,

  // Arbitration control exchanged with the slave ports.
  output              can_switch,
  input  [SLAVES-1:0] master_granted
);

  // Width of a binary port index, including single-port configurations.
  localparam SLAVES_BITS = SLAVES > 1 ? $clog2(SLAVES) : 1;

  // Decode each slave window independently.
  logic [SLAVES     -1:0] addr_match;
  logic                   is_granted;
  logic [SLAVES_BITS-1:0] slave_sel;
  logic                   unused_clk;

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

  assign unused_clk = mclk ^ puc_rst;

  generate
    // Test the requested address against each configured target window.
    for (slave_index = 0; slave_index < SLAVES; slave_index = slave_index + 1) begin : gen_decode
      assign addr_match[slave_index] = ((mst_per_addr & slv_addr_mask[slave_index]) ==
                                        (slv_addr_base[slave_index] & slv_addr_mask[slave_index]));
      assign slv_per_en[slave_index] = mst_per_en & addr_match[slave_index];
    end
  endgenerate

  assign is_granted = |(slv_per_en & master_granted);
  assign slave_sel  = onehot2int(slv_per_en);
  assign can_switch = 1'b1;

  assign slv_priority = mst_priority;
  assign slv_per_addr = mst_per_addr;
  assign slv_per_we   = mst_per_we;
  assign slv_per_din  = mst_per_din;

  // BackBone Bus OR-bus read mux: drives 0 when unselected, unmapped, not granted, or during write
  assign mst_per_dout = (mst_per_en && is_granted && !(|mst_per_we)) ? slv_per_dout[slave_sel] : '0;

endmodule
