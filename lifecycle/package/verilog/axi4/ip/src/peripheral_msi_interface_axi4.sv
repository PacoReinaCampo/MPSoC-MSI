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
//              Master Slave Interface Top                                    //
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

module peripheral_msi_interface_axi4 #(
  parameter PLEN     = 64,
  parameter XLEN     = 64,
  parameter ID_WIDTH = 4,
  parameter MASTERS  = 5,
  parameter SLAVES   = 5
) (
  // Common signals
  input ARESETn,
  input ACLK,

  // Master Ports; AXI4 masters connect to these
  input [MASTERS-1:0][2:0] mst_priority,

  // Write Address Channel (Masters)
  input  [MASTERS-1:0][ID_WIDTH-1:0] mst_AWID,
  input  [MASTERS-1:0][    PLEN-1:0] mst_AWADDR,
  input  [MASTERS-1:0][         7:0] mst_AWLEN,
  input  [MASTERS-1:0][         2:0] mst_AWSIZE,
  input  [MASTERS-1:0][         1:0] mst_AWBURST,
  input  [MASTERS-1:0]               mst_AWLOCK,
  input  [MASTERS-1:0][         3:0] mst_AWCACHE,
  input  [MASTERS-1:0][         2:0] mst_AWPROT,
  input  [MASTERS-1:0][         3:0] mst_AWQOS,
  input  [MASTERS-1:0][         3:0] mst_AWREGION,
  input  [MASTERS-1:0]               mst_AWVALID,
  output [MASTERS-1:0]               mst_AWREADY,

  // Write Data Channel (Masters)
  input  [MASTERS-1:0][  XLEN  -1:0] mst_WDATA,
  input  [MASTERS-1:0][XLEN/8  -1:0] mst_WSTRB,
  input  [MASTERS-1:0]               mst_WLAST,
  input  [MASTERS-1:0]               mst_WVALID,
  output [MASTERS-1:0]               mst_WREADY,

  // Write Response Channel (Masters)
  output [MASTERS-1:0][ID_WIDTH-1:0] mst_BID,
  output [MASTERS-1:0][         1:0] mst_BRESP,
  output [MASTERS-1:0]               mst_BVALID,
  input  [MASTERS-1:0]               mst_BREADY,

  // Read Address Channel (Masters)
  input  [MASTERS-1:0][ID_WIDTH-1:0] mst_ARID,
  input  [MASTERS-1:0][    PLEN-1:0] mst_ARADDR,
  input  [MASTERS-1:0][         7:0] mst_ARLEN,
  input  [MASTERS-1:0][         2:0] mst_ARSIZE,
  input  [MASTERS-1:0][         1:0] mst_ARBURST,
  input  [MASTERS-1:0]               mst_ARLOCK,
  input  [MASTERS-1:0][         3:0] mst_ARCACHE,
  input  [MASTERS-1:0][         2:0] mst_ARPROT,
  input  [MASTERS-1:0][         3:0] mst_ARQOS,
  input  [MASTERS-1:0][         3:0] mst_ARREGION,
  input  [MASTERS-1:0]               mst_ARVALID,
  output [MASTERS-1:0]               mst_ARREADY,

  // Read Data Channel (Masters)
  output [MASTERS-1:0][ID_WIDTH-1:0] mst_RID,
  output [MASTERS-1:0][    XLEN-1:0] mst_RDATA,
  output [MASTERS-1:0][         1:0] mst_RRESP,
  output [MASTERS-1:0]               mst_RLAST,
  output [MASTERS-1:0]               mst_RVALID,
  input  [MASTERS-1:0]               mst_RREADY,

  // Slave Ports; AXI4 slaves connect to these
  input [SLAVES-1:0][PLEN-1:0] slv_addr_mask,
  input [SLAVES-1:0][PLEN-1:0] slv_addr_base,

  // Write Address Channel (Slaves)
  output [SLAVES-1:0][ID_WIDTH-1:0] slv_AWID,
  output [SLAVES-1:0][    PLEN-1:0] slv_AWADDR,
  output [SLAVES-1:0][         7:0] slv_AWLEN,
  output [SLAVES-1:0][         2:0] slv_AWSIZE,
  output [SLAVES-1:0][         1:0] slv_AWBURST,
  output [SLAVES-1:0]               slv_AWLOCK,
  output [SLAVES-1:0][         3:0] slv_AWCACHE,
  output [SLAVES-1:0][         2:0] slv_AWPROT,
  output [SLAVES-1:0][         3:0] slv_AWQOS,
  output [SLAVES-1:0][         3:0] slv_AWREGION,
  output [SLAVES-1:0]               slv_AWVALID,
  input  [SLAVES-1:0]               slv_AWREADY,

  // Write Data Channel (Slaves)
  output [SLAVES-1:0][  XLEN  -1:0] slv_WDATA,
  output [SLAVES-1:0][XLEN/8  -1:0] slv_WSTRB,
  output [SLAVES-1:0]               slv_WLAST,
  output [SLAVES-1:0]               slv_WVALID,
  input  [SLAVES-1:0]               slv_WREADY,

  // Write Response Channel (Slaves)
  input  [SLAVES-1:0][ID_WIDTH-1:0] slv_BID,
  input  [SLAVES-1:0][         1:0] slv_BRESP,
  input  [SLAVES-1:0]               slv_BVALID,
  output [SLAVES-1:0]               slv_BREADY,

  // Read Address Channel (Slaves)
  output [SLAVES-1:0][ID_WIDTH-1:0] slv_ARID,
  output [SLAVES-1:0][    PLEN-1:0] slv_ARADDR,
  output [SLAVES-1:0][         7:0] slv_ARLEN,
  output [SLAVES-1:0][         2:0] slv_ARSIZE,
  output [SLAVES-1:0][         1:0] slv_ARBURST,
  output [SLAVES-1:0]               slv_ARLOCK,
  output [SLAVES-1:0][         3:0] slv_ARCACHE,
  output [SLAVES-1:0][         2:0] slv_ARPROT,
  output [SLAVES-1:0][         3:0] slv_ARQOS,
  output [SLAVES-1:0][         3:0] slv_ARREGION,
  output [SLAVES-1:0]               slv_ARVALID,
  input  [SLAVES-1:0]               slv_ARREADY,

  // Read Data Channel (Slaves)
  input  [SLAVES-1:0][ID_WIDTH-1:0] slv_RID,
  input  [SLAVES-1:0][    XLEN-1:0] slv_RDATA,
  input  [SLAVES-1:0][         1:0] slv_RRESP,
  input  [SLAVES-1:0]               slv_RLAST,
  input  [SLAVES-1:0]               slv_RVALID,
  output [SLAVES-1:0]               slv_RREADY
);

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  logic [MASTERS-1:0][        2:0]             frommstpriority;
  logic [MASTERS-1:0][SLAVES -1:0]             frommstAWREQ;
  logic [MASTERS-1:0][ID_WIDTH-1:0]            frommstAWID;
  logic [MASTERS-1:0][   PLEN-1:0]             frommstAWADDR;
  logic [MASTERS-1:0][        7:0]             frommstAWLEN;
  logic [MASTERS-1:0][        2:0]             frommstAWSIZE;
  logic [MASTERS-1:0][        1:0]             frommstAWBURST;
  logic [MASTERS-1:0]                          frommstAWLOCK;
  logic [MASTERS-1:0][        3:0]             frommstAWCACHE;
  logic [MASTERS-1:0][        2:0]             frommstAWPROT;
  logic [MASTERS-1:0][        3:0]             frommstAWQOS;
  logic [MASTERS-1:0][        3:0]             frommstAWREGION;
  logic [MASTERS-1:0]                          frommstAWVALID;
  logic [MASTERS-1:0][SLAVES -1:0]             tomstAWREADY;

  logic [MASTERS-1:0][   XLEN-1:0]             frommstWDATA;
  logic [MASTERS-1:0][ XLEN/8-1:0]             frommstWSTRB;
  logic [MASTERS-1:0]                          frommstWLAST;
  logic [MASTERS-1:0]                          frommstWVALID;
  logic [MASTERS-1:0][SLAVES -1:0]             tomstWREADY;

  logic [MASTERS-1:0][SLAVES -1:0][ID_WIDTH-1:0] tomstBID;
  logic [MASTERS-1:0][SLAVES -1:0][         1:0] tomstBRESP;
  logic [MASTERS-1:0][SLAVES -1:0]               tomstBVALID;
  logic [MASTERS-1:0]                            frommstBREADY;

  logic [MASTERS-1:0][SLAVES -1:0]             frommstARREQ;
  logic [MASTERS-1:0][ID_WIDTH-1:0]            frommstARID;
  logic [MASTERS-1:0][   PLEN-1:0]             frommstARADDR;
  logic [MASTERS-1:0][        7:0]             frommstARLEN;
  logic [MASTERS-1:0][        2:0]             frommstARSIZE;
  logic [MASTERS-1:0][        1:0]             frommstARBURST;
  logic [MASTERS-1:0]                          frommstARLOCK;
  logic [MASTERS-1:0][        3:0]             frommstARCACHE;
  logic [MASTERS-1:0][        2:0]             frommstARPROT;
  logic [MASTERS-1:0][        3:0]             frommstARQOS;
  logic [MASTERS-1:0][        3:0]             frommstARREGION;
  logic [MASTERS-1:0]                          frommstARVALID;
  logic [MASTERS-1:0][SLAVES -1:0]             tomstARREADY;

  logic [MASTERS-1:0][SLAVES -1:0][ID_WIDTH-1:0] tomstRID;
  logic [MASTERS-1:0][SLAVES -1:0][    XLEN-1:0] tomstRDATA;
  logic [MASTERS-1:0][SLAVES -1:0][         1:0] tomstRRESP;
  logic [MASTERS-1:0][SLAVES -1:0]               tomstRLAST;
  logic [MASTERS-1:0][SLAVES -1:0]               tomstRVALID;
  logic [MASTERS-1:0]                            frommstRREADY;

  logic [MASTERS-1:0]                          frommst_canswitch_wr;
  logic [MASTERS-1:0]                          frommst_canswitch_rd;
  logic [MASTERS-1:0][SLAVES -1:0]             tomstgrant_wr;
  logic [MASTERS-1:0][SLAVES -1:0]             tomstgrant_rd;

  logic [SLAVES -1:0][MASTERS-1:0][       2:0] toslvpriority;
  logic [SLAVES -1:0][MASTERS-1:0]             toslvAWREQ;
  logic [SLAVES -1:0][MASTERS-1:0][ID_WIDTH-1:0] toslvAWID;
  logic [SLAVES -1:0][MASTERS-1:0][  PLEN-1:0] toslvAWADDR;
  logic [SLAVES -1:0][MASTERS-1:0][       7:0] toslvAWLEN;
  logic [SLAVES -1:0][MASTERS-1:0][       2:0] toslvAWSIZE;
  logic [SLAVES -1:0][MASTERS-1:0][       1:0] toslvAWBURST;
  logic [SLAVES -1:0][MASTERS-1:0]             toslvAWLOCK;
  logic [SLAVES -1:0][MASTERS-1:0][       3:0] toslvAWCACHE;
  logic [SLAVES -1:0][MASTERS-1:0][       2:0] toslvAWPROT;
  logic [SLAVES -1:0][MASTERS-1:0][       3:0] toslvAWQOS;
  logic [SLAVES -1:0][MASTERS-1:0][       3:0] toslvAWREGION;
  logic [SLAVES -1:0][MASTERS-1:0]             toslvAWVALID;
  logic [SLAVES -1:0]                          fromslvAWREADY;

  logic [SLAVES -1:0][MASTERS-1:0][  XLEN-1:0] toslvWDATA;
  logic [SLAVES -1:0][MASTERS-1:0][XLEN/8-1:0] toslvWSTRB;
  logic [SLAVES -1:0][MASTERS-1:0]             toslvWLAST;
  logic [SLAVES -1:0][MASTERS-1:0]             toslvWVALID;
  logic [SLAVES -1:0]                          fromslvWREADY;

  logic [SLAVES -1:0][ID_WIDTH-1:0]            fromslvBID;
  logic [SLAVES -1:0][         1:0]            fromslvBRESP;
  logic [SLAVES -1:0]                          fromslvBVALID;
  logic [SLAVES -1:0][MASTERS-1:0]             toslvBREADY;

  logic [SLAVES -1:0][MASTERS-1:0]             toslvARREQ;
  logic [SLAVES -1:0][MASTERS-1:0][ID_WIDTH-1:0] toslvARID;
  logic [SLAVES -1:0][MASTERS-1:0][  PLEN-1:0] toslvARADDR;
  logic [SLAVES -1:0][MASTERS-1:0][       7:0] toslvARLEN;
  logic [SLAVES -1:0][MASTERS-1:0][       2:0] toslvARSIZE;
  logic [SLAVES -1:0][MASTERS-1:0][       1:0] toslvARBURST;
  logic [SLAVES -1:0][MASTERS-1:0]             toslvARLOCK;
  logic [SLAVES -1:0][MASTERS-1:0][       3:0] toslvARCACHE;
  logic [SLAVES -1:0][MASTERS-1:0][       2:0] toslvARPROT;
  logic [SLAVES -1:0][MASTERS-1:0][       3:0] toslvARQOS;
  logic [SLAVES -1:0][MASTERS-1:0][       3:0] toslvARREGION;
  logic [SLAVES -1:0][MASTERS-1:0]             toslvARVALID;
  logic [SLAVES -1:0]                          fromslvARREADY;

  logic [SLAVES -1:0][ID_WIDTH-1:0]            fromslvRID;
  logic [SLAVES -1:0][    XLEN-1:0]            fromslvRDATA;
  logic [SLAVES -1:0][         1:0]            fromslvRRESP;
  logic [SLAVES -1:0]                          fromslvRLAST;
  logic [SLAVES -1:0]                          fromslvRVALID;
  logic [SLAVES -1:0][MASTERS-1:0]             toslvRREADY;

  logic [SLAVES -1:0][MASTERS-1:0]             toslv_canswitch_wr;
  logic [SLAVES -1:0][MASTERS-1:0]             toslv_canswitch_rd;
  logic [SLAVES -1:0][MASTERS-1:0]             fromslvgrant_wr;
  logic [SLAVES -1:0][MASTERS-1:0]             fromslvgrant_rd;

  genvar m, s;

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  generate
    for (m = 0; m < MASTERS; m = m + 1) begin : gen_master_ports
      peripheral_msi_master_port_axi4 #(
        .PLEN    (PLEN),
        .XLEN    (XLEN),
        .ID_WIDTH(ID_WIDTH),
        .MASTERS (MASTERS),
        .SLAVES  (SLAVES)
      ) master_port (
        .ARESETn(ARESETn),
        .ACLK   (ACLK),

        .mst_priority(mst_priority[m]),
        .mst_AWID    (mst_AWID[m]),
        .mst_AWADDR  (mst_AWADDR[m]),
        .mst_AWLEN   (mst_AWLEN[m]),
        .mst_AWSIZE  (mst_AWSIZE[m]),
        .mst_AWBURST (mst_AWBURST[m]),
        .mst_AWLOCK  (mst_AWLOCK[m]),
        .mst_AWCACHE (mst_AWCACHE[m]),
        .mst_AWPROT  (mst_AWPROT[m]),
        .mst_AWQOS   (mst_AWQOS[m]),
        .mst_AWREGION(mst_AWREGION[m]),
        .mst_AWVALID (mst_AWVALID[m]),
        .mst_AWREADY (mst_AWREADY[m]),
        .mst_WDATA   (mst_WDATA[m]),
        .mst_WSTRB   (mst_WSTRB[m]),
        .mst_WLAST   (mst_WLAST[m]),
        .mst_WVALID  (mst_WVALID[m]),
        .mst_WREADY  (mst_WREADY[m]),
        .mst_BID     (mst_BID[m]),
        .mst_BRESP   (mst_BRESP[m]),
        .mst_BVALID  (mst_BVALID[m]),
        .mst_BREADY  (mst_BREADY[m]),
        .mst_ARID    (mst_ARID[m]),
        .mst_ARADDR  (mst_ARADDR[m]),
        .mst_ARLEN   (mst_ARLEN[m]),
        .mst_ARSIZE  (mst_ARSIZE[m]),
        .mst_ARBURST (mst_ARBURST[m]),
        .mst_ARLOCK  (mst_ARLOCK[m]),
        .mst_ARCACHE (mst_ARCACHE[m]),
        .mst_ARPROT  (mst_ARPROT[m]),
        .mst_ARQOS   (mst_ARQOS[m]),
        .mst_ARREGION(mst_ARREGION[m]),
        .mst_ARVALID (mst_ARVALID[m]),
        .mst_ARREADY (mst_ARREADY[m]),
        .mst_RID     (mst_RID[m]),
        .mst_RDATA   (mst_RDATA[m]),
        .mst_RRESP   (mst_RRESP[m]),
        .mst_RLAST   (mst_RLAST[m]),
        .mst_RVALID  (mst_RVALID[m]),
        .mst_RREADY  (mst_RREADY[m]),

        .slvADDRmask(slv_addr_mask),
        .slvADDRbase(slv_addr_base),
        .slvpriority(frommstpriority[m]),
        .slvAWREQ   (frommstAWREQ[m]),
        .slvAWID    (frommstAWID[m]),
        .slvAWADDR  (frommstAWADDR[m]),
        .slvAWLEN   (frommstAWLEN[m]),
        .slvAWSIZE  (frommstAWSIZE[m]),
        .slvAWBURST (frommstAWBURST[m]),
        .slvAWLOCK  (frommstAWLOCK[m]),
        .slvAWCACHE (frommstAWCACHE[m]),
        .slvAWPROT  (frommstAWPROT[m]),
        .slvAWQOS   (frommstAWQOS[m]),
        .slvAWREGION(frommstAWREGION[m]),
        .slvAWVALID (frommstAWVALID[m]),
        .slvAWREADY (tomstAWREADY[m]),
        .slvWDATA   (frommstWDATA[m]),
        .slvWSTRB   (frommstWSTRB[m]),
        .slvWLAST   (frommstWLAST[m]),
        .slvWVALID  (frommstWVALID[m]),
        .slvWREADY  (tomstWREADY[m]),
        .slvBID     (tomstBID[m]),
        .slvBRESP   (tomstBRESP[m]),
        .slvBVALID  (tomstBVALID[m]),
        .slvBREADY  (frommstBREADY[m]),
        .slvARREQ   (frommstARREQ[m]),
        .slvARID    (frommstARID[m]),
        .slvARADDR  (frommstARADDR[m]),
        .slvARLEN   (frommstARLEN[m]),
        .slvARSIZE  (frommstARSIZE[m]),
        .slvARBURST (frommstARBURST[m]),
        .slvARLOCK  (frommstARLOCK[m]),
        .slvARCACHE (frommstARCACHE[m]),
        .slvARPROT  (frommstARPROT[m]),
        .slvARQOS   (frommstARQOS[m]),
        .slvARREGION(frommstARREGION[m]),
        .slvARVALID (frommstARVALID[m]),
        .slvARREADY (tomstARREADY[m]),
        .slvRID     (tomstRID[m]),
        .slvRDATA   (tomstRDATA[m]),
        .slvRRESP   (tomstRRESP[m]),
        .slvRLAST   (tomstRLAST[m]),
        .slvRVALID  (tomstRVALID[m]),
        .slvRREADY  (frommstRREADY[m]),

        .can_switch_wr    (frommst_canswitch_wr[m]),
        .can_switch_rd    (frommst_canswitch_rd[m]),
        .master_granted_wr(tomstgrant_wr[m]),
        .master_granted_rd(tomstgrant_rd[m])
      );
    end
  endgenerate

  // Crossbar wire mangling: Master --> Slave
  generate
    for (s = 0; s < SLAVES; s = s + 1) begin : gen_m2s_slave
      for (m = 0; m < MASTERS; m = m + 1) begin : gen_m2s_master
        assign toslvpriority[s][m]      = frommstpriority[m];
        assign toslvAWREQ[s][m]         = frommstAWREQ[m][s];
        assign toslvAWID[s][m]          = frommstAWID[m];
        assign toslvAWADDR[s][m]        = frommstAWADDR[m];
        assign toslvAWLEN[s][m]         = frommstAWLEN[m];
        assign toslvAWSIZE[s][m]        = frommstAWSIZE[m];
        assign toslvAWBURST[s][m]       = frommstAWBURST[m];
        assign toslvAWLOCK[s][m]        = frommstAWLOCK[m];
        assign toslvAWCACHE[s][m]       = frommstAWCACHE[m];
        assign toslvAWPROT[s][m]        = frommstAWPROT[m];
        assign toslvAWQOS[s][m]         = frommstAWQOS[m];
        assign toslvAWREGION[s][m]      = frommstAWREGION[m];
        assign toslvAWVALID[s][m]       = frommstAWVALID[m] & frommstAWREQ[m][s];
        assign toslvWDATA[s][m]         = frommstWDATA[m];
        assign toslvWSTRB[s][m]         = frommstWSTRB[m];
        assign toslvWLAST[s][m]         = frommstWLAST[m];
        assign toslvWVALID[s][m]        = frommstWVALID[m] & frommstAWREQ[m][s];
        assign toslvBREADY[s][m]        = frommstBREADY[m] & frommstAWREQ[m][s];
        assign toslvARREQ[s][m]         = frommstARREQ[m][s];
        assign toslvARID[s][m]          = frommstARID[m];
        assign toslvARADDR[s][m]        = frommstARADDR[m];
        assign toslvARLEN[s][m]         = frommstARLEN[m];
        assign toslvARSIZE[s][m]        = frommstARSIZE[m];
        assign toslvARBURST[s][m]       = frommstARBURST[m];
        assign toslvARLOCK[s][m]        = frommstARLOCK[m];
        assign toslvARCACHE[s][m]       = frommstARCACHE[m];
        assign toslvARPROT[s][m]        = frommstARPROT[m];
        assign toslvARQOS[s][m]         = frommstARQOS[m];
        assign toslvARREGION[s][m]      = frommstARREGION[m];
        assign toslvARVALID[s][m]       = frommstARVALID[m] & frommstARREQ[m][s];
        assign toslvRREADY[s][m]        = frommstRREADY[m] & frommstARREQ[m][s];
        assign toslv_canswitch_wr[s][m] = frommst_canswitch_wr[m] | ~frommstAWREQ[m][s];
        assign toslv_canswitch_rd[s][m] = frommst_canswitch_rd[m] | ~frommstARREQ[m][s];
      end
    end
  endgenerate

  // Crossbar wire mangling: Slave --> Master
  generate
    for (m = 0; m < MASTERS; m = m + 1) begin : gen_s2m_master
      for (s = 0; s < SLAVES; s = s + 1) begin : gen_s2m_slave
        assign tomstgrant_wr[m][s] = fromslvgrant_wr[s][m];
        assign tomstgrant_rd[m][s] = fromslvgrant_rd[s][m];
        assign tomstAWREADY[m][s]  = fromslvAWREADY[s];
        assign tomstWREADY[m][s]   = fromslvWREADY[s];
        assign tomstBID[m][s]      = fromslvBID[s];
        assign tomstBRESP[m][s]    = fromslvBRESP[s];
        assign tomstBVALID[m][s]   = fromslvBVALID[s];
        assign tomstARREADY[m][s]  = fromslvARREADY[s];
        assign tomstRID[m][s]      = fromslvRID[s];
        assign tomstRDATA[m][s]    = fromslvRDATA[s];
        assign tomstRRESP[m][s]    = fromslvRRESP[s];
        assign tomstRLAST[m][s]    = fromslvRLAST[s];
        assign tomstRVALID[m][s]   = fromslvRVALID[s];
      end
    end
  endgenerate

  generate
    for (s = 0; s < SLAVES; s = s + 1) begin : gen_slave_ports
      peripheral_msi_slave_port_axi4 #(
        .PLEN    (PLEN),
        .XLEN    (XLEN),
        .ID_WIDTH(ID_WIDTH),
        .MASTERS (MASTERS),
        .SLAVES  (SLAVES)
      ) slave_port (
        .ARESETn(ARESETn),
        .ACLK   (ACLK),

        .mstpriority(toslvpriority[s]),
        .mstAWREQ   (toslvAWREQ[s]),
        .mstAWID    (toslvAWID[s]),
        .mstAWADDR  (toslvAWADDR[s]),
        .mstAWLEN   (toslvAWLEN[s]),
        .mstAWSIZE  (toslvAWSIZE[s]),
        .mstAWBURST (toslvAWBURST[s]),
        .mstAWLOCK  (toslvAWLOCK[s]),
        .mstAWCACHE (toslvAWCACHE[s]),
        .mstAWPROT  (toslvAWPROT[s]),
        .mstAWQOS   (toslvAWQOS[s]),
        .mstAWREGION(toslvAWREGION[s]),
        .mstAWVALID (toslvAWVALID[s]),
        .mstAWREADY (fromslvAWREADY[s]),
        .mstWDATA   (toslvWDATA[s]),
        .mstWSTRB   (toslvWSTRB[s]),
        .mstWLAST   (toslvWLAST[s]),
        .mstWVALID  (toslvWVALID[s]),
        .mstWREADY  (fromslvWREADY[s]),
        .mstBID     (fromslvBID[s]),
        .mstBRESP   (fromslvBRESP[s]),
        .mstBVALID  (fromslvBVALID[s]),
        .mstBREADY  (toslvBREADY[s]),
        .mstARREQ   (toslvARREQ[s]),
        .mstARID    (toslvARID[s]),
        .mstARADDR  (toslvARADDR[s]),
        .mstARLEN   (toslvARLEN[s]),
        .mstARSIZE  (toslvARSIZE[s]),
        .mstARBURST (toslvARBURST[s]),
        .mstARLOCK  (toslvARLOCK[s]),
        .mstARCACHE (toslvARCACHE[s]),
        .mstARPROT  (toslvARPROT[s]),
        .mstARQOS   (toslvARQOS[s]),
        .mstARREGION(toslvARREGION[s]),
        .mstARVALID (toslvARVALID[s]),
        .mstARREADY (fromslvARREADY[s]),
        .mstRID     (fromslvRID[s]),
        .mstRDATA   (fromslvRDATA[s]),
        .mstRRESP   (fromslvRRESP[s]),
        .mstRLAST   (fromslvRLAST[s]),
        .mstRVALID  (fromslvRVALID[s]),
        .mstRREADY  (toslvRREADY[s]),

        .slv_AWID    (slv_AWID[s]),
        .slv_AWADDR  (slv_AWADDR[s]),
        .slv_AWLEN   (slv_AWLEN[s]),
        .slv_AWSIZE  (slv_AWSIZE[s]),
        .slv_AWBURST (slv_AWBURST[s]),
        .slv_AWLOCK  (slv_AWLOCK[s]),
        .slv_AWCACHE (slv_AWCACHE[s]),
        .slv_AWPROT  (slv_AWPROT[s]),
        .slv_AWQOS   (slv_AWQOS[s]),
        .slv_AWREGION(slv_AWREGION[s]),
        .slv_AWVALID (slv_AWVALID[s]),
        .slv_AWREADY (slv_AWREADY[s]),
        .slv_WDATA   (slv_WDATA[s]),
        .slv_WSTRB   (slv_WSTRB[s]),
        .slv_WLAST   (slv_WLAST[s]),
        .slv_WVALID  (slv_WVALID[s]),
        .slv_WREADY  (slv_WREADY[s]),
        .slv_BID     (slv_BID[s]),
        .slv_BRESP   (slv_BRESP[s]),
        .slv_BVALID  (slv_BVALID[s]),
        .slv_BREADY  (slv_BREADY[s]),
        .slv_ARID    (slv_ARID[s]),
        .slv_ARADDR  (slv_ARADDR[s]),
        .slv_ARLEN   (slv_ARLEN[s]),
        .slv_ARSIZE  (slv_ARSIZE[s]),
        .slv_ARBURST (slv_ARBURST[s]),
        .slv_ARLOCK  (slv_ARLOCK[s]),
        .slv_ARCACHE (slv_ARCACHE[s]),
        .slv_ARPROT  (slv_ARPROT[s]),
        .slv_ARQOS   (slv_ARQOS[s]),
        .slv_ARREGION(slv_ARREGION[s]),
        .slv_ARVALID (slv_ARVALID[s]),
        .slv_ARREADY (slv_ARREADY[s]),
        .slv_RID     (slv_RID[s]),
        .slv_RDATA   (slv_RDATA[s]),
        .slv_RRESP   (slv_RRESP[s]),
        .slv_RLAST   (slv_RLAST[s]),
        .slv_RVALID  (slv_RVALID[s]),
        .slv_RREADY  (slv_RREADY[s]),

        .can_switch_wr    (toslv_canswitch_wr[s]),
        .can_switch_rd    (toslv_canswitch_rd[s]),
        .granted_master_wr(fromslvgrant_wr[s]),
        .granted_master_rd(fromslvgrant_rd[s])
      );
    end
  endgenerate

endmodule
