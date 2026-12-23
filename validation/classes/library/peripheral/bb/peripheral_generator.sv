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
//              Classes PERIPHERAL Generator Class                            //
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

// Generate writes followed by reads of the same locations.
class peripheral_generator;
  // Number of write and readback pairs.
  int count;
  mailbox #(peripheral_transaction) generator_to_driver;

  // Connect this component to the verification environment.
  function new(
    /* Driver request queue. */ mailbox#(peripheral_transaction) generator_to_driver);
    this.generator_to_driver = generator_to_driver;
  endfunction

  task run();
    // Separate handles for writes and their readback requests.
    peripheral_transaction wr_tr;
    peripheral_transaction rd_tr;
    for (int i = 0; i < count; i++) begin
      wr_tr = new();
      if (!wr_tr.randomize()) $fatal(1, "Randomization failed");
      wr_tr.is_write = 1'b1;
      wr_tr.strb     = (i == 0) ? 2'b11 : ((i == 1) ? 2'b01 : ((i == 2) ? 2'b10 : 2'b11));
      wr_tr.addr     = BB_BASE_WORD + (i[0] ? 14'd4 : 14'd0) + {12'h0, i[2:1]};
      generator_to_driver.put(wr_tr);

      rd_tr          = new();
      rd_tr.addr     = wr_tr.addr;
      rd_tr.wdata    = 16'h0000;
      rd_tr.strb     = 2'b00;
      rd_tr.is_write = 1'b0;
      generator_to_driver.put(rd_tr);
    end

    // Unselected address check (BackBone Bus OR-bus must return 0x0000)
    rd_tr          = new();
    rd_tr.addr     = 14'h0010;
    rd_tr.wdata    = 16'h0000;
    rd_tr.strb     = 2'b00;
    rd_tr.is_write = 1'b0;
    generator_to_driver.put(rd_tr);
  endtask
endclass
