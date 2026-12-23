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
//              Tasks BFM Design Wrapper                                      //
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

// Connect the AXI4 bus functional models to the host test interface.
module peripheral_design #(
  // Bus geometry and configuration parameters.
  parameter PLEN      = 32,
  parameter XLEN      = 32,
  parameter ID_WIDTH  = 4,
  parameter MEM_DEPTH = 256
) (
  // Clock for AXI4 transfers.
  input logic aclk,
  input logic areset_n,

  // Host command and response handshakes.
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

  // AXI write address and burst attributes.
  logic [ID_WIDTH-1:0] awid;
  logic [    PLEN-1:0] awaddr;
  logic [         7:0] awlen;
  logic [         2:0] awsize;
  logic [         1:0] awburst;
  logic                awlock;
  logic [         3:0] awcache;
  logic [         2:0] awprot;
  logic [         3:0] awqos;
  logic [         3:0] awregion;
  logic                awvalid;
  logic                awready_slv;
  logic                awready;

  // Write data and byte lane strobes.
  logic [  XLEN-1:0] wdata;
  logic [XLEN/8-1:0] wstrb;
  logic              wlast;
  logic              wvalid;
  logic              wready_slv;
  logic              wready;

  // Write response from the target.
  logic [ID_WIDTH-1:0] bid_slv;
  logic [         1:0] bresp_slv;
  logic                bvalid_slv;
  logic [ID_WIDTH-1:0] bid;
  logic [         1:0] bresp;
  logic                bvalid;
  logic                bready;

  // AXI read address and burst attributes.
  logic [ID_WIDTH-1:0] arid;
  logic [    PLEN-1:0] araddr;
  logic [         7:0] arlen;
  logic [         2:0] arsize;
  logic [         1:0] arburst;
  logic                arlock;
  logic [         3:0] arcache;
  logic [         2:0] arprot;
  logic [         3:0] arqos;
  logic [         3:0] arregion;
  logic                arvalid;
  logic                arready_slv;
  logic                arready;

  // Read response and returned data.
  logic [ID_WIDTH-1:0] rid_slv;
  logic [    XLEN-1:0] rdata_slv;
  logic [         1:0] rresp_slv;
  logic                rlast_slv;
  logic                rvalid_slv;
  logic [ID_WIDTH-1:0] rid;
  logic [    XLEN-1:0] rdata;
  logic [         1:0] rresp;
  logic                rlast;
  logic                rvalid;
  logic                rready;

  // Address checks for requests outside the implemented memory.
  logic                aw_oob;
  logic                ar_oob;
  logic [         1:0] w_oob_state;
  logic [ID_WIDTH-1:0] w_oob_id;
  logic                r_oob_valid;
  logic [ID_WIDTH-1:0] r_oob_id;

  // Status returned with the completed response.
  logic [1:0] rsp_resp;

  assign rsp_err = (rsp_resp != AXI_RESPONSE_OKAY);

  assign aw_oob = (awaddr[PLEN-1:10] != '0);
  assign ar_oob = (araddr[PLEN-1:10] != '0);

  assign awready = aw_oob ? (w_oob_state == 2'd0) : awready_slv;
  assign wready  = (w_oob_state == 2'd1) ? 1'b1 : wready_slv;
  assign bvalid  = (w_oob_state == 2'd2) ? 1'b1 : bvalid_slv;
  assign bid     = (w_oob_state == 2'd2) ? w_oob_id : bid_slv;
  assign bresp   = (w_oob_state == 2'd2) ? AXI_RESPONSE_DECODE_ERROR : bresp_slv;

  assign arready = ar_oob ? !r_oob_valid : arready_slv;
  assign rvalid  = r_oob_valid ? 1'b1 : rvalid_slv;
  assign rid     = r_oob_valid ? r_oob_id : rid_slv;
  assign rdata   = r_oob_valid ? '0 : rdata_slv;
  assign rresp   = r_oob_valid ? AXI_RESPONSE_DECODE_ERROR : rresp_slv;
  assign rlast   = r_oob_valid ? 1'b1 : rlast_slv;

  // Track the response to an unmapped address.
  always_ff @(posedge aclk or negedge areset_n) begin : p_decode_error
    if (!areset_n) begin
      w_oob_state <= 2'd0;
      w_oob_id    <= '0;
      r_oob_valid <= 1'b0;
      r_oob_id    <= '0;
    end else begin
      case (w_oob_state)
        2'd0: begin
          if (awvalid && aw_oob) begin
            w_oob_id    <= awid;
            w_oob_state <= 2'd1;
          end
        end
        2'd1: begin
          if (wvalid && wlast) begin
            w_oob_state <= 2'd2;
          end
        end
        2'd2: begin
          if (bready) begin
            w_oob_state <= 2'd0;
          end
        end
        default: w_oob_state <= 2'd0;
      endcase

      if (!r_oob_valid) begin
        if (arvalid && ar_oob) begin
          r_oob_valid <= 1'b1;
          r_oob_id    <= arid;
        end
      end else if (rready) begin
        r_oob_valid <= 1'b0;
      end
    end
  end

  // Translate host commands into bus transfers.
  peripheral_bfm_master_axi4 #(
    .PLEN    (PLEN),
    .XLEN    (XLEN),
    .ID_WIDTH(ID_WIDTH)
  ) u_bfm_master (
    .areset_n (areset_n),
    .aclk     (aclk),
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
    .awid     (awid),
    .awaddr   (awaddr),
    .awlen    (awlen),
    .awsize   (awsize),
    .awburst  (awburst),
    .awlock   (awlock),
    .awcache  (awcache),
    .awprot   (awprot),
    .awqos    (awqos),
    .awregion (awregion),
    .awvalid  (awvalid),
    .awready  (awready),
    .wdata    (wdata),
    .wstrb    (wstrb),
    .wlast    (wlast),
    .wvalid   (wvalid),
    .wready   (wready),
    .bid      (bid),
    .bresp    (bresp),
    .bvalid   (bvalid),
    .bready   (bready),
    .arid     (arid),
    .araddr   (araddr),
    .arlen    (arlen),
    .arsize   (arsize),
    .arburst  (arburst),
    .arlock   (arlock),
    .arcache  (arcache),
    .arprot   (arprot),
    .arqos    (arqos),
    .arregion (arregion),
    .arvalid  (arvalid),
    .arready  (arready),
    .rid      (rid),
    .rdata    (rdata),
    .rresp    (rresp),
    .rlast    (rlast),
    .rvalid   (rvalid),
    .rready   (rready)
  );

  // Service the bus with the functional target model.
  peripheral_bfm_slave_axi4 #(
    .PLEN     (PLEN),
    .XLEN     (XLEN),
    .ID_WIDTH (ID_WIDTH),
    .MEM_DEPTH(MEM_DEPTH)
  ) u_bfm_slave (
    .areset_n(areset_n),
    .aclk    (aclk),
    .awid    (awid),
    .awaddr  (awaddr),
    .awlen   (awlen),
    .awsize  (awsize),
    .awburst (awburst),
    .awlock  (awlock),
    .awcache (awcache),
    .awprot  (awprot),
    .awqos   (awqos),
    .awregion(awregion),
    .awvalid (awvalid && !aw_oob),
    .awready (awready_slv),
    .wdata   (wdata),
    .wstrb   (wstrb),
    .wlast   (wlast),
    .wvalid  (wvalid && (w_oob_state == 2'd0)),
    .wready  (wready_slv),
    .bid     (bid_slv),
    .bresp   (bresp_slv),
    .bvalid  (bvalid_slv),
    .bready  (bready && (w_oob_state == 2'd0)),
    .arid    (arid),
    .araddr  (araddr),
    .arlen   (arlen),
    .arsize  (arsize),
    .arburst (arburst),
    .arlock  (arlock),
    .arcache (arcache),
    .arprot  (arprot),
    .arqos   (arqos),
    .arregion(arregion),
    .arvalid (arvalid && !ar_oob),
    .arready (arready_slv),
    .rid     (rid_slv),
    .rdata   (rdata_slv),
    .rresp   (rresp_slv),
    .rlast   (rlast_slv),
    .rvalid  (rvalid_slv),
    .rready  (rready && !r_oob_valid)
  );
endmodule
