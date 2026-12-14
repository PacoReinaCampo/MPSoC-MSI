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
--              Types PERIPHERAL MSI Crossbar Wrapper                         --
--              AMBA4 AHB-Lite Bus Interface                                  --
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
use work.peripheral_ahb4_pkg.all;

package peripheral_types_design_pkg is
  component peripheral_types_design is
    port (
    HCLK      : in  std_logic;
    HRESETn   : in  std_logic;
    HSEL      : in  std_logic;
    HADDR     : in  std_logic_vector(31 downto 0);
    HWDATA    : in  std_logic_vector(31 downto 0);
    HRDATA    : out std_logic_vector(31 downto 0);
    HWRITE    : in  std_logic;
    HSIZE     : in  std_logic_vector(2 downto 0);
    HBURST    : in  std_logic_vector(2 downto 0);
    HPROT     : in  std_logic_vector(3 downto 0);
    HTRANS    : in  std_logic_vector(1 downto 0);
    HMASTLOCK : in  std_logic;
    HREADY    : in  std_logic;
    HREADYOUT : out std_logic;
    HRESP     : out std_logic
    );
  end component peripheral_types_design;
end package peripheral_types_design_pkg;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.vhdl_pkg.all;
use work.peripheral_ahb4_pkg.all;

entity peripheral_types_design is
  port (
    HCLK      : in  std_logic;
    HRESETn   : in  std_logic;
    HSEL      : in  std_logic;
    HADDR     : in  std_logic_vector(31 downto 0);
    HWDATA    : in  std_logic_vector(31 downto 0);
    HRDATA    : out std_logic_vector(31 downto 0);
    HWRITE    : in  std_logic;
    HSIZE     : in  std_logic_vector(2 downto 0);
    HBURST    : in  std_logic_vector(2 downto 0);
    HPROT     : in  std_logic_vector(3 downto 0);
    HTRANS    : in  std_logic_vector(1 downto 0);
    HMASTLOCK : in  std_logic;
    HREADY    : in  std_logic;
    HREADYOUT : out std_logic;
    HRESP     : out std_logic
  );
end entity peripheral_types_design;

architecture rtl of peripheral_types_design is
  constant MASTERS : integer := 2;
  constant SLAVES  : integer := 3;

  signal mst_priority  : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
  signal mst_HSEL      : std_logic_vector(MASTERS-1 downto 0);
  signal mst_HADDR     : std_logic_matrix(MASTERS-1 downto 0)(31 downto 0);
  signal mst_HWDATA    : std_logic_matrix(MASTERS-1 downto 0)(31 downto 0);
  signal mst_HRDATA    : std_logic_matrix(MASTERS-1 downto 0)(31 downto 0);
  signal mst_HWRITE    : std_logic_vector(MASTERS-1 downto 0);
  signal mst_HSIZE     : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
  signal mst_HBURST    : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
  signal mst_HPROT     : std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
  signal mst_HTRANS    : std_logic_matrix(MASTERS-1 downto 0)(1 downto 0);
  signal mst_HMASTLOCK : std_logic_vector(MASTERS-1 downto 0);
  signal mst_HREADYOUT : std_logic_vector(MASTERS-1 downto 0);
  signal mst_HREADY    : std_logic_vector(MASTERS-1 downto 0);
  signal mst_HRESP     : std_logic_vector(MASTERS-1 downto 0);

  signal slv_addr_mask : std_logic_matrix(SLAVES-1 downto 0)(31 downto 0);
  signal slv_addr_base : std_logic_matrix(SLAVES-1 downto 0)(31 downto 0);
  signal slv_HSEL      : std_logic_vector(SLAVES-1 downto 0);
  signal slv_HADDR     : std_logic_matrix(SLAVES-1 downto 0)(31 downto 0);
  signal slv_HWDATA    : std_logic_matrix(SLAVES-1 downto 0)(31 downto 0);
  signal slv_HRDATA    : std_logic_matrix(SLAVES-1 downto 0)(31 downto 0);
  signal slv_HWRITE    : std_logic_vector(SLAVES-1 downto 0);
  signal slv_HSIZE     : std_logic_matrix(SLAVES-1 downto 0)(2 downto 0);
  signal slv_HBURST    : std_logic_matrix(SLAVES-1 downto 0)(2 downto 0);
  signal slv_HPROT     : std_logic_matrix(SLAVES-1 downto 0)(3 downto 0);
  signal slv_HTRANS    : std_logic_matrix(SLAVES-1 downto 0)(1 downto 0);
  signal slv_HMASTLOCK : std_logic_vector(SLAVES-1 downto 0);
  signal slv_HREADYOUT : std_logic_vector(SLAVES-1 downto 0);
  signal slv_HREADY    : std_logic_vector(SLAVES-1 downto 0);
  signal slv_HRESP     : std_logic_vector(SLAVES-1 downto 0);

  signal slv2_err_q    : std_logic := '0';
