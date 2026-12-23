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
//              Classes PERIPHERAL Test Module                                //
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

// Start the TileLink verification environment after reset.
module peripheral_test (
  // Shared bus interface for stimulus and observation.
  peripheral_design_if vif
);
  // Connect stimulus generation to response checking.
  peripheral_environment environment;

  // Reset the bus and run the configured transaction generator.
  initial begin : p_run_environment
    environment = new(vif);
    apply_reset();
    environment.agent.generator.count = 8;
    environment.run();
  end

  // Hold the bus in its idle state during reset.
  task apply_reset();
    vif.rst       = 1'b1;
    vif.a_valid   = 1'b0;
    vif.a_opcode  = OPCODE_TL_A_GET;
    vif.a_param   = 3'd0;
    vif.a_size    = 3'd2;
    vif.a_source  = 8'd0;
    vif.a_address = 32'h0;
    vif.a_mask    = 4'h0;
    vif.a_data    = 32'h0;
    vif.a_corrupt = 1'b0;
    vif.d_ready   = 1'b0;
    repeat (3) @(negedge vif.clk);
    vif.rst = 1'b0;
    repeat (2) @(negedge vif.clk);
  endtask
endmodule
