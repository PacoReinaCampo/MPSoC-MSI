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
//              UVM BFM Testbench                                             //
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

module peripheral_uvm_testbench;
  bit mclk;

  always #5 mclk = ~mclk;

  peripheral_design_if vif (mclk);

  peripheral_design dut (
    .mclk     (vif.mclk),
    .puc_rst  (vif.puc_rst),
    .req_valid(vif.req_valid),
    .req_write(vif.req_write),
    .req_addr (vif.req_addr),
    .req_wdata(vif.req_wdata),
    .req_strb (vif.req_strb),
    .req_ready(vif.req_ready),
    .rsp_valid(vif.rsp_valid),
    .rsp_rdata(vif.rsp_rdata)
  );

  initial begin
    vif.puc_rst   = 1'b1;
    vif.req_valid = 1'b0;
    vif.req_write = 1'b0;
    vif.req_addr  = 14'h0000;
    vif.req_wdata = 16'h0000;
    vif.req_strb  = 2'b00;
    repeat (3) @(negedge mclk);
    vif.puc_rst = 1'b0;
  end

  initial begin
    uvm_config_db#(virtual peripheral_design_if)::set(null, "*", "vif", vif);
    $dumpfile("dump.vcd");
    $dumpvars(0, peripheral_uvm_testbench);
    run_test("peripheral_uvm_test");
  end
endmodule
