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
--              MPSoC-MSI Verification                                        --
--              Osvvm PERIPHERAL MSI Crossbar Wrapper                         --
--              AMBA4 AXI4 Bus Interface                                      --
--                                                                            --
--------------------------------------------------------------------------------
-- Copyright (c) 2022-2025 by the author(s)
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

package peripheral_osvvm_design_pkg is
  component peripheral_osvvm_design is
    port (
    ACLK     : in  std_logic;
    ARESETn  : in  std_logic;
    AWID     : in  std_logic_vector(3 downto 0);
    AWADDR   : in  std_logic_vector(31 downto 0);
    AWLEN    : in  std_logic_vector(7 downto 0);
    AWSIZE   : in  std_logic_vector(2 downto 0);
    AWBURST  : in  std_logic_vector(1 downto 0);
    AWLOCK   : in  std_logic;
    AWCACHE  : in  std_logic_vector(3 downto 0);
    AWPROT   : in  std_logic_vector(2 downto 0);
    AWQOS    : in  std_logic_vector(3 downto 0);
    AWREGION : in  std_logic_vector(3 downto 0);
    AWVALID  : in  std_logic;
    AWREADY  : out std_logic;
    WDATA    : in  std_logic_vector(31 downto 0);
    WSTRB    : in  std_logic_vector(3 downto 0);
    WLAST    : in  std_logic;
    WVALID   : in  std_logic;
    WREADY   : out std_logic;
    BID      : out std_logic_vector(3 downto 0);
    BRESP    : out std_logic_vector(1 downto 0);
    BVALID   : out std_logic;
    BREADY   : in  std_logic;
    ARID     : in  std_logic_vector(3 downto 0);
    ARADDR   : in  std_logic_vector(31 downto 0);
    ARLEN    : in  std_logic_vector(7 downto 0);
    ARSIZE   : in  std_logic_vector(2 downto 0);
    ARBURST  : in  std_logic_vector(1 downto 0);
    ARLOCK   : in  std_logic;
    ARCACHE  : in  std_logic_vector(3 downto 0);
    ARPROT   : in  std_logic_vector(2 downto 0);
    ARQOS    : in  std_logic_vector(3 downto 0);
    ARREGION : in  std_logic_vector(3 downto 0);
    ARVALID  : in  std_logic;
    ARREADY  : out std_logic;
    RID      : out std_logic_vector(3 downto 0);
    RDATA    : out std_logic_vector(31 downto 0);
    RRESP    : out std_logic_vector(1 downto 0);
    RLAST    : out std_logic;
    RVALID   : out std_logic;
    RREADY   : in  std_logic
    );
  end component peripheral_osvvm_design;
end package peripheral_osvvm_design_pkg;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.vhdl_pkg.all;
use work.peripheral_axi4_pkg.all;

entity peripheral_osvvm_design is
  port (
    ACLK     : in  std_logic;
    ARESETn  : in  std_logic;
    AWID     : in  std_logic_vector(3 downto 0);
    AWADDR   : in  std_logic_vector(31 downto 0);
    AWLEN    : in  std_logic_vector(7 downto 0);
    AWSIZE   : in  std_logic_vector(2 downto 0);
    AWBURST  : in  std_logic_vector(1 downto 0);
    AWLOCK   : in  std_logic;
    AWCACHE  : in  std_logic_vector(3 downto 0);
    AWPROT   : in  std_logic_vector(2 downto 0);
    AWQOS    : in  std_logic_vector(3 downto 0);
    AWREGION : in  std_logic_vector(3 downto 0);
    AWVALID  : in  std_logic;
    AWREADY  : out std_logic;
    WDATA    : in  std_logic_vector(31 downto 0);
    WSTRB    : in  std_logic_vector(3 downto 0);
    WLAST    : in  std_logic;
    WVALID   : in  std_logic;
    WREADY   : out std_logic;
    BID      : out std_logic_vector(3 downto 0);
    BRESP    : out std_logic_vector(1 downto 0);
    BVALID   : out std_logic;
    BREADY   : in  std_logic;
    ARID     : in  std_logic_vector(3 downto 0);
    ARADDR   : in  std_logic_vector(31 downto 0);
    ARLEN    : in  std_logic_vector(7 downto 0);
    ARSIZE   : in  std_logic_vector(2 downto 0);
    ARBURST  : in  std_logic_vector(1 downto 0);
    ARLOCK   : in  std_logic;
    ARCACHE  : in  std_logic_vector(3 downto 0);
    ARPROT   : in  std_logic_vector(2 downto 0);
    ARQOS    : in  std_logic_vector(3 downto 0);
    ARREGION : in  std_logic_vector(3 downto 0);
    ARVALID  : in  std_logic;
    ARREADY  : out std_logic;
    RID      : out std_logic_vector(3 downto 0);
    RDATA    : out std_logic_vector(31 downto 0);
    RRESP    : out std_logic_vector(1 downto 0);
    RLAST    : out std_logic;
    RVALID   : out std_logic;
    RREADY   : in  std_logic
  );
