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

module peripheral_bfm_master_axi4 #(
  parameter PLEN     = 64,
  parameter XLEN     = 64,
  parameter ID_WIDTH = 4
) (
  // Global Signals
  input logic ARESETn,
  input logic ACLK,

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
  output logic [ID_WIDTH-1:0] AWID,
  output logic [    PLEN-1:0] AWADDR,
  output logic [         7:0] AWLEN,
  output logic [         2:0] AWSIZE,
  output logic [         1:0] AWBURST,
  output logic                AWLOCK,
  output logic [         3:0] AWCACHE,
  output logic [         2:0] AWPROT,
  output logic [         3:0] AWQOS,
  output logic [         3:0] AWREGION,
  output logic                AWVALID,
  input  logic                AWREADY,

  // Write Data Channel
  output logic [  XLEN  -1:0] WDATA,
  output logic [XLEN/8  -1:0] WSTRB,
  output logic                WLAST,
  output logic                WVALID,
  input  logic                WREADY,

  // Write Response Channel
  input  logic [ID_WIDTH-1:0] BID,
  input  logic [         1:0] BRESP,
  input  logic                BVALID,
  output logic                BREADY,

  // Read Address Channel
  output logic [ID_WIDTH-1:0] ARID,
  output logic [    PLEN-1:0] ARADDR,
  output logic [         7:0] ARLEN,
  output logic [         2:0] ARSIZE,
  output logic [         1:0] ARBURST,
  output logic                ARLOCK,
  output logic [         3:0] ARCACHE,
  output logic [         2:0] ARPROT,
  output logic [         3:0] ARQOS,
  output logic [         3:0] ARREGION,
  output logic                ARVALID,
  input  logic                ARREADY,

  // Read Data Channel
  input  logic [ID_WIDTH-1:0] RID,
  input  logic [    XLEN-1:0] RDATA,
  input  logic [         1:0] RRESP,
  input  logic                RLAST,
  input  logic                RVALID,
  output logic                RREADY
);

  //////////////////////////////////////////////////////////////////////////////
  // Constants
  //////////////////////////////////////////////////////////////////////////////

  import peripheral_axi4_pkg::*;

  localparam [2:0] BEAT_SIZE = 3'($clog2(XLEN / 8));

  localparam [2:0] ST_IDLE = 3'd0;
  localparam [2:0] ST_AW   = 3'd1;
  localparam [2:0] ST_W    = 3'd2;
  localparam [2:0] ST_B    = 3'd3;
  localparam [2:0] ST_AR   = 3'd4;
  localparam [2:0] ST_R    = 3'd5;

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  logic [2:0] state;
  logic       unused_ids;

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  assign unused_ids = (^BID) ^ (^RID) ^ RLAST;
  assign req_ready  = (state == ST_IDLE);

  always_ff @(posedge ACLK or negedge ARESETn) begin
    if (!ARESETn) begin
      state     <= ST_IDLE;
      AWID      <= '0;
      AWADDR    <= '0;
      AWLEN     <= 8'd0;
      AWSIZE    <= BEAT_SIZE;
      AWBURST   <= AXI_BURST_TYPE_INCR;
      AWLOCK    <= 1'b0;
      AWCACHE   <= 4'd0;
      AWPROT    <= AXI_PROTECTION_NORMAL;
      AWQOS     <= 4'd0;
      AWREGION  <= 4'd0;
      AWVALID   <= 1'b0;
      WDATA     <= '0;
      WSTRB     <= '0;
      WLAST     <= 1'b0;
      WVALID    <= 1'b0;
      BREADY    <= 1'b0;
      ARID      <= '0;
      ARADDR    <= '0;
      ARLEN     <= 8'd0;
      ARSIZE    <= BEAT_SIZE;
      ARBURST   <= AXI_BURST_TYPE_INCR;
      ARLOCK    <= 1'b0;
      ARCACHE   <= 4'd0;
      ARPROT    <= AXI_PROTECTION_NORMAL;
      ARQOS     <= 4'd0;
      ARREGION  <= 4'd0;
      ARVALID   <= 1'b0;
      RREADY    <= 1'b0;
      rsp_valid <= 1'b0;
      rsp_rdata <= '0;
      rsp_resp  <= AXI_RESPONSE_OKAY;
    end else begin
      rsp_valid <= 1'b0;

      case (state)
        ST_IDLE: begin
          if (req_valid) begin
            if (req_write) begin
              AWID    <= req_id;
              AWADDR  <= req_addr;
              AWLEN   <= 8'd0;
              AWSIZE  <= BEAT_SIZE;
              AWBURST <= AXI_BURST_TYPE_INCR;
              AWVALID <= 1'b1;
              WDATA   <= req_wdata;
              WSTRB   <= req_strb;
              WLAST   <= 1'b1;
              state   <= ST_AW;
            end else begin
              ARID    <= req_id;
              ARADDR  <= req_addr;
              ARLEN   <= 8'd0;
              ARSIZE  <= BEAT_SIZE;
              ARBURST <= AXI_BURST_TYPE_INCR;
              ARVALID <= 1'b1;
              state   <= ST_AR;
            end
          end
        end

        ST_AW: begin
          if (AWREADY) begin
            AWVALID <= 1'b0;
            WVALID  <= 1'b1;
            state   <= ST_W;
          end
        end

        ST_W: begin
          if (WREADY) begin
            WVALID <= 1'b0;
            WLAST  <= 1'b0;
            BREADY <= 1'b1;
            state  <= ST_B;
          end
        end

        ST_B: begin
          if (BVALID) begin
            BREADY    <= 1'b0;
            rsp_valid <= 1'b1;
            rsp_resp  <= BRESP;
            state     <= ST_IDLE;
          end
        end

        ST_AR: begin
          if (ARREADY) begin
            ARVALID <= 1'b0;
            RREADY  <= 1'b1;
            state   <= ST_R;
          end
        end

        ST_R: begin
          if (RVALID) begin
            RREADY    <= 1'b0;
            rsp_valid <= 1'b1;
            rsp_rdata <= RDATA;
            rsp_resp  <= RRESP;
            state     <= ST_IDLE;
          end
        end

        default: begin
          state <= ST_IDLE;
        end
      endcase
    end
  end

endmodule
