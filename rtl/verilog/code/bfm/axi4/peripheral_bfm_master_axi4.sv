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
//              Bus Functional Model Master                                   //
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

// Drive AXI4 transfers from the host request interface.
module peripheral_bfm_master_axi4 #(
  // Bus geometry and configuration parameters.
  parameter PLEN     = 64,
  parameter XLEN     = 64,
  parameter ID_WIDTH = 4
) (
  // Global Signals
  input logic areset_n,
  input logic aclk,

  // Host Command Interface
  input  logic                req_valid,
  input  logic                req_write,
  input  logic [ID_WIDTH-1:0] req_id,
  input  logic [    PLEN-1:0] req_addr,
  input  logic [  XLEN  -1:0] req_wdata,
  input  logic [XLEN/8  -1:0] req_strb,
  output logic                req_ready,
  output logic                rsp_valid,
  output logic [  XLEN  -1:0] rsp_rdata,
  output logic [         1:0] rsp_resp,

  // Write Address Channel
  output logic [ID_WIDTH-1:0] awid,
  output logic [    PLEN-1:0] awaddr,
  output logic [         7:0] awlen,
  output logic [         2:0] awsize,
  output logic [         1:0] awburst,
  output logic                awlock,
  output logic [         3:0] awcache,
  output logic [         2:0] awprot,
  output logic [         3:0] awqos,
  output logic [         3:0] awregion,
  output logic                awvalid,
  input  logic                awready,

  // Write Data Channel
  output logic [  XLEN  -1:0] wdata,
  output logic [XLEN/8  -1:0] wstrb,
  output logic                wlast,
  output logic                wvalid,
  input  logic                wready,

  // Write Response Channel
  input  logic [ID_WIDTH-1:0] bid,
  input  logic [         1:0] bresp,
  input  logic                bvalid,
  output logic                bready,

  // Read Address Channel
  output logic [ID_WIDTH-1:0] arid,
  output logic [    PLEN-1:0] araddr,
  output logic [         7:0] arlen,
  output logic [         2:0] arsize,
  output logic [         1:0] arburst,
  output logic                arlock,
  output logic [         3:0] arcache,
  output logic [         2:0] arprot,
  output logic [         3:0] arqos,
  output logic [         3:0] arregion,
  output logic                arvalid,
  input  logic                arready,

  // Read Data Channel
  input  logic [ID_WIDTH-1:0] rid,
  input  logic [    XLEN-1:0] rdata,
  input  logic [         1:0] rresp,
  input  logic                rlast,
  input  logic                rvalid,
  output logic                rready
);

  import peripheral_axi4_pkg::*;

  // Transfer size encoded as the logarithm of the byte count.
  localparam [2:0] BEAT_SIZE = 3'($clog2(XLEN / 8));

  // State encodings for transaction sequencing.
  localparam [2:0] STATE_IDLE = 3'd0;
  localparam [2:0] STATE_AW = 3'd1;
  localparam [2:0] STATE_W = 3'd2;
  localparam [2:0] STATE_B = 3'd3;
  localparam [2:0] STATE_AR = 3'd4;
  localparam [2:0] STATE_R = 3'd5;

  // Current transaction phase and retained request information.
  logic [2:0] state;
  logic       unused_ids;

  assign unused_ids = (^bid) ^ (^rid) ^ rlast;
  assign req_ready  = (state == STATE_IDLE);

  // Sequence host requests and capture bus responses.
  always_ff @(posedge aclk or negedge areset_n) begin : p_issue_request
    if (!areset_n) begin
      state     <= STATE_IDLE;
      awid      <= '0;
      awaddr    <= '0;
      awlen     <= 8'd0;
      awsize    <= BEAT_SIZE;
      awburst   <= AXI_BURST_TYPE_INCR;
      awlock    <= 1'b0;
      awcache   <= 4'd0;
      awprot    <= AXI_PROTECTION_NORMAL;
      awqos     <= 4'd0;
      awregion  <= 4'd0;
      awvalid   <= 1'b0;
      wdata     <= '0;
      wstrb     <= '0;
      wlast     <= 1'b0;
      wvalid    <= 1'b0;
      bready    <= 1'b0;
      arid      <= '0;
      araddr    <= '0;
      arlen     <= 8'd0;
      arsize    <= BEAT_SIZE;
      arburst   <= AXI_BURST_TYPE_INCR;
      arlock    <= 1'b0;
      arcache   <= 4'd0;
      arprot    <= AXI_PROTECTION_NORMAL;
      arqos     <= 4'd0;
      arregion  <= 4'd0;
      arvalid   <= 1'b0;
      rready    <= 1'b0;
      rsp_valid <= 1'b0;
      rsp_rdata <= '0;
      rsp_resp  <= AXI_RESPONSE_OKAY;
    end else begin
      rsp_valid <= 1'b0;

      case (state)
        STATE_IDLE: begin
          if (req_valid) begin
            if (req_write) begin
              awid    <= req_id;
              awaddr  <= req_addr;
              awlen   <= 8'd0;
              awsize  <= BEAT_SIZE;
              awburst <= AXI_BURST_TYPE_INCR;
              awvalid <= 1'b1;
              wdata   <= req_wdata;
              wstrb   <= req_strb;
              wlast   <= 1'b1;
              state   <= STATE_AW;
            end else begin
              arid    <= req_id;
              araddr  <= req_addr;
              arlen   <= 8'd0;
              arsize  <= BEAT_SIZE;
              arburst <= AXI_BURST_TYPE_INCR;
              arvalid <= 1'b1;
              state   <= STATE_AR;
            end
          end
        end

        STATE_AW: begin
          if (awready) begin
            awvalid <= 1'b0;
            wvalid  <= 1'b1;
            state   <= STATE_W;
          end
        end

        STATE_W: begin
          if (wready) begin
            wvalid <= 1'b0;
            wlast  <= 1'b0;
            bready <= 1'b1;
            state  <= STATE_B;
          end
        end

        STATE_B: begin
          if (bvalid) begin
            bready    <= 1'b0;
            rsp_valid <= 1'b1;
            rsp_resp  <= bresp;
            state     <= STATE_IDLE;
          end
        end

        STATE_AR: begin
          if (arready) begin
            arvalid <= 1'b0;
            rready  <= 1'b1;
            state   <= STATE_R;
          end
        end

        STATE_R: begin
          if (rvalid) begin
            rready    <= 1'b0;
            rsp_valid <= 1'b1;
            rsp_rdata <= rdata;
            rsp_resp  <= rresp;
            state     <= STATE_IDLE;
          end
        end

        default: begin
          state <= STATE_IDLE;
        end
      endcase
    end
  end

endmodule
