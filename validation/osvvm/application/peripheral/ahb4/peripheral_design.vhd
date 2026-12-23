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

-- Declare the AHB4 test configuration for component instantiation.
package peripheral_osvvm_design_pkg is

  component peripheral_osvvm_design is
    port (
      -- AHB4 clock, active-low reset and transfer signals.
      hclk      : in    std_logic;
      hreset_n  : in    std_logic;
      hsel      : in    std_logic;
      haddr     : in    std_logic_vector(31 downto 0);
      hwdata    : in    std_logic_vector(31 downto 0);
      hrdata    : out   std_logic_vector(31 downto 0);
      hwrite    : in    std_logic;
      hsize     : in    std_logic_vector(2 downto 0);
      hburst    : in    std_logic_vector(2 downto 0);
      hprot     : in    std_logic_vector(3 downto 0);
      htrans    : in    std_logic_vector(1 downto 0);
      hmastlock : in    std_logic;
      hready    : in    std_logic;
      hreadyout : out   std_logic;
      hresp     : out   std_logic
    );
  end component peripheral_osvvm_design;

end package peripheral_osvvm_design_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.vhdl_pkg.all;
  use work.peripheral_ahb4_pkg.all;

-- Connect the AHB4 design to the testbench stimulus and response checks.

entity peripheral_osvvm_design is
  port (
    -- AHB4 clock, active-low reset and transfer signals.
    hclk      : in    std_logic;
    hreset_n  : in    std_logic;
    hsel      : in    std_logic;
    haddr     : in    std_logic_vector(31 downto 0);
    hwdata    : in    std_logic_vector(31 downto 0);
    hrdata    : out   std_logic_vector(31 downto 0);
    hwrite    : in    std_logic;
    hsize     : in    std_logic_vector(2 downto 0);
    hburst    : in    std_logic_vector(2 downto 0);
    hprot     : in    std_logic_vector(3 downto 0);
    htrans    : in    std_logic_vector(1 downto 0);
    hmastlock : in    std_logic;
    hready    : in    std_logic;
    hreadyout : out   std_logic;
    hresp     : out   std_logic
  );
end entity peripheral_osvvm_design;

-- Wire the AHB4 test configuration and return the design responses.

architecture rtl of peripheral_osvvm_design is

  -- Configure the number of master and slave interfaces.
  constant MASTERS : integer := 2;
  constant SLAVES  : integer := 3;

  -- Master arbitration priorities and routing configuration.
  signal mst_priority  : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal mst_hsel      : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_haddr     : std_logic_matrix_t(MASTERS - 1 downto 0)(31 downto 0);
  signal mst_hwdata    : std_logic_matrix_t(MASTERS - 1 downto 0)(31 downto 0);
  signal mst_hrdata    : std_logic_matrix_t(MASTERS - 1 downto 0)(31 downto 0);
  signal mst_hwrite    : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_hsize     : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal mst_hburst    : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal mst_hprot     : std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
  signal mst_htrans    : std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
  signal mst_hmastlock : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_hreadyout : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_hready    : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_hresp     : std_logic_vector(MASTERS - 1 downto 0);

  -- Address windows for target selection.
  signal slv_addr_mask : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_addr_base : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_hsel      : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_haddr     : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_hwdata    : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_hrdata    : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_hwrite    : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_hsize     : std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
  signal slv_hburst    : std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
  signal slv_hprot     : std_logic_matrix_t(SLAVES - 1 downto 0)(3 downto 0);
  signal slv_htrans    : std_logic_matrix_t(SLAVES - 1 downto 0)(1 downto 0);
  signal slv_hmastlock : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_hreadyout : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_hready    : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_hresp     : std_logic_vector(SLAVES - 1 downto 0);

  -- Register the response from the error target.
  signal slv2_err_q : std_logic := '0';

