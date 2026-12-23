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
--              Procedures PERIPHERAL MSI Crossbar Wrapper                    --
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

-- Declare the AXI4 test configuration for component instantiation.
package peripheral_types_design_pkg is

  component peripheral_types_design is
    port (
      -- AXI4 clock, active-low reset and transfer signals.
      aclk     : in    std_logic;
      areset_n : in    std_logic;
      awid     : in    std_logic_vector(3 downto 0);
      awaddr   : in    std_logic_vector(31 downto 0);
      awlen    : in    std_logic_vector(7 downto 0);
      awsize   : in    std_logic_vector(2 downto 0);
      awburst  : in    std_logic_vector(1 downto 0);
      awlock   : in    std_logic;
      awcache  : in    std_logic_vector(3 downto 0);
      awprot   : in    std_logic_vector(2 downto 0);
      awqos    : in    std_logic_vector(3 downto 0);
      awregion : in    std_logic_vector(3 downto 0);
      awvalid  : in    std_logic;
      awready  : out   std_logic;
      wdata    : in    std_logic_vector(31 downto 0);
      wstrb    : in    std_logic_vector(3 downto 0);
      wlast    : in    std_logic;
      wvalid   : in    std_logic;
      wready   : out   std_logic;
      bid      : out   std_logic_vector(3 downto 0);
      bresp    : out   std_logic_vector(1 downto 0);
      bvalid   : out   std_logic;
      bready   : in    std_logic;
      arid     : in    std_logic_vector(3 downto 0);
      araddr   : in    std_logic_vector(31 downto 0);
      arlen    : in    std_logic_vector(7 downto 0);
      arsize   : in    std_logic_vector(2 downto 0);
      arburst  : in    std_logic_vector(1 downto 0);
      arlock   : in    std_logic;
      arcache  : in    std_logic_vector(3 downto 0);
      arprot   : in    std_logic_vector(2 downto 0);
      arqos    : in    std_logic_vector(3 downto 0);
      arregion : in    std_logic_vector(3 downto 0);
      arvalid  : in    std_logic;
      arready  : out   std_logic;
      rid      : out   std_logic_vector(3 downto 0);
      rdata    : out   std_logic_vector(31 downto 0);
      rresp    : out   std_logic_vector(1 downto 0);
      rlast    : out   std_logic;
      rvalid   : out   std_logic;
      rready   : in    std_logic
    );
  end component peripheral_types_design;

end package peripheral_types_design_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.vhdl_pkg.all;
  use work.peripheral_axi4_pkg.all;

-- Connect the AXI4 design to the testbench stimulus and response checks.

entity peripheral_types_design is
  port (
    -- AXI4 clock, active-low reset and transfer signals.
    aclk     : in    std_logic;
    areset_n : in    std_logic;
    awid     : in    std_logic_vector(3 downto 0);
    awaddr   : in    std_logic_vector(31 downto 0);
    awlen    : in    std_logic_vector(7 downto 0);
    awsize   : in    std_logic_vector(2 downto 0);
    awburst  : in    std_logic_vector(1 downto 0);
    awlock   : in    std_logic;
    awcache  : in    std_logic_vector(3 downto 0);
    awprot   : in    std_logic_vector(2 downto 0);
    awqos    : in    std_logic_vector(3 downto 0);
    awregion : in    std_logic_vector(3 downto 0);
    awvalid  : in    std_logic;
    awready  : out   std_logic;
    wdata    : in    std_logic_vector(31 downto 0);
    wstrb    : in    std_logic_vector(3 downto 0);
    wlast    : in    std_logic;
    wvalid   : in    std_logic;
    wready   : out   std_logic;
    bid      : out   std_logic_vector(3 downto 0);
    bresp    : out   std_logic_vector(1 downto 0);
    bvalid   : out   std_logic;
    bready   : in    std_logic;
    arid     : in    std_logic_vector(3 downto 0);
    araddr   : in    std_logic_vector(31 downto 0);
    arlen    : in    std_logic_vector(7 downto 0);
    arsize   : in    std_logic_vector(2 downto 0);
    arburst  : in    std_logic_vector(1 downto 0);
    arlock   : in    std_logic;
    arcache  : in    std_logic_vector(3 downto 0);
    arprot   : in    std_logic_vector(2 downto 0);
    arqos    : in    std_logic_vector(3 downto 0);
    arregion : in    std_logic_vector(3 downto 0);
    arvalid  : in    std_logic;
    arready  : out   std_logic;
    rid      : out   std_logic_vector(3 downto 0);
    rdata    : out   std_logic_vector(31 downto 0);
    rresp    : out   std_logic_vector(1 downto 0);
    rlast    : out   std_logic;
    rvalid   : out   std_logic;
    rready   : in    std_logic
  );
