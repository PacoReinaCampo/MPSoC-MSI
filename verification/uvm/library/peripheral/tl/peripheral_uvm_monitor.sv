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
//              UVM PERIPHERAL Monitor Class                                  //
//              TileLink TL-UL Bus Interface                                  //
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

// Capture completed transfers for the scoreboard.
class peripheral_uvm_monitor extends uvm_monitor;
  `uvm_component_utils(peripheral_uvm_monitor)
  // Shared bus interface for stimulus and observation.
  virtual peripheral_design_if vif;
  uvm_analysis_port #(peripheral_uvm_sequence_item) item_collect_port;

  // Initialize the UVM component within its parent hierarchy.
  function new(input string name = "monitor",  // Factory instance name.
               /* Parent component. */ input uvm_component parent = null);
    super.new(name, parent);
    item_collect_port = new("item_collect_port", this);
  endfunction

  function void build_phase(
    /* Current UVM phase. */ uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual peripheral_design_if)::get(this, "", "vif", vif))
      `uvm_fatal(get_type_name(), "Virtual interface not set")
  endfunction

  // Sample completed bus transactions and forward the observations.
  task run_phase(
    /* Current UVM phase. */ uvm_phase phase);
    peripheral_uvm_sequence_item        obs;
    logic                        [31:0] a_addr_q = 32'h0;
    logic                        [31:0] a_data_q = 32'h0;
    logic                        [ 3:0] a_mask_q = 4'h0;
    logic                               a_write_q = 1'b0;
    forever begin
      @(posedge vif.clk);
      if (!vif.rst) begin
        if (vif.a_valid && vif.a_ready) begin
          a_addr_q  = vif.a_address;
          a_data_q  = vif.a_data;
          a_mask_q  = vif.a_mask;
          a_write_q = (vif.a_opcode != OPCODE_TL_A_GET);
        end
        if (vif.d_valid && vif.d_ready) begin
          obs          = peripheral_uvm_sequence_item::type_id::create("obs");
          obs.addr     = a_addr_q;
          obs.is_write = a_write_q;
          obs.strb     = a_mask_q;
          obs.wdata    = a_data_q;
          obs.rdata    = vif.d_data;
          obs.err      = vif.d_denied;
          item_collect_port.write(obs);
        end
      end
    end
  endtask
endclass
