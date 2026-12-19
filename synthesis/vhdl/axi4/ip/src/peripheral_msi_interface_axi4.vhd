--------------------------------------------------------------------------------
--                                            __ _      _     _               --
--                                           / _(_)    | |   | |              --
--                __ _ _   _  ___  ___ _ __ | |_ _  ___| | __| |              --
--               / _` | | | |/ _ \/ _ \ '_ \|  _| |/ _ \ |/ _` |              --
--              | (_| | |_| |  __/  __/ | | | | | |  __/ | (_| |              --
--               \__, |\__,_|\___|\___|_| |_|_| |_|\___|_|\__,_|              --
--                  | |                                                       --
--                  |_|                                                       --
--                                                                            --
--                                                                            --
--              MPSoC-RISCV CPU                                               --
--              Master Slave Interface Top                                    --
--              AMBA4 AXI4 Bus Interface                                      --
--                                                                            --
--------------------------------------------------------------------------------

-- Copyright (c) 2018-2019 by the author(s)
--
-- Permission is hereby granted, free of charge, to any person obtaining a copy
-- of this software and associated documentation files (the "Software"), to deal
-- in the Software without restriction, including without limitation the rights
-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
-- copies of the Software, and to permit persons to whom the Software is
-- furnished to do so, subject to the following conditions:
--
-- The above copyright notice and this permission notice shall be included in
-- all copies or substantial portions of the Software.
--
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
-- THE SOFTWARE.
--
--------------------------------------------------------------------------------
-- Author(s):
--   Paco Reina Campo <pacoreinacampo@queenfield.tech>

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

use work.vhdl_pkg.all;
use work.peripheral_axi4_pkg.all;

entity peripheral_msi_interface_axi4 is
  generic (
    PLEN     : integer := 64;
    XLEN     : integer := 64;
    ID_WIDTH : integer := 4;
    MASTERS  : integer := 5;
    SLAVES   : integer := 5
    );
  port (
    -- Common signals
    ARESETn : in std_logic;
    ACLK    : in std_logic;

    -- Master Ports; AXI4 masters connect to these
    mst_priority : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);

    -- Write Address Channel (Masters)
    mst_AWID     : in  std_logic_matrix(MASTERS-1 downto 0)(ID_WIDTH-1 downto 0);
    mst_AWADDR   : in  std_logic_matrix(MASTERS-1 downto 0)(PLEN-1 downto 0);
    mst_AWLEN    : in  std_logic_matrix(MASTERS-1 downto 0)(7 downto 0);
    mst_AWSIZE   : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
    mst_AWBURST  : in  std_logic_matrix(MASTERS-1 downto 0)(1 downto 0);
    mst_AWLOCK   : in  std_logic_vector(MASTERS-1 downto 0);
    mst_AWCACHE  : in  std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
    mst_AWPROT   : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
    mst_AWQOS    : in  std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
    mst_AWREGION : in  std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
    mst_AWVALID  : in  std_logic_vector(MASTERS-1 downto 0);
    mst_AWREADY  : out std_logic_vector(MASTERS-1 downto 0);

    -- Write Data Channel (Masters)
    mst_WDATA  : in  std_logic_matrix(MASTERS-1 downto 0)(XLEN-1 downto 0);
    mst_WSTRB  : in  std_logic_matrix(MASTERS-1 downto 0)(XLEN/8-1 downto 0);
    mst_WLAST  : in  std_logic_vector(MASTERS-1 downto 0);
    mst_WVALID : in  std_logic_vector(MASTERS-1 downto 0);
    mst_WREADY : out std_logic_vector(MASTERS-1 downto 0);

    -- Write Response Channel (Masters)
    mst_BID    : out std_logic_matrix(MASTERS-1 downto 0)(ID_WIDTH-1 downto 0);
    mst_BRESP  : out std_logic_matrix(MASTERS-1 downto 0)(1 downto 0);
    mst_BVALID : out std_logic_vector(MASTERS-1 downto 0);
    mst_BREADY : in  std_logic_vector(MASTERS-1 downto 0);

    -- Read Address Channel (Masters)
    mst_ARID     : in  std_logic_matrix(MASTERS-1 downto 0)(ID_WIDTH-1 downto 0);
    mst_ARADDR   : in  std_logic_matrix(MASTERS-1 downto 0)(PLEN-1 downto 0);
    mst_ARLEN    : in  std_logic_matrix(MASTERS-1 downto 0)(7 downto 0);
    mst_ARSIZE   : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
    mst_ARBURST  : in  std_logic_matrix(MASTERS-1 downto 0)(1 downto 0);
    mst_ARLOCK   : in  std_logic_vector(MASTERS-1 downto 0);
    mst_ARCACHE  : in  std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
    mst_ARPROT   : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
    mst_ARQOS    : in  std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
    mst_ARREGION : in  std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
    mst_ARVALID  : in  std_logic_vector(MASTERS-1 downto 0);
    mst_ARREADY  : out std_logic_vector(MASTERS-1 downto 0);

    -- Read Data Channel (Masters)
    mst_RID    : out std_logic_matrix(MASTERS-1 downto 0)(ID_WIDTH-1 downto 0);
    mst_RDATA  : out std_logic_matrix(MASTERS-1 downto 0)(XLEN-1 downto 0);
    mst_RRESP  : out std_logic_matrix(MASTERS-1 downto 0)(1 downto 0);
    mst_RLAST  : out std_logic_vector(MASTERS-1 downto 0);
    mst_RVALID : out std_logic_vector(MASTERS-1 downto 0);
    mst_RREADY : in  std_logic_vector(MASTERS-1 downto 0);

    -- Slave Ports; AXI4 slaves connect to these
    slv_addr_mask : in std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
    slv_addr_base : in std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);

    -- Write Address Channel (Slaves)
    slv_AWID     : out std_logic_matrix(SLAVES-1 downto 0)(ID_WIDTH-1 downto 0);
    slv_AWADDR   : out std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
    slv_AWLEN    : out std_logic_matrix(SLAVES-1 downto 0)(7 downto 0);
    slv_AWSIZE   : out std_logic_matrix(SLAVES-1 downto 0)(2 downto 0);
    slv_AWBURST  : out std_logic_matrix(SLAVES-1 downto 0)(1 downto 0);
    slv_AWLOCK   : out std_logic_vector(SLAVES-1 downto 0);
    slv_AWCACHE  : out std_logic_matrix(SLAVES-1 downto 0)(3 downto 0);
    slv_AWPROT   : out std_logic_matrix(SLAVES-1 downto 0)(2 downto 0);
    slv_AWQOS    : out std_logic_matrix(SLAVES-1 downto 0)(3 downto 0);
    slv_AWREGION : out std_logic_matrix(SLAVES-1 downto 0)(3 downto 0);
    slv_AWVALID  : out std_logic_vector(SLAVES-1 downto 0);
    slv_AWREADY  : in  std_logic_vector(SLAVES-1 downto 0);

    -- Write Data Channel (Slaves)
    slv_WDATA  : out std_logic_matrix(SLAVES-1 downto 0)(XLEN-1 downto 0);
    slv_WSTRB  : out std_logic_matrix(SLAVES-1 downto 0)(XLEN/8-1 downto 0);
    slv_WLAST  : out std_logic_vector(SLAVES-1 downto 0);
    slv_WVALID : out std_logic_vector(SLAVES-1 downto 0);
    slv_WREADY : in  std_logic_vector(SLAVES-1 downto 0);

    -- Write Response Channel (Slaves)
    slv_BID    : in  std_logic_matrix(SLAVES-1 downto 0)(ID_WIDTH-1 downto 0);
    slv_BRESP  : in  std_logic_matrix(SLAVES-1 downto 0)(1 downto 0);
    slv_BVALID : in  std_logic_vector(SLAVES-1 downto 0);
    slv_BREADY : out std_logic_vector(SLAVES-1 downto 0);

    -- Read Address Channel (Slaves)
    slv_ARID     : out std_logic_matrix(SLAVES-1 downto 0)(ID_WIDTH-1 downto 0);
    slv_ARADDR   : out std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
    slv_ARLEN    : out std_logic_matrix(SLAVES-1 downto 0)(7 downto 0);
    slv_ARSIZE   : out std_logic_matrix(SLAVES-1 downto 0)(2 downto 0);
    slv_ARBURST  : out std_logic_matrix(SLAVES-1 downto 0)(1 downto 0);
    slv_ARLOCK   : out std_logic_vector(SLAVES-1 downto 0);
    slv_ARCACHE  : out std_logic_matrix(SLAVES-1 downto 0)(3 downto 0);
    slv_ARPROT   : out std_logic_matrix(SLAVES-1 downto 0)(2 downto 0);
    slv_ARQOS    : out std_logic_matrix(SLAVES-1 downto 0)(3 downto 0);
    slv_ARREGION : out std_logic_matrix(SLAVES-1 downto 0)(3 downto 0);
    slv_ARVALID  : out std_logic_vector(SLAVES-1 downto 0);
    slv_ARREADY  : in  std_logic_vector(SLAVES-1 downto 0);

    -- Read Data Channel (Slaves)
    slv_RID    : in  std_logic_matrix(SLAVES-1 downto 0)(ID_WIDTH-1 downto 0);
    slv_RDATA  : in  std_logic_matrix(SLAVES-1 downto 0)(XLEN-1 downto 0);
    slv_RRESP  : in  std_logic_matrix(SLAVES-1 downto 0)(1 downto 0);
    slv_RLAST  : in  std_logic_vector(SLAVES-1 downto 0);
    slv_RVALID : in  std_logic_vector(SLAVES-1 downto 0);
    slv_RREADY : out std_logic_vector(SLAVES-1 downto 0)
    );