end entity peripheral_types_design;

-- Wire the AXI4 test configuration and return the design responses.

architecture rtl of peripheral_types_design is

  -- Configure the number of master and slave interfaces.
  constant MASTERS : integer := 2;
  constant SLAVES  : integer := 2;

  -- Master arbitration priorities and routing configuration.
  signal mst_priority : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal mst_awid     : std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
  signal mst_awaddr   : std_logic_matrix_t(MASTERS - 1 downto 0)(31 downto 0);
  signal mst_awlen    : std_logic_matrix_t(MASTERS - 1 downto 0)(7 downto 0);
  signal mst_awsize   : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal mst_awburst  : std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
  signal mst_awlock   : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_awcache  : std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
  signal mst_awprot   : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal mst_awqos    : std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
  signal mst_awregion : std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
  signal mst_awvalid  : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_awready  : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_wdata    : std_logic_matrix_t(MASTERS - 1 downto 0)(31 downto 0);
  signal mst_wstrb    : std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
  signal mst_wlast    : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_wvalid   : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_wready   : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_bid      : std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
  signal mst_bresp    : std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
  signal mst_bvalid   : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_bready   : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_arid     : std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
  signal mst_araddr   : std_logic_matrix_t(MASTERS - 1 downto 0)(31 downto 0);
  signal mst_arlen    : std_logic_matrix_t(MASTERS - 1 downto 0)(7 downto 0);
  signal mst_arsize   : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal mst_arburst  : std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
  signal mst_arlock   : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_arcache  : std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
  signal mst_arprot   : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal mst_arqos    : std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
  signal mst_arregion : std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
  signal mst_arvalid  : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_arready  : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_rid      : std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
  signal mst_rdata    : std_logic_matrix_t(MASTERS - 1 downto 0)(31 downto 0);
  signal mst_rresp    : std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
  signal mst_rlast    : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_rvalid   : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_rready   : std_logic_vector(MASTERS - 1 downto 0);

  -- Address windows for target selection.
  signal slv_addr_mask : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_addr_base : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_awid      : std_logic_matrix_t(SLAVES - 1 downto 0)(3 downto 0);
  signal slv_awaddr    : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_awlen     : std_logic_matrix_t(SLAVES - 1 downto 0)(7 downto 0);
  signal slv_awsize    : std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
  signal slv_awburst   : std_logic_matrix_t(SLAVES - 1 downto 0)(1 downto 0);
  signal slv_awlock    : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_awcache   : std_logic_matrix_t(SLAVES - 1 downto 0)(3 downto 0);
  signal slv_awprot    : std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
  signal slv_awqos     : std_logic_matrix_t(SLAVES - 1 downto 0)(3 downto 0);
  signal slv_awregion  : std_logic_matrix_t(SLAVES - 1 downto 0)(3 downto 0);
  signal slv_awvalid   : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_awready   : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_wdata     : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_wstrb     : std_logic_matrix_t(SLAVES - 1 downto 0)(3 downto 0);
  signal slv_wlast     : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_wvalid    : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_wready    : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_bid       : std_logic_matrix_t(SLAVES - 1 downto 0)(3 downto 0);
  signal slv_bresp     : std_logic_matrix_t(SLAVES - 1 downto 0)(1 downto 0);
  signal slv_bvalid    : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_bready    : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_arid      : std_logic_matrix_t(SLAVES - 1 downto 0)(3 downto 0);
  signal slv_araddr    : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_arlen     : std_logic_matrix_t(SLAVES - 1 downto 0)(7 downto 0);
  signal slv_arsize    : std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
  signal slv_arburst   : std_logic_matrix_t(SLAVES - 1 downto 0)(1 downto 0);
  signal slv_arlock    : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_arcache   : std_logic_matrix_t(SLAVES - 1 downto 0)(3 downto 0);
  signal slv_arprot    : std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
  signal slv_arqos     : std_logic_matrix_t(SLAVES - 1 downto 0)(3 downto 0);
  signal slv_arregion  : std_logic_matrix_t(SLAVES - 1 downto 0)(3 downto 0);
  signal slv_arvalid   : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_arready   : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_rid       : std_logic_matrix_t(SLAVES - 1 downto 0)(3 downto 0);
  signal slv_rdata     : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_rresp     : std_logic_matrix_t(SLAVES - 1 downto 0)(1 downto 0);
  signal slv_rlast     : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_rvalid    : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_rready    : std_logic_vector(SLAVES - 1 downto 0);

