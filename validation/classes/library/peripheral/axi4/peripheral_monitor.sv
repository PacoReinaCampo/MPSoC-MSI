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
//              Classes PERIPHERAL Monitor Class                              //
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
class peripheral_monitor;
  // Shared bus interface for stimulus and observation.
  virtual peripheral_design_if vif;
  mailbox #(peripheral_transaction) monitor_to_scoreboard;

  // Connect this component to the verification environment.
  function new(mailbox#(peripheral_transaction) monitor_to_scoreboard,  // Completed transfer queue.
               /* Shared bus interface. */ virtual peripheral_design_if vif);
    this.monitor_to_scoreboard = monitor_to_scoreboard;
    this.vif                   = vif;
  endfunction

  // Sample completed bus transactions and forward the observations.
  task run();
    // Completed transaction forwarded to the scoreboard.
    peripheral_transaction        obs;
    logic                  [31:0] aw_addr_q = 32'h0;
    logic                  [31:0] w_data_q = 32'h0;
    logic                  [ 3:0] w_strb_q = 4'h0;
    logic                  [31:0] ar_addr_q = 32'h0;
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
          obs          = new();
          obs.addr     = aw_addr_q;
          obs.is_write = 1'b1;
          obs.strb     = w_strb_q;
          obs.wdata    = w_data_q;
          obs.rdata    = 32'h0;
          obs.err      = (vif.bresp != AXI_RESPONSE_OKAY);
          monitor_to_scoreboard.put(obs);
        end
        if (vif.arvalid && vif.arready) begin
          ar_addr_q = vif.araddr;
        end
        if (vif.rvalid && vif.rready) begin
          obs          = new();
          obs.addr     = ar_addr_q;
          obs.is_write = 1'b0;
          obs.strb     = 4'b1111;
          obs.wdata    = 32'h0;
          obs.rdata    = vif.rdata;
          obs.err      = (vif.rresp != AXI_RESPONSE_OKAY);
          monitor_to_scoreboard.put(obs);
        end
      end
    end
  endtask
endclass
