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

-- Route AXI4 transfers between the configured masters and slaves.

entity peripheral_msi_interface_axi4 is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN     : integer := 64;
    XLEN     : integer := 64;
    ID_WIDTH : integer := 4;
    MASTERS  : integer := 5;
    SLAVES   : integer := 5
  );
  port (
    -- Common signals
    areset_n : in    std_logic;
    aclk     : in    std_logic;

    -- Master Ports; AXI4 masters connect to these
    mst_priority : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);

    -- Write Address Channel (Masters)
    mst_awid     : in    std_logic_matrix_t(MASTERS - 1 downto 0)(ID_WIDTH - 1 downto 0);
    mst_awaddr   : in    std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
    mst_awlen    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(7 downto 0);
    mst_awsize   : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_awburst  : in    std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
    mst_awlock   : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_awcache  : in    std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
    mst_awprot   : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_awqos    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
    mst_awregion : in    std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
    mst_awvalid  : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_awready  : out   std_logic_vector(MASTERS - 1 downto 0);

    -- Write Data Channel (Masters)
    mst_wdata  : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
    mst_wstrb  : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN / 8 - 1 downto 0);
    mst_wlast  : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_wvalid : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_wready : out   std_logic_vector(MASTERS - 1 downto 0);

    -- Write Response Channel (Masters)
    mst_bid    : out   std_logic_matrix_t(MASTERS - 1 downto 0)(ID_WIDTH - 1 downto 0);
    mst_bresp  : out   std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
    mst_bvalid : out   std_logic_vector(MASTERS - 1 downto 0);
    mst_bready : in    std_logic_vector(MASTERS - 1 downto 0);

    -- Read Address Channel (Masters)
    mst_arid     : in    std_logic_matrix_t(MASTERS - 1 downto 0)(ID_WIDTH - 1 downto 0);
    mst_araddr   : in    std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
    mst_arlen    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(7 downto 0);
    mst_arsize   : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_arburst  : in    std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
    mst_arlock   : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_arcache  : in    std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
    mst_arprot   : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_arqos    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
    mst_arregion : in    std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
    mst_arvalid  : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_arready  : out   std_logic_vector(MASTERS - 1 downto 0);

    -- Read Data Channel (Masters)
    mst_rid    : out   std_logic_matrix_t(MASTERS - 1 downto 0)(ID_WIDTH - 1 downto 0);
    mst_rdata  : out   std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
    mst_rresp  : out   std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
    mst_rlast  : out   std_logic_vector(MASTERS - 1 downto 0);
    mst_rvalid : out   std_logic_vector(MASTERS - 1 downto 0);
    mst_rready : in    std_logic_vector(MASTERS - 1 downto 0);

    -- Slave Ports; AXI4 slaves connect to these
    slv_addr_mask : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_addr_base : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);

    -- Write Address Channel (Slaves)
    slv_awid     : out   std_logic_matrix_t(SLAVES - 1 downto 0)(ID_WIDTH - 1 downto 0);
    slv_awaddr   : out   std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_awlen    : out   std_logic_matrix_t(SLAVES - 1 downto 0)(7 downto 0);
    slv_awsize   : out   std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
    slv_awburst  : out   std_logic_matrix_t(SLAVES - 1 downto 0)(1 downto 0);
    slv_awlock   : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_awcache  : out   std_logic_matrix_t(SLAVES - 1 downto 0)(3 downto 0);
    slv_awprot   : out   std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
    slv_awqos    : out   std_logic_matrix_t(SLAVES - 1 downto 0)(3 downto 0);
    slv_awregion : out   std_logic_matrix_t(SLAVES - 1 downto 0)(3 downto 0);
    slv_awvalid  : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_awready  : in    std_logic_vector(SLAVES - 1 downto 0);

    -- Write Data Channel (Slaves)
    slv_wdata  : out   std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
    slv_wstrb  : out   std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN / 8 - 1 downto 0);
    slv_wlast  : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_wvalid : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_wready : in    std_logic_vector(SLAVES - 1 downto 0);

    -- Write Response Channel (Slaves)
    slv_bid    : in    std_logic_matrix_t(SLAVES - 1 downto 0)(ID_WIDTH - 1 downto 0);
    slv_bresp  : in    std_logic_matrix_t(SLAVES - 1 downto 0)(1 downto 0);
    slv_bvalid : in    std_logic_vector(SLAVES - 1 downto 0);
    slv_bready : out   std_logic_vector(SLAVES - 1 downto 0);

    -- Read Address Channel (Slaves)
    slv_arid     : out   std_logic_matrix_t(SLAVES - 1 downto 0)(ID_WIDTH - 1 downto 0);
    slv_araddr   : out   std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_arlen    : out   std_logic_matrix_t(SLAVES - 1 downto 0)(7 downto 0);
    slv_arsize   : out   std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
    slv_arburst  : out   std_logic_matrix_t(SLAVES - 1 downto 0)(1 downto 0);
    slv_arlock   : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_arcache  : out   std_logic_matrix_t(SLAVES - 1 downto 0)(3 downto 0);
    slv_arprot   : out   std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
    slv_arqos    : out   std_logic_matrix_t(SLAVES - 1 downto 0)(3 downto 0);
    slv_arregion : out   std_logic_matrix_t(SLAVES - 1 downto 0)(3 downto 0);
    slv_arvalid  : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_arready  : in    std_logic_vector(SLAVES - 1 downto 0);

    -- Read Data Channel (Slaves)
    slv_rid    : in    std_logic_matrix_t(SLAVES - 1 downto 0)(ID_WIDTH - 1 downto 0);
    slv_rdata  : in    std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
    slv_rresp  : in    std_logic_matrix_t(SLAVES - 1 downto 0)(1 downto 0);
    slv_rlast  : in    std_logic_vector(SLAVES - 1 downto 0);
    slv_rvalid : in    std_logic_vector(SLAVES - 1 downto 0);
    slv_rready : out   std_logic_vector(SLAVES - 1 downto 0)
  );
