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

module peripheral_bfm_slave_axi4 #(
  parameter PLEN      = 64,
  parameter XLEN      = 64,
  parameter ID_WIDTH  = 4,
  parameter MEM_DEPTH = 256
) (
  // Global Signals
  input logic ARESETn,
  input logic ACLK,

  // Write Address Channel
  input  logic [ID_WIDTH-1:0] AWID,
  input  logic [    PLEN-1:0] AWADDR,
  input  logic [         7:0] AWLEN,
  input  logic [         2:0] AWSIZE,
  input  logic [         1:0] AWBURST,
  input  logic                AWLOCK,
  input  logic [         3:0] AWCACHE,
  input  logic [         2:0] AWPROT,
  input  logic [         3:0] AWQOS,
  input  logic [         3:0] AWREGION,
  input  logic                AWVALID,
  output logic                AWREADY,

  // Write Data Channel
  input  logic [  XLEN  -1:0] WDATA,
  input  logic [XLEN/8  -1:0] WSTRB,
  input  logic                WLAST,
  input  logic                WVALID,
  output logic                WREADY,

  // Write Response Channel
  output logic [ID_WIDTH-1:0] BID,
  output logic [         1:0] BRESP,
  output logic                BVALID,
  input  logic                BREADY,

  // Read Address Channel
  input  logic [ID_WIDTH-1:0] ARID,
  input  logic [    PLEN-1:0] ARADDR,
  input  logic [         7:0] ARLEN,
  input  logic [         2:0] ARSIZE,
  input  logic [         1:0] ARBURST,
  input  logic                ARLOCK,
  input  logic [         3:0] ARCACHE,
  input  logic [         2:0] ARPROT,
  input  logic [         3:0] ARQOS,
  input  logic [         3:0] ARREGION,
  input  logic                ARVALID,
  output logic                ARREADY,

  // Read Data Channel
  output logic [ID_WIDTH-1:0] RID,
  output logic [    XLEN-1:0] RDATA,
  output logic [         1:0] RRESP,
  output logic                RLAST,
  output logic                RVALID,
  input  logic                RREADY
);

  //////////////////////////////////////////////////////////////////////////////
  // Constants
  //////////////////////////////////////////////////////////////////////////////

  import peripheral_axi4_pkg::*;

  localparam BYTES_PER_WORD = XLEN / 8;
  localparam WORD_SHIFT     = $clog2(BYTES_PER_WORD);
  localparam IDX_BITS       = $clog2(MEM_DEPTH);

  localparam [1:0] W_IDLE = 2'd0;
  localparam [1:0] W_DATA = 2'd1;
  localparam [1:0] W_RESP = 2'd2;

  localparam [0:0] R_IDLE = 1'd0;
  localparam [0:0] R_DATA = 1'd1;

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  logic [XLEN    -1:0] mem [0:MEM_DEPTH-1];

  logic [         1:0] w_state;
  logic [IDX_BITS-1:0] w_idx_q;
  logic [ID_WIDTH-1:0] w_id_q;

  logic [         0:0] r_state;
  logic [IDX_BITS-1:0] r_idx_q;
  logic [ID_WIDTH-1:0] r_id_q;
  logic [         7:0] r_len_q;

  logic                unused_attr;

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  assign unused_attr = (^AWADDR) ^ (^AWLEN) ^ (^AWSIZE) ^ (^AWBURST) ^ AWLOCK ^ (^AWCACHE) ^ (^AWPROT) ^ (^AWQOS) ^ (^AWREGION) ^
                       (^ARADDR) ^ (^ARSIZE) ^ (^ARBURST) ^ ARLOCK ^ (^ARCACHE) ^ (^ARPROT) ^ (^ARQOS) ^ (^ARREGION);

  assign AWREADY = (w_state == W_IDLE);
  assign WREADY  = (w_state == W_DATA);
  assign BVALID  = (w_state == W_RESP);
  assign BID     = w_id_q;
  assign BRESP   = AXI_RESPONSE_OKAY;

  assign ARREADY = (r_state == R_IDLE);
  assign RVALID  = (r_state == R_DATA);
  assign RID     = r_id_q;
  assign RDATA   = mem[r_idx_q];
  assign RRESP   = AXI_RESPONSE_OKAY;
  assign RLAST   = (r_len_q == 8'd0);

  always_ff @(posedge ACLK or negedge ARESETn) begin
    if (!ARESETn) begin
      w_state <= W_IDLE;
      w_idx_q <= '0;
      w_id_q  <= '0;
      r_state <= R_IDLE;
      r_idx_q <= '0;
      r_id_q  <= '0;
      r_len_q <= 8'd0;
    end else begin
      case (w_state)
        W_IDLE: begin
          if (AWVALID) begin
            w_idx_q <= AWADDR[WORD_SHIFT +: IDX_BITS];
            w_id_q  <= AWID;
            w_state <= W_DATA;
          end
        end

        W_DATA: begin
          if (WVALID) begin
            for (int b = 0; b < BYTES_PER_WORD; b++) begin
              if (WSTRB[b]) begin
                mem[w_idx_q][b*8 +: 8] <= WDATA[b*8 +: 8];
              end
            end
            w_idx_q <= w_idx_q + IDX_BITS'(1);
            if (WLAST) begin
              w_state <= W_RESP;
            end
          end
        end

        W_RESP: begin
          if (BREADY) begin
            w_state <= W_IDLE;
          end
        end

        default: begin
          w_state <= W_IDLE;
        end
      endcase

      case (r_state)
        R_IDLE: begin
          if (ARVALID) begin
            r_idx_q <= ARADDR[WORD_SHIFT +: IDX_BITS];
            r_id_q  <= ARID;
            r_len_q <= ARLEN;
            r_state <= R_DATA;
          end
        end

        R_DATA: begin
          if (RREADY) begin
            if (r_len_q == 8'd0) begin
              r_state <= R_IDLE;
            end else begin
              r_idx_q <= r_idx_q + IDX_BITS'(1);
              r_len_q <= r_len_q - 8'd1;
            end
          end
        end

        default: begin
          r_state <= R_IDLE;
        end
      endcase
    end
  end

endmodule
