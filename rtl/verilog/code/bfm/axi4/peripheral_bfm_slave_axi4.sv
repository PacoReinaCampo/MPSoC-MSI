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
//              Peripheral-BFM for MPSoC                                      //
//              Bus Functional Model Slave                                    //
//              AMBA4 AXI4 Bus Interface                                      //
//                                                                            //
////////////////////////////////////////////////////////////////////////////////
// Copyright (c) 2018-2019 by the author(s)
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

// Service AXI4 transactions using local storage.
module peripheral_bfm_slave_axi4 #(
  // Bus geometry and configuration parameters.
  parameter PLEN      = 64,
  parameter XLEN      = 64,
  parameter ID_WIDTH  = 4,
  parameter MEM_DEPTH = 256
) (
  // Global Signals
  input logic areset_n,
  input logic aclk,

  // Write Address Channel
  input  logic [ID_WIDTH-1:0] awid,
  input  logic [    PLEN-1:0] awaddr,
  input  logic [         7:0] awlen,
  input  logic [         2:0] awsize,
  input  logic [         1:0] awburst,
  input  logic                awlock,
  input  logic [         3:0] awcache,
  input  logic [         2:0] awprot,
  input  logic [         3:0] awqos,
  input  logic [         3:0] awregion,
  input  logic                awvalid,
  output logic                awready,

  // Write Data Channel
  input  logic [  XLEN  -1:0] wdata,
  input  logic [XLEN/8  -1:0] wstrb,
  input  logic                wlast,
  input  logic                wvalid,
  output logic                wready,

  // Write Response Channel
  output logic [ID_WIDTH-1:0] bid,
  output logic [         1:0] bresp,
  output logic                bvalid,
  input  logic                bready,

  // Read Address Channel
  input  logic [ID_WIDTH-1:0] arid,
  input  logic [    PLEN-1:0] araddr,
  input  logic [         7:0] arlen,
  input  logic [         2:0] arsize,
  input  logic [         1:0] arburst,
  input  logic                arlock,
  input  logic [         3:0] arcache,
  input  logic [         2:0] arprot,
  input  logic [         3:0] arqos,
  input  logic [         3:0] arregion,
  input  logic                arvalid,
  output logic                arready,

  // Read Data Channel
  output logic [ID_WIDTH-1:0] rid,
  output logic [    XLEN-1:0] rdata,
  output logic [         1:0] rresp,
  output logic                rlast,
  output logic                rvalid,
  input  logic                rready
);

  import peripheral_axi4_pkg::*;

  // Address geometry of the word array.
  localparam BYTES_PER_WORD = XLEN / 8;
  localparam WORD_SHIFT = $clog2(BYTES_PER_WORD);  // Omit byte offset bits.
  localparam IDX_BITS = $clog2(MEM_DEPTH);  // Bits per word index.

  // Write channel state encodings.
  localparam [1:0] STATE_W_IDLE = 2'd0;
  localparam [1:0] STATE_W_DATA = 2'd1;
  localparam [1:0] STATE_W_RESP = 2'd2;

  // Read channel state encodings.
  localparam [0:0] STATE_R_IDLE = 1'd0;
  localparam [0:0] STATE_R_DATA = 1'd1;

  // Storage indexed by the decoded word address.
  logic [XLEN    -1:0] mem[0:MEM_DEPTH-1];

  // Write transaction progress and associated control.
  logic [         1:0] w_state;
  logic [IDX_BITS-1:0] w_idx_q;
  logic [ID_WIDTH-1:0] w_id_q;

  // Read transaction progress and associated control.
  logic [         0:0] r_state;
  logic [IDX_BITS-1:0] r_idx_q;
  logic [ID_WIDTH-1:0] r_id_q;
  logic [         7:0] r_len_q;

  // Unused request attributes retained for interface compatibility.
  logic unused_attr;

  assign unused_attr = (^awaddr) ^ (^awlen) ^ (^awsize) ^ (^awburst) ^ awlock ^ (^awcache) ^ (^awprot) ^ (^awqos) ^
    (^awregion) ^ (^araddr) ^ (^arsize) ^ (^arburst) ^ arlock ^ (^arcache) ^ (^arprot) ^ (^arqos) ^ (^arregion);

  assign awready = (w_state == STATE_W_IDLE);
  assign wready  = (w_state == STATE_W_DATA);
  assign bvalid  = (w_state == STATE_W_RESP);
  assign bid     = w_id_q;
  assign bresp   = AXI_RESPONSE_OKAY;

  assign arready = (r_state == STATE_R_IDLE);
  assign rvalid  = (r_state == STATE_R_DATA);
  assign rid     = r_id_q;
  assign rdata   = mem[r_idx_q];
  assign rresp   = AXI_RESPONSE_OKAY;
  assign rlast   = (r_len_q == 8'd0);

  // Update the target response when servicing a bus transfer.
  always_ff @(posedge aclk or negedge areset_n) begin : p_service_request
    if (!areset_n) begin
      w_state <= STATE_W_IDLE;
      w_idx_q <= '0;
      w_id_q  <= '0;
      r_state <= STATE_R_IDLE;
      r_idx_q <= '0;
      r_id_q  <= '0;
      r_len_q <= 8'd0;
    end else begin
      case (w_state)
        STATE_W_IDLE: begin
          if (awvalid) begin
            w_idx_q <= awaddr[WORD_SHIFT+:IDX_BITS];
            w_id_q  <= awid;
            w_state <= STATE_W_DATA;
          end
        end

        STATE_W_DATA: begin
          if (wvalid) begin
            for (int b = 0; b < BYTES_PER_WORD; b++) begin
              if (wstrb[b]) begin
                mem[w_idx_q][b*8+:8] <= wdata[b*8+:8];
              end
            end
            w_idx_q <= w_idx_q + IDX_BITS'(1);
            if (wlast) begin
              w_state <= STATE_W_RESP;
            end
          end
        end

        STATE_W_RESP: begin
          if (bready) begin
            w_state <= STATE_W_IDLE;
          end
        end

        default: begin
          w_state <= STATE_W_IDLE;
        end
      endcase

      case (r_state)
        STATE_R_IDLE: begin
          if (arvalid) begin
            r_idx_q <= araddr[WORD_SHIFT+:IDX_BITS];
            r_id_q  <= arid;
            r_len_q <= arlen;
            r_state <= STATE_R_DATA;
          end
        end

        STATE_R_DATA: begin
          if (rready) begin
            if (r_len_q == 8'd0) begin
              r_state <= STATE_R_IDLE;
            end else begin
              r_idx_q <= r_idx_q + IDX_BITS'(1);
              r_len_q <= r_len_q - 8'd1;
            end
          end
        end

        default: begin
          r_state <= STATE_R_IDLE;
        end
      endcase
    end
  end

endmodule