end peripheral_msi_interface_axi4;

architecture rtl of peripheral_msi_interface_axi4 is

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  component peripheral_msi_master_port_axi4
    generic (
      PLEN     : integer := 64;
      XLEN     : integer := 64;
      ID_WIDTH : integer := 4;
      MASTERS  : integer := 5;
      SLAVES   : integer := 5
      );
    port (
      ARESETn           : in  std_logic;
      ACLK              : in  std_logic;
      mst_priority      : in  std_logic_vector(2 downto 0);
      mst_AWID          : in  std_logic_vector(ID_WIDTH-1 downto 0);
      mst_AWADDR        : in  std_logic_vector(PLEN-1 downto 0);
      mst_AWLEN         : in  std_logic_vector(7 downto 0);
      mst_AWSIZE        : in  std_logic_vector(2 downto 0);
      mst_AWBURST       : in  std_logic_vector(1 downto 0);
      mst_AWLOCK        : in  std_logic;
      mst_AWCACHE       : in  std_logic_vector(3 downto 0);
      mst_AWPROT        : in  std_logic_vector(2 downto 0);
      mst_AWQOS         : in  std_logic_vector(3 downto 0);
      mst_AWREGION      : in  std_logic_vector(3 downto 0);
      mst_AWVALID       : in  std_logic;
      mst_AWREADY       : out std_logic;
      mst_WDATA         : in  std_logic_vector(XLEN-1 downto 0);
      mst_WSTRB         : in  std_logic_vector(XLEN/8-1 downto 0);
      mst_WLAST         : in  std_logic;
      mst_WVALID        : in  std_logic;
      mst_WREADY        : out std_logic;
      mst_BID           : out std_logic_vector(ID_WIDTH-1 downto 0);
      mst_BRESP         : out std_logic_vector(1 downto 0);
      mst_BVALID        : out std_logic;
      mst_BREADY        : in  std_logic;
      mst_ARID          : in  std_logic_vector(ID_WIDTH-1 downto 0);
      mst_ARADDR        : in  std_logic_vector(PLEN-1 downto 0);
      mst_ARLEN         : in  std_logic_vector(7 downto 0);
      mst_ARSIZE        : in  std_logic_vector(2 downto 0);
      mst_ARBURST       : in  std_logic_vector(1 downto 0);
      mst_ARLOCK        : in  std_logic;
      mst_ARCACHE       : in  std_logic_vector(3 downto 0);
      mst_ARPROT        : in  std_logic_vector(2 downto 0);
      mst_ARQOS         : in  std_logic_vector(3 downto 0);
      mst_ARREGION      : in  std_logic_vector(3 downto 0);
      mst_ARVALID       : in  std_logic;
      mst_ARREADY       : out std_logic;
      mst_RID           : out std_logic_vector(ID_WIDTH-1 downto 0);
      mst_RDATA         : out std_logic_vector(XLEN-1 downto 0);
      mst_RRESP         : out std_logic_vector(1 downto 0);
      mst_RLAST         : out std_logic;
      mst_RVALID        : out std_logic;
      mst_RREADY        : in  std_logic;
      slvADDRmask       : in  std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
      slvADDRbase       : in  std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
      slvpriority       : out std_logic_vector(2 downto 0);
      slvAWREQ          : out std_logic_vector(SLAVES-1 downto 0);
      slvAWID           : out std_logic_vector(ID_WIDTH-1 downto 0);
      slvAWADDR         : out std_logic_vector(PLEN-1 downto 0);
      slvAWLEN          : out std_logic_vector(7 downto 0);
      slvAWSIZE         : out std_logic_vector(2 downto 0);
      slvAWBURST        : out std_logic_vector(1 downto 0);
      slvAWLOCK         : out std_logic;
      slvAWCACHE        : out std_logic_vector(3 downto 0);
      slvAWPROT         : out std_logic_vector(2 downto 0);
      slvAWQOS          : out std_logic_vector(3 downto 0);
      slvAWREGION       : out std_logic_vector(3 downto 0);
      slvAWVALID        : out std_logic;
      slvAWREADY        : in  std_logic_vector(SLAVES-1 downto 0);
      slvWDATA          : out std_logic_vector(XLEN-1 downto 0);
      slvWSTRB          : out std_logic_vector(XLEN/8-1 downto 0);
      slvWLAST          : out std_logic;
      slvWVALID         : out std_logic;
      slvWREADY         : in  std_logic_vector(SLAVES-1 downto 0);
      slvBID            : in  std_logic_matrix(SLAVES-1 downto 0)(ID_WIDTH-1 downto 0);
      slvBRESP          : in  std_logic_matrix(SLAVES-1 downto 0)(1 downto 0);
      slvBVALID         : in  std_logic_vector(SLAVES-1 downto 0);
      slvBREADY         : out std_logic;
      slvARREQ          : out std_logic_vector(SLAVES-1 downto 0);
      slvARID           : out std_logic_vector(ID_WIDTH-1 downto 0);
      slvARADDR         : out std_logic_vector(PLEN-1 downto 0);
      slvARLEN          : out std_logic_vector(7 downto 0);
      slvARSIZE         : out std_logic_vector(2 downto 0);
      slvARBURST        : out std_logic_vector(1 downto 0);
      slvARLOCK         : out std_logic;
      slvARCACHE        : out std_logic_vector(3 downto 0);
      slvARPROT         : out std_logic_vector(2 downto 0);
      slvARQOS          : out std_logic_vector(3 downto 0);
      slvARREGION       : out std_logic_vector(3 downto 0);
      slvARVALID        : out std_logic;
      slvARREADY        : in  std_logic_vector(SLAVES-1 downto 0);
      slvRID            : in  std_logic_matrix(SLAVES-1 downto 0)(ID_WIDTH-1 downto 0);
      slvRDATA          : in  std_logic_matrix(SLAVES-1 downto 0)(XLEN-1 downto 0);
      slvRRESP          : in  std_logic_matrix(SLAVES-1 downto 0)(1 downto 0);
      slvRLAST          : in  std_logic_vector(SLAVES-1 downto 0);
      slvRVALID         : in  std_logic_vector(SLAVES-1 downto 0);
      slvRREADY         : out std_logic;
      can_switch_wr     : out std_logic;
      can_switch_rd     : out std_logic;
      master_granted_wr : in  std_logic_vector(SLAVES-1 downto 0);
      master_granted_rd : in  std_logic_vector(SLAVES-1 downto 0)
      );
  end component;

  component peripheral_msi_slave_port_axi4
    generic (
      PLEN     : integer := 64;
      XLEN     : integer := 64;
      ID_WIDTH : integer := 4;
      MASTERS  : integer := 5;
      SLAVES   : integer := 5
      );
    port (
      ARESETn           : in  std_logic;
      ACLK              : in  std_logic;
      mstpriority       : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
      mstAWREQ          : in  std_logic_vector(MASTERS-1 downto 0);
      mstAWID           : in  std_logic_matrix(MASTERS-1 downto 0)(ID_WIDTH-1 downto 0);
      mstAWADDR         : in  std_logic_matrix(MASTERS-1 downto 0)(PLEN-1 downto 0);
      mstAWLEN          : in  std_logic_matrix(MASTERS-1 downto 0)(7 downto 0);
      mstAWSIZE         : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
      mstAWBURST        : in  std_logic_matrix(MASTERS-1 downto 0)(1 downto 0);
      mstAWLOCK         : in  std_logic_vector(MASTERS-1 downto 0);
      mstAWCACHE        : in  std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
      mstAWPROT         : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
      mstAWQOS          : in  std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
      mstAWREGION       : in  std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
      mstAWVALID        : in  std_logic_vector(MASTERS-1 downto 0);
      mstAWREADY        : out std_logic;
      mstWDATA          : in  std_logic_matrix(MASTERS-1 downto 0)(XLEN-1 downto 0);
      mstWSTRB          : in  std_logic_matrix(MASTERS-1 downto 0)(XLEN/8-1 downto 0);
      mstWLAST          : in  std_logic_vector(MASTERS-1 downto 0);
      mstWVALID         : in  std_logic_vector(MASTERS-1 downto 0);
      mstWREADY         : out std_logic;
      mstBID            : out std_logic_vector(ID_WIDTH-1 downto 0);
      mstBRESP          : out std_logic_vector(1 downto 0);
      mstBVALID         : out std_logic;
      mstBREADY         : in  std_logic_vector(MASTERS-1 downto 0);
      mstARREQ          : in  std_logic_vector(MASTERS-1 downto 0);
      mstARID           : in  std_logic_matrix(MASTERS-1 downto 0)(ID_WIDTH-1 downto 0);
      mstARADDR         : in  std_logic_matrix(MASTERS-1 downto 0)(PLEN-1 downto 0);
      mstARLEN          : in  std_logic_matrix(MASTERS-1 downto 0)(7 downto 0);
      mstARSIZE         : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
      mstARBURST        : in  std_logic_matrix(MASTERS-1 downto 0)(1 downto 0);
      mstARLOCK         : in  std_logic_vector(MASTERS-1 downto 0);
      mstARCACHE        : in  std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
      mstARPROT         : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
      mstARQOS          : in  std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
      mstARREGION       : in  std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
      mstARVALID        : in  std_logic_vector(MASTERS-1 downto 0);
      mstARREADY        : out std_logic;
      mstRID            : out std_logic_vector(ID_WIDTH-1 downto 0);
      mstRDATA          : out std_logic_vector(XLEN-1 downto 0);
      mstRRESP          : out std_logic_vector(1 downto 0);
      mstRLAST          : out std_logic;
      mstRVALID         : out std_logic;
      mstRREADY         : in  std_logic_vector(MASTERS-1 downto 0);
      slv_AWID          : out std_logic_vector(ID_WIDTH-1 downto 0);
      slv_AWADDR        : out std_logic_vector(PLEN-1 downto 0);
      slv_AWLEN         : out std_logic_vector(7 downto 0);
      slv_AWSIZE        : out std_logic_vector(2 downto 0);
      slv_AWBURST       : out std_logic_vector(1 downto 0);
      slv_AWLOCK        : out std_logic;
      slv_AWCACHE       : out std_logic_vector(3 downto 0);
      slv_AWPROT        : out std_logic_vector(2 downto 0);
      slv_AWQOS         : out std_logic_vector(3 downto 0);
      slv_AWREGION      : out std_logic_vector(3 downto 0);
      slv_AWVALID       : out std_logic;
      slv_AWREADY       : in  std_logic;
      slv_WDATA         : out std_logic_vector(XLEN-1 downto 0);
      slv_WSTRB         : out std_logic_vector(XLEN/8-1 downto 0);
      slv_WLAST         : out std_logic;
      slv_WVALID        : out std_logic;
      slv_WREADY        : in  std_logic;
      slv_BID           : in  std_logic_vector(ID_WIDTH-1 downto 0);
      slv_BRESP         : in  std_logic_vector(1 downto 0);
      slv_BVALID        : in  std_logic;
      slv_BREADY        : out std_logic;
      slv_ARID          : out std_logic_vector(ID_WIDTH-1 downto 0);
      slv_ARADDR        : out std_logic_vector(PLEN-1 downto 0);
      slv_ARLEN         : out std_logic_vector(7 downto 0);
      slv_ARSIZE        : out std_logic_vector(2 downto 0);
      slv_ARBURST       : out std_logic_vector(1 downto 0);
      slv_ARLOCK        : out std_logic;
      slv_ARCACHE       : out std_logic_vector(3 downto 0);
      slv_ARPROT        : out std_logic_vector(2 downto 0);
      slv_ARQOS         : out std_logic_vector(3 downto 0);
      slv_ARREGION      : out std_logic_vector(3 downto 0);
      slv_ARVALID       : out std_logic;
      slv_ARREADY       : in  std_logic;
      slv_RID           : in  std_logic_vector(ID_WIDTH-1 downto 0);
      slv_RDATA         : in  std_logic_vector(XLEN-1 downto 0);
      slv_RRESP         : in  std_logic_vector(1 downto 0);
      slv_RLAST         : in  std_logic;
      slv_RVALID        : in  std_logic;
      slv_RREADY        : out std_logic;
      can_switch_wr     : in  std_logic_vector(MASTERS-1 downto 0);
      can_switch_rd     : in  std_logic_vector(MASTERS-1 downto 0);
      granted_master_wr : out std_logic_vector(MASTERS-1 downto 0);
      granted_master_rd : out std_logic_vector(MASTERS-1 downto 0)
      );
  end component;

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------

  signal frommstpriority : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
  signal frommstAWREQ    : std_logic_matrix(MASTERS-1 downto 0)(SLAVES-1 downto 0);
  signal frommstAWID     : std_logic_matrix(MASTERS-1 downto 0)(ID_WIDTH-1 downto 0);
  signal frommstAWADDR   : std_logic_matrix(MASTERS-1 downto 0)(PLEN-1 downto 0);
  signal frommstAWLEN    : std_logic_matrix(MASTERS-1 downto 0)(7 downto 0);
  signal frommstAWSIZE   : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
  signal frommstAWBURST  : std_logic_matrix(MASTERS-1 downto 0)(1 downto 0);
  signal frommstAWLOCK   : std_logic_vector(MASTERS-1 downto 0);
  signal frommstAWCACHE  : std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
  signal frommstAWPROT   : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
  signal frommstAWQOS    : std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
  signal frommstAWREGION : std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
  signal frommstAWVALID  : std_logic_vector(MASTERS-1 downto 0);
  signal tomstAWREADY    : std_logic_matrix(MASTERS-1 downto 0)(SLAVES-1 downto 0);

  signal frommstWDATA  : std_logic_matrix(MASTERS-1 downto 0)(XLEN-1 downto 0);
  signal frommstWSTRB  : std_logic_matrix(MASTERS-1 downto 0)(XLEN/8-1 downto 0);
  signal frommstWLAST  : std_logic_vector(MASTERS-1 downto 0);
  signal frommstWVALID : std_logic_vector(MASTERS-1 downto 0);
  signal tomstWREADY   : std_logic_matrix(MASTERS-1 downto 0)(SLAVES-1 downto 0);

  signal tomstBID      : std_logic_3array(MASTERS-1 downto 0)(SLAVES-1 downto 0)(ID_WIDTH-1 downto 0);
  signal tomstBRESP    : std_logic_3array(MASTERS-1 downto 0)(SLAVES-1 downto 0)(1 downto 0);
  signal tomstBVALID   : std_logic_matrix(MASTERS-1 downto 0)(SLAVES-1 downto 0);
  signal frommstBREADY : std_logic_vector(MASTERS-1 downto 0);

  signal frommstARREQ    : std_logic_matrix(MASTERS-1 downto 0)(SLAVES-1 downto 0);
  signal frommstARID     : std_logic_matrix(MASTERS-1 downto 0)(ID_WIDTH-1 downto 0);
  signal frommstARADDR   : std_logic_matrix(MASTERS-1 downto 0)(PLEN-1 downto 0);
  signal frommstARLEN    : std_logic_matrix(MASTERS-1 downto 0)(7 downto 0);
  signal frommstARSIZE   : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
  signal frommstARBURST  : std_logic_matrix(MASTERS-1 downto 0)(1 downto 0);
  signal frommstARLOCK   : std_logic_vector(MASTERS-1 downto 0);
  signal frommstARCACHE  : std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
  signal frommstARPROT   : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
  signal frommstARQOS    : std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
  signal frommstARREGION : std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
  signal frommstARVALID  : std_logic_vector(MASTERS-1 downto 0);
  signal tomstARREADY    : std_logic_matrix(MASTERS-1 downto 0)(SLAVES-1 downto 0);

  signal tomstRID      : std_logic_3array(MASTERS-1 downto 0)(SLAVES-1 downto 0)(ID_WIDTH-1 downto 0);
  signal tomstRDATA    : std_logic_3array(MASTERS-1 downto 0)(SLAVES-1 downto 0)(XLEN-1 downto 0);
  signal tomstRRESP    : std_logic_3array(MASTERS-1 downto 0)(SLAVES-1 downto 0)(1 downto 0);
  signal tomstRLAST    : std_logic_matrix(MASTERS-1 downto 0)(SLAVES-1 downto 0);
  signal tomstRVALID   : std_logic_matrix(MASTERS-1 downto 0)(SLAVES-1 downto 0);
  signal frommstRREADY : std_logic_vector(MASTERS-1 downto 0);

  signal frommst_canswitch_wr : std_logic_vector(MASTERS-1 downto 0);
  signal frommst_canswitch_rd : std_logic_vector(MASTERS-1 downto 0);
  signal tomstgrant_wr        : std_logic_matrix(MASTERS-1 downto 0)(SLAVES-1 downto 0);
  signal tomstgrant_rd        : std_logic_matrix(MASTERS-1 downto 0)(SLAVES-1 downto 0);

  signal toslvpriority : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(2 downto 0);
  signal toslvAWREQ    : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);
  signal toslvAWID     : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(ID_WIDTH-1 downto 0);
  signal toslvAWADDR   : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(PLEN-1 downto 0);
  signal toslvAWLEN    : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(7 downto 0);
  signal toslvAWSIZE   : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(2 downto 0);
  signal toslvAWBURST  : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(1 downto 0);
  signal toslvAWLOCK   : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);
  signal toslvAWCACHE  : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(3 downto 0);
  signal toslvAWPROT   : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(2 downto 0);
  signal toslvAWQOS    : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(3 downto 0);
  signal toslvAWREGION : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(3 downto 0);
  signal toslvAWVALID  : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);
  signal fromslvAWREADY : std_logic_vector(SLAVES-1 downto 0);

  signal toslvWDATA    : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(XLEN-1 downto 0);
  signal toslvWSTRB    : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(XLEN/8-1 downto 0);
  signal toslvWLAST    : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);
  signal toslvWVALID   : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);
  signal fromslvWREADY : std_logic_vector(SLAVES-1 downto 0);

  signal fromslvBID    : std_logic_matrix(SLAVES-1 downto 0)(ID_WIDTH-1 downto 0);
  signal fromslvBRESP  : std_logic_matrix(SLAVES-1 downto 0)(1 downto 0);
  signal fromslvBVALID : std_logic_vector(SLAVES-1 downto 0);
  signal toslvBREADY   : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);

  signal toslvARREQ     : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);
  signal toslvARID      : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(ID_WIDTH-1 downto 0);
  signal toslvARADDR    : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(PLEN-1 downto 0);
  signal toslvARLEN     : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(7 downto 0);
  signal toslvARSIZE    : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(2 downto 0);
  signal toslvARBURST   : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(1 downto 0);
  signal toslvARLOCK    : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);
  signal toslvARCACHE   : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(3 downto 0);
  signal toslvARPROT    : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(2 downto 0);
  signal toslvARQOS     : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(3 downto 0);
  signal toslvARREGION  : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(3 downto 0);
  signal toslvARVALID   : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);
  signal fromslvARREADY : std_logic_vector(SLAVES-1 downto 0);

  signal fromslvRID    : std_logic_matrix(SLAVES-1 downto 0)(ID_WIDTH-1 downto 0);
  signal fromslvRDATA  : std_logic_matrix(SLAVES-1 downto 0)(XLEN-1 downto 0);
  signal fromslvRRESP  : std_logic_matrix(SLAVES-1 downto 0)(1 downto 0);
  signal fromslvRLAST  : std_logic_vector(SLAVES-1 downto 0);
  signal fromslvRVALID : std_logic_vector(SLAVES-1 downto 0);
  signal toslvRREADY   : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);

  signal toslv_canswitch_wr : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);
  signal toslv_canswitch_rd : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);
  signal fromslvgrant_wr    : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);
  signal fromslvgrant_rd    : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);

