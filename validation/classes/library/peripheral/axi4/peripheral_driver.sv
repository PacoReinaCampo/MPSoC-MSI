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
//              Classes PERIPHERAL Driver Class                               //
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

class peripheral_driver;
  virtual peripheral_design_if vif;
  mailbox #(peripheral_transaction) generator_to_driver;

  function new(mailbox #(peripheral_transaction) generator_to_driver, virtual peripheral_design_if vif);
    this.generator_to_driver = generator_to_driver;
    this.vif = vif;
  endfunction

  task run();
    peripheral_transaction tr;
    forever begin
      generator_to_driver.get(tr);
      if (tr.is_write) begin
        @(negedge vif.ACLK);
        vif.AWID    = 4'h1;
        vif.AWADDR  = tr.addr;
        vif.AWLEN   = 8'd0;
        vif.AWSIZE  = AXI_BURST_SIZE_WORD;
        vif.AWBURST = AXI_BURST_TYPE_INCR;
        vif.AWVALID = 1'b1;
        @(posedge vif.ACLK);
        while (vif.AWREADY !== 1'b1) @(posedge vif.ACLK);
        @(negedge vif.ACLK);
        vif.AWVALID = 1'b0;
        vif.WDATA   = tr.wdata;
        vif.WSTRB   = tr.strb;
        vif.WLAST   = 1'b1;
        vif.WVALID  = 1'b1;
        @(posedge vif.ACLK);
        while (vif.WREADY !== 1'b1) @(posedge vif.ACLK);
        @(negedge vif.ACLK);
        vif.WVALID  = 1'b0;
        vif.WLAST   = 1'b0;
        vif.BREADY  = 1'b1;
        @(posedge vif.ACLK);
        while (vif.BVALID !== 1'b1) @(posedge vif.ACLK);
        @(negedge vif.ACLK);
        vif.BREADY  = 1'b0;
      end else begin
        @(negedge vif.ACLK);
        vif.ARID    = 4'h2;
        vif.ARADDR  = tr.addr;
        vif.ARLEN   = 8'd0;
        vif.ARSIZE  = AXI_BURST_SIZE_WORD;
        vif.ARBURST = AXI_BURST_TYPE_INCR;
        vif.ARVALID = 1'b1;
        @(posedge vif.ACLK);
        while (vif.ARREADY !== 1'b1) @(posedge vif.ACLK);
        @(negedge vif.ACLK);
        vif.ARVALID = 1'b0;
        vif.RREADY  = 1'b1;
        @(posedge vif.ACLK);
        while (vif.RVALID !== 1'b1) @(posedge vif.ACLK);
        @(negedge vif.ACLK);
        vif.RREADY  = 1'b0;
      end
    end
  endtask
endclass
