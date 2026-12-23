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
//              Classes PERIPHERAL Environment Class                          //
//              AMBA4 APB4 Bus Interface                                      //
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

// Connect the bus agent to the reference scoreboard.
class peripheral_environment;
  // Bus agent, scoreboard and observation path.
  peripheral_agent                  agent;
  peripheral_scoreboard             scoreboard;
  mailbox #(peripheral_transaction) monitor_to_scoreboard;

  // Connect this component to the verification environment.
  function new(
    /* Shared bus interface. */ virtual peripheral_design_if vif);
    monitor_to_scoreboard = new();
    agent                 = new(vif, monitor_to_scoreboard);
    scoreboard            = new(monitor_to_scoreboard);
  endfunction

  // Wait for the scoreboard to check the full set of transactions.
  task run();
    // Number of observations required before ending the test.
    int expected_total;
    expected_total = 2 * agent.generator.count + 1;
    // Start the worker tasks without blocking the caller.
    fork : blk_environment_tasks
      agent.run();
      scoreboard.run();
    join_none

    wait (scoreboard.compare_cnt == expected_total);
    if (scoreboard.errors != 0) $fatal(1, "MPSoC-MSI classes PERIPHERAL APB4 FAILED (%0d errors)", scoreboard.errors);
    $display("MPSoC-MSI classes PERIPHERAL APB4 PASS (%0d transactions)", scoreboard.compare_cnt);
    $finish;
  endtask
endclass