begin
  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  generating_0 : for m in 0 to MASTERS - 1 generate
    master_port : peripheral_msi_master_port_axi4
      generic map (
        PLEN     => PLEN,
        XLEN     => XLEN,
        ID_WIDTH => ID_WIDTH,
        MASTERS  => MASTERS,
        SLAVES   => SLAVES
        )
      port map (
        ARESETn           => ARESETn,
        ACLK              => ACLK,
        mst_priority      => mst_priority(m),
        mst_AWID          => mst_AWID(m),
        mst_AWADDR        => mst_AWADDR(m),
        mst_AWLEN         => mst_AWLEN(m),
        mst_AWSIZE        => mst_AWSIZE(m),
        mst_AWBURST       => mst_AWBURST(m),
        mst_AWLOCK        => mst_AWLOCK(m),
        mst_AWCACHE       => mst_AWCACHE(m),
        mst_AWPROT        => mst_AWPROT(m),
        mst_AWQOS         => mst_AWQOS(m),
        mst_AWREGION      => mst_AWREGION(m),
        mst_AWVALID       => mst_AWVALID(m),
        mst_AWREADY       => mst_AWREADY(m),
        mst_WDATA         => mst_WDATA(m),
        mst_WSTRB         => mst_WSTRB(m),
        mst_WLAST         => mst_WLAST(m),
        mst_WVALID        => mst_WVALID(m),
        mst_WREADY        => mst_WREADY(m),
        mst_BID           => mst_BID(m),
        mst_BRESP         => mst_BRESP(m),
        mst_BVALID        => mst_BVALID(m),
        mst_BREADY        => mst_BREADY(m),
        mst_ARID          => mst_ARID(m),
        mst_ARADDR        => mst_ARADDR(m),
        mst_ARLEN         => mst_ARLEN(m),
        mst_ARSIZE        => mst_ARSIZE(m),
        mst_ARBURST       => mst_ARBURST(m),
        mst_ARLOCK        => mst_ARLOCK(m),
        mst_ARCACHE       => mst_ARCACHE(m),
        mst_ARPROT        => mst_ARPROT(m),
        mst_ARQOS         => mst_ARQOS(m),
        mst_ARREGION      => mst_ARREGION(m),
        mst_ARVALID       => mst_ARVALID(m),
        mst_ARREADY       => mst_ARREADY(m),
        mst_RID           => mst_RID(m),
        mst_RDATA         => mst_RDATA(m),
        mst_RRESP         => mst_RRESP(m),
        mst_RLAST         => mst_RLAST(m),
        mst_RVALID        => mst_RVALID(m),
        mst_RREADY        => mst_RREADY(m),
        slvADDRmask       => slv_addr_mask,
        slvADDRbase       => slv_addr_base,
        slvpriority       => frommstpriority(m),
        slvAWREQ          => frommstAWREQ(m),
        slvAWID           => frommstAWID(m),
        slvAWADDR         => frommstAWADDR(m),
        slvAWLEN          => frommstAWLEN(m),
        slvAWSIZE         => frommstAWSIZE(m),
        slvAWBURST        => frommstAWBURST(m),
        slvAWLOCK         => frommstAWLOCK(m),
        slvAWCACHE        => frommstAWCACHE(m),
        slvAWPROT         => frommstAWPROT(m),
        slvAWQOS          => frommstAWQOS(m),
        slvAWREGION       => frommstAWREGION(m),
        slvAWVALID        => frommstAWVALID(m),
        slvAWREADY        => tomstAWREADY(m),
        slvWDATA          => frommstWDATA(m),
        slvWSTRB          => frommstWSTRB(m),
        slvWLAST          => frommstWLAST(m),
        slvWVALID         => frommstWVALID(m),
        slvWREADY         => tomstWREADY(m),
        slvBID            => tomstBID(m),
        slvBRESP          => tomstBRESP(m),
        slvBVALID         => tomstBVALID(m),
        slvBREADY         => frommstBREADY(m),
        slvARREQ          => frommstARREQ(m),
        slvARID           => frommstARID(m),
        slvARADDR         => frommstARADDR(m),
        slvARLEN          => frommstARLEN(m),
        slvARSIZE         => frommstARSIZE(m),
        slvARBURST        => frommstARBURST(m),
        slvARLOCK         => frommstARLOCK(m),
        slvARCACHE        => frommstARCACHE(m),
        slvARPROT         => frommstARPROT(m),
        slvARQOS          => frommstARQOS(m),
        slvARREGION       => frommstARREGION(m),
        slvARVALID        => frommstARVALID(m),
        slvARREADY        => tomstARREADY(m),
        slvRID            => tomstRID(m),
        slvRDATA          => tomstRDATA(m),
        slvRRESP          => tomstRRESP(m),
        slvRLAST          => tomstRLAST(m),
        slvRVALID         => tomstRVALID(m),
        slvRREADY         => frommstRREADY(m),
        can_switch_wr     => frommst_canswitch_wr(m),
        can_switch_rd     => frommst_canswitch_rd(m),
        master_granted_wr => tomstgrant_wr(m),
        master_granted_rd => tomstgrant_rd(m)
        );
  end generate;

  -- Crossbar wire mangling: Master --> Slave
  generating_1 : for s in 0 to SLAVES - 1 generate
    generating_2 : for m in 0 to MASTERS - 1 generate
      toslvpriority(s)(m)      <= frommstpriority(m);
      toslvAWREQ(s)(m)         <= frommstAWREQ(m)(s);
      toslvAWID(s)(m)          <= frommstAWID(m);
      toslvAWADDR(s)(m)        <= frommstAWADDR(m);
      toslvAWLEN(s)(m)         <= frommstAWLEN(m);
      toslvAWSIZE(s)(m)        <= frommstAWSIZE(m);
      toslvAWBURST(s)(m)       <= frommstAWBURST(m);
      toslvAWLOCK(s)(m)        <= frommstAWLOCK(m);
      toslvAWCACHE(s)(m)       <= frommstAWCACHE(m);
      toslvAWPROT(s)(m)        <= frommstAWPROT(m);
      toslvAWQOS(s)(m)         <= frommstAWQOS(m);
      toslvAWREGION(s)(m)      <= frommstAWREGION(m);
      toslvAWVALID(s)(m)       <= frommstAWVALID(m) and frommstAWREQ(m)(s);
      toslvWDATA(s)(m)         <= frommstWDATA(m);
      toslvWSTRB(s)(m)         <= frommstWSTRB(m);
      toslvWLAST(s)(m)         <= frommstWLAST(m);
      toslvWVALID(s)(m)        <= frommstWVALID(m) and frommstAWREQ(m)(s);
      toslvBREADY(s)(m)        <= frommstBREADY(m) and frommstAWREQ(m)(s);
      toslvARREQ(s)(m)         <= frommstARREQ(m)(s);
      toslvARID(s)(m)          <= frommstARID(m);
      toslvARADDR(s)(m)        <= frommstARADDR(m);
      toslvARLEN(s)(m)         <= frommstARLEN(m);
      toslvARSIZE(s)(m)        <= frommstARSIZE(m);
      toslvARBURST(s)(m)       <= frommstARBURST(m);
      toslvARLOCK(s)(m)        <= frommstARLOCK(m);
      toslvARCACHE(s)(m)       <= frommstARCACHE(m);
      toslvARPROT(s)(m)        <= frommstARPROT(m);
      toslvARQOS(s)(m)         <= frommstARQOS(m);
      toslvARREGION(s)(m)      <= frommstARREGION(m);
      toslvARVALID(s)(m)       <= frommstARVALID(m) and frommstARREQ(m)(s);
      toslvRREADY(s)(m)        <= frommstRREADY(m) and frommstARREQ(m)(s);
      toslv_canswitch_wr(s)(m) <= frommst_canswitch_wr(m) or not frommstAWREQ(m)(s);
      toslv_canswitch_rd(s)(m) <= frommst_canswitch_rd(m) or not frommstARREQ(m)(s);
    end generate;
  end generate;

  -- Crossbar wire mangling: Slave --> Master
  generating_3 : for m in 0 to MASTERS - 1 generate
    generating_4 : for s in 0 to SLAVES - 1 generate
      tomstgrant_wr(m)(s) <= fromslvgrant_wr(s)(m);
      tomstgrant_rd(m)(s) <= fromslvgrant_rd(s)(m);
      tomstAWREADY(m)(s)  <= fromslvAWREADY(s);
      tomstWREADY(m)(s)   <= fromslvWREADY(s);
      tomstBID(m)(s)      <= fromslvBID(s);
      tomstBRESP(m)(s)    <= fromslvBRESP(s);
      tomstBVALID(m)(s)   <= fromslvBVALID(s);
      tomstARREADY(m)(s)  <= fromslvARREADY(s);
      tomstRID(m)(s)      <= fromslvRID(s);
      tomstRDATA(m)(s)    <= fromslvRDATA(s);
      tomstRRESP(m)(s)    <= fromslvRRESP(s);
      tomstRLAST(m)(s)    <= fromslvRLAST(s);
      tomstRVALID(m)(s)   <= fromslvRVALID(s);
    end generate;
  end generate;

  generating_5 : for s in 0 to SLAVES - 1 generate
    slave_port : peripheral_msi_slave_port_axi4
      generic map (
        PLEN     => PLEN,
        XLEN     => XLEN,
        ID_WIDTH => ID_WIDTH,
        MASTERS  => MASTERS,
        SLAVES   => SLAVES
        )
      port map (
        ARESETn           => ARESETn,
        ACLK              => ACLK,
        mstpriority       => toslvpriority(s),
        mstAWREQ          => toslvAWREQ(s),
        mstAWID           => toslvAWID(s),
        mstAWADDR         => toslvAWADDR(s),
        mstAWLEN          => toslvAWLEN(s),
        mstAWSIZE         => toslvAWSIZE(s),
        mstAWBURST        => toslvAWBURST(s),
        mstAWLOCK         => toslvAWLOCK(s),
        mstAWCACHE        => toslvAWCACHE(s),
        mstAWPROT         => toslvAWPROT(s),
        mstAWQOS          => toslvAWQOS(s),
        mstAWREGION       => toslvAWREGION(s),
        mstAWVALID        => toslvAWVALID(s),
        mstAWREADY        => fromslvAWREADY(s),
        mstWDATA          => toslvWDATA(s),
        mstWSTRB          => toslvWSTRB(s),
        mstWLAST          => toslvWLAST(s),
        mstWVALID         => toslvWVALID(s),
        mstWREADY         => fromslvWREADY(s),
        mstBID            => fromslvBID(s),
        mstBRESP          => fromslvBRESP(s),
        mstBVALID         => fromslvBVALID(s),
        mstBREADY         => toslvBREADY(s),
        mstARREQ          => toslvARREQ(s),
        mstARID           => toslvARID(s),
        mstARADDR         => toslvARADDR(s),
        mstARLEN          => toslvARLEN(s),
        mstARSIZE         => toslvARSIZE(s),
        mstARBURST        => toslvARBURST(s),
        mstARLOCK         => toslvARLOCK(s),
        mstARCACHE        => toslvARCACHE(s),
        mstARPROT         => toslvARPROT(s),
        mstARQOS          => toslvARQOS(s),
        mstARREGION       => toslvARREGION(s),
        mstARVALID        => toslvARVALID(s),
        mstARREADY        => fromslvARREADY(s),
        mstRID            => fromslvRID(s),
        mstRDATA          => fromslvRDATA(s),
        mstRRESP          => fromslvRRESP(s),
        mstRLAST          => fromslvRLAST(s),
        mstRVALID         => fromslvRVALID(s),
        mstRREADY         => toslvRREADY(s),
        slv_AWID          => slv_AWID(s),
        slv_AWADDR        => slv_AWADDR(s),
        slv_AWLEN         => slv_AWLEN(s),
        slv_AWSIZE        => slv_AWSIZE(s),
        slv_AWBURST       => slv_AWBURST(s),
        slv_AWLOCK        => slv_AWLOCK(s),
        slv_AWCACHE       => slv_AWCACHE(s),
        slv_AWPROT        => slv_AWPROT(s),
        slv_AWQOS         => slv_AWQOS(s),
        slv_AWREGION      => slv_AWREGION(s),
        slv_AWVALID       => slv_AWVALID(s),
        slv_AWREADY       => slv_AWREADY(s),
        slv_WDATA         => slv_WDATA(s),
        slv_WSTRB         => slv_WSTRB(s),
        slv_WLAST         => slv_WLAST(s),
        slv_WVALID        => slv_WVALID(s),
        slv_WREADY        => slv_WREADY(s),
        slv_BID           => slv_BID(s),
        slv_BRESP         => slv_BRESP(s),
        slv_BVALID        => slv_BVALID(s),
        slv_BREADY        => slv_BREADY(s),
        slv_ARID          => slv_ARID(s),
        slv_ARADDR        => slv_ARADDR(s),
        slv_ARLEN         => slv_ARLEN(s),
        slv_ARSIZE        => slv_ARSIZE(s),
        slv_ARBURST       => slv_ARBURST(s),
        slv_ARLOCK        => slv_ARLOCK(s),
        slv_ARCACHE       => slv_ARCACHE(s),
        slv_ARPROT        => slv_ARPROT(s),
        slv_ARQOS         => slv_ARQOS(s),
        slv_ARREGION      => slv_ARREGION(s),
        slv_ARVALID       => slv_ARVALID(s),
        slv_ARREADY       => slv_ARREADY(s),
        slv_RID           => slv_RID(s),
        slv_RDATA         => slv_RDATA(s),
        slv_RRESP         => slv_RRESP(s),
        slv_RLAST         => slv_RLAST(s),
        slv_RVALID        => slv_RVALID(s),
        slv_RREADY        => slv_RREADY(s),
        can_switch_wr     => toslv_canswitch_wr(s),
        can_switch_rd     => toslv_canswitch_rd(s),
        granted_master_wr => fromslvgrant_wr(s),
        granted_master_rd => fromslvgrant_rd(s)
        );
  end generate;

end rtl;
