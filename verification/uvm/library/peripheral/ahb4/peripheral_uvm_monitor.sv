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
//              AMBA4 AHB-Lite Bus Interface                                  //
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

class peripheral_uvm_monitor extends uvm_monitor;
  `uvm_component_utils(peripheral_uvm_monitor)
  virtual peripheral_design_if vif;
  uvm_analysis_port #(peripheral_uvm_sequence_item) item_collect_port;

  function new(string name = "monitor", uvm_component parent = null);
    super.new(name, parent);
    item_collect_port = new("item_collect_port", this);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual peripheral_design_if)::get(this, "", "vif", vif))
      `uvm_fatal(get_type_name(), "Virtual interface not set")
  endfunction

  task run_phase(uvm_phase phase);
    peripheral_uvm_sequence_item obs;
    logic        pend_valid = 1'b0;
    logic        pend_write = 1'b0;
    logic [31:0] pend_addr  = 32'h0;
    forever begin
      @(posedge vif.HCLK);
      if (!vif.HRESETn) begin
        pend_valid = 1'b0;
      end else if (vif.HREADYOUT) begin
        if (pend_valid) begin
          obs = peripheral_uvm_sequence_item::type_id::create("obs");
          obs.addr     = pend_addr;
          obs.is_write = pend_write;
          obs.strb     = 4'b1111;
          obs.wdata    = vif.HWDATA;
          obs.rdata    = vif.HRDATA;
          obs.err      = vif.HRESP;
          item_collect_port.write(obs);
        end
        if (vif.HSEL && (vif.HTRANS == HTRANS_NONSEQ || vif.HTRANS == HTRANS_SEQ)) begin
          pend_valid = 1'b1;
          pend_write = vif.HWRITE;
          pend_addr  = vif.HADDR;
        end else begin
          pend_valid = 1'b0;
        end
      end
    end
  endtask
endclass