begin

  mst_priority(0) <= "111";
  mst_awid(0)     <= awid;
  mst_awaddr(0)   <= awaddr;
  mst_awlen(0)    <= awlen;
  mst_awsize(0)   <= awsize;
  mst_awburst(0)  <= awburst;
  mst_awlock(0)   <= awlock;
  mst_awcache(0)  <= awcache;
  mst_awprot(0)   <= awprot;
  mst_awqos(0)    <= awqos;
  mst_awregion(0) <= awregion;
  mst_awvalid(0)  <= awvalid;
  awready         <= mst_awready(0);
  mst_wdata(0)    <= wdata;
  mst_wstrb(0)    <= wstrb;
  mst_wlast(0)    <= wlast;
  mst_wvalid(0)   <= wvalid;
  wready          <= mst_wready(0);
  bid             <= mst_bid(0);
  bresp           <= mst_bresp(0);
  bvalid          <= mst_bvalid(0);
  mst_bready(0)   <= bready;
  mst_arid(0)     <= arid;
  mst_araddr(0)   <= araddr;
  mst_arlen(0)    <= arlen;
  mst_arsize(0)   <= arsize;
  mst_arburst(0)  <= arburst;
  mst_arlock(0)   <= arlock;
  mst_arcache(0)  <= arcache;
  mst_arprot(0)   <= arprot;
  mst_arqos(0)    <= arqos;
  mst_arregion(0) <= arregion;
  mst_arvalid(0)  <= arvalid;
  arready         <= mst_arready(0);
  rid             <= mst_rid(0);
  rdata           <= mst_rdata(0);
  rresp           <= mst_rresp(0);
  rlast           <= mst_rlast(0);
  rvalid          <= mst_rvalid(0);
  mst_rready(0)   <= rready;

  mst_priority(1) <= "001";

  -- Drive the second master interface.
  u_mst1 : entity work.peripheral_bfm_master_axi4
    generic map (PLEN => 32,
      XLEN            => 32,
      ID_WIDTH        => 4)
    port map (
      areset_n  => areset_n,
      aclk      => aclk,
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
      awid      => mst_awid(1),
      awaddr    => mst_awaddr(1),
      awlen     => mst_awlen(1),
      awsize    => mst_awsize(1),
      awburst   => mst_awburst(1),
      awlock    => mst_awlock(1),
      awcache   => mst_awcache(1),
      awprot    => mst_awprot(1),
      awqos     => mst_awqos(1),
      awregion  => mst_awregion(1),
      awvalid   => mst_awvalid(1),
      awready   => mst_awready(1),
      wdata     => mst_wdata(1),
      wstrb     => mst_wstrb(1),
      wlast     => mst_wlast(1),
      wvalid    => mst_wvalid(1),
      wready    => mst_wready(1),
      bid       => mst_bid(1),
      bresp     => mst_bresp(1),
      bvalid    => mst_bvalid(1),
      bready    => mst_bready(1),
      arid      => mst_arid(1),
      araddr    => mst_araddr(1),
      arlen     => mst_arlen(1),
      arsize    => mst_arsize(1),
      arburst   => mst_arburst(1),
      arlock    => mst_arlock(1),
      arcache   => mst_arcache(1),
      arprot    => mst_arprot(1),
      arqos     => mst_arqos(1),
      arregion  => mst_arregion(1),
      arvalid   => mst_arvalid(1),
      arready   => mst_arready(1),
      rid       => mst_rid(1),
      rdata     => mst_rdata(1),
      rresp     => mst_rresp(1),
      rlast     => mst_rlast(1),
      rvalid    => mst_rvalid(1),
      rready    => mst_rready(1)
    );

  slv_addr_base(0) <= x"00000000";
  slv_addr_mask(0) <= x"FFFFFC00";
  slv_addr_base(1) <= x"00000400";
  slv_addr_mask(1) <= x"FFFFFC00";

  -- Connect the AXI4 interfaces to the MSI core.
  u_msi_axi4 : entity work.peripheral_msi_interface_axi4
    generic map (PLEN => 32,
      XLEN            => 32,
      ID_WIDTH        => 4,
      MASTERS         => MASTERS,
      SLAVES          => SLAVES)
    port map (
      areset_n      => areset_n,
      aclk          => aclk,
      mst_priority  => mst_priority,
      mst_awid      => mst_awid,
      mst_awaddr    => mst_awaddr,
      mst_awlen     => mst_awlen,
      mst_awsize    => mst_awsize,
      mst_awburst   => mst_awburst,
      mst_awlock    => mst_awlock,
      mst_awcache   => mst_awcache,
      mst_awprot    => mst_awprot,
      mst_awqos     => mst_awqos,
      mst_awregion  => mst_awregion,
      mst_awvalid   => mst_awvalid,
      mst_awready   => mst_awready,
      mst_wdata     => mst_wdata,
      mst_wstrb     => mst_wstrb,
      mst_wlast     => mst_wlast,
      mst_wvalid    => mst_wvalid,
      mst_wready    => mst_wready,
      mst_bid       => mst_bid,
      mst_bresp     => mst_bresp,
      mst_bvalid    => mst_bvalid,
      mst_bready    => mst_bready,
      mst_arid      => mst_arid,
      mst_araddr    => mst_araddr,
      mst_arlen     => mst_arlen,
      mst_arsize    => mst_arsize,
      mst_arburst   => mst_arburst,
      mst_arlock    => mst_arlock,
      mst_arcache   => mst_arcache,
      mst_arprot    => mst_arprot,
      mst_arqos     => mst_arqos,
      mst_arregion  => mst_arregion,
      mst_arvalid   => mst_arvalid,
      mst_arready   => mst_arready,
      mst_rid       => mst_rid,
      mst_rdata     => mst_rdata,
      mst_rresp     => mst_rresp,
      mst_rlast     => mst_rlast,
      mst_rvalid    => mst_rvalid,
      mst_rready    => mst_rready,
      slv_addr_mask => slv_addr_mask,
      slv_addr_base => slv_addr_base,
      slv_awid      => slv_awid,
      slv_awaddr    => slv_awaddr,
      slv_awlen     => slv_awlen,
      slv_awsize    => slv_awsize,
      slv_awburst   => slv_awburst,
      slv_awlock    => slv_awlock,
      slv_awcache   => slv_awcache,
      slv_awprot    => slv_awprot,
      slv_awqos     => slv_awqos,
      slv_awregion  => slv_awregion,
      slv_awvalid   => slv_awvalid,
      slv_awready   => slv_awready,
      slv_wdata     => slv_wdata,
      slv_wstrb     => slv_wstrb,
      slv_wlast     => slv_wlast,
      slv_wvalid    => slv_wvalid,
      slv_wready    => slv_wready,
      slv_bid       => slv_bid,
      slv_bresp     => slv_bresp,
      slv_bvalid    => slv_bvalid,
      slv_bready    => slv_bready,
      slv_arid      => slv_arid,
      slv_araddr    => slv_araddr,
      slv_arlen     => slv_arlen,
      slv_arsize    => slv_arsize,
      slv_arburst   => slv_arburst,
      slv_arlock    => slv_arlock,
      slv_arcache   => slv_arcache,
      slv_arprot    => slv_arprot,
      slv_arqos     => slv_arqos,
      slv_arregion  => slv_arregion,
      slv_arvalid   => slv_arvalid,
      slv_arready   => slv_arready,
      slv_rid       => slv_rid,
      slv_rdata     => slv_rdata,
      slv_rresp     => slv_rresp,
      slv_rlast     => slv_rlast,
      slv_rvalid    => slv_rvalid,
      slv_rready    => slv_rready
    );

  -- Connect the first target memory.
  u_slv0 : entity work.peripheral_bfm_slave_axi4
    generic map (PLEN => 32,
      XLEN            => 32,
      ID_WIDTH        => 4,
      MEM_DEPTH       => 256)
    port map (
      areset_n => areset_n,
      aclk     => aclk,
      awid     => slv_awid(0),
      awaddr   => slv_awaddr(0),
      awlen    => slv_awlen(0),
      awsize   => slv_awsize(0),
      awburst  => slv_awburst(0),
      awlock   => slv_awlock(0),
      awcache  => slv_awcache(0),
      awprot   => slv_awprot(0),
      awqos    => slv_awqos(0),
      awregion => slv_awregion(0),
      awvalid  => slv_awvalid(0),
      awready  => slv_awready(0),
      wdata    => slv_wdata(0),
      wstrb    => slv_wstrb(0),
      wlast    => slv_wlast(0),
      wvalid   => slv_wvalid(0),
      wready   => slv_wready(0),
      bid      => slv_bid(0),
      bresp    => slv_bresp(0),
      bvalid   => slv_bvalid(0),
      bready   => slv_bready(0),
      arid     => slv_arid(0),
      araddr   => slv_araddr(0),
      arlen    => slv_arlen(0),
      arsize   => slv_arsize(0),
      arburst  => slv_arburst(0),
      arlock   => slv_arlock(0),
      arcache  => slv_arcache(0),
      arprot   => slv_arprot(0),
      arqos    => slv_arqos(0),
      arregion => slv_arregion(0),
      arvalid  => slv_arvalid(0),
      arready  => slv_arready(0),
      rid      => slv_rid(0),
      rdata    => slv_rdata(0),
      rresp    => slv_rresp(0),
      rlast    => slv_rlast(0),
      rvalid   => slv_rvalid(0),
      rready   => slv_rready(0)
    );

  -- Connect the second target memory.
  u_slv1 : entity work.peripheral_bfm_slave_axi4
    generic map (PLEN => 32,
      XLEN            => 32,
      ID_WIDTH        => 4,
      MEM_DEPTH       => 256)
    port map (
      areset_n => areset_n,
      aclk     => aclk,
      awid     => slv_awid(1),
      awaddr   => slv_awaddr(1),
      awlen    => slv_awlen(1),
      awsize   => slv_awsize(1),
      awburst  => slv_awburst(1),
      awlock   => slv_awlock(1),
      awcache  => slv_awcache(1),
      awprot   => slv_awprot(1),
      awqos    => slv_awqos(1),
      awregion => slv_awregion(1),
      awvalid  => slv_awvalid(1),
      awready  => slv_awready(1),
      wdata    => slv_wdata(1),
      wstrb    => slv_wstrb(1),
      wlast    => slv_wlast(1),
      wvalid   => slv_wvalid(1),
      wready   => slv_wready(1),
      bid      => slv_bid(1),
      bresp    => slv_bresp(1),
      bvalid   => slv_bvalid(1),
      bready   => slv_bready(1),
      arid     => slv_arid(1),
      araddr   => slv_araddr(1),
      arlen    => slv_arlen(1),
      arsize   => slv_arsize(1),
      arburst  => slv_arburst(1),
      arlock   => slv_arlock(1),
      arcache  => slv_arcache(1),
      arprot   => slv_arprot(1),
      arqos    => slv_arqos(1),
      arregion => slv_arregion(1),
      arvalid  => slv_arvalid(1),
      arready  => slv_arready(1),
      rid      => slv_rid(1),
      rdata    => slv_rdata(1),
      rresp    => slv_rresp(1),
      rlast    => slv_rlast(1),
      rvalid   => slv_rvalid(1),
      rready   => slv_rready(1)
    );

end architecture rtl;
