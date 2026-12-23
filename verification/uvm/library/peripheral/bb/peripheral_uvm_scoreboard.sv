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

// Track expected data and compare observed reads and status.
class peripheral_uvm_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(peripheral_uvm_scoreboard)
  // Analysis endpoint and reference data for checking observed transfers.
  uvm_analysis_imp #(peripheral_uvm_sequence_item, peripheral_uvm_scoreboard) item_collect_export;
  logic [BB_DATA_WIDTH-1:0] golden[0:7];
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
    for (int i = 0; i < 8; i++) golden[i] = 16'h0000;
  endfunction

  // Check observed transfers and update expected memory on writes.
  function void write(
    /* Observed transfer. */ peripheral_uvm_sequence_item tr);
    // Register selection for the address under test.
    bit         sel;
    logic [2:0] idx;
    sel = (tr.addr >= BB_BASE_WORD) && (tr.addr < (BB_BASE_WORD + 14'd8));
    idx = tr.addr - BB_BASE_WORD;
    if (!sel) begin
      if (tr.rdata !== 16'h0000) begin
        `uvm_error(get_type_name(), $sformatf("BB unselected OR-bus mismatch at %h: got %h expected 0000", tr.addr,
                                              tr.rdata))
        errors++;
      end
    end else if (tr.is_write) begin
      if (tr.rdata !== 16'h0000) begin
        `uvm_error(get_type_name(), $sformatf("BB write OR-bus mismatch at %h: got %h expected 0000", tr.addr,
                                              tr.rdata))
        errors++;
      end
      if (tr.strb[0]) golden[idx][7:0] = tr.wdata[7:0];
      if (tr.strb[1]) golden[idx][15:8] = tr.wdata[15:8];
    end else begin
      if (tr.rdata !== golden[idx]) begin
        `uvm_error(get_type_name(), $sformatf("BB read mismatch at %h: got %h expected %h", tr.addr, tr.rdata,
                                              golden[idx]))
        errors++;
      end
    end
    compare_cnt++;
  endfunction

  function void check_phase(
    /* Current UVM phase. */ uvm_phase phase);
    super.check_phase(phase);
    if (compare_cnt != expected_cnt || errors != 0)
      `uvm_fatal(get_type_name(), $sformatf(
                 "PERIPHERAL BB UVM FAILED (compared=%0d expected=%0d errors=%0d)", compare_cnt, expected_cnt, errors))
    `uvm_info(get_type_name(), $sformatf("MPSoC-MSI UVM PERIPHERAL BB PASS (%0d tx)", compare_cnt), UVM_LOW)
  endfunction
endclass
