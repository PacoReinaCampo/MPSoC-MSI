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

`include "uvm_macros.svh"
import uvm_pkg::*;

`include "peripheral_model.sv"

module peripheral_uvm_testbench;
  bit ACLK;

  always #5 ACLK = ~ACLK;

  peripheral_design_if vif (ACLK);

  peripheral_design dut (
    .ACLK    (vif.ACLK),
    .ARESETn (vif.ARESETn),
    .AWID    (vif.AWID),
    .AWADDR  (vif.AWADDR),
    .AWLEN   (vif.AWLEN),
    .AWSIZE  (vif.AWSIZE),
    .AWBURST (vif.AWBURST),
    .AWLOCK  (vif.AWLOCK),
    .AWCACHE (vif.AWCACHE),
    .AWPROT  (vif.AWPROT),
    .AWQOS   (vif.AWQOS),
    .AWREGION(vif.AWREGION),
    .AWVALID (vif.AWVALID),
    .AWREADY (vif.AWREADY),
    .WDATA   (vif.WDATA),
    .WSTRB   (vif.WSTRB),
    .WLAST   (vif.WLAST),
    .WVALID  (vif.WVALID),
    .WREADY  (vif.WREADY),
    .BID     (vif.BID),
    .BRESP   (vif.BRESP),
    .BVALID  (vif.BVALID),
    .BREADY  (vif.BREADY),
    .ARID    (vif.ARID),
    .ARADDR  (vif.ARADDR),
    .ARLEN   (vif.ARLEN),
    .ARSIZE  (vif.ARSIZE),
    .ARBURST (vif.ARBURST),
    .ARLOCK  (vif.ARLOCK),
    .ARCACHE (vif.ARCACHE),
    .ARPROT  (vif.ARPROT),
    .ARQOS   (vif.ARQOS),
    .ARREGION(vif.ARREGION),
    .ARVALID (vif.ARVALID),
    .ARREADY (vif.ARREADY),
    .RID     (vif.RID),
    .RDATA   (vif.RDATA),
    .RRESP   (vif.RRESP),
    .RLAST   (vif.RLAST),
    .RVALID  (vif.RVALID),
    .RREADY  (vif.RREADY)
  );

  initial begin
    uvm_config_db#(virtual peripheral_design_if)::set(uvm_root::get(), "*", "vif", vif);
    $dumpfile("dump.vcd");
    $dumpvars(0, peripheral_uvm_testbench);
    run_test("peripheral_uvm_test");
  end
endmodule
