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
//              TileLink Bus Interface                                        //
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

module peripheral_msi_interface_tl #(
  parameter PLEN     = 32,
  parameter XLEN     = 32,
  parameter TL_SRCW  = 8,
  parameter TL_SINKW = 1,
  parameter TL_SZW   = 3,
  parameter MASTERS  = 5,
  parameter SLAVES   = 5
) (
  // Common signals
  input rst,
  input clk,

  // Master Ports; TileLink initiators connect to these
  input  [MASTERS-1:0][         2:0] mst_priority,
  input  [MASTERS-1:0]               mst_a_valid,
  output [MASTERS-1:0]               mst_a_ready,
  input  [MASTERS-1:0][         2:0] mst_a_opcode,
  input  [MASTERS-1:0][         2:0] mst_a_param,
  input  [MASTERS-1:0][  TL_SZW-1:0] mst_a_size,
  input  [MASTERS-1:0][ TL_SRCW-1:0] mst_a_source,
  input  [MASTERS-1:0][    PLEN-1:0] mst_a_address,
  input  [MASTERS-1:0][  XLEN/8-1:0] mst_a_mask,
  input  [MASTERS-1:0][    XLEN-1:0] mst_a_data,
  input  [MASTERS-1:0]               mst_a_corrupt,
  output [MASTERS-1:0]               mst_d_valid,
  input  [MASTERS-1:0]               mst_d_ready,
  output [MASTERS-1:0][         2:0] mst_d_opcode,
  output [MASTERS-1:0][         1:0] mst_d_param,
  output [MASTERS-1:0][  TL_SZW-1:0] mst_d_size,
  output [MASTERS-1:0][ TL_SRCW-1:0] mst_d_source,
  output [MASTERS-1:0][TL_SINKW-1:0] mst_d_sink,
  output [MASTERS-1:0]               mst_d_denied,
  output [MASTERS-1:0][    XLEN-1:0] mst_d_data,
  output [MASTERS-1:0]               mst_d_corrupt,

  // Slave Ports; TileLink targets connect to these
  input  [SLAVES-1:0][    PLEN-1:0] slv_addr_mask,
  input  [SLAVES-1:0][    PLEN-1:0] slv_addr_base,
  output [SLAVES-1:0]               slv_a_valid,
  input  [SLAVES-1:0]               slv_a_ready,
  output [SLAVES-1:0][         2:0] slv_a_opcode,
  output [SLAVES-1:0][         2:0] slv_a_param,
  output [SLAVES-1:0][  TL_SZW-1:0] slv_a_size,
  output [SLAVES-1:0][ TL_SRCW-1:0] slv_a_source,
  output [SLAVES-1:0][    PLEN-1:0] slv_a_address,
  output [SLAVES-1:0][  XLEN/8-1:0] slv_a_mask,
  output [SLAVES-1:0][    XLEN-1:0] slv_a_data,
  output [SLAVES-1:0]               slv_a_corrupt,
  input  [SLAVES-1:0]               slv_d_valid,
  output [SLAVES-1:0]               slv_d_ready,
  input  [SLAVES-1:0][         2:0] slv_d_opcode,
  input  [SLAVES-1:0][         1:0] slv_d_param,
  input  [SLAVES-1:0][  TL_SZW-1:0] slv_d_size,
  input  [SLAVES-1:0][ TL_SRCW-1:0] slv_d_source,
  input  [SLAVES-1:0][TL_SINKW-1:0] slv_d_sink,
  input  [SLAVES-1:0]               slv_d_denied,
  input  [SLAVES-1:0][    XLEN-1:0] slv_d_data,
  input  [SLAVES-1:0]               slv_d_corrupt
);

  //////////////////////////////////////////////////////////////////////////////
  // Variables
  //////////////////////////////////////////////////////////////////////////////

  logic [MASTERS-1:0][        2:0]             frommstpriority;
  logic [MASTERS-1:0][SLAVES -1:0]             frommst_areq;
  logic [MASTERS-1:0]                          frommst_avalid;
  logic [MASTERS-1:0][SLAVES -1:0]             tomst_aready;
  logic [MASTERS-1:0][        2:0]             frommst_aopcode;
  logic [MASTERS-1:0][        2:0]             frommst_aparam;
  logic [MASTERS-1:0][ TL_SZW-1:0]             frommst_asize;
  logic [MASTERS-1:0][TL_SRCW-1:0]             frommst_asource;
  logic [MASTERS-1:0][   PLEN-1:0]             frommst_aaddress;
  logic [MASTERS-1:0][ XLEN/8-1:0]             frommst_amask;
  logic [MASTERS-1:0][   XLEN-1:0]             frommst_adata;
  logic [MASTERS-1:0]                          frommst_acorrupt;
  logic [MASTERS-1:0][SLAVES -1:0]             tomst_dvalid;
  logic [MASTERS-1:0]                          frommst_dready;
  logic [MASTERS-1:0][SLAVES -1:0][       2:0] tomst_dopcode;
  logic [MASTERS-1:0][SLAVES -1:0][       1:0] tomst_dparam;
  logic [MASTERS-1:0][SLAVES -1:0][TL_SZW-1:0] tomst_dsize;
  logic [MASTERS-1:0][SLAVES -1:0][TL_SRCW-1:0] tomst_dsource;
  logic [MASTERS-1:0][SLAVES -1:0][TL_SINKW-1:0] tomst_dsink;
  logic [MASTERS-1:0][SLAVES -1:0]             tomst_ddenied;
  logic [MASTERS-1:0][SLAVES -1:0][  XLEN-1:0] tomst_ddata;
  logic [MASTERS-1:0][SLAVES -1:0]             tomst_dcorrupt;
  logic [MASTERS-1:0]                          frommst_canswitch;
  logic [MASTERS-1:0][SLAVES -1:0]             tomstgrant;

  logic [SLAVES -1:0][MASTERS-1:0][        2:0] toslvpriority;
  logic [SLAVES -1:0][MASTERS-1:0]              toslv_areq;
  logic [SLAVES -1:0][MASTERS-1:0]              toslv_avalid;
  logic [SLAVES -1:0]                           fromslv_aready;
  logic [SLAVES -1:0][MASTERS-1:0][        2:0] toslv_aopcode;
  logic [SLAVES -1:0][MASTERS-1:0][        2:0] toslv_aparam;
  logic [SLAVES -1:0][MASTERS-1:0][ TL_SZW-1:0] toslv_asize;
  logic [SLAVES -1:0][MASTERS-1:0][TL_SRCW-1:0] toslv_asource;
  logic [SLAVES -1:0][MASTERS-1:0][   PLEN-1:0] toslv_aaddress;
  logic [SLAVES -1:0][MASTERS-1:0][ XLEN/8-1:0] toslv_amask;
  logic [SLAVES -1:0][MASTERS-1:0][   XLEN-1:0] toslv_adata;
  logic [SLAVES -1:0][MASTERS-1:0]              toslv_acorrupt;
  logic [SLAVES -1:0]                           fromslv_dvalid;
  logic [SLAVES -1:0][MASTERS-1:0]              toslv_dready;
  logic [SLAVES -1:0][        2:0]              fromslv_dopcode;
  logic [SLAVES -1:0][        1:0]              fromslv_dparam;
  logic [SLAVES -1:0][ TL_SZW-1:0]              fromslv_dsize;
  logic [SLAVES -1:0][TL_SRCW-1:0]              fromslv_dsource;
  logic [SLAVES -1:0][TL_SINKW-1:0]             fromslv_dsink;
  logic [SLAVES -1:0]                           fromslv_ddenied;
  logic [SLAVES -1:0][   XLEN-1:0]              fromslv_ddata;
  logic [SLAVES -1:0]                           fromslv_dcorrupt;
  logic [SLAVES -1:0][MASTERS-1:0]              toslv_canswitch;
  logic [SLAVES -1:0][MASTERS-1:0]              fromslvgrant;

  genvar m, s;

  //////////////////////////////////////////////////////////////////////////////
  // Body
  //////////////////////////////////////////////////////////////////////////////

  generate
    for (m = 0; m < MASTERS; m = m + 1) begin : gen_master_ports
      peripheral_msi_master_port_tl #(
        .PLEN    (PLEN),
        .XLEN    (XLEN),
        .TL_SRCW (TL_SRCW),
        .TL_SINKW(TL_SINKW),
        .TL_SZW  (TL_SZW),
        .MASTERS (MASTERS),
        .SLAVES  (SLAVES)
      ) master_port (
        .rst           (rst),
        .clk           (clk),
        .mst_priority  (mst_priority[m]),
        .mst_a_valid   (mst_a_valid[m]),
        .mst_a_ready   (mst_a_ready[m]),
        .mst_a_opcode  (mst_a_opcode[m]),
        .mst_a_param   (mst_a_param[m]),
        .mst_a_size    (mst_a_size[m]),
        .mst_a_source  (mst_a_source[m]),
        .mst_a_address (mst_a_address[m]),
        .mst_a_mask    (mst_a_mask[m]),
        .mst_a_data    (mst_a_data[m]),
        .mst_a_corrupt (mst_a_corrupt[m]),
        .mst_d_valid   (mst_d_valid[m]),
        .mst_d_ready   (mst_d_ready[m]),
        .mst_d_opcode  (mst_d_opcode[m]),
        .mst_d_param   (mst_d_param[m]),
        .mst_d_size    (mst_d_size[m]),
        .mst_d_source  (mst_d_source[m]),
        .mst_d_sink    (mst_d_sink[m]),
        .mst_d_denied  (mst_d_denied[m]),
        .mst_d_data    (mst_d_data[m]),
        .mst_d_corrupt (mst_d_corrupt[m]),
        .slvADDRmask   (slv_addr_mask),
        .slvADDRbase   (slv_addr_base),
        .slvpriority   (frommstpriority[m]),
        .slv_a_req     (frommst_areq[m]),
        .slv_a_valid   (frommst_avalid[m]),
        .slv_a_ready   (tomst_aready[m]),
        .slv_a_opcode  (frommst_aopcode[m]),
        .slv_a_param   (frommst_aparam[m]),
        .slv_a_size    (frommst_asize[m]),
        .slv_a_source  (frommst_asource[m]),
        .slv_a_address (frommst_aaddress[m]),
        .slv_a_mask    (frommst_amask[m]),
        .slv_a_data    (frommst_adata[m]),
        .slv_a_corrupt (frommst_acorrupt[m]),
        .slv_d_valid   (tomst_dvalid[m]),
        .slv_d_ready   (frommst_dready[m]),
        .slv_d_opcode  (tomst_dopcode[m]),
        .slv_d_param   (tomst_dparam[m]),
        .slv_d_size    (tomst_dsize[m]),
        .slv_d_source  (tomst_dsource[m]),
        .slv_d_sink    (tomst_dsink[m]),
        .slv_d_denied  (tomst_ddenied[m]),
        .slv_d_data    (tomst_ddata[m]),
        .slv_d_corrupt (tomst_dcorrupt[m]),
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
        assign toslv_areq[s][m]      = frommst_areq[m][s];
        assign toslv_avalid[s][m]    = frommst_avalid[m] & frommst_areq[m][s];
        assign toslv_aopcode[s][m]   = frommst_aopcode[m];
        assign toslv_aparam[s][m]    = frommst_aparam[m];
        assign toslv_asize[s][m]     = frommst_asize[m];
        assign toslv_asource[s][m]   = frommst_asource[m];
        assign toslv_aaddress[s][m]  = frommst_aaddress[m];
        assign toslv_amask[s][m]     = frommst_amask[m];
        assign toslv_adata[s][m]     = frommst_adata[m];
        assign toslv_acorrupt[s][m]  = frommst_acorrupt[m];
        assign toslv_dready[s][m]    = frommst_dready[m];
        assign toslv_canswitch[s][m] = frommst_canswitch[m];
      end
    end
  endgenerate

  // Crossbar wire mangling: Slave --> Master
  generate
    for (m = 0; m < MASTERS; m = m + 1) begin : gen_s2m_master
      for (s = 0; s < SLAVES; s = s + 1) begin : gen_s2m_slave
        assign tomstgrant[m][s]     = fromslvgrant[s][m];
        assign tomst_aready[m][s]   = fromslv_aready[s];
        assign tomst_dvalid[m][s]   = fromslv_dvalid[s];
        assign tomst_dopcode[m][s]  = fromslv_dopcode[s];
        assign tomst_dparam[m][s]   = fromslv_dparam[s];
        assign tomst_dsize[m][s]    = fromslv_dsize[s];
        assign tomst_dsource[m][s]  = fromslv_dsource[s];
        assign tomst_dsink[m][s]    = fromslv_dsink[s];
        assign tomst_ddenied[m][s]  = fromslv_ddenied[s];
        assign tomst_ddata[m][s]    = fromslv_ddata[s];
        assign tomst_dcorrupt[m][s] = fromslv_dcorrupt[s];
      end
    end
  endgenerate

  generate
    for (s = 0; s < SLAVES; s = s + 1) begin : gen_slave_ports
      peripheral_msi_slave_port_tl #(
        .PLEN    (PLEN),
        .XLEN    (XLEN),
        .TL_SRCW (TL_SRCW),
        .TL_SINKW(TL_SINKW),
        .TL_SZW  (TL_SZW),
        .MASTERS (MASTERS),
        .SLAVES  (SLAVES)
      ) slave_port (
        .rst           (rst),
        .clk           (clk),
        .mstpriority   (toslvpriority[s]),
        .mst_a_req     (toslv_areq[s]),
        .mst_a_valid   (toslv_avalid[s]),
        .mst_a_ready   (fromslv_aready[s]),
        .mst_a_opcode  (toslv_aopcode[s]),
        .mst_a_param   (toslv_aparam[s]),
        .mst_a_size    (toslv_asize[s]),
        .mst_a_source  (toslv_asource[s]),
        .mst_a_address (toslv_aaddress[s]),
        .mst_a_mask    (toslv_amask[s]),
        .mst_a_data    (toslv_adata[s]),
        .mst_a_corrupt (toslv_acorrupt[s]),
        .mst_d_valid   (fromslv_dvalid[s]),
        .mst_d_ready   (toslv_dready[s]),
        .mst_d_opcode  (fromslv_dopcode[s]),
        .mst_d_param   (fromslv_dparam[s]),
        .mst_d_size    (fromslv_dsize[s]),
        .mst_d_source  (fromslv_dsource[s]),
        .mst_d_sink    (fromslv_dsink[s]),
        .mst_d_denied  (fromslv_ddenied[s]),
        .mst_d_data    (fromslv_ddata[s]),
        .mst_d_corrupt (fromslv_dcorrupt[s]),
        .slv_a_valid   (slv_a_valid[s]),
        .slv_a_ready   (slv_a_ready[s]),
        .slv_a_opcode  (slv_a_opcode[s]),
        .slv_a_param   (slv_a_param[s]),
        .slv_a_size    (slv_a_size[s]),
        .slv_a_source  (slv_a_source[s]),
        .slv_a_address (slv_a_address[s]),
        .slv_a_mask    (slv_a_mask[s]),
        .slv_a_data    (slv_a_data[s]),
        .slv_a_corrupt (slv_a_corrupt[s]),
        .slv_d_valid   (slv_d_valid[s]),
        .slv_d_ready   (slv_d_ready[s]),
        .slv_d_opcode  (slv_d_opcode[s]),
        .slv_d_param   (slv_d_param[s]),
        .slv_d_size    (slv_d_size[s]),
        .slv_d_source  (slv_d_source[s]),
        .slv_d_sink    (slv_d_sink[s]),
        .slv_d_denied  (slv_d_denied[s]),
        .slv_d_data    (slv_d_data[s]),
        .slv_d_corrupt (slv_d_corrupt[s]),
        .can_switch    (toslv_canswitch[s]),
        .granted_master(fromslvgrant[s])
      );
    end
  endgenerate

endmodule
