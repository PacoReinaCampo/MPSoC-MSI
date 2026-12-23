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

// Drive each transaction onto the bus and wait for completion.
class peripheral_driver;
  // Shared bus interface for stimulus and observation.
  virtual peripheral_design_if vif;
  mailbox #(peripheral_transaction) generator_to_driver;

  // Connect this component to the verification environment.
  function new(mailbox#(peripheral_transaction) generator_to_driver,  // Driver request queue.
               /* Shared bus interface. */ virtual peripheral_design_if vif);
    this.generator_to_driver = generator_to_driver;
    this.vif                 = vif;
  endfunction

  // Drive queued requests in order and wait for each response.
  task run();
    // Transaction exchanged with the verification environment.
    peripheral_transaction tr;
    forever begin
      generator_to_driver.get(tr);
      @(negedge vif.hclk);
      vif.hsel   = 1'b1;
      vif.haddr  = tr.addr;
      vif.hwrite = tr.is_write;
      vif.hsize  = HSIZE_WORD;
      vif.hburst = HBURST_SINGLE;
      vif.htrans = HTRANS_NONSEQ;
      @(posedge vif.hclk);
      while (vif.hreadyout !== 1'b1) @(posedge vif.hclk);
      @(negedge vif.hclk);
      vif.hsel   = 1'b0;
      vif.htrans = HTRANS_IDLE;
      vif.hwdata = tr.wdata;
      @(posedge vif.hclk);
      while (vif.hreadyout !== 1'b1) @(posedge vif.hclk);
    end
  endtask
endclass
