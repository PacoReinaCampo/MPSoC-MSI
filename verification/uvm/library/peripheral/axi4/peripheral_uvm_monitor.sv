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
//              AMBA4 AXI4 Bus Interface                                      //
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
    logic                        [31:0] aw_addr_q = 32'h0;
    logic                        [31:0] w_data_q = 32'h0;
    logic                        [ 3:0] w_strb_q = 4'h0;
    logic                        [31:0] ar_addr_q = 32'h0;
    forever begin
      @(posedge vif.aclk);
      if (vif.areset_n) begin
        if (vif.awvalid && vif.awready) begin
          aw_addr_q = vif.awaddr;
        end
        if (vif.wvalid && vif.wready) begin
          w_data_q = vif.wdata;
          w_strb_q = vif.wstrb;
        end
        if (vif.bvalid && vif.bready) begin
          obs          = peripheral_uvm_sequence_item::type_id::create("obs");
          obs.addr     = aw_addr_q;
          obs.is_write = 1'b1;
          obs.strb     = w_strb_q;
          obs.wdata    = w_data_q;
          obs.rdata    = 32'h0;
          obs.err      = (vif.bresp != AXI_RESPONSE_OKAY);
          item_collect_port.write(obs);
        end
        if (vif.arvalid && vif.arready) begin
          ar_addr_q = vif.araddr;
        end
        if (vif.rvalid && vif.rready) begin
          obs          = peripheral_uvm_sequence_item::type_id::create("obs");
          obs.addr     = ar_addr_q;
          obs.is_write = 1'b0;
          obs.strb     = 4'b1111;
          obs.wdata    = 32'h0;
          obs.rdata    = vif.rdata;
          obs.err      = (vif.rresp != AXI_RESPONSE_OKAY);
          item_collect_port.write(obs);
        end
      end
    end
  endtask
endclass
