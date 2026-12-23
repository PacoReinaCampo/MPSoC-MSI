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
//              MPSoC-RISCV CPU                                               //
//              Master Slave Interface Master Port                            //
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

// Decode AXI4 requests from one master and route the selected response.
module peripheral_msi_master_port_axi4 #(
  // Bus geometry and configuration parameters.
  parameter PLEN     = 64,
  parameter XLEN     = 64,
  parameter ID_WIDTH = 4,
  parameter MASTERS  = 5,
  parameter SLAVES   = 5
) (
  // AXI4 bus controls with active-low reset.
  input areset_n,
  input aclk,

  // AXI4 Slave Interface (connects to AXI4 Master)
  input  [         2:0] mst_priority,
  input  [ID_WIDTH-1:0] mst_awid,
  input  [    PLEN-1:0] mst_awaddr,
  input  [         7:0] mst_awlen,
  input  [         2:0] mst_awsize,
  input  [         1:0] mst_awburst,
  input                 mst_awlock,
  input  [         3:0] mst_awcache,
  input  [         2:0] mst_awprot,
  input  [         3:0] mst_awqos,
  input  [         3:0] mst_awregion,
  input                 mst_awvalid,
  output                mst_awready,
  input  [  XLEN  -1:0] mst_wdata,
  input  [XLEN/8  -1:0] mst_wstrb,
  input                 mst_wlast,
  input                 mst_wvalid,
  output                mst_wready,
  output [ID_WIDTH-1:0] mst_bid,
  output [         1:0] mst_bresp,
  output                mst_bvalid,
  input                 mst_bready,
  input  [ID_WIDTH-1:0] mst_arid,
  input  [    PLEN-1:0] mst_araddr,
  input  [         7:0] mst_arlen,
  input  [         2:0] mst_arsize,
  input  [         1:0] mst_arburst,
  input                 mst_arlock,
  input  [         3:0] mst_arcache,
  input  [         2:0] mst_arprot,
  input  [         3:0] mst_arqos,
  input  [         3:0] mst_arregion,
  input                 mst_arvalid,
  output                mst_arready,
  output [ID_WIDTH-1:0] mst_rid,
  output [    XLEN-1:0] mst_rdata,
  output [         1:0] mst_rresp,
  output                mst_rlast,
  output                mst_rvalid,
  input                 mst_rready,

  // AXI4 Master Interfaces (connect to AXI4 Slave Ports)
  input  [  SLAVES-1:0][    PLEN-1:0] slv_addr_mask,
  input  [  SLAVES-1:0][    PLEN-1:0] slv_addr_base,
  output [         2:0]               slv_priority,
  output [  SLAVES-1:0]               slv_awreq,
  output [ID_WIDTH-1:0]               slv_awid,
  output [    PLEN-1:0]               slv_awaddr,
  output [         7:0]               slv_awlen,
  output [         2:0]               slv_awsize,
  output [         1:0]               slv_awburst,
  output                              slv_awlock,
  output [         3:0]               slv_awcache,
  output [         2:0]               slv_awprot,
  output [         3:0]               slv_awqos,
  output [         3:0]               slv_awregion,
  output                              slv_awvalid,
  input  [  SLAVES-1:0]               slv_awready,
  output [  XLEN  -1:0]               slv_wdata,
  output [XLEN/8  -1:0]               slv_wstrb,
  output                              slv_wlast,
  output                              slv_wvalid,
  input  [  SLAVES-1:0]               slv_wready,
  input  [  SLAVES-1:0][ID_WIDTH-1:0] slv_bid,
  input  [  SLAVES-1:0][         1:0] slv_bresp,
  input  [  SLAVES-1:0]               slv_bvalid,
  output                              slv_bready,
  output [  SLAVES-1:0]               slv_arreq,
  output [ID_WIDTH-1:0]               slv_arid,
  output [    PLEN-1:0]               slv_araddr,
  output [         7:0]               slv_arlen,
  output [         2:0]               slv_arsize,
  output [         1:0]               slv_arburst,
  output                              slv_arlock,
  output [         3:0]               slv_arcache,
  output [         2:0]               slv_arprot,
  output [         3:0]               slv_arqos,
  output [         3:0]               slv_arregion,
  output                              slv_arvalid,
  input  [  SLAVES-1:0]               slv_arready,
  input  [  SLAVES-1:0][ID_WIDTH-1:0] slv_rid,
  input  [  SLAVES-1:0][    XLEN-1:0] slv_rdata,
  input  [  SLAVES-1:0][         1:0] slv_rresp,
  input  [  SLAVES-1:0]               slv_rlast,
  input  [  SLAVES-1:0]               slv_rvalid,
  output                              slv_rready,

  // Internal arbitration signals
  output              can_switch_wr,
  output              can_switch_rd,
  input  [SLAVES-1:0] master_granted_wr,
  input  [SLAVES-1:0] master_granted_rd
);

  import peripheral_axi4_pkg::*;

  // Width of a binary port index, including single-port configurations.
  localparam SLAVES_BITS = SLAVES > 1 ? $clog2(SLAVES) : 1;

  // Write channel state encodings.
  localparam [2:0] STATE_WR_IDLE = 3'd0;
  localparam [2:0] STATE_WR_DATA = 3'd1;
  localparam [2:0] STATE_WR_RESP = 3'd2;
  localparam [2:0] STATE_WR_ERR_W = 3'd3;
  localparam [2:0] STATE_WR_ERR_B = 3'd4;

  // Read channel state encodings.
  localparam [1:0] STATE_RD_IDLE = 2'd0;
  localparam [1:0] STATE_RD_DATA = 2'd1;
  localparam [1:0] STATE_RD_ERR_R = 2'd2;

  // Write transaction progress and associated control.
  logic [            2:0] wr_state;
  logic [SLAVES     -1:0] wr_match;
  logic                   wr_any_match;
  logic [SLAVES_BITS-1:0] wr_slv_dec;
  logic [SLAVES_BITS-1:0] wr_slv_q;
  logic [SLAVES     -1:0] wr_req_q;
  logic                   wr_granted;
  logic [ID_WIDTH   -1:0] err_awid_q;

  // Read transaction progress and associated control.
  logic [            1:0] rd_state;
  logic [SLAVES     -1:0] rd_match;
  logic                   rd_any_match;
  logic [SLAVES_BITS-1:0] rd_slv_dec;
  logic [SLAVES_BITS-1:0] rd_slv_q;
  logic [SLAVES     -1:0] rd_req_q;
  logic                   rd_granted;
  logic [ID_WIDTH   -1:0] err_arid_q;
  logic [            7:0] err_arlen_q;

  // Elaboration indices for the replicated bus connections.
  genvar slave_index;

  // Encode the index of the highest asserted bit.
  function automatic logic [SLAVES_BITS-1:0] onehot2int(
    /* One bit per port. */ input logic [SLAVES-1:0] onehot);
    onehot2int = '0;
    for (int i = 0; i < SLAVES; i++) begin
      if (onehot[i]) begin
        onehot2int = SLAVES_BITS'(i);
      end
    end
  endfunction

  generate
    // Test the requested address against each configured target window.
    for (slave_index = 0; slave_index < SLAVES; slave_index = slave_index + 1) begin : gen_decode
      assign wr_match[slave_index] = ((mst_awaddr & slv_addr_mask[slave_index]) ==
                                      (slv_addr_base[slave_index] & slv_addr_mask[slave_index]));
      assign rd_match[slave_index] = ((mst_araddr & slv_addr_mask[slave_index]) ==
                                      (slv_addr_base[slave_index] & slv_addr_mask[slave_index]));
    end
  endgenerate

  assign wr_any_match = |wr_match;
  assign rd_any_match = |rd_match;
  assign wr_slv_dec   = onehot2int(wr_match);
  assign rd_slv_dec   = onehot2int(rd_match);

  // Write channel request & state machine
  assign slv_awreq = (wr_state == STATE_WR_IDLE) ?
    ({SLAVES{mst_awvalid}} & wr_match) : (wr_state == STATE_WR_DATA || wr_state == STATE_WR_RESP) ? wr_req_q : '0;
  assign wr_granted = |(slv_awreq & master_granted_wr);

  // Track a write through address, data and response phases.
  always_ff @(posedge aclk or negedge areset_n) begin : p_write_channel
    if (!areset_n) begin
      wr_state   <= STATE_WR_IDLE;
      wr_slv_q   <= '0;
      wr_req_q   <= '0;
      err_awid_q <= '0;
    end else begin
      case (wr_state)
        STATE_WR_IDLE: begin
          if (mst_awvalid) begin
            if (!wr_any_match) begin
              err_awid_q <= mst_awid;
              wr_state   <= STATE_WR_ERR_W;
            end else if (wr_granted && slv_awready[wr_slv_dec]) begin
              wr_slv_q <= wr_slv_dec;
              wr_req_q <= wr_match;
              wr_state <= STATE_WR_DATA;
            end
          end
        end

        STATE_WR_DATA: begin
          if (mst_wvalid && slv_wready[wr_slv_q] && mst_wlast) begin
            wr_state <= STATE_WR_RESP;
          end
        end

        STATE_WR_RESP: begin
          if (slv_bvalid[wr_slv_q] && mst_bready) begin
            wr_req_q <= '0;
            wr_state <= STATE_WR_IDLE;
          end
        end

        STATE_WR_ERR_W: begin
          if (mst_wvalid && mst_wlast) begin
            wr_state <= STATE_WR_ERR_B;
          end
        end

        STATE_WR_ERR_B: begin
          if (mst_bready) begin
            wr_state <= STATE_WR_IDLE;
          end
        end

        default: begin
          wr_state <= STATE_WR_IDLE;
        end
      endcase
    end
  end

  assign can_switch_wr = (wr_state == STATE_WR_IDLE && !wr_granted) ||
    (wr_state == STATE_WR_RESP && slv_bvalid[wr_slv_q] && mst_bready) ||
    (wr_state == STATE_WR_ERR_W || wr_state == STATE_WR_ERR_B);

  // Read channel request & state machine
  assign slv_arreq = (rd_state == STATE_RD_IDLE) ?
    ({SLAVES{mst_arvalid}} & rd_match) : (rd_state == STATE_RD_DATA) ? rd_req_q : '0;
  assign rd_granted = |(slv_arreq & master_granted_rd);

  // Track a read through address acceptance and data return.
  always_ff @(posedge aclk or negedge areset_n) begin : p_read_channel
    if (!areset_n) begin
      rd_state    <= STATE_RD_IDLE;
      rd_slv_q    <= '0;
      rd_req_q    <= '0;
      err_arid_q  <= '0;
      err_arlen_q <= '0;
    end else begin
      case (rd_state)
        STATE_RD_IDLE: begin
          if (mst_arvalid) begin
            if (!rd_any_match) begin
              err_arid_q  <= mst_arid;
              err_arlen_q <= mst_arlen;
              rd_state    <= STATE_RD_ERR_R;
            end else if (rd_granted && slv_arready[rd_slv_dec]) begin
              rd_slv_q <= rd_slv_dec;
              rd_req_q <= rd_match;
              rd_state <= STATE_RD_DATA;
            end
          end
        end

        STATE_RD_DATA: begin
          if (slv_rvalid[rd_slv_q] && mst_rready && slv_rlast[rd_slv_q]) begin
            rd_req_q <= '0;
            rd_state <= STATE_RD_IDLE;
          end
        end

        STATE_RD_ERR_R: begin
          if (mst_rready) begin
            if (err_arlen_q == 8'd0) begin
              rd_state <= STATE_RD_IDLE;
            end else begin
              err_arlen_q <= err_arlen_q - 8'd1;
            end
          end
        end

        default: begin
          rd_state <= STATE_RD_IDLE;
        end
      endcase
    end
  end

  assign can_switch_rd = (rd_state == STATE_RD_IDLE && !rd_granted) ||
    (rd_state == STATE_RD_DATA && slv_rvalid[rd_slv_q] && mst_rready && slv_rlast[rd_slv_q]) ||
    (rd_state == STATE_RD_ERR_R);

  // Outgoing signals to slave ports
  assign slv_priority = mst_priority;
  assign slv_awid     = mst_awid;
  assign slv_awaddr   = mst_awaddr;
  assign slv_awlen    = mst_awlen;
  assign slv_awsize   = mst_awsize;
  assign slv_awburst  = mst_awburst;
  assign slv_awlock   = mst_awlock;
  assign slv_awcache  = mst_awcache;
  assign slv_awprot   = mst_awprot;
  assign slv_awqos    = mst_awqos;
  assign slv_awregion = mst_awregion;
  assign slv_awvalid  = (wr_state == STATE_WR_IDLE) ? (mst_awvalid & wr_any_match) : 1'b0;

  assign slv_wdata  = mst_wdata;
  assign slv_wstrb  = mst_wstrb;
  assign slv_wlast  = mst_wlast;
  assign slv_wvalid = (wr_state == STATE_WR_DATA) ? mst_wvalid : 1'b0;
  assign slv_bready = (wr_state == STATE_WR_RESP) ? mst_bready : 1'b0;

  assign slv_arid     = mst_arid;
  assign slv_araddr   = mst_araddr;
  assign slv_arlen    = mst_arlen;
  assign slv_arsize   = mst_arsize;
  assign slv_arburst  = mst_arburst;
  assign slv_arlock   = mst_arlock;
  assign slv_arcache  = mst_arcache;
  assign slv_arprot   = mst_arprot;
  assign slv_arqos    = mst_arqos;
  assign slv_arregion = mst_arregion;
  assign slv_arvalid  = (rd_state == STATE_RD_IDLE) ? (mst_arvalid & rd_any_match) : 1'b0;
  assign slv_rready   = (rd_state == STATE_RD_DATA) ? mst_rready : 1'b0;

  // Incoming responses to master
  assign
    mst_awready = (wr_state == STATE_WR_IDLE) ? (!wr_any_match ? 1'b1 : (wr_granted & slv_awready[wr_slv_dec])) : 1'b0;
  assign mst_wready = (wr_state == STATE_WR_DATA) ? slv_wready[wr_slv_q] : (wr_state == STATE_WR_ERR_W) ? 1'b1 : 1'b0;
  assign mst_bid = (wr_state == STATE_WR_ERR_B) ? err_awid_q : slv_bid[wr_slv_q];
  assign mst_bresp = (wr_state == STATE_WR_ERR_B) ? AXI_RESPONSE_DECODE_ERROR : slv_bresp[wr_slv_q];
  assign mst_bvalid = (wr_state == STATE_WR_RESP) ? slv_bvalid[wr_slv_q] : (wr_state == STATE_WR_ERR_B) ? 1'b1 : 1'b0;

  assign
    mst_arready = (rd_state == STATE_RD_IDLE) ? (!rd_any_match ? 1'b1 : (rd_granted & slv_arready[rd_slv_dec])) : 1'b0;
  assign mst_rid = (rd_state == STATE_RD_ERR_R) ? err_arid_q : slv_rid[rd_slv_q];
  assign mst_rdata = (rd_state == STATE_RD_ERR_R) ? '0 : slv_rdata[rd_slv_q];
  assign mst_rresp = (rd_state == STATE_RD_ERR_R) ? AXI_RESPONSE_DECODE_ERROR : slv_rresp[rd_slv_q];
  assign mst_rlast = (rd_state == STATE_RD_ERR_R) ? (err_arlen_q == 8'd0) : slv_rlast[rd_slv_q];
  assign mst_rvalid = (rd_state == STATE_RD_DATA) ? slv_rvalid[rd_slv_q] : (rd_state == STATE_RD_ERR_R) ? 1'b1 : 1'b0;

endmodule
