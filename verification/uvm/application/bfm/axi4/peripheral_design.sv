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
//              UVM BFM Design Wrapper                                        //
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

module peripheral_design #(
  parameter PLEN      = 32,
  parameter XLEN      = 32,
  parameter ID_WIDTH  = 4,
  parameter MEM_DEPTH = 256
) (
  input  logic              ACLK,
  input  logic              ARESETn,

  input  logic              req_valid,
  input  logic              req_write,
  input  logic [  PLEN-1:0] req_addr,
  input  logic [  XLEN-1:0] req_wdata,
  input  logic [XLEN/8-1:0] req_strb,
  output logic              req_ready,
  output logic              rsp_valid,
  output logic [  XLEN-1:0] rsp_rdata,
  output logic              rsp_err
);
  import peripheral_axi4_pkg::*;

  logic [ID_WIDTH-1:0] AWID;
  logic [    PLEN-1:0] AWADDR;
  logic [         7:0] AWLEN;
  logic [         2:0] AWSIZE;
  logic [         1:0] AWBURST;
  logic                AWLOCK;
  logic [         3:0] AWCACHE;
  logic [         2:0] AWPROT;
  logic [         3:0] AWQOS;
  logic [         3:0] AWREGION;
  logic                AWVALID;
  logic                AWREADY_slv;
  logic                AWREADY;

  logic [    XLEN-1:0] WDATA;
  logic [  XLEN/8-1:0] WSTRB;
  logic                WLAST;
  logic                WVALID;
  logic                WREADY_slv;
  logic                WREADY;

  logic [ID_WIDTH-1:0] BID_slv;
  logic [         1:0] BRESP_slv;
  logic                BVALID_slv;
  logic [ID_WIDTH-1:0] BID;
  logic [         1:0] BRESP;
  logic                BVALID;
  logic                BREADY;

  logic [ID_WIDTH-1:0] ARID;
  logic [    PLEN-1:0] ARADDR;
  logic [         7:0] ARLEN;
  logic [         2:0] ARSIZE;
  logic [         1:0] ARBURST;
  logic                ARLOCK;
  logic [         3:0] ARCACHE;
  logic [         2:0] ARPROT;
  logic [         3:0] ARQOS;
  logic [         3:0] ARREGION;
  logic                ARVALID;
  logic                ARREADY_slv;
  logic                ARREADY;

  logic [ID_WIDTH-1:0] RID_slv;
  logic [    XLEN-1:0] RDATA_slv;
  logic [         1:0] RRESP_slv;
  logic                RLAST_slv;
  logic                RVALID_slv;
  logic [ID_WIDTH-1:0] RID;
  logic [    XLEN-1:0] RDATA;
  logic [         1:0] RRESP;
  logic                RLAST;
  logic                RVALID;
  logic                RREADY;

  logic                aw_oob;
  logic                ar_oob;
  logic [         1:0] w_oob_state;
  logic [ID_WIDTH-1:0] w_oob_id;
  logic                r_oob_valid;
  logic [ID_WIDTH-1:0] r_oob_id;

  logic [         1:0] rsp_resp;

  assign rsp_err = (rsp_resp != AXI_RESPONSE_OKAY);

  assign aw_oob  = (AWADDR[PLEN-1:10] != '0);
  assign ar_oob  = (ARADDR[PLEN-1:10] != '0);

  assign AWREADY = aw_oob ? (w_oob_state == 2'd0) : AWREADY_slv;
  assign WREADY  = (w_oob_state == 2'd1) ? 1'b1 : WREADY_slv;
  assign BVALID  = (w_oob_state == 2'd2) ? 1'b1 : BVALID_slv;
  assign BID     = (w_oob_state == 2'd2) ? w_oob_id : BID_slv;
  assign BRESP   = (w_oob_state == 2'd2) ? AXI_RESPONSE_DECODE_ERROR : BRESP_slv;

  assign ARREADY = ar_oob ? !r_oob_valid : ARREADY_slv;
  assign RVALID  = r_oob_valid ? 1'b1 : RVALID_slv;
  assign RID     = r_oob_valid ? r_oob_id : RID_slv;
  assign RDATA   = r_oob_valid ? '0 : RDATA_slv;
  assign RRESP   = r_oob_valid ? AXI_RESPONSE_DECODE_ERROR : RRESP_slv;
  assign RLAST   = r_oob_valid ? 1'b1 : RLAST_slv;

  always_ff @(posedge ACLK or negedge ARESETn) begin
    if (!ARESETn) begin
      w_oob_state <= 2'd0;
      w_oob_id    <= '0;
      r_oob_valid <= 1'b0;
      r_oob_id    <= '0;
    end else begin
      case (w_oob_state)
        2'd0: begin
          if (AWVALID && aw_oob) begin
            w_oob_id    <= AWID;
            w_oob_state <= 2'd1;
          end
        end
        2'd1: begin
          if (WVALID && WLAST) begin
            w_oob_state <= 2'd2;
          end
        end
        2'd2: begin
          if (BREADY) begin
            w_oob_state <= 2'd0;
          end
        end
        default: w_oob_state <= 2'd0;
      endcase

      if (!r_oob_valid) begin
        if (ARVALID && ar_oob) begin
          r_oob_valid <= 1'b1;
          r_oob_id    <= ARID;
        end
      end else if (RREADY) begin
        r_oob_valid <= 1'b0;
      end
    end
  end

  peripheral_bfm_master_axi4 #(
    .PLEN    (PLEN),
    .XLEN    (XLEN),
    .ID_WIDTH(ID_WIDTH)
  ) u_bfm_master (
    .ARESETn  (ARESETn),
    .ACLK     (ACLK),
    .req_valid(req_valid),
    .req_write(req_write),
    .req_id   ({ID_WIDTH{1'b0}}),
    .req_addr (req_addr),
    .req_wdata(req_wdata),
    .req_strb (req_strb),
    .req_ready(req_ready),
    .rsp_valid(rsp_valid),
    .rsp_rdata(rsp_rdata),
    .rsp_resp (rsp_resp),
    .AWID     (AWID),
    .AWADDR   (AWADDR),
    .AWLEN    (AWLEN),
    .AWSIZE   (AWSIZE),
    .AWBURST  (AWBURST),
    .AWLOCK   (AWLOCK),
    .AWCACHE  (AWCACHE),
    .AWPROT   (AWPROT),
    .AWQOS    (AWQOS),
    .AWREGION (AWREGION),
    .AWVALID  (AWVALID),
    .AWREADY  (AWREADY),
    .WDATA    (WDATA),
    .WSTRB    (WSTRB),
    .WLAST    (WLAST),
    .WVALID   (WVALID),
    .WREADY   (WREADY),
    .BID      (BID),
    .BRESP    (BRESP),
    .BVALID   (BVALID),
    .BREADY   (BREADY),
    .ARID     (ARID),
    .ARADDR   (ARADDR),
    .ARLEN    (ARLEN),
    .ARSIZE   (ARSIZE),
    .ARBURST  (ARBURST),
    .ARLOCK   (ARLOCK),
    .ARCACHE  (ARCACHE),
    .ARPROT   (ARPROT),
    .ARQOS    (ARQOS),
    .ARREGION (ARREGION),
    .ARVALID  (ARVALID),
    .ARREADY  (ARREADY),
    .RID      (RID),
    .RDATA    (RDATA),
    .RRESP    (RRESP),
    .RLAST    (RLAST),
    .RVALID   (RVALID),
    .RREADY   (RREADY)
  );

  peripheral_bfm_slave_axi4 #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .ID_WIDTH (ID_WIDTH),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_bfm_slave (
    .ARESETn (ARESETn),
    .ACLK    (ACLK),
    .AWID    (AWID),
    .AWADDR  (AWADDR),
    .AWLEN   (AWLEN),
    .AWSIZE  (AWSIZE),
    .AWBURST (AWBURST),
    .AWLOCK  (AWLOCK),
    .AWCACHE (AWCACHE),
    .AWPROT  (AWPROT),
    .AWQOS   (AWQOS),
    .AWREGION(AWREGION),
    .AWVALID (AWVALID && !aw_oob),
    .AWREADY (AWREADY_slv),
    .WDATA   (WDATA),
    .WSTRB   (WSTRB),
    .WLAST   (WLAST),
    .WVALID  (WVALID && (w_oob_state == 2'd0)),
    .WREADY  (WREADY_slv),
    .BID     (BID_slv),
    .BRESP   (BRESP_slv),
    .BVALID  (BVALID_slv),
    .BREADY  (BREADY && (w_oob_state == 2'd0)),
    .ARID    (ARID),
    .ARADDR  (ARADDR),
    .ARLEN   (ARLEN),
    .ARSIZE  (ARSIZE),
    .ARBURST (ARBURST),
    .ARLOCK  (ARLOCK),
    .ARCACHE (ARCACHE),
    .ARPROT  (ARPROT),
    .ARQOS   (ARQOS),
    .ARREGION(ARREGION),
    .ARVALID (ARVALID && !ar_oob),
    .ARREADY (ARREADY_slv),
    .RID     (RID_slv),
    .RDATA   (RDATA_slv),
    .RRESP   (RRESP_slv),
    .RLAST   (RLAST_slv),
    .RVALID  (RVALID_slv),
    .RREADY  (RREADY && !r_oob_valid)
  );
endmodule
