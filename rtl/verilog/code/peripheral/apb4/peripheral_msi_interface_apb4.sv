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
//              AMBA4 APB Bus Interface                                       //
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

module peripheral_msi_interface_apb4 #(
  parameter PLEN    = 32,
  parameter XLEN    = 32,
  parameter MASTERS = 5,   // number of APB Masters
  parameter SLAVES  = 5    // number of APB Slaves
) (
  // Common signals
  input PRESETn,
  input PCLK,

  // Master Ports; APB masters connect to these
  input [MASTERS-1:0][2:0] mst_priority,

  input  [MASTERS-1:0]               mst_PSEL,
  input  [MASTERS-1:0]               mst_PENABLE,
  input  [MASTERS-1:0][  PLEN  -1:0] mst_PADDR,
  input  [MASTERS-1:0][  XLEN  -1:0] mst_PWDATA,
  output [MASTERS-1:0][  XLEN  -1:0] mst_PRDATA,
  input  [MASTERS-1:0]               mst_PWRITE,
  input  [MASTERS-1:0][XLEN/8  -1:0] mst_PSTRB,
  input  [MASTERS-1:0][         2:0] mst_PPROT,
  output [MASTERS-1:0]               mst_PREADY,
  output [MASTERS-1:0]               mst_PSLVERR,

  // Slave Ports; APB Slaves connect to these
  input [SLAVES-1:0][PLEN-1:0] slv_addr_mask,
  input [SLAVES-1:0][PLEN-1:0] slv_addr_base,

  output [SLAVES-1:0]               slv_PSEL,
  output [SLAVES-1:0]               slv_PENABLE,
  output [SLAVES-1:0][  PLEN  -1:0] slv_PADDR,
  output [SLAVES-1:0][  XLEN  -1:0] slv_PWDATA,
  input  [SLAVES-1:0][  XLEN  -1:0] slv_PRDATA,
  output [SLAVES-1:0]               slv_PWRITE,
  output [SLAVES-1:0][XLEN/8  -1:0] slv_PSTRB,
  output [SLAVES-1:0][         2:0] slv_PPROT,
  input  [SLAVES-1:0]               slv_PREADY,
  input  [SLAVES-1:0]               slv_PSLVERR
);

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  logic [MASTERS-1:0][        2:0]             frommstpriority;
  logic [MASTERS-1:0][SLAVES -1:0]             frommstPSEL;
  logic [MASTERS-1:0]                          frommstPENABLE;
  logic [MASTERS-1:0][   PLEN-1:0]             frommstPADDR;
  logic [MASTERS-1:0][   XLEN-1:0]             frommstPWDATA;
  logic [MASTERS-1:0][SLAVES -1:0][  XLEN-1:0] tomstPRDATA;
  logic [MASTERS-1:0]                          frommstPWRITE;
  logic [MASTERS-1:0][ XLEN/8-1:0]             frommstPSTRB;
  logic [MASTERS-1:0][        2:0]             frommstPPROT;
  logic [MASTERS-1:0]                          frommst_canswitch;
  logic [MASTERS-1:0][SLAVES -1:0]             tomstPREADY;
  logic [MASTERS-1:0][SLAVES -1:0]             tomstPSLVERR;
  logic [MASTERS-1:0][SLAVES -1:0]             tomstgrant;

  logic [SLAVES -1:0][MASTERS-1:0][       2:0] toslvpriority;
  logic [SLAVES -1:0][MASTERS-1:0]             toslvPSEL;
  logic [SLAVES -1:0][MASTERS-1:0]             toslvPENABLE;
  logic [SLAVES -1:0][MASTERS-1:0][  PLEN-1:0] toslvPADDR;
  logic [SLAVES -1:0][MASTERS-1:0][  XLEN-1:0] toslvPWDATA;
  logic [SLAVES -1:0][   XLEN-1:0]             fromslvPRDATA;
  logic [SLAVES -1:0][MASTERS-1:0]             toslvPWRITE;
  logic [SLAVES -1:0][MASTERS-1:0][XLEN/8-1:0] toslvPSTRB;
  logic [SLAVES -1:0][MASTERS-1:0][       2:0] toslvPPROT;
  logic [SLAVES -1:0][MASTERS-1:0]             toslv_canswitch;
  logic [SLAVES -1:0]                          fromslvPREADY;
  logic [SLAVES -1:0]                          fromslvPSLVERR;
  logic [SLAVES -1:0][MASTERS-1:0]             fromslvgrant;

  genvar m, s;

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  // Hookup Master Interfaces
  generate
    for (m = 0; m < MASTERS; m = m + 1) begin : gen_master_ports
      peripheral_msi_master_port_apb4 #(
        .PLEN   (PLEN),
        .XLEN   (XLEN),
        .MASTERS(MASTERS),
        .SLAVES (SLAVES)
      ) master_port (
        .PRESETn(PRESETn),
        .PCLK   (PCLK),

        .mst_priority(mst_priority[m]),
        .mst_PSEL    (mst_PSEL[m]),
        .mst_PENABLE (mst_PENABLE[m]),
        .mst_PADDR   (mst_PADDR[m]),
        .mst_PWDATA  (mst_PWDATA[m]),
        .mst_PRDATA  (mst_PRDATA[m]),
        .mst_PWRITE  (mst_PWRITE[m]),
        .mst_PSTRB   (mst_PSTRB[m]),
        .mst_PPROT   (mst_PPROT[m]),
        .mst_PREADY  (mst_PREADY[m]),
        .mst_PSLVERR (mst_PSLVERR[m]),

        .slvPADDRmask(slv_addr_mask),
        .slvPADDRbase(slv_addr_base),
        .slvpriority (frommstpriority[m]),
        .slvPSEL     (frommstPSEL[m]),
        .slvPENABLE  (frommstPENABLE[m]),
        .slvPADDR    (frommstPADDR[m]),
        .slvPWDATA   (frommstPWDATA[m]),
        .slvPRDATA   (tomstPRDATA[m]),
        .slvPWRITE   (frommstPWRITE[m]),
        .slvPSTRB    (frommstPSTRB[m]),
        .slvPPROT    (frommstPPROT[m]),
        .slvPREADY   (tomstPREADY[m]),
        .slvPSLVERR  (tomstPSLVERR[m]),

        .can_switch    (frommst_canswitch[m]),
        .master_granted(tomstgrant[m])
      );
    end
  endgenerate

  // Crossbar wire mangling: Master --> Slave
  generate
    for (s = 0; s < SLAVES; s = s + 1) begin : gen_m2s_slave
      for (m = 0; m < MASTERS; m = m + 1) begin : gen_m2s_master
        assign toslvpriority[s][m]   = frommstpriority[m];
        assign toslvPSEL[s][m]       = frommstPSEL[m][s];
        assign toslvPENABLE[s][m]    = frommstPENABLE[m];
        assign toslvPADDR[s][m]      = frommstPADDR[m];
        assign toslvPWDATA[s][m]     = frommstPWDATA[m];
        assign toslvPWRITE[s][m]     = frommstPWRITE[m];
        assign toslvPSTRB[s][m]      = frommstPSTRB[m];
        assign toslvPPROT[s][m]      = frommstPPROT[m];
        assign toslv_canswitch[s][m] = frommst_canswitch[m];
      end
    end
  endgenerate

  // Crossbar wire mangling: Slave --> Master
  generate
    for (m = 0; m < MASTERS; m = m + 1) begin : gen_s2m_master
      for (s = 0; s < SLAVES; s = s + 1) begin : gen_s2m_slave
        assign tomstgrant[m][s]   = fromslvgrant[s][m];
        assign tomstPRDATA[m][s]  = fromslvPRDATA[s];
        assign tomstPREADY[m][s]  = fromslvPREADY[s];
        assign tomstPSLVERR[m][s] = fromslvPSLVERR[s];
      end
    end
  endgenerate

  // Hookup Slave Interfaces
  generate
    for (s = 0; s < SLAVES; s = s + 1) begin : gen_slave_ports
      peripheral_msi_slave_port_apb4 #(
        .PLEN   (PLEN),
        .XLEN   (XLEN),
        .MASTERS(MASTERS),
        .SLAVES (SLAVES)
      ) slave_port (
        .PRESETn(PRESETn),
        .PCLK   (PCLK),

        .mstpriority(toslvpriority[s]),
        .mstPSEL    (toslvPSEL[s]),
        .mstPENABLE (toslvPENABLE[s]),
        .mstPADDR   (toslvPADDR[s]),
        .mstPWDATA  (toslvPWDATA[s]),
        .mstPRDATA  (fromslvPRDATA[s]),
        .mstPWRITE  (toslvPWRITE[s]),
        .mstPSTRB   (toslvPSTRB[s]),
        .mstPPROT   (toslvPPROT[s]),
        .mstPREADY  (fromslvPREADY[s]),
        .mstPSLVERR (fromslvPSLVERR[s]),

        .slv_PSEL   (slv_PSEL[s]),
        .slv_PENABLE(slv_PENABLE[s]),
        .slv_PADDR  (slv_PADDR[s]),
        .slv_PWDATA (slv_PWDATA[s]),
        .slv_PRDATA (slv_PRDATA[s]),
        .slv_PWRITE (slv_PWRITE[s]),
        .slv_PSTRB  (slv_PSTRB[s]),
        .slv_PPROT  (slv_PPROT[s]),
        .slv_PREADY (slv_PREADY[s]),
        .slv_PSLVERR(slv_PSLVERR[s]),

        .can_switch    (toslv_canswitch[s]),
        .granted_master(fromslvgrant[s])
      );
    end
  endgenerate

endmodule