begin
  mst_priority(0)  <= "111";
  mst_HSEL(0)      <= HSEL;
  mst_HADDR(0)     <= HADDR;
  mst_HWDATA(0)    <= HWDATA;
  mst_HWRITE(0)    <= HWRITE;
  mst_HSIZE(0)     <= HSIZE;
  mst_HBURST(0)    <= HBURST;
  mst_HPROT(0)     <= HPROT;
  mst_HTRANS(0)    <= HTRANS;
  mst_HMASTLOCK(0) <= HMASTLOCK;
  mst_HREADY(0)    <= HREADY;
  HRDATA           <= mst_HRDATA(0);
  HREADYOUT        <= mst_HREADYOUT(0);
  HRESP            <= mst_HRESP(0);

  mst_priority(1)  <= "001";
  mst_HREADY(1)    <= mst_HREADYOUT(1);

  u_mst1 : entity work.peripheral_bfm_master_ahb4
    generic map (PLEN => 32, XLEN => 32)
    port map (
      HRESETn   => HRESETn,
      HCLK      => HCLK,
      req_valid => '0',
      req_write => '0',
      req_addr  => (others => '0'),
      req_wdata => (others => '0'),
      req_size  => HSIZE_WORD,
      req_ready => open,
      rsp_valid => open,
      rsp_rdata => open,
      rsp_err   => open,
      HSEL      => mst_HSEL(1),
      HADDR     => mst_HADDR(1),
      HWDATA    => mst_HWDATA(1),
      HRDATA    => mst_HRDATA(1),
      HWRITE    => mst_HWRITE(1),
      HSIZE     => mst_HSIZE(1),
      HBURST    => mst_HBURST(1),
      HPROT     => mst_HPROT(1),
      HTRANS    => mst_HTRANS(1),
      HMASTLOCK => mst_HMASTLOCK(1),
      HREADY    => mst_HREADYOUT(1),
      HRESP     => mst_HRESP(1)
    );

  slv_addr_base(0) <= x"00000000";
  slv_addr_mask(0) <= x"FFFFFC00";
  slv_addr_base(1) <= x"00000400";
  slv_addr_mask(1) <= x"FFFFFC00";
  slv_addr_base(2) <= x"00000800";
  slv_addr_mask(2) <= x"FFFFFC00";

  u_msi_ahb4 : entity work.peripheral_msi_interface_ahb4
    generic map (PLEN => 32, XLEN => 32, MASTERS => MASTERS, SLAVES => SLAVES)
    port map (
      HRESETn       => HRESETn,
      HCLK          => HCLK,
      mst_priority  => mst_priority,
      mst_HSEL      => mst_HSEL,
      mst_HADDR     => mst_HADDR,
      mst_HWDATA    => mst_HWDATA,
      mst_HRDATA    => mst_HRDATA,
      mst_HWRITE    => mst_HWRITE,
      mst_HSIZE     => mst_HSIZE,
      mst_HBURST    => mst_HBURST,
      mst_HPROT     => mst_HPROT,
      mst_HTRANS    => mst_HTRANS,
      mst_HMASTLOCK => mst_HMASTLOCK,
      mst_HREADYOUT => mst_HREADYOUT,
      mst_HREADY    => mst_HREADY,
      mst_HRESP     => mst_HRESP,
      slv_addr_mask => slv_addr_mask,
      slv_addr_base => slv_addr_base,
      slv_HSEL      => slv_HSEL,
      slv_HADDR     => slv_HADDR,
      slv_HWDATA    => slv_HWDATA,
      slv_HRDATA    => slv_HRDATA,
      slv_HWRITE    => slv_HWRITE,
      slv_HSIZE     => slv_HSIZE,
      slv_HBURST    => slv_HBURST,
      slv_HPROT     => slv_HPROT,
      slv_HTRANS    => slv_HTRANS,
      slv_HMASTLOCK => slv_HMASTLOCK,
      slv_HREADYOUT => slv_HREADYOUT,
      slv_HREADY    => slv_HREADY,
      slv_HRESP     => slv_HRESP
    );

  u_slv0 : entity work.peripheral_bfm_slave_ahb4
    generic map (PLEN => 32, XLEN => 32, MEM_DEPTH => 256)
    port map (
      HRESETn   => HRESETn,
      HCLK      => HCLK,
      HSEL      => slv_HSEL(0),
      HADDR     => slv_HADDR(0),
      HWDATA    => slv_HWDATA(0),
      HRDATA    => slv_HRDATA(0),
      HWRITE    => slv_HWRITE(0),
      HSIZE     => slv_HSIZE(0),
      HBURST    => slv_HBURST(0),
      HPROT     => slv_HPROT(0),
      HTRANS    => slv_HTRANS(0),
      HMASTLOCK => slv_HMASTLOCK(0),
      HREADY    => slv_HREADYOUT(0),
      HREADYOUT => slv_HREADY(0),
      HRESP     => slv_HRESP(0)
    );

  u_slv1 : entity work.peripheral_bfm_slave_ahb4
    generic map (PLEN => 32, XLEN => 32, MEM_DEPTH => 256)
    port map (
      HRESETn   => HRESETn,
      HCLK      => HCLK,
      HSEL      => slv_HSEL(1),
      HADDR     => slv_HADDR(1),
      HWDATA    => slv_HWDATA(1),
      HRDATA    => slv_HRDATA(1),
      HWRITE    => slv_HWRITE(1),
      HSIZE     => slv_HSIZE(1),
      HBURST    => slv_HBURST(1),
      HPROT     => slv_HPROT(1),
      HTRANS    => slv_HTRANS(1),
      HMASTLOCK => slv_HMASTLOCK(1),
      HREADY    => slv_HREADYOUT(1),
      HREADYOUT => slv_HREADY(1),
      HRESP     => slv_HRESP(1)
    );

  process (HCLK, HRESETn)
  begin
    if (HRESETn = '0') then
      slv2_err_q <= '0';
    elsif rising_edge(HCLK) then
      if (slv_HREADYOUT(2) = '1') then
        if (slv_HSEL(2) = '1' and (slv_HTRANS(2) = HTRANS_NONSEQ or slv_HTRANS(2) = HTRANS_SEQ)) then
          slv2_err_q <= '1';
        else
          slv2_err_q <= '0';
        end if;
      end if;
    end if;
  end process;

  slv_HRDATA(2) <= (others => '0');
  slv_HREADY(2) <= '1';
  slv_HRESP(2)  <= HRESP_ERROR when (slv2_err_q = '1') else HRESP_OKAY;
end architecture rtl;