begin

  mst_priority(0)  <= "111";
  mst_hsel(0)      <= hsel;
  mst_haddr(0)     <= haddr;
  mst_hwdata(0)    <= hwdata;
  mst_hwrite(0)    <= hwrite;
  mst_hsize(0)     <= hsize;
  mst_hburst(0)    <= hburst;
  mst_hprot(0)     <= hprot;
  mst_htrans(0)    <= htrans;
  mst_hmastlock(0) <= hmastlock;
  mst_hready(0)    <= hready;
  hrdata           <= mst_hrdata(0);
  hreadyout        <= mst_hreadyout(0);
  hresp            <= mst_hresp(0);

  mst_priority(1) <= "001";
  mst_hready(1)   <= mst_hreadyout(1);

  -- Drive the second master interface.
  u_mst1 : entity work.peripheral_bfm_master_ahb4
    generic map (PLEN => 32,
      XLEN            => 32)
    port map (
      hreset_n  => hreset_n,
      hclk      => hclk,
      req_valid => '0',
      req_write => '0',
      req_addr  => (others => '0'),
      req_wdata => (others => '0'),
      req_size  => HSIZE_WORD,
      req_ready => open,
      rsp_valid => open,
      rsp_rdata => open,
      rsp_err   => open,
      hsel      => mst_hsel(1),
      haddr     => mst_haddr(1),
      hwdata    => mst_hwdata(1),
      hrdata    => mst_hrdata(1),
      hwrite    => mst_hwrite(1),
      hsize     => mst_hsize(1),
      hburst    => mst_hburst(1),
      hprot     => mst_hprot(1),
      htrans    => mst_htrans(1),
      hmastlock => mst_hmastlock(1),
      hready    => mst_hreadyout(1),
      hresp     => mst_hresp(1)
    );

  slv_addr_base(0) <= x"00000000";
  slv_addr_mask(0) <= x"FFFFFC00";
  slv_addr_base(1) <= x"00000400";
  slv_addr_mask(1) <= x"FFFFFC00";
  slv_addr_base(2) <= x"00000800";
  slv_addr_mask(2) <= x"FFFFFC00";

  -- Connect the AHB4 interfaces to the MSI core.
  u_msi_ahb4 : entity work.peripheral_msi_interface_ahb4
    generic map (PLEN => 32,
      XLEN            => 32,
      MASTERS         => MASTERS,
      SLAVES          => SLAVES)
    port map (
      hreset_n      => hreset_n,
      hclk          => hclk,
      mst_priority  => mst_priority,
      mst_hsel      => mst_hsel,
      mst_haddr     => mst_haddr,
      mst_hwdata    => mst_hwdata,
      mst_hrdata    => mst_hrdata,
      mst_hwrite    => mst_hwrite,
      mst_hsize     => mst_hsize,
      mst_hburst    => mst_hburst,
      mst_hprot     => mst_hprot,
      mst_htrans    => mst_htrans,
      mst_hmastlock => mst_hmastlock,
      mst_hreadyout => mst_hreadyout,
      mst_hready    => mst_hready,
      mst_hresp     => mst_hresp,
      slv_addr_mask => slv_addr_mask,
      slv_addr_base => slv_addr_base,
      slv_hsel      => slv_hsel,
      slv_haddr     => slv_haddr,
      slv_hwdata    => slv_hwdata,
      slv_hrdata    => slv_hrdata,
      slv_hwrite    => slv_hwrite,
      slv_hsize     => slv_hsize,
      slv_hburst    => slv_hburst,
      slv_hprot     => slv_hprot,
      slv_htrans    => slv_htrans,
      slv_hmastlock => slv_hmastlock,
      slv_hreadyout => slv_hreadyout,
      slv_hready    => slv_hready,
      slv_hresp     => slv_hresp
    );

  -- Connect the first target memory.
  u_slv0 : entity work.peripheral_bfm_slave_ahb4
    generic map (PLEN => 32,
      XLEN            => 32,
      MEM_DEPTH       => 256)
    port map (
      hreset_n  => hreset_n,
      hclk      => hclk,
      hsel      => slv_hsel(0),
      haddr     => slv_haddr(0),
      hwdata    => slv_hwdata(0),
      hrdata    => slv_hrdata(0),
      hwrite    => slv_hwrite(0),
      hsize     => slv_hsize(0),
      hburst    => slv_hburst(0),
      hprot     => slv_hprot(0),
      htrans    => slv_htrans(0),
      hmastlock => slv_hmastlock(0),
      hready    => slv_hreadyout(0),
      hreadyout => slv_hready(0),
      hresp     => slv_hresp(0)
    );

  -- Connect the second target memory.
  u_slv1 : entity work.peripheral_bfm_slave_ahb4
    generic map (PLEN => 32,
      XLEN            => 32,
      MEM_DEPTH       => 256)
    port map (
      hreset_n  => hreset_n,
      hclk      => hclk,
      hsel      => slv_hsel(1),
      haddr     => slv_haddr(1),
      hwdata    => slv_hwdata(1),
      hrdata    => slv_hrdata(1),
      hwrite    => slv_hwrite(1),
      hsize     => slv_hsize(1),
      hburst    => slv_hburst(1),
      hprot     => slv_hprot(1),
      htrans    => slv_htrans(1),
      hmastlock => slv_hmastlock(1),
      hready    => slv_hreadyout(1),
      hreadyout => slv_hready(1),
      hresp     => slv_hresp(1)
    );

  -- Track error responses for unmapped accesses on rising hclk edges with asynchronous reset.
  p_decode_error : process (hclk, hreset_n)
  begin

    if (hreset_n = '0') then
      slv2_err_q <= '0';
    elsif rising_edge(hclk) then
      if (slv_hreadyout(2) = '1') then
        if (slv_hsel(2) = '1' and (slv_htrans(2) = HTRANS_NONSEQ or slv_htrans(2) = HTRANS_SEQ)) then
          slv2_err_q <= '1';
        else
          slv2_err_q <= '0';
        end if;
      end if;
    end if;

  end process p_decode_error;

  slv_hrdata(2) <= (others => '0');
  slv_hready(2) <= '1';
  slv_hresp(2)  <= HRESP_ERROR when (slv2_err_q = '1') else HRESP_OKAY;

end architecture rtl;