end entity peripheral_msi_interface_axi4;

-- Connect the master and slave port arrays through the crossbar.

architecture rtl of peripheral_msi_interface_axi4 is

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  component peripheral_msi_master_port_axi4
    generic (
      -- Address and data widths for the attached bus interfaces.
      PLEN     : integer := 64;
      XLEN     : integer := 64;
      ID_WIDTH : integer := 4;
      MASTERS  : integer := 5;
      SLAVES   : integer := 5
    );
    port (
      -- AXI4 clock, active-low reset and transfer signals.
      areset_n          : in    std_logic;
      aclk              : in    std_logic;
      mst_priority      : in    std_logic_vector(2 downto 0);
      mst_awid          : in    std_logic_vector(ID_WIDTH - 1 downto 0);
      mst_awaddr        : in    std_logic_vector(PLEN - 1 downto 0);
      mst_awlen         : in    std_logic_vector(7 downto 0);
      mst_awsize        : in    std_logic_vector(2 downto 0);
      mst_awburst       : in    std_logic_vector(1 downto 0);
      mst_awlock        : in    std_logic;
      mst_awcache       : in    std_logic_vector(3 downto 0);
      mst_awprot        : in    std_logic_vector(2 downto 0);
      mst_awqos         : in    std_logic_vector(3 downto 0);
      mst_awregion      : in    std_logic_vector(3 downto 0);
      mst_awvalid       : in    std_logic;
      mst_awready       : out   std_logic;
      mst_wdata         : in    std_logic_vector(XLEN - 1 downto 0);
      mst_wstrb         : in    std_logic_vector(XLEN / 8 - 1 downto 0);
      mst_wlast         : in    std_logic;
      mst_wvalid        : in    std_logic;
      mst_wready        : out   std_logic;
      mst_bid           : out   std_logic_vector(ID_WIDTH - 1 downto 0);
      mst_bresp         : out   std_logic_vector(1 downto 0);
      mst_bvalid        : out   std_logic;
      mst_bready        : in    std_logic;
      mst_arid          : in    std_logic_vector(ID_WIDTH - 1 downto 0);
      mst_araddr        : in    std_logic_vector(PLEN - 1 downto 0);
      mst_arlen         : in    std_logic_vector(7 downto 0);
      mst_arsize        : in    std_logic_vector(2 downto 0);
      mst_arburst       : in    std_logic_vector(1 downto 0);
      mst_arlock        : in    std_logic;
      mst_arcache       : in    std_logic_vector(3 downto 0);
      mst_arprot        : in    std_logic_vector(2 downto 0);
      mst_arqos         : in    std_logic_vector(3 downto 0);
      mst_arregion      : in    std_logic_vector(3 downto 0);
      mst_arvalid       : in    std_logic;
      mst_arready       : out   std_logic;
      mst_rid           : out   std_logic_vector(ID_WIDTH - 1 downto 0);
      mst_rdata         : out   std_logic_vector(XLEN - 1 downto 0);
      mst_rresp         : out   std_logic_vector(1 downto 0);
      mst_rlast         : out   std_logic;
      mst_rvalid        : out   std_logic;
      mst_rready        : in    std_logic;
      slv_addr_mask     : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
      slv_addr_base     : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
      slv_priority      : out   std_logic_vector(2 downto 0);
      slv_awreq         : out   std_logic_vector(SLAVES - 1 downto 0);
      slv_awid          : out   std_logic_vector(ID_WIDTH - 1 downto 0);
      slv_awaddr        : out   std_logic_vector(PLEN - 1 downto 0);
      slv_awlen         : out   std_logic_vector(7 downto 0);
      slv_awsize        : out   std_logic_vector(2 downto 0);
      slv_awburst       : out   std_logic_vector(1 downto 0);
      slv_awlock        : out   std_logic;
      slv_awcache       : out   std_logic_vector(3 downto 0);
      slv_awprot        : out   std_logic_vector(2 downto 0);
      slv_awqos         : out   std_logic_vector(3 downto 0);
      slv_awregion      : out   std_logic_vector(3 downto 0);
      slv_awvalid       : out   std_logic;
      slv_awready       : in    std_logic_vector(SLAVES - 1 downto 0);
      slv_wdata         : out   std_logic_vector(XLEN - 1 downto 0);
      slv_wstrb         : out   std_logic_vector(XLEN / 8 - 1 downto 0);
      slv_wlast         : out   std_logic;
      slv_wvalid        : out   std_logic;
      slv_wready        : in    std_logic_vector(SLAVES - 1 downto 0);
      slv_bid           : in    std_logic_matrix_t(SLAVES - 1 downto 0)(ID_WIDTH - 1 downto 0);
      slv_bresp         : in    std_logic_matrix_t(SLAVES - 1 downto 0)(1 downto 0);
      slv_bvalid        : in    std_logic_vector(SLAVES - 1 downto 0);
      slv_bready        : out   std_logic;
      slv_arreq         : out   std_logic_vector(SLAVES - 1 downto 0);
      slv_arid          : out   std_logic_vector(ID_WIDTH - 1 downto 0);
      slv_araddr        : out   std_logic_vector(PLEN - 1 downto 0);
      slv_arlen         : out   std_logic_vector(7 downto 0);
      slv_arsize        : out   std_logic_vector(2 downto 0);
      slv_arburst       : out   std_logic_vector(1 downto 0);
      slv_arlock        : out   std_logic;
      slv_arcache       : out   std_logic_vector(3 downto 0);
      slv_arprot        : out   std_logic_vector(2 downto 0);
      slv_arqos         : out   std_logic_vector(3 downto 0);
      slv_arregion      : out   std_logic_vector(3 downto 0);
      slv_arvalid       : out   std_logic;
      slv_arready       : in    std_logic_vector(SLAVES - 1 downto 0);
      slv_rid           : in    std_logic_matrix_t(SLAVES - 1 downto 0)(ID_WIDTH - 1 downto 0);
      slv_rdata         : in    std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
      slv_rresp         : in    std_logic_matrix_t(SLAVES - 1 downto 0)(1 downto 0);
      slv_rlast         : in    std_logic_vector(SLAVES - 1 downto 0);
      slv_rvalid        : in    std_logic_vector(SLAVES - 1 downto 0);
      slv_rready        : out   std_logic;
      can_switch_wr     : out   std_logic;
      can_switch_rd     : out   std_logic;
      master_granted_wr : in    std_logic_vector(SLAVES - 1 downto 0);
      master_granted_rd : in    std_logic_vector(SLAVES - 1 downto 0)
    );
  end component peripheral_msi_master_port_axi4;

  component peripheral_msi_slave_port_axi4
    generic (
      -- Address and data widths for the attached bus interfaces.
      PLEN     : integer := 64;
      XLEN     : integer := 64;
      ID_WIDTH : integer := 4;
      MASTERS  : integer := 5;
      SLAVES   : integer := 5
    );
    port (
      -- AXI4 clock, active-low reset and transfer signals.
      areset_n          : in    std_logic;
      aclk              : in    std_logic;
      mst_priority      : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
      mst_awreq         : in    std_logic_vector(MASTERS - 1 downto 0);
      mst_awid          : in    std_logic_matrix_t(MASTERS - 1 downto 0)(ID_WIDTH - 1 downto 0);
      mst_awaddr        : in    std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
      mst_awlen         : in    std_logic_matrix_t(MASTERS - 1 downto 0)(7 downto 0);
      mst_awsize        : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
      mst_awburst       : in    std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
      mst_awlock        : in    std_logic_vector(MASTERS - 1 downto 0);
      mst_awcache       : in    std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
      mst_awprot        : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
      mst_awqos         : in    std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
      mst_awregion      : in    std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
      mst_awvalid       : in    std_logic_vector(MASTERS - 1 downto 0);
      mst_awready       : out   std_logic;
      mst_wdata         : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
      mst_wstrb         : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN / 8 - 1 downto 0);
      mst_wlast         : in    std_logic_vector(MASTERS - 1 downto 0);
      mst_wvalid        : in    std_logic_vector(MASTERS - 1 downto 0);
      mst_wready        : out   std_logic;
      mst_bid           : out   std_logic_vector(ID_WIDTH - 1 downto 0);
      mst_bresp         : out   std_logic_vector(1 downto 0);
      mst_bvalid        : out   std_logic;
      mst_bready        : in    std_logic_vector(MASTERS - 1 downto 0);
      mst_arreq         : in    std_logic_vector(MASTERS - 1 downto 0);
      mst_arid          : in    std_logic_matrix_t(MASTERS - 1 downto 0)(ID_WIDTH - 1 downto 0);
      mst_araddr        : in    std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
      mst_arlen         : in    std_logic_matrix_t(MASTERS - 1 downto 0)(7 downto 0);
      mst_arsize        : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
      mst_arburst       : in    std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
      mst_arlock        : in    std_logic_vector(MASTERS - 1 downto 0);
      mst_arcache       : in    std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
      mst_arprot        : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
      mst_arqos         : in    std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
      mst_arregion      : in    std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
      mst_arvalid       : in    std_logic_vector(MASTERS - 1 downto 0);
      mst_arready       : out   std_logic;
      mst_rid           : out   std_logic_vector(ID_WIDTH - 1 downto 0);
      mst_rdata         : out   std_logic_vector(XLEN - 1 downto 0);
      mst_rresp         : out   std_logic_vector(1 downto 0);
      mst_rlast         : out   std_logic;
      mst_rvalid        : out   std_logic;
      mst_rready        : in    std_logic_vector(MASTERS - 1 downto 0);
      slv_awid          : out   std_logic_vector(ID_WIDTH - 1 downto 0);
      slv_awaddr        : out   std_logic_vector(PLEN - 1 downto 0);
      slv_awlen         : out   std_logic_vector(7 downto 0);
      slv_awsize        : out   std_logic_vector(2 downto 0);
      slv_awburst       : out   std_logic_vector(1 downto 0);
      slv_awlock        : out   std_logic;
      slv_awcache       : out   std_logic_vector(3 downto 0);
      slv_awprot        : out   std_logic_vector(2 downto 0);
      slv_awqos         : out   std_logic_vector(3 downto 0);
      slv_awregion      : out   std_logic_vector(3 downto 0);
      slv_awvalid       : out   std_logic;
      slv_awready       : in    std_logic;
      slv_wdata         : out   std_logic_vector(XLEN - 1 downto 0);
      slv_wstrb         : out   std_logic_vector(XLEN / 8 - 1 downto 0);
      slv_wlast         : out   std_logic;
      slv_wvalid        : out   std_logic;
      slv_wready        : in    std_logic;
      slv_bid           : in    std_logic_vector(ID_WIDTH - 1 downto 0);
      slv_bresp         : in    std_logic_vector(1 downto 0);
      slv_bvalid        : in    std_logic;
      slv_bready        : out   std_logic;
      slv_arid          : out   std_logic_vector(ID_WIDTH - 1 downto 0);
      slv_araddr        : out   std_logic_vector(PLEN - 1 downto 0);
      slv_arlen         : out   std_logic_vector(7 downto 0);
      slv_arsize        : out   std_logic_vector(2 downto 0);
      slv_arburst       : out   std_logic_vector(1 downto 0);
      slv_arlock        : out   std_logic;
      slv_arcache       : out   std_logic_vector(3 downto 0);
      slv_arprot        : out   std_logic_vector(2 downto 0);
      slv_arqos         : out   std_logic_vector(3 downto 0);
      slv_arregion      : out   std_logic_vector(3 downto 0);
      slv_arvalid       : out   std_logic;
      slv_arready       : in    std_logic;
      slv_rid           : in    std_logic_vector(ID_WIDTH - 1 downto 0);
      slv_rdata         : in    std_logic_vector(XLEN - 1 downto 0);
      slv_rresp         : in    std_logic_vector(1 downto 0);
      slv_rlast         : in    std_logic;
      slv_rvalid        : in    std_logic;
      slv_rready        : out   std_logic;
      can_switch_wr     : in    std_logic_vector(MASTERS - 1 downto 0);
      can_switch_rd     : in    std_logic_vector(MASTERS - 1 downto 0);
      granted_master_wr : out   std_logic_vector(MASTERS - 1 downto 0);
      granted_master_rd : out   std_logic_vector(MASTERS - 1 downto 0)
    );
  end component peripheral_msi_slave_port_axi4;

  ------------------------------------------------------------------------------
  -- Internal signals
  ------------------------------------------------------------------------------

  -- Collect signals from the master ports.
  signal from_mst_priority : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal from_mst_awreq    : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);
  signal from_mst_awid     : std_logic_matrix_t(MASTERS - 1 downto 0)(ID_WIDTH - 1 downto 0);
  signal from_mst_awaddr   : std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
  signal from_mst_awlen    : std_logic_matrix_t(MASTERS - 1 downto 0)(7 downto 0);
  signal from_mst_awsize   : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal from_mst_awburst  : std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
  signal from_mst_awlock   : std_logic_vector(MASTERS - 1 downto 0);
  signal from_mst_awcache  : std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
  signal from_mst_awprot   : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal from_mst_awqos    : std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
  signal from_mst_awregion : std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
  signal from_mst_awvalid  : std_logic_vector(MASTERS - 1 downto 0);
  signal to_mst_awready    : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);

  -- Collect signals from the master ports.
  signal from_mst_wdata  : std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
  signal from_mst_wstrb  : std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN / 8 - 1 downto 0);
  signal from_mst_wlast  : std_logic_vector(MASTERS - 1 downto 0);
  signal from_mst_wvalid : std_logic_vector(MASTERS - 1 downto 0);
  signal to_mst_wready   : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);

  -- Route signals to the master ports.
  signal to_mst_bid      : std_logic_3array_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0)(ID_WIDTH - 1 downto 0);
  signal to_mst_bresp    : std_logic_3array_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0)(1 downto 0);
  signal to_mst_bvalid   : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);
  signal from_mst_bready : std_logic_vector(MASTERS - 1 downto 0);

  -- Collect signals from the master ports.
  signal from_mst_arreq    : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);
  signal from_mst_arid     : std_logic_matrix_t(MASTERS - 1 downto 0)(ID_WIDTH - 1 downto 0);
  signal from_mst_araddr   : std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
  signal from_mst_arlen    : std_logic_matrix_t(MASTERS - 1 downto 0)(7 downto 0);
  signal from_mst_arsize   : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal from_mst_arburst  : std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
  signal from_mst_arlock   : std_logic_vector(MASTERS - 1 downto 0);
  signal from_mst_arcache  : std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
  signal from_mst_arprot   : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal from_mst_arqos    : std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
  signal from_mst_arregion : std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
  signal from_mst_arvalid  : std_logic_vector(MASTERS - 1 downto 0);
  signal to_mst_arready    : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);

  -- Route signals to the master ports.
  signal to_mst_rid      : std_logic_3array_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0)(ID_WIDTH - 1 downto 0);
  signal to_mst_rdata    : std_logic_3array_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
  signal to_mst_rresp    : std_logic_3array_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0)(1 downto 0);
  signal to_mst_rlast    : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);
  signal to_mst_rvalid   : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);
  signal from_mst_rready : std_logic_vector(MASTERS - 1 downto 0);

  -- Collect signals from the master ports.
  signal from_mst_can_switch_wr : std_logic_vector(MASTERS - 1 downto 0);
  signal from_mst_can_switch_rd : std_logic_vector(MASTERS - 1 downto 0);
  signal to_mst_grant_wr        : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);
  signal to_mst_grant_rd        : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);

  -- Route signals to the slave ports.
  signal to_slv_priority  : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(2 downto 0);
  signal to_slv_awreq     : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal to_slv_awid      : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(ID_WIDTH - 1 downto 0);
  signal to_slv_awaddr    : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
  signal to_slv_awlen     : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(7 downto 0);
  signal to_slv_awsize    : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(2 downto 0);
  signal to_slv_awburst   : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(1 downto 0);
  signal to_slv_awlock    : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal to_slv_awcache   : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(3 downto 0);
  signal to_slv_awprot    : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(2 downto 0);
  signal to_slv_awqos     : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(3 downto 0);
  signal to_slv_awregion  : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(3 downto 0);
  signal to_slv_awvalid   : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal from_slv_awready : std_logic_vector(SLAVES - 1 downto 0);

  -- Route signals to the slave ports.
  signal to_slv_wdata    : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
  signal to_slv_wstrb    : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(XLEN / 8 - 1 downto 0);
  signal to_slv_wlast    : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal to_slv_wvalid   : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal from_slv_wready : std_logic_vector(SLAVES - 1 downto 0);

  -- Collect signals from the slave ports.
  signal from_slv_bid    : std_logic_matrix_t(SLAVES - 1 downto 0)(ID_WIDTH - 1 downto 0);
  signal from_slv_bresp  : std_logic_matrix_t(SLAVES - 1 downto 0)(1 downto 0);
  signal from_slv_bvalid : std_logic_vector(SLAVES - 1 downto 0);
  signal to_slv_bready   : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);

  -- Route signals to the slave ports.
  signal to_slv_arreq     : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal to_slv_arid      : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(ID_WIDTH - 1 downto 0);
  signal to_slv_araddr    : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
  signal to_slv_arlen     : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(7 downto 0);
  signal to_slv_arsize    : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(2 downto 0);
  signal to_slv_arburst   : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(1 downto 0);
  signal to_slv_arlock    : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal to_slv_arcache   : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(3 downto 0);
  signal to_slv_arprot    : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(2 downto 0);
  signal to_slv_arqos     : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(3 downto 0);
  signal to_slv_arregion  : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(3 downto 0);
  signal to_slv_arvalid   : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal from_slv_arready : std_logic_vector(SLAVES - 1 downto 0);

  -- Collect signals from the slave ports.
  signal from_slv_rid    : std_logic_matrix_t(SLAVES - 1 downto 0)(ID_WIDTH - 1 downto 0);
  signal from_slv_rdata  : std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
  signal from_slv_rresp  : std_logic_matrix_t(SLAVES - 1 downto 0)(1 downto 0);
  signal from_slv_rlast  : std_logic_vector(SLAVES - 1 downto 0);
  signal from_slv_rvalid : std_logic_vector(SLAVES - 1 downto 0);
  signal to_slv_rready   : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);

  -- Route signals to the slave ports.
  signal to_slv_can_switch_wr : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal to_slv_can_switch_rd : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal from_slv_grant_wr    : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal from_slv_grant_rd    : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  -- Provide a request path for every master.

  gen_master_ports : for master_index in 0 to MASTERS - 1 generate
    -- Decode one master request stream.
    u_master_port : peripheral_msi_master_port_axi4
      generic map (
        PLEN     => PLEN,
        XLEN     => XLEN,
        ID_WIDTH => ID_WIDTH,
        MASTERS  => MASTERS,
        SLAVES   => SLAVES
      )
      port map (
        areset_n          => areset_n,
        aclk              => aclk,
        mst_priority      => mst_priority(master_index),
        mst_awid          => mst_awid(master_index),
        mst_awaddr        => mst_awaddr(master_index),
        mst_awlen         => mst_awlen(master_index),
        mst_awsize        => mst_awsize(master_index),
        mst_awburst       => mst_awburst(master_index),
        mst_awlock        => mst_awlock(master_index),
        mst_awcache       => mst_awcache(master_index),
        mst_awprot        => mst_awprot(master_index),
        mst_awqos         => mst_awqos(master_index),
        mst_awregion      => mst_awregion(master_index),
        mst_awvalid       => mst_awvalid(master_index),
        mst_awready       => mst_awready(master_index),
        mst_wdata         => mst_wdata(master_index),
        mst_wstrb         => mst_wstrb(master_index),
        mst_wlast         => mst_wlast(master_index),
        mst_wvalid        => mst_wvalid(master_index),
        mst_wready        => mst_wready(master_index),
        mst_bid           => mst_bid(master_index),
        mst_bresp         => mst_bresp(master_index),
        mst_bvalid        => mst_bvalid(master_index),
        mst_bready        => mst_bready(master_index),
        mst_arid          => mst_arid(master_index),
        mst_araddr        => mst_araddr(master_index),
        mst_arlen         => mst_arlen(master_index),
        mst_arsize        => mst_arsize(master_index),
        mst_arburst       => mst_arburst(master_index),
        mst_arlock        => mst_arlock(master_index),
        mst_arcache       => mst_arcache(master_index),
        mst_arprot        => mst_arprot(master_index),
        mst_arqos         => mst_arqos(master_index),
        mst_arregion      => mst_arregion(master_index),
        mst_arvalid       => mst_arvalid(master_index),
        mst_arready       => mst_arready(master_index),
        mst_rid           => mst_rid(master_index),
        mst_rdata         => mst_rdata(master_index),
        mst_rresp         => mst_rresp(master_index),
        mst_rlast         => mst_rlast(master_index),
        mst_rvalid        => mst_rvalid(master_index),
        mst_rready        => mst_rready(master_index),
        slv_addr_mask     => slv_addr_mask,
        slv_addr_base     => slv_addr_base,
        slv_priority      => from_mst_priority(master_index),
        slv_awreq         => from_mst_awreq(master_index),
        slv_awid          => from_mst_awid(master_index),
        slv_awaddr        => from_mst_awaddr(master_index),
        slv_awlen         => from_mst_awlen(master_index),
        slv_awsize        => from_mst_awsize(master_index),
        slv_awburst       => from_mst_awburst(master_index),
        slv_awlock        => from_mst_awlock(master_index),
        slv_awcache       => from_mst_awcache(master_index),
        slv_awprot        => from_mst_awprot(master_index),
        slv_awqos         => from_mst_awqos(master_index),
        slv_awregion      => from_mst_awregion(master_index),
        slv_awvalid       => from_mst_awvalid(master_index),
        slv_awready       => to_mst_awready(master_index),
        slv_wdata         => from_mst_wdata(master_index),
        slv_wstrb         => from_mst_wstrb(master_index),
        slv_wlast         => from_mst_wlast(master_index),
        slv_wvalid        => from_mst_wvalid(master_index),
        slv_wready        => to_mst_wready(master_index),
        slv_bid           => to_mst_bid(master_index),
        slv_bresp         => to_mst_bresp(master_index),
        slv_bvalid        => to_mst_bvalid(master_index),
        slv_bready        => from_mst_bready(master_index),
        slv_arreq         => from_mst_arreq(master_index),
        slv_arid          => from_mst_arid(master_index),
        slv_araddr        => from_mst_araddr(master_index),
        slv_arlen         => from_mst_arlen(master_index),
        slv_arsize        => from_mst_arsize(master_index),
        slv_arburst       => from_mst_arburst(master_index),
        slv_arlock        => from_mst_arlock(master_index),
        slv_arcache       => from_mst_arcache(master_index),
        slv_arprot        => from_mst_arprot(master_index),
        slv_arqos         => from_mst_arqos(master_index),
        slv_arregion      => from_mst_arregion(master_index),
        slv_arvalid       => from_mst_arvalid(master_index),
        slv_arready       => to_mst_arready(master_index),
        slv_rid           => to_mst_rid(master_index),
        slv_rdata         => to_mst_rdata(master_index),
        slv_rresp         => to_mst_rresp(master_index),
        slv_rlast         => to_mst_rlast(master_index),
        slv_rvalid        => to_mst_rvalid(master_index),
        slv_rready        => from_mst_rready(master_index),
        can_switch_wr     => from_mst_can_switch_wr(master_index),
        can_switch_rd     => from_mst_can_switch_rd(master_index),
        master_granted_wr => to_mst_grant_wr(master_index),
        master_granted_rd => to_mst_grant_rd(master_index)
      );

  end generate gen_master_ports;

  -- Crossbar wire mangling: Master --> Slave

  gen_slave_requests : for slave_index in 0 to SLAVES - 1 generate
    -- Collect the request from each master for this target.

    gen_request_sources : for master_index in 0 to MASTERS - 1 generate
      to_slv_priority(slave_index)(master_index)      <= from_mst_priority(master_index);
      to_slv_awreq(slave_index)(master_index)         <= from_mst_awreq(master_index)(slave_index);
      to_slv_awid(slave_index)(master_index)          <= from_mst_awid(master_index);
      to_slv_awaddr(slave_index)(master_index)        <= from_mst_awaddr(master_index);
      to_slv_awlen(slave_index)(master_index)         <= from_mst_awlen(master_index);
      to_slv_awsize(slave_index)(master_index)        <= from_mst_awsize(master_index);
      to_slv_awburst(slave_index)(master_index)       <= from_mst_awburst(master_index);
      to_slv_awlock(slave_index)(master_index)        <= from_mst_awlock(master_index);
      to_slv_awcache(slave_index)(master_index)       <= from_mst_awcache(master_index);
      to_slv_awprot(slave_index)(master_index)        <= from_mst_awprot(master_index);
      to_slv_awqos(slave_index)(master_index)         <= from_mst_awqos(master_index);
      to_slv_awregion(slave_index)(master_index)      <= from_mst_awregion(master_index);
      to_slv_awvalid(slave_index)(master_index)       <= from_mst_awvalid(master_index) and from_mst_awreq(master_index)(slave_index);
      to_slv_wdata(slave_index)(master_index)         <= from_mst_wdata(master_index);
      to_slv_wstrb(slave_index)(master_index)         <= from_mst_wstrb(master_index);
      to_slv_wlast(slave_index)(master_index)         <= from_mst_wlast(master_index);
      to_slv_wvalid(slave_index)(master_index)        <= from_mst_wvalid(master_index) and from_mst_awreq(master_index)(slave_index);
      to_slv_bready(slave_index)(master_index)        <= from_mst_bready(master_index) and from_mst_awreq(master_index)(slave_index);
      to_slv_arreq(slave_index)(master_index)         <= from_mst_arreq(master_index)(slave_index);
      to_slv_arid(slave_index)(master_index)          <= from_mst_arid(master_index);
      to_slv_araddr(slave_index)(master_index)        <= from_mst_araddr(master_index);
      to_slv_arlen(slave_index)(master_index)         <= from_mst_arlen(master_index);
      to_slv_arsize(slave_index)(master_index)        <= from_mst_arsize(master_index);
      to_slv_arburst(slave_index)(master_index)       <= from_mst_arburst(master_index);
      to_slv_arlock(slave_index)(master_index)        <= from_mst_arlock(master_index);
      to_slv_arcache(slave_index)(master_index)       <= from_mst_arcache(master_index);
      to_slv_arprot(slave_index)(master_index)        <= from_mst_arprot(master_index);
      to_slv_arqos(slave_index)(master_index)         <= from_mst_arqos(master_index);
      to_slv_arregion(slave_index)(master_index)      <= from_mst_arregion(master_index);
      to_slv_arvalid(slave_index)(master_index)       <= from_mst_arvalid(master_index) and from_mst_arreq(master_index)(slave_index);
      to_slv_rready(slave_index)(master_index)        <= from_mst_rready(master_index) and from_mst_arreq(master_index)(slave_index);
      to_slv_can_switch_wr(slave_index)(master_index) <= from_mst_can_switch_wr(master_index) or not from_mst_awreq(master_index)(slave_index);
      to_slv_can_switch_rd(slave_index)(master_index) <= from_mst_can_switch_rd(master_index) or not from_mst_arreq(master_index)(slave_index);
    end generate gen_request_sources;

  end generate gen_slave_requests;

  -- Crossbar wire mangling: Slave --> Master

  gen_master_responses : for master_index in 0 to MASTERS - 1 generate
    -- Route each target response back to this master.

    gen_response_sources : for slave_index in 0 to SLAVES - 1 generate
      to_mst_grant_wr(master_index)(slave_index) <= from_slv_grant_wr(slave_index)(master_index);
      to_mst_grant_rd(master_index)(slave_index) <= from_slv_grant_rd(slave_index)(master_index);
      to_mst_awready(master_index)(slave_index)  <= from_slv_awready(slave_index);
      to_mst_wready(master_index)(slave_index)   <= from_slv_wready(slave_index);
      to_mst_bid(master_index)(slave_index)      <= from_slv_bid(slave_index);
      to_mst_bresp(master_index)(slave_index)    <= from_slv_bresp(slave_index);
      to_mst_bvalid(master_index)(slave_index)   <= from_slv_bvalid(slave_index);
      to_mst_arready(master_index)(slave_index)  <= from_slv_arready(slave_index);
      to_mst_rid(master_index)(slave_index)      <= from_slv_rid(slave_index);
      to_mst_rdata(master_index)(slave_index)    <= from_slv_rdata(slave_index);
      to_mst_rresp(master_index)(slave_index)    <= from_slv_rresp(slave_index);
      to_mst_rlast(master_index)(slave_index)    <= from_slv_rlast(slave_index);
      to_mst_rvalid(master_index)(slave_index)   <= from_slv_rvalid(slave_index);
    end generate gen_response_sources;

  end generate gen_master_responses;

  -- Provide an arbitration path for every slave.

  gen_slave_ports : for slave_index in 0 to SLAVES - 1 generate
    -- Arbitrate requests for one target.
    u_slave_port : peripheral_msi_slave_port_axi4
      generic map (
        PLEN     => PLEN,
        XLEN     => XLEN,
        ID_WIDTH => ID_WIDTH,
        MASTERS  => MASTERS,
        SLAVES   => SLAVES
      )
      port map (
        areset_n          => areset_n,
        aclk              => aclk,
        mst_priority      => to_slv_priority(slave_index),
        mst_awreq         => to_slv_awreq(slave_index),
        mst_awid          => to_slv_awid(slave_index),
        mst_awaddr        => to_slv_awaddr(slave_index),
        mst_awlen         => to_slv_awlen(slave_index),
        mst_awsize        => to_slv_awsize(slave_index),
        mst_awburst       => to_slv_awburst(slave_index),
        mst_awlock        => to_slv_awlock(slave_index),
        mst_awcache       => to_slv_awcache(slave_index),
        mst_awprot        => to_slv_awprot(slave_index),
        mst_awqos         => to_slv_awqos(slave_index),
        mst_awregion      => to_slv_awregion(slave_index),
        mst_awvalid       => to_slv_awvalid(slave_index),
        mst_awready       => from_slv_awready(slave_index),
        mst_wdata         => to_slv_wdata(slave_index),
        mst_wstrb         => to_slv_wstrb(slave_index),
        mst_wlast         => to_slv_wlast(slave_index),
        mst_wvalid        => to_slv_wvalid(slave_index),
        mst_wready        => from_slv_wready(slave_index),
        mst_bid           => from_slv_bid(slave_index),
        mst_bresp         => from_slv_bresp(slave_index),
        mst_bvalid        => from_slv_bvalid(slave_index),
        mst_bready        => to_slv_bready(slave_index),
        mst_arreq         => to_slv_arreq(slave_index),
        mst_arid          => to_slv_arid(slave_index),
        mst_araddr        => to_slv_araddr(slave_index),
        mst_arlen         => to_slv_arlen(slave_index),
        mst_arsize        => to_slv_arsize(slave_index),
        mst_arburst       => to_slv_arburst(slave_index),
        mst_arlock        => to_slv_arlock(slave_index),
        mst_arcache       => to_slv_arcache(slave_index),
        mst_arprot        => to_slv_arprot(slave_index),
        mst_arqos         => to_slv_arqos(slave_index),
        mst_arregion      => to_slv_arregion(slave_index),
        mst_arvalid       => to_slv_arvalid(slave_index),
        mst_arready       => from_slv_arready(slave_index),
        mst_rid           => from_slv_rid(slave_index),
        mst_rdata         => from_slv_rdata(slave_index),
        mst_rresp         => from_slv_rresp(slave_index),
        mst_rlast         => from_slv_rlast(slave_index),
        mst_rvalid        => from_slv_rvalid(slave_index),
        mst_rready        => to_slv_rready(slave_index),
        slv_awid          => slv_awid(slave_index),
        slv_awaddr        => slv_awaddr(slave_index),
        slv_awlen         => slv_awlen(slave_index),
        slv_awsize        => slv_awsize(slave_index),
        slv_awburst       => slv_awburst(slave_index),
        slv_awlock        => slv_awlock(slave_index),
        slv_awcache       => slv_awcache(slave_index),
        slv_awprot        => slv_awprot(slave_index),
        slv_awqos         => slv_awqos(slave_index),
        slv_awregion      => slv_awregion(slave_index),
        slv_awvalid       => slv_awvalid(slave_index),
        slv_awready       => slv_awready(slave_index),
        slv_wdata         => slv_wdata(slave_index),
        slv_wstrb         => slv_wstrb(slave_index),
        slv_wlast         => slv_wlast(slave_index),
        slv_wvalid        => slv_wvalid(slave_index),
        slv_wready        => slv_wready(slave_index),
        slv_bid           => slv_bid(slave_index),
        slv_bresp         => slv_bresp(slave_index),
        slv_bvalid        => slv_bvalid(slave_index),
        slv_bready        => slv_bready(slave_index),
        slv_arid          => slv_arid(slave_index),
        slv_araddr        => slv_araddr(slave_index),
        slv_arlen         => slv_arlen(slave_index),
        slv_arsize        => slv_arsize(slave_index),
        slv_arburst       => slv_arburst(slave_index),
        slv_arlock        => slv_arlock(slave_index),
        slv_arcache       => slv_arcache(slave_index),
        slv_arprot        => slv_arprot(slave_index),
        slv_arqos         => slv_arqos(slave_index),
        slv_arregion      => slv_arregion(slave_index),
        slv_arvalid       => slv_arvalid(slave_index),
        slv_arready       => slv_arready(slave_index),
        slv_rid           => slv_rid(slave_index),
        slv_rdata         => slv_rdata(slave_index),
        slv_rresp         => slv_rresp(slave_index),
        slv_rlast         => slv_rlast(slave_index),
        slv_rvalid        => slv_rvalid(slave_index),
        slv_rready        => slv_rready(slave_index),
        can_switch_wr     => to_slv_can_switch_wr(slave_index),
        can_switch_rd     => to_slv_can_switch_rd(slave_index),
        granted_master_wr => from_slv_grant_wr(slave_index),
        granted_master_rd => from_slv_grant_rd(slave_index)
      );

  end generate gen_slave_ports;

end architecture rtl;
