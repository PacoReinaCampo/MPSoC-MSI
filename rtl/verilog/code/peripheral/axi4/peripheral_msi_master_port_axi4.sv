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

module peripheral_msi_master_port_axi4 #(
  parameter PLEN     = 64,
  parameter XLEN     = 64,
  parameter ID_WIDTH = 4,
  parameter MASTERS  = 5,
  parameter SLAVES   = 5
) (
  input ARESETn,
  input ACLK,

  // AXI4 Slave Interface (connects to AXI4 Master)
  input  [         2:0] mst_priority,
  input  [ID_WIDTH-1:0] mst_AWID,
  input  [    PLEN-1:0] mst_AWADDR,
  input  [         7:0] mst_AWLEN,
  input  [         2:0] mst_AWSIZE,
  input  [         1:0] mst_AWBURST,
  input                 mst_AWLOCK,
  input  [         3:0] mst_AWCACHE,
  input  [         2:0] mst_AWPROT,
  input  [         3:0] mst_AWQOS,
  input  [         3:0] mst_AWREGION,
  input                 mst_AWVALID,
  output                mst_AWREADY,
  input  [  XLEN  -1:0] mst_WDATA,
  input  [XLEN/8  -1:0] mst_WSTRB,
  input                 mst_WLAST,
  input                 mst_WVALID,
  output                mst_WREADY,
  output [ID_WIDTH-1:0] mst_BID,
  output [         1:0] mst_BRESP,
  output                mst_BVALID,
  input                 mst_BREADY,
  input  [ID_WIDTH-1:0] mst_ARID,
  input  [    PLEN-1:0] mst_ARADDR,
  input  [         7:0] mst_ARLEN,
  input  [         2:0] mst_ARSIZE,
  input  [         1:0] mst_ARBURST,
  input                 mst_ARLOCK,
  input  [         3:0] mst_ARCACHE,
  input  [         2:0] mst_ARPROT,
  input  [         3:0] mst_ARQOS,
  input  [         3:0] mst_ARREGION,
  input                 mst_ARVALID,
  output                mst_ARREADY,
  output [ID_WIDTH-1:0] mst_RID,
  output [    XLEN-1:0] mst_RDATA,
  output [         1:0] mst_RRESP,
  output                mst_RLAST,
  output                mst_RVALID,
  input                 mst_RREADY,

  // AXI4 Master Interfaces (connect to AXI4 Slave Ports)
  input  [SLAVES-1:0][    PLEN-1:0] slvADDRmask,
  input  [SLAVES-1:0][    PLEN-1:0] slvADDRbase,
  output [       2:0]               slvpriority,
  output [SLAVES-1:0]               slvAWREQ,
  output [ID_WIDTH-1:0]             slvAWID,
  output [    PLEN-1:0]             slvAWADDR,
  output [         7:0]             slvAWLEN,
  output [         2:0]             slvAWSIZE,
  output [         1:0]             slvAWBURST,
  output                            slvAWLOCK,
  output [         3:0]             slvAWCACHE,
  output [         2:0]             slvAWPROT,
  output [         3:0]             slvAWQOS,
  output [         3:0]             slvAWREGION,
  output                            slvAWVALID,
  input  [SLAVES-1:0]               slvAWREADY,
  output [  XLEN  -1:0]             slvWDATA,
  output [XLEN/8  -1:0]             slvWSTRB,
  output                            slvWLAST,
  output                            slvWVALID,
  input  [SLAVES-1:0]               slvWREADY,
  input  [SLAVES-1:0][ID_WIDTH-1:0] slvBID,
  input  [SLAVES-1:0][         1:0] slvBRESP,
  input  [SLAVES-1:0]               slvBVALID,
  output                            slvBREADY,
  output [SLAVES-1:0]               slvARREQ,
  output [ID_WIDTH-1:0]             slvARID,
  output [    PLEN-1:0]             slvARADDR,
  output [         7:0]             slvARLEN,
  output [         2:0]             slvARSIZE,
  output [         1:0]             slvARBURST,
  output                            slvARLOCK,
  output [         3:0]             slvARCACHE,
  output [         2:0]             slvARPROT,
  output [         3:0]             slvARQOS,
  output [         3:0]             slvARREGION,
  output                            slvARVALID,
  input  [SLAVES-1:0]               slvARREADY,
  input  [SLAVES-1:0][ID_WIDTH-1:0] slvRID,
  input  [SLAVES-1:0][    XLEN-1:0] slvRDATA,
  input  [SLAVES-1:0][         1:0] slvRRESP,
  input  [SLAVES-1:0]               slvRLAST,
  input  [SLAVES-1:0]               slvRVALID,
  output                            slvRREADY,

  // Internal arbitration signals
  output              can_switch_wr,
  output              can_switch_rd,
  input  [SLAVES-1:0] master_granted_wr,
  input  [SLAVES-1:0] master_granted_rd
);

  //////////////////////////////////////////////////////////////////////////////
  // Constants
  //////////////////////////////////////////////////////////////////////////////

  import peripheral_axi4_pkg::*;

  localparam SLAVES_BITS = SLAVES > 1 ? $clog2(SLAVES) : 1;

  localparam [2:0] WR_IDLE  = 3'd0;
  localparam [2:0] WR_DATA  = 3'd1;
  localparam [2:0] WR_RESP  = 3'd2;
  localparam [2:0] WR_ERR_W = 3'd3;
  localparam [2:0] WR_ERR_B = 3'd4;

  localparam [1:0] RD_IDLE  = 2'd0;
  localparam [1:0] RD_DATA  = 2'd1;
  localparam [1:0] RD_ERR_R = 2'd2;

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  logic [            2:0] wr_state;
  logic [SLAVES     -1:0] wr_match;
  logic                   wr_any_match;
  logic [SLAVES_BITS-1:0] wr_slv_dec;
  logic [SLAVES_BITS-1:0] wr_slv_q;
  logic [SLAVES     -1:0] wr_req_q;
  logic                   wr_granted;
  logic [ID_WIDTH   -1:0] err_awid_q;

  logic [            1:0] rd_state;
  logic [SLAVES     -1:0] rd_match;
  logic                   rd_any_match;
  logic [SLAVES_BITS-1:0] rd_slv_dec;
  logic [SLAVES_BITS-1:0] rd_slv_q;
  logic [SLAVES     -1:0] rd_req_q;
  logic                   rd_granted;
  logic [ID_WIDTH   -1:0] err_arid_q;
  logic [            7:0] err_arlen_q;

  genvar s;

  //////////////////////////////////////////////////////////////////////////////
  // Functions
  //////////////////////////////////////////////////////////////////////////////

  function automatic logic [SLAVES_BITS-1:0] onehot2int(input logic [SLAVES-1:0] onehot);
    onehot2int = '0;
    for (int i = 0; i < SLAVES; i++) begin
      if (onehot[i]) begin
        onehot2int = SLAVES_BITS'(i);
      end
    end
  endfunction

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  generate
    for (s = 0; s < SLAVES; s = s + 1) begin : gen_decode
      assign wr_match[s] = ((mst_AWADDR & slvADDRmask[s]) == (slvADDRbase[s] & slvADDRmask[s]));
      assign rd_match[s] = ((mst_ARADDR & slvADDRmask[s]) == (slvADDRbase[s] & slvADDRmask[s]));
    end
  endgenerate

  assign wr_any_match = |wr_match;
  assign rd_any_match = |rd_match;
  assign wr_slv_dec   = onehot2int(wr_match);
  assign rd_slv_dec   = onehot2int(rd_match);

  // Write channel request & state machine
  assign slvAWREQ   = (wr_state == WR_IDLE) ? ({SLAVES{mst_AWVALID}} & wr_match) :
                      (wr_state == WR_DATA || wr_state == WR_RESP) ? wr_req_q : '0;
  assign wr_granted = |(slvAWREQ & master_granted_wr);

  always_ff @(posedge ACLK or negedge ARESETn) begin
    if (!ARESETn) begin
      wr_state   <= WR_IDLE;
      wr_slv_q   <= '0;
      wr_req_q   <= '0;
      err_awid_q <= '0;
    end else begin
      case (wr_state)
        WR_IDLE: begin
          if (mst_AWVALID) begin
            if (!wr_any_match) begin
              err_awid_q <= mst_AWID;
              wr_state   <= WR_ERR_W;
            end else if (wr_granted && slvAWREADY[wr_slv_dec]) begin
              wr_slv_q <= wr_slv_dec;
              wr_req_q <= wr_match;
              wr_state <= WR_DATA;
            end
          end
        end

        WR_DATA: begin
          if (mst_WVALID && slvWREADY[wr_slv_q] && mst_WLAST) begin
            wr_state <= WR_RESP;
          end
        end

        WR_RESP: begin
          if (slvBVALID[wr_slv_q] && mst_BREADY) begin
            wr_req_q <= '0;
            wr_state <= WR_IDLE;
          end
        end

        WR_ERR_W: begin
          if (mst_WVALID && mst_WLAST) begin
            wr_state <= WR_ERR_B;
          end
        end

        WR_ERR_B: begin
          if (mst_BREADY) begin
            wr_state <= WR_IDLE;
          end
        end

        default: begin
          wr_state <= WR_IDLE;
        end
      endcase
    end
  end

  assign can_switch_wr = (wr_state == WR_IDLE && !wr_granted) ||
                         (wr_state == WR_RESP && slvBVALID[wr_slv_q] && mst_BREADY) ||
                         (wr_state == WR_ERR_W || wr_state == WR_ERR_B);

  // Read channel request & state machine
  assign slvARREQ   = (rd_state == RD_IDLE) ? ({SLAVES{mst_ARVALID}} & rd_match) :
                      (rd_state == RD_DATA) ? rd_req_q : '0;
  assign rd_granted = |(slvARREQ & master_granted_rd);

  always_ff @(posedge ACLK or negedge ARESETn) begin
    if (!ARESETn) begin
      rd_state    <= RD_IDLE;
      rd_slv_q    <= '0;
      rd_req_q    <= '0;
      err_arid_q  <= '0;
      err_arlen_q <= '0;
    end else begin
      case (rd_state)
        RD_IDLE: begin
          if (mst_ARVALID) begin
            if (!rd_any_match) begin
              err_arid_q  <= mst_ARID;
              err_arlen_q <= mst_ARLEN;
              rd_state    <= RD_ERR_R;
            end else if (rd_granted && slvARREADY[rd_slv_dec]) begin
              rd_slv_q <= rd_slv_dec;
              rd_req_q <= rd_match;
              rd_state <= RD_DATA;
            end
          end
        end

        RD_DATA: begin
          if (slvRVALID[rd_slv_q] && mst_RREADY && slvRLAST[rd_slv_q]) begin
            rd_req_q <= '0;
            rd_state <= RD_IDLE;
          end
        end

        RD_ERR_R: begin
          if (mst_RREADY) begin
            if (err_arlen_q == 8'd0) begin
              rd_state <= RD_IDLE;
            end else begin
              err_arlen_q <= err_arlen_q - 8'd1;
            end
          end
        end

        default: begin
          rd_state <= RD_IDLE;
        end
      endcase
    end
  end

  assign can_switch_rd = (rd_state == RD_IDLE && !rd_granted) ||
                         (rd_state == RD_DATA && slvRVALID[rd_slv_q] && mst_RREADY && slvRLAST[rd_slv_q]) ||
                         (rd_state == RD_ERR_R);

  // Outgoing signals to slave ports
  assign slvpriority = mst_priority;
  assign slvAWID     = mst_AWID;
  assign slvAWADDR   = mst_AWADDR;
  assign slvAWLEN    = mst_AWLEN;
  assign slvAWSIZE   = mst_AWSIZE;
  assign slvAWBURST  = mst_AWBURST;
  assign slvAWLOCK   = mst_AWLOCK;
  assign slvAWCACHE  = mst_AWCACHE;
  assign slvAWPROT   = mst_AWPROT;
  assign slvAWQOS    = mst_AWQOS;
  assign slvAWREGION = mst_AWREGION;
  assign slvAWVALID  = (wr_state == WR_IDLE) ? (mst_AWVALID & wr_any_match) : 1'b0;

  assign slvWDATA    = mst_WDATA;
  assign slvWSTRB    = mst_WSTRB;
  assign slvWLAST    = mst_WLAST;
  assign slvWVALID   = (wr_state == WR_DATA) ? mst_WVALID : 1'b0;
  assign slvBREADY   = (wr_state == WR_RESP) ? mst_BREADY : 1'b0;

  assign slvARID     = mst_ARID;
  assign slvARADDR   = mst_ARADDR;
  assign slvARLEN    = mst_ARLEN;
  assign slvARSIZE   = mst_ARSIZE;
  assign slvARBURST  = mst_ARBURST;
  assign slvARLOCK   = mst_ARLOCK;
  assign slvARCACHE  = mst_ARCACHE;
  assign slvARPROT   = mst_ARPROT;
  assign slvARQOS    = mst_ARQOS;
  assign slvARREGION = mst_ARREGION;
  assign slvARVALID  = (rd_state == RD_IDLE) ? (mst_ARVALID & rd_any_match) : 1'b0;
  assign slvRREADY   = (rd_state == RD_DATA) ? mst_RREADY : 1'b0;

  // Incoming responses to master
  assign mst_AWREADY = (wr_state == WR_IDLE) ? (!wr_any_match ? 1'b1 : (wr_granted & slvAWREADY[wr_slv_dec])) : 1'b0;
  assign mst_WREADY  = (wr_state == WR_DATA) ? slvWREADY[wr_slv_q] :
                       (wr_state == WR_ERR_W) ? 1'b1 : 1'b0;
  assign mst_BID     = (wr_state == WR_ERR_B) ? err_awid_q : slvBID[wr_slv_q];
  assign mst_BRESP   = (wr_state == WR_ERR_B) ? AXI_RESPONSE_DECODE_ERROR : slvBRESP[wr_slv_q];
  assign mst_BVALID  = (wr_state == WR_RESP) ? slvBVALID[wr_slv_q] :
                       (wr_state == WR_ERR_B) ? 1'b1 : 1'b0;

  assign mst_ARREADY = (rd_state == RD_IDLE) ? (!rd_any_match ? 1'b1 : (rd_granted & slvARREADY[rd_slv_dec])) : 1'b0;
  assign mst_RID     = (rd_state == RD_ERR_R) ? err_arid_q : slvRID[rd_slv_q];
  assign mst_RDATA   = (rd_state == RD_ERR_R) ? '0 : slvRDATA[rd_slv_q];
  assign mst_RRESP   = (rd_state == RD_ERR_R) ? AXI_RESPONSE_DECODE_ERROR : slvRRESP[rd_slv_q];
  assign mst_RLAST   = (rd_state == RD_ERR_R) ? (err_arlen_q == 8'd0) : slvRLAST[rd_slv_q];
  assign mst_RVALID  = (rd_state == RD_DATA) ? slvRVALID[rd_slv_q] :
                       (rd_state == RD_ERR_R) ? 1'b1 : 1'b0;

endmodule