end entity peripheral_osvvm_design;

architecture rtl of peripheral_osvvm_design is
  constant MASTERS : integer := 2;
  constant SLAVES  : integer := 2;

  signal mst_priority  : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
  signal mst_AWID      : std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
  signal mst_AWADDR    : std_logic_matrix(MASTERS-1 downto 0)(31 downto 0);
  signal mst_AWLEN     : std_logic_matrix(MASTERS-1 downto 0)(7 downto 0);
  signal mst_AWSIZE    : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
  signal mst_AWBURST   : std_logic_matrix(MASTERS-1 downto 0)(1 downto 0);
  signal mst_AWLOCK    : std_logic_vector(MASTERS-1 downto 0);
  signal mst_AWCACHE   : std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
  signal mst_AWPROT    : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
  signal mst_AWQOS     : std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
  signal mst_AWREGION  : std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
  signal mst_AWVALID   : std_logic_vector(MASTERS-1 downto 0);
  signal mst_AWREADY   : std_logic_vector(MASTERS-1 downto 0);
  signal mst_WDATA     : std_logic_matrix(MASTERS-1 downto 0)(31 downto 0);
  signal mst_WSTRB     : std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
  signal mst_WLAST     : std_logic_vector(MASTERS-1 downto 0);
  signal mst_WVALID    : std_logic_vector(MASTERS-1 downto 0);
  signal mst_WREADY    : std_logic_vector(MASTERS-1 downto 0);
  signal mst_BID       : std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
  signal mst_BRESP     : std_logic_matrix(MASTERS-1 downto 0)(1 downto 0);
  signal mst_BVALID    : std_logic_vector(MASTERS-1 downto 0);
  signal mst_BREADY    : std_logic_vector(MASTERS-1 downto 0);
  signal mst_ARID      : std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
  signal mst_ARADDR    : std_logic_matrix(MASTERS-1 downto 0)(31 downto 0);
  signal mst_ARLEN     : std_logic_matrix(MASTERS-1 downto 0)(7 downto 0);
  signal mst_ARSIZE    : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
  signal mst_ARBURST   : std_logic_matrix(MASTERS-1 downto 0)(1 downto 0);
  signal mst_ARLOCK    : std_logic_vector(MASTERS-1 downto 0);
  signal mst_ARCACHE   : std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
  signal mst_ARPROT    : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
  signal mst_ARQOS     : std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
  signal mst_ARREGION  : std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
  signal mst_ARVALID   : std_logic_vector(MASTERS-1 downto 0);
  signal mst_ARREADY   : std_logic_vector(MASTERS-1 downto 0);
  signal mst_RID       : std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
  signal mst_RDATA     : std_logic_matrix(MASTERS-1 downto 0)(31 downto 0);
  signal mst_RRESP     : std_logic_matrix(MASTERS-1 downto 0)(1 downto 0);
  signal mst_RLAST     : std_logic_vector(MASTERS-1 downto 0);
  signal mst_RVALID    : std_logic_vector(MASTERS-1 downto 0);
  signal mst_RREADY    : std_logic_vector(MASTERS-1 downto 0);

  signal slv_addr_mask : std_logic_matrix(SLAVES-1 downto 0)(31 downto 0);
  signal slv_addr_base : std_logic_matrix(SLAVES-1 downto 0)(31 downto 0);
  signal slv_AWID      : std_logic_matrix(SLAVES-1 downto 0)(3 downto 0);
  signal slv_AWADDR    : std_logic_matrix(SLAVES-1 downto 0)(31 downto 0);
  signal slv_AWLEN     : std_logic_matrix(SLAVES-1 downto 0)(7 downto 0);
  signal slv_AWSIZE    : std_logic_matrix(SLAVES-1 downto 0)(2 downto 0);
  signal slv_AWBURST   : std_logic_matrix(SLAVES-1 downto 0)(1 downto 0);
  signal slv_AWLOCK    : std_logic_vector(SLAVES-1 downto 0);
  signal slv_AWCACHE   : std_logic_matrix(SLAVES-1 downto 0)(3 downto 0);
  signal slv_AWPROT    : std_logic_matrix(SLAVES-1 downto 0)(2 downto 0);
  signal slv_AWQOS     : std_logic_matrix(SLAVES-1 downto 0)(3 downto 0);
  signal slv_AWREGION  : std_logic_matrix(SLAVES-1 downto 0)(3 downto 0);
  signal slv_AWVALID   : std_logic_vector(SLAVES-1 downto 0);
  signal slv_AWREADY   : std_logic_vector(SLAVES-1 downto 0);
  signal slv_WDATA     : std_logic_matrix(SLAVES-1 downto 0)(31 downto 0);
  signal slv_WSTRB     : std_logic_matrix(SLAVES-1 downto 0)(3 downto 0);
  signal slv_WLAST     : std_logic_vector(SLAVES-1 downto 0);
  signal slv_WVALID    : std_logic_vector(SLAVES-1 downto 0);
  signal slv_WREADY    : std_logic_vector(SLAVES-1 downto 0);
  signal slv_BID       : std_logic_matrix(SLAVES-1 downto 0)(3 downto 0);
  signal slv_BRESP     : std_logic_matrix(SLAVES-1 downto 0)(1 downto 0);
  signal slv_BVALID    : std_logic_vector(SLAVES-1 downto 0);
  signal slv_BREADY    : std_logic_vector(SLAVES-1 downto 0);
  signal slv_ARID      : std_logic_matrix(SLAVES-1 downto 0)(3 downto 0);
  signal slv_ARADDR    : std_logic_matrix(SLAVES-1 downto 0)(31 downto 0);
  signal slv_ARLEN     : std_logic_matrix(SLAVES-1 downto 0)(7 downto 0);
  signal slv_ARSIZE    : std_logic_matrix(SLAVES-1 downto 0)(2 downto 0);
  signal slv_ARBURST   : std_logic_matrix(SLAVES-1 downto 0)(1 downto 0);
  signal slv_ARLOCK    : std_logic_vector(SLAVES-1 downto 0);
  signal slv_ARCACHE   : std_logic_matrix(SLAVES-1 downto 0)(3 downto 0);
  signal slv_ARPROT    : std_logic_matrix(SLAVES-1 downto 0)(2 downto 0);
  signal slv_ARQOS     : std_logic_matrix(SLAVES-1 downto 0)(3 downto 0);
  signal slv_ARREGION  : std_logic_matrix(SLAVES-1 downto 0)(3 downto 0);
  signal slv_ARVALID   : std_logic_vector(SLAVES-1 downto 0);
  signal slv_ARREADY   : std_logic_vector(SLAVES-1 downto 0);
  signal slv_RID       : std_logic_matrix(SLAVES-1 downto 0)(3 downto 0);
  signal slv_RDATA     : std_logic_matrix(SLAVES-1 downto 0)(31 downto 0);
  signal slv_RRESP     : std_logic_matrix(SLAVES-1 downto 0)(1 downto 0);
  signal slv_RLAST     : std_logic_vector(SLAVES-1 downto 0);
  signal slv_RVALID    : std_logic_vector(SLAVES-1 downto 0);
  signal slv_RREADY    : std_logic_vector(SLAVES-1 downto 0);
