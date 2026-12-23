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
//              UVM BFM Monitor Class                                         //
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
    peripheral_uvm_sequence_item                     obs;
    logic                                            pend_valid = 1'b0;
    logic                                            pend_write = 1'b0;
    logic                        [BB_ADDR_WIDTH-1:0] pend_addr = 14'h0000;
    logic                        [BB_DATA_WIDTH-1:0] pend_wdata = 16'h0000;
    logic                        [  BB_WE_WIDTH-1:0] pend_strb = 2'b00;
    forever begin
      @(posedge vif.mclk);
      if (vif.puc_rst) begin
        pend_valid = 1'b0;
      end else begin
        if (vif.req_valid && vif.req_ready) begin
          pend_valid = 1'b1;
          pend_write = vif.req_write;
          pend_addr  = vif.req_addr;
          pend_wdata = vif.req_wdata;
          pend_strb  = vif.req_strb;
        end
        if (pend_valid && vif.rsp_valid) begin
          obs          = peripheral_uvm_sequence_item::type_id::create("obs");
          obs.addr     = pend_addr;
          obs.is_write = pend_write;
          obs.strb     = pend_strb;
          obs.wdata    = pend_wdata;
          obs.rdata    = vif.rsp_rdata;
          pend_valid   = 1'b0;
          item_collect_port.write(obs);
        end
      end
    end
  endtask
endclass
