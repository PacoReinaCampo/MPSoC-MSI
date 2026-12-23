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
--              AMBA4 APB4 Bus Interface                                      --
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
  use work.peripheral_apb4_pkg.all;

-- Declare the APB4 test configuration for component instantiation.
package peripheral_types_design_pkg is

  component peripheral_types_design is
    port (
      -- APB4 clock, active-low reset and transfer signals.
      pclk     : in    std_logic;
      preset_n : in    std_logic;
      psel     : in    std_logic;
      penable  : in    std_logic;
      paddr    : in    std_logic_vector(31 downto 0);
      pwdata   : in    std_logic_vector(31 downto 0);
      prdata   : out   std_logic_vector(31 downto 0);
      pwrite   : in    std_logic;
      pstrb    : in    std_logic_vector(3 downto 0);
      pprot    : in    std_logic_vector(2 downto 0);
      pready   : out   std_logic;
      pslverr  : out   std_logic
    );
  end component peripheral_types_design;

end package peripheral_types_design_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.vhdl_pkg.all;
  use work.peripheral_apb4_pkg.all;

-- Connect the APB4 design to the testbench stimulus and response checks.

entity peripheral_types_design is
  port (
    -- APB4 clock, active-low reset and transfer signals.
    pclk     : in    std_logic;
    preset_n : in    std_logic;
    psel     : in    std_logic;
    penable  : in    std_logic;
    paddr    : in    std_logic_vector(31 downto 0);
    pwdata   : in    std_logic_vector(31 downto 0);
    prdata   : out   std_logic_vector(31 downto 0);
    pwrite   : in    std_logic;
    pstrb    : in    std_logic_vector(3 downto 0);
    pprot    : in    std_logic_vector(2 downto 0);
    pready   : out   std_logic;
    pslverr  : out   std_logic
  );
end entity peripheral_types_design;

-- Wire the APB4 test configuration and return the design responses.

architecture rtl of peripheral_types_design is

  -- Configure the number of master and slave interfaces.
  constant MASTERS : integer := 2;
  constant SLAVES  : integer := 2;

  -- Master arbitration priorities and routing configuration.
  signal mst_priority : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal mst_psel     : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_penable  : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_paddr    : std_logic_matrix_t(MASTERS - 1 downto 0)(31 downto 0);
  signal mst_pwdata   : std_logic_matrix_t(MASTERS - 1 downto 0)(31 downto 0);
  signal mst_prdata   : std_logic_matrix_t(MASTERS - 1 downto 0)(31 downto 0);
  signal mst_pwrite   : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_pstrb    : std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
  signal mst_pprot    : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal mst_pready   : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_pslverr  : std_logic_vector(MASTERS - 1 downto 0);

  -- Address windows for target selection.
  signal slv_addr_mask : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_addr_base : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_psel      : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_penable   : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_paddr     : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_pwdata    : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_prdata    : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_pwrite    : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_pstrb     : std_logic_matrix_t(SLAVES - 1 downto 0)(3 downto 0);
  signal slv_pprot     : std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
  signal slv_pready    : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_pslverr   : std_logic_vector(SLAVES - 1 downto 0);

begin

  mst_priority(0) <= "111";
  mst_psel(0)     <= psel;
  mst_penable(0)  <= penable;
  mst_paddr(0)    <= paddr;
  mst_pwdata(0)   <= pwdata;
  mst_pwrite(0)   <= pwrite;
  mst_pstrb(0)    <= pstrb;
  mst_pprot(0)    <= pprot;
  prdata          <= mst_prdata(0);
  pready          <= mst_pready(0);
  pslverr         <= mst_pslverr(0);

  mst_priority(1) <= "001";

  -- Drive the second master interface.
  u_mst1 : entity work.peripheral_bfm_master_apb4
    generic map (PLEN => 32,
      XLEN            => 32)
    port map (
      preset_n  => preset_n,
      pclk      => pclk,
      req_valid => '0',
      req_write => '0',
      req_addr  => (others => '0'),
      req_wdata => (others => '0'),
      req_strb  => (others => '0'),
      req_ready => open,
      rsp_valid => open,
      rsp_rdata => open,
      rsp_err   => open,
      psel      => mst_psel(1),
      penable   => mst_penable(1),
      paddr     => mst_paddr(1),
      pwdata    => mst_pwdata(1),
      prdata    => mst_prdata(1),
      pwrite    => mst_pwrite(1),
      pstrb     => mst_pstrb(1),
      pprot     => mst_pprot(1),
      pready    => mst_pready(1),
      pslverr   => mst_pslverr(1)
    );

  slv_addr_base(0) <= x"00000000";
  slv_addr_mask(0) <= x"FFFFFC00";
  slv_addr_base(1) <= x"00000400";
  slv_addr_mask(1) <= x"FFFFFC00";

  -- Connect the APB4 interfaces to the MSI core.
  u_msi_apb4 : entity work.peripheral_msi_interface_apb4
    generic map (PLEN => 32,
      XLEN            => 32,
      MASTERS         => MASTERS,
      SLAVES          => SLAVES)
    port map (
      preset_n      => preset_n,
      pclk          => pclk,
      mst_priority  => mst_priority,
      mst_psel      => mst_psel,
      mst_penable   => mst_penable,
      mst_paddr     => mst_paddr,
      mst_pwdata    => mst_pwdata,
      mst_prdata    => mst_prdata,
      mst_pwrite    => mst_pwrite,
      mst_pstrb     => mst_pstrb,
      mst_pprot     => mst_pprot,
      mst_pready    => mst_pready,
      mst_pslverr   => mst_pslverr,
      slv_addr_mask => slv_addr_mask,
      slv_addr_base => slv_addr_base,
      slv_psel      => slv_psel,
      slv_penable   => slv_penable,
      slv_paddr     => slv_paddr,
      slv_pwdata    => slv_pwdata,
      slv_prdata    => slv_prdata,
      slv_pwrite    => slv_pwrite,
      slv_pstrb     => slv_pstrb,
      slv_pprot     => slv_pprot,
      slv_pready    => slv_pready,
      slv_pslverr   => slv_pslverr
    );

  -- Connect the first target memory.
  u_slv0 : entity work.peripheral_bfm_slave_apb4
    generic map (PLEN => 32,
      XLEN            => 32,
      MEM_DEPTH       => 256)
    port map (
      preset_n => preset_n,
      pclk     => pclk,
      psel     => slv_psel(0),
      penable  => slv_penable(0),
      paddr    => slv_paddr(0),
      pwdata   => slv_pwdata(0),
      prdata   => slv_prdata(0),
      pwrite   => slv_pwrite(0),
      pstrb    => slv_pstrb(0),
      pprot    => slv_pprot(0),
      pready   => slv_pready(0),
      pslverr  => slv_pslverr(0)
    );

  -- Connect the second target memory.
  u_slv1 : entity work.peripheral_bfm_slave_apb4
    generic map (PLEN => 32,
      XLEN            => 32,
      MEM_DEPTH       => 256)
    port map (
      preset_n => preset_n,
      pclk     => pclk,
      psel     => slv_psel(1),
      penable  => slv_penable(1),
      paddr    => slv_paddr(1),
      pwdata   => slv_pwdata(1),
      prdata   => slv_prdata(1),
      pwrite   => slv_pwrite(1),
      pstrb    => slv_pstrb(1),
      pprot    => slv_pprot(1),
      pready   => slv_pready(1),
      pslverr  => slv_pslverr(1)
    );

end architecture rtl;
