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
    logic                  [31:0] a_addr_q = 32'h0;
    logic                  [31:0] a_data_q = 32'h0;
    logic                  [ 3:0] a_mask_q = 4'h0;
    logic                         a_write_q = 1'b0;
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
          obs          = new();
          obs.addr     = a_addr_q;
          obs.is_write = a_write_q;
          obs.strb     = a_mask_q;
          obs.wdata    = a_data_q;
          obs.rdata    = vif.d_data;
          obs.err      = vif.d_denied;
          monitor_to_scoreboard.put(obs);
        end
      end
    end
  endtask
endclass
