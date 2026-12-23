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
//              UVM PERIPHERAL Scoreboard Class                               //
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

// Track expected data and compare observed reads and status.
class peripheral_uvm_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(peripheral_uvm_scoreboard)
  // Analysis endpoint and reference data for checking observed transfers.
  uvm_analysis_imp #(peripheral_uvm_sequence_item, peripheral_uvm_scoreboard) item_collect_export;
  logic [31:0] golden[0:511];
  int compare_cnt;
  int errors;
  int expected_cnt;

  // Initialize the UVM component within its parent hierarchy.
  function new(input string name = "scoreboard",  // Factory instance name.
               /* Parent component. */ input uvm_component parent = null);
    super.new(name, parent);
    item_collect_export = new("item_collect_export", this);
    compare_cnt         = 0;
    errors              = 0;
    expected_cnt        = 17;
    for (int i = 0; i < 512; i++) golden[i] = 32'h0;
  endfunction

  // Check observed transfers and update expected memory on writes.
  function void write(
    /* Observed transfer. */ peripheral_uvm_sequence_item tr);
    begin
      // Diagnostic and address checks for this transaction.
      string       msg;
      bit          oob;
      logic  [8:0] idx;
      oob = (tr.addr[31:11] != 21'h0);
      idx = tr.addr[10:2];
      if (tr.err !== oob) begin
        msg = $sformatf("AXI4 error flag mismatch at %h: got %b expected %b", tr.addr, tr.err, oob);
        errors++;
        `uvm_error("SCOREBOARD", msg);
      end else if (!oob) begin
        if (tr.is_write) begin
          for (int b = 0; b < 4; b++) begin
            if (tr.strb[b]) golden[idx][8*b+:8] = tr.wdata[8*b+:8];
          end
        end else begin
          if (tr.rdata !== golden[idx]) begin
            msg = $sformatf("AXI4 read mismatch at %h: got %h expected %h", tr.addr, tr.rdata, golden[idx]);
            errors++;
            `uvm_error("SCOREBOARD", msg);
          end
        end
      end
      compare_cnt++;
    end
  endfunction

  // Require the expected number of comparisons and no mismatches.
  function void check_phase(
    /* Current UVM phase. */ uvm_phase phase);
    super.check_phase(phase);
    if (errors != 0 || compare_cnt != expected_cnt)
      `uvm_fatal(
        get_type_name(), $sformatf(
        "UVM PERIPHERAL AXI4 check failed: compared=%0d expected=%0d errors=%0d", compare_cnt, expected_cnt, errors))
  endfunction

  // Report the completed comparison count.
  function void report_phase(
    /* Current UVM phase. */ uvm_phase phase);
    super.report_phase(phase);
    $display("MPSoC-MSI uvm PERIPHERAL AXI4 PASS (%0d transactions)", compare_cnt);
  endfunction
endclass
