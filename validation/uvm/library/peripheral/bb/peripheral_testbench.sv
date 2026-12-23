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
//              UVM PERIPHERAL Testbench                                      //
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

`include "uvm_macros.svh"
import uvm_pkg::*;

`include "peripheral_model.sv"

// Clock the BB design and run the UVM testbench.
module peripheral_uvm_tb;
  // Clock source for the BB test.
  bit mclk;

  // Toggle the bus clock every five simulation time units.
  always begin : p_clock
    #5 mclk = ~mclk;
  end

  // Share the generated clock with the bus interface.
  peripheral_design_if u_bus (mclk);

  // Connect the design pins to the verification interface.
  peripheral_design u_dut (
    .per_dout(u_bus.per_dout),
    .mclk    (u_bus.mclk),
    .per_addr(u_bus.per_addr),
    .per_din (u_bus.per_din),
    .per_en  (u_bus.per_en),
    .per_we  (u_bus.per_we),
    .puc_rst (u_bus.puc_rst)
  );

  // Initialize the peripheral inputs and assert reset.
  initial begin : p_reset_bus
    u_bus.puc_rst  = 1'b1;
    u_bus.per_addr = 14'h0000;
    u_bus.per_en   = 1'b0;
    u_bus.per_we   = 2'b00;
    u_bus.per_din  = 16'h0000;
    repeat (3) @(negedge mclk);
    u_bus.puc_rst = 1'b0;
  end

  // Start the configured test with waveform recording enabled.
  initial begin : p_run_uvm
    // Shared bus interface for stimulus and observation.
    uvm_config_db#(virtual peripheral_design_if)::set(null, "*", "vif", u_bus);
    $dumpfile("dump.vcd");
    $dumpvars(0, peripheral_uvm_tb);
    run_test("peripheral_uvm_test");
  end
endmodule