begin
  mst_priority(0) <= "111";
  mst_AWID(0)     <= AWID;
  mst_AWADDR(0)   <= AWADDR;
  mst_AWLEN(0)    <= AWLEN;
  mst_AWSIZE(0)   <= AWSIZE;
  mst_AWBURST(0)  <= AWBURST;
  mst_AWLOCK(0)   <= AWLOCK;
  mst_AWCACHE(0)  <= AWCACHE;
  mst_AWPROT(0)   <= AWPROT;
  mst_AWQOS(0)    <= AWQOS;
  mst_AWREGION(0) <= AWREGION;
  mst_AWVALID(0)  <= AWVALID;
  AWREADY         <= mst_AWREADY(0);
  mst_WDATA(0)    <= WDATA;
  mst_WSTRB(0)    <= WSTRB;
  mst_WLAST(0)    <= WLAST;
  mst_WVALID(0)   <= WVALID;
  WREADY          <= mst_WREADY(0);
  BID             <= mst_BID(0);
  BRESP           <= mst_BRESP(0);
  BVALID          <= mst_BVALID(0);
  mst_BREADY(0)   <= BREADY;
  mst_ARID(0)     <= ARID;
  mst_ARADDR(0)   <= ARADDR;
  mst_ARLEN(0)    <= ARLEN;
  mst_ARSIZE(0)   <= ARSIZE;
  mst_ARBURST(0)  <= ARBURST;
  mst_ARLOCK(0)   <= ARLOCK;
  mst_ARCACHE(0)  <= ARCACHE;
  mst_ARPROT(0)   <= ARPROT;
  mst_ARQOS(0)    <= ARQOS;
  mst_ARREGION(0) <= ARREGION;
  mst_ARVALID(0)  <= ARVALID;
  ARREADY         <= mst_ARREADY(0);
  RID             <= mst_RID(0);
  RDATA           <= mst_RDATA(0);
  RRESP           <= mst_RRESP(0);
  RLAST           <= mst_RLAST(0);
  RVALID          <= mst_RVALID(0);
  mst_RREADY(0)   <= RREADY;

  mst_priority(1) <= "001";

  u_mst1 : entity work.peripheral_bfm_master_axi4
    generic map (PLEN => 32, XLEN => 32, ID_WIDTH => 4)
    port map (
      ARESETn   => ARESETn,
      ACLK      => ACLK,
      req_valid => '0',
      req_write => '0',
      req_id    => (others => '0'),
      req_addr  => (others => '0'),
      req_wdata => (others => '0'),
      req_strb  => (others => '0'),
      req_ready => open,
      rsp_valid => open,
      rsp_rdata => open,
      rsp_resp  => open,
      AWID      => mst_AWID(1),
      AWADDR    => mst_AWADDR(1),
      AWLEN     => mst_AWLEN(1),
      AWSIZE    => mst_AWSIZE(1),
      AWBURST   => mst_AWBURST(1),
      AWLOCK    => mst_AWLOCK(1),
      AWCACHE   => mst_AWCACHE(1),
      AWPROT    => mst_AWPROT(1),
      AWQOS     => mst_AWQOS(1),
      AWREGION  => mst_AWREGION(1),
      AWVALID   => mst_AWVALID(1),
      AWREADY   => mst_AWREADY(1),
      WDATA     => mst_WDATA(1),
      WSTRB     => mst_WSTRB(1),
      WLAST     => mst_WLAST(1),
      WVALID    => mst_WVALID(1),
      WREADY    => mst_WREADY(1),
      BID       => mst_BID(1),
      BRESP     => mst_BRESP(1),
      BVALID    => mst_BVALID(1),
      BREADY    => mst_BREADY(1),
      ARID      => mst_ARID(1),
      ARADDR    => mst_ARADDR(1),
      ARLEN     => mst_ARLEN(1),
      ARSIZE    => mst_ARSIZE(1),
      ARBURST   => mst_ARBURST(1),
      ARLOCK    => mst_ARLOCK(1),
      ARCACHE   => mst_ARCACHE(1),
      ARPROT    => mst_ARPROT(1),
      ARQOS     => mst_ARQOS(1),
      ARREGION  => mst_ARREGION(1),
      ARVALID   => mst_ARVALID(1),
      ARREADY   => mst_ARREADY(1),
      RID       => mst_RID(1),
      RDATA     => mst_RDATA(1),
      RRESP     => mst_RRESP(1),
      RLAST     => mst_RLAST(1),
      RVALID    => mst_RVALID(1),
      RREADY    => mst_RREADY(1)
    );

  slv_addr_base(0) <= x"00000000";
  slv_addr_mask(0) <= x"FFFFFC00";
  slv_addr_base(1) <= x"00000400";
  slv_addr_mask(1) <= x"FFFFFC00";

  u_msi_axi4 : entity work.peripheral_msi_interface_axi4
    generic map (PLEN => 32, XLEN => 32, ID_WIDTH => 4, MASTERS => MASTERS, SLAVES => SLAVES)
    port map (
      ARESETn       => ARESETn,
      ACLK          => ACLK,
      mst_priority  => mst_priority,
      mst_AWID      => mst_AWID,
      mst_AWADDR    => mst_AWADDR,
      mst_AWLEN     => mst_AWLEN,
      mst_AWSIZE    => mst_AWSIZE,
      mst_AWBURST   => mst_AWBURST,
      mst_AWLOCK    => mst_AWLOCK,
      mst_AWCACHE   => mst_AWCACHE,
      mst_AWPROT    => mst_AWPROT,
      mst_AWQOS     => mst_AWQOS,
      mst_AWREGION  => mst_AWREGION,
      mst_AWVALID   => mst_AWVALID,
      mst_AWREADY   => mst_AWREADY,
      mst_WDATA     => mst_WDATA,
      mst_WSTRB     => mst_WSTRB,
      mst_WLAST     => mst_WLAST,
      mst_WVALID    => mst_WVALID,
      mst_WREADY    => mst_WREADY,
      mst_BID       => mst_BID,
      mst_BRESP     => mst_BRESP,
      mst_BVALID    => mst_BVALID,
      mst_BREADY    => mst_BREADY,
      mst_ARID      => mst_ARID,
      mst_ARADDR    => mst_ARADDR,
      mst_ARLEN     => mst_ARLEN,
      mst_ARSIZE    => mst_ARSIZE,
      mst_ARBURST   => mst_ARBURST,
      mst_ARLOCK    => mst_ARLOCK,
      mst_ARCACHE   => mst_ARCACHE,
      mst_ARPROT    => mst_ARPROT,
      mst_ARQOS     => mst_ARQOS,
      mst_ARREGION  => mst_ARREGION,
      mst_ARVALID   => mst_ARVALID,
      mst_ARREADY   => mst_ARREADY,
      mst_RID       => mst_RID,
      mst_RDATA     => mst_RDATA,
      mst_RRESP     => mst_RRESP,
      mst_RLAST     => mst_RLAST,
      mst_RVALID    => mst_RVALID,
      mst_RREADY    => mst_RREADY,
      slv_addr_mask => slv_addr_mask,
      slv_addr_base => slv_addr_base,
      slv_AWID      => slv_AWID,
      slv_AWADDR    => slv_AWADDR,
      slv_AWLEN     => slv_AWLEN,
      slv_AWSIZE    => slv_AWSIZE,
      slv_AWBURST   => slv_AWBURST,
      slv_AWLOCK    => slv_AWLOCK,
      slv_AWCACHE   => slv_AWCACHE,
      slv_AWPROT    => slv_AWPROT,
      slv_AWQOS     => slv_AWQOS,
      slv_AWREGION  => slv_AWREGION,
      slv_AWVALID   => slv_AWVALID,
      slv_AWREADY   => slv_AWREADY,
      slv_WDATA     => slv_WDATA,
      slv_WSTRB     => slv_WSTRB,
      slv_WLAST     => slv_WLAST,
      slv_WVALID    => slv_WVALID,
      slv_WREADY    => slv_WREADY,
      slv_BID       => slv_BID,
      slv_BRESP     => slv_BRESP,
      slv_BVALID    => slv_BVALID,
      slv_BREADY    => slv_BREADY,
      slv_ARID      => slv_ARID,
      slv_ARADDR    => slv_ARADDR,
      slv_ARLEN     => slv_ARLEN,
      slv_ARSIZE    => slv_ARSIZE,
      slv_ARBURST   => slv_ARBURST,
      slv_ARLOCK    => slv_ARLOCK,
      slv_ARCACHE   => slv_ARCACHE,
      slv_ARPROT    => slv_ARPROT,
      slv_ARQOS     => slv_ARQOS,
      slv_ARREGION  => slv_ARREGION,
      slv_ARVALID   => slv_ARVALID,
      slv_ARREADY   => slv_ARREADY,
      slv_RID       => slv_RID,
      slv_RDATA     => slv_RDATA,
      slv_RRESP     => slv_RRESP,
      slv_RLAST     => slv_RLAST,
      slv_RVALID    => slv_RVALID,
      slv_RREADY    => slv_RREADY
    );

  u_slv0 : entity work.peripheral_bfm_slave_axi4
    generic map (PLEN => 32, XLEN => 32, ID_WIDTH => 4, MEM_DEPTH => 256)
    port map (
      ARESETn  => ARESETn,
      ACLK     => ACLK,
      AWID     => slv_AWID(0),
      AWADDR   => slv_AWADDR(0),
      AWLEN    => slv_AWLEN(0),
      AWSIZE   => slv_AWSIZE(0),
      AWBURST  => slv_AWBURST(0),
      AWLOCK   => slv_AWLOCK(0),
      AWCACHE  => slv_AWCACHE(0),
      AWPROT   => slv_AWPROT(0),
      AWQOS    => slv_AWQOS(0),
      AWREGION => slv_AWREGION(0),
      AWVALID  => slv_AWVALID(0),
      AWREADY  => slv_AWREADY(0),
      WDATA    => slv_WDATA(0),
      WSTRB    => slv_WSTRB(0),
      WLAST    => slv_WLAST(0),
      WVALID   => slv_WVALID(0),
      WREADY   => slv_WREADY(0),
      BID      => slv_BID(0),
      BRESP    => slv_BRESP(0),
      BVALID   => slv_BVALID(0),
      BREADY   => slv_BREADY(0),
      ARID     => slv_ARID(0),
      ARADDR   => slv_ARADDR(0),
      ARLEN    => slv_ARLEN(0),
      ARSIZE   => slv_ARSIZE(0),
      ARBURST  => slv_ARBURST(0),
      ARLOCK   => slv_ARLOCK(0),
      ARCACHE  => slv_ARCACHE(0),
      ARPROT   => slv_ARPROT(0),
      ARQOS    => slv_ARQOS(0),
      ARREGION => slv_ARREGION(0),
      ARVALID  => slv_ARVALID(0),
      ARREADY  => slv_ARREADY(0),
      RID      => slv_RID(0),
      RDATA    => slv_RDATA(0),
      RRESP    => slv_RRESP(0),
      RLAST    => slv_RLAST(0),
      RVALID   => slv_RVALID(0),
      RREADY   => slv_RREADY(0)
    );

  u_slv1 : entity work.peripheral_bfm_slave_axi4
    generic map (PLEN => 32, XLEN => 32, ID_WIDTH => 4, MEM_DEPTH => 256)
    port map (
      ARESETn  => ARESETn,
      ACLK     => ACLK,
      AWID     => slv_AWID(1),
      AWADDR   => slv_AWADDR(1),
      AWLEN    => slv_AWLEN(1),
      AWSIZE   => slv_AWSIZE(1),
      AWBURST  => slv_AWBURST(1),
      AWLOCK   => slv_AWLOCK(1),
      AWCACHE  => slv_AWCACHE(1),
      AWPROT   => slv_AWPROT(1),
      AWQOS    => slv_AWQOS(1),
      AWREGION => slv_AWREGION(1),
      AWVALID  => slv_AWVALID(1),
      AWREADY  => slv_AWREADY(1),
      WDATA    => slv_WDATA(1),
      WSTRB    => slv_WSTRB(1),
      WLAST    => slv_WLAST(1),
      WVALID   => slv_WVALID(1),
      WREADY   => slv_WREADY(1),
      BID      => slv_BID(1),
      BRESP    => slv_BRESP(1),
      BVALID   => slv_BVALID(1),
      BREADY   => slv_BREADY(1),
      ARID     => slv_ARID(1),
      ARADDR   => slv_ARADDR(1),
      ARLEN    => slv_ARLEN(1),
      ARSIZE   => slv_ARSIZE(1),
      ARBURST  => slv_ARBURST(1),
      ARLOCK   => slv_ARLOCK(1),
      ARCACHE  => slv_ARCACHE(1),
      ARPROT   => slv_ARPROT(1),
      ARQOS    => slv_ARQOS(1),
      ARREGION => slv_ARREGION(1),
      ARVALID  => slv_ARVALID(1),
      ARREADY  => slv_ARREADY(1),
      RID      => slv_RID(1),
      RDATA    => slv_RDATA(1),
      RRESP    => slv_RRESP(1),
      RLAST    => slv_RLAST(1),
      RVALID   => slv_RVALID(1),
      RREADY   => slv_RREADY(1)
    );
end architecture rtl;
