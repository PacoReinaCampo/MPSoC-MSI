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
--              WishBone B4 Bus Interface                                     --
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
  use work.peripheral_wb_pkg.all;

-- Declare the Wishbone test configuration for component instantiation.
package peripheral_osvvm_design_pkg is

  component peripheral_osvvm_design is
    port (
      -- Wishbone clock, reset and transfer signals.
      wb_clk_i : in    std_logic;
      wb_rst_i : in    std_logic;
      wb_adr_i : in    std_logic_vector(31 downto 0);
      wb_dat_i : in    std_logic_vector(31 downto 0);
      wb_dat_o : out   std_logic_vector(31 downto 0);
      wb_sel_i : in    std_logic_vector(3 downto 0);
      wb_we_i  : in    std_logic;
      wb_cyc_i : in    std_logic;
      wb_stb_i : in    std_logic;
      wb_cti_i : in    std_logic_vector(2 downto 0);
      wb_bte_i : in    std_logic_vector(1 downto 0);
      wb_ack_o : out   std_logic;
      wb_err_o : out   std_logic;
      wb_rty_o : out   std_logic
    );
  end component peripheral_osvvm_design;

end package peripheral_osvvm_design_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.vhdl_pkg.all;
  use work.peripheral_wb_pkg.all;

-- Connect the Wishbone design to the testbench stimulus and response checks.

entity peripheral_osvvm_design is
  port (
    -- Wishbone clock, reset and transfer signals.
    wb_clk_i : in    std_logic;
    wb_rst_i : in    std_logic;
    wb_adr_i : in    std_logic_vector(31 downto 0);
    wb_dat_i : in    std_logic_vector(31 downto 0);
    wb_dat_o : out   std_logic_vector(31 downto 0);
    wb_sel_i : in    std_logic_vector(3 downto 0);
    wb_we_i  : in    std_logic;
    wb_cyc_i : in    std_logic;
    wb_stb_i : in    std_logic;
    wb_cti_i : in    std_logic_vector(2 downto 0);
    wb_bte_i : in    std_logic_vector(1 downto 0);
    wb_ack_o : out   std_logic;
    wb_err_o : out   std_logic;
    wb_rty_o : out   std_logic
  );
end entity peripheral_osvvm_design;

-- Wire the Wishbone test configuration and return the design responses.

architecture rtl of peripheral_osvvm_design is

  -- Configure the number of master and slave interfaces.
  constant MASTERS : integer := 2;
  constant SLAVES  : integer := 2;

  -- Master arbitration priorities and routing configuration.
  signal mst_priority : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal mst_adr_i    : std_logic_matrix_t(MASTERS - 1 downto 0)(31 downto 0);
  signal mst_dat_i    : std_logic_matrix_t(MASTERS - 1 downto 0)(31 downto 0);
  signal mst_dat_o    : std_logic_matrix_t(MASTERS - 1 downto 0)(31 downto 0);
  signal mst_sel_i    : std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
  signal mst_we_i     : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_cyc_i    : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_stb_i    : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_cti_i    : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal mst_bte_i    : std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
  signal mst_ack_o    : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_err_o    : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_rty_o    : std_logic_vector(MASTERS - 1 downto 0);

  -- Address windows for target selection.
  signal slv_addr_mask : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_addr_base : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_adr_o     : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_dat_o     : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_dat_i     : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_sel_o     : std_logic_matrix_t(SLAVES - 1 downto 0)(3 downto 0);
  signal slv_we_o      : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_cyc_o     : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_stb_o     : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_cti_o     : std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
  signal slv_bte_o     : std_logic_matrix_t(SLAVES - 1 downto 0)(1 downto 0);
  signal slv_ack_i     : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_err_i     : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_rty_i     : std_logic_vector(SLAVES - 1 downto 0);

begin

  mst_priority(0) <= "111";
  mst_adr_i(0)    <= wb_adr_i;
  mst_dat_i(0)    <= wb_dat_i;
  wb_dat_o        <= mst_dat_o(0);
  mst_sel_i(0)    <= wb_sel_i;
  mst_we_i(0)     <= wb_we_i;
  mst_cyc_i(0)    <= wb_cyc_i;
  mst_stb_i(0)    <= wb_stb_i;
  mst_cti_i(0)    <= wb_cti_i;
  mst_bte_i(0)    <= wb_bte_i;
  wb_ack_o        <= mst_ack_o(0);
  wb_err_o        <= mst_err_o(0);
  wb_rty_o        <= mst_rty_o(0);

  mst_priority(1) <= "001";

  -- Drive the second master interface.
  u_mst1 : entity work.peripheral_bfm_master_wb
    generic map (PLEN => 32,
      XLEN            => 32)
    port map (
      wb_rst_i  => wb_rst_i,
      wb_clk_i  => wb_clk_i,
      req_valid => '0',
      req_write => '0',
      req_addr  => (others => '0'),
      req_wdata => (others => '0'),
      req_sel   => (others => '0'),
      req_ready => open,
      rsp_valid => open,
      rsp_rdata => open,
      rsp_err   => open,
      wb_adr_o  => mst_adr_i(1),
      wb_dat_o  => mst_dat_i(1),
      wb_dat_i  => mst_dat_o(1),
      wb_sel_o  => mst_sel_i(1),
      wb_we_o   => mst_we_i(1),
      wb_cyc_o  => mst_cyc_i(1),
      wb_stb_o  => mst_stb_i(1),
      wb_cti_o  => mst_cti_i(1),
      wb_bte_o  => mst_bte_i(1),
      wb_ack_i  => mst_ack_o(1),
      wb_err_i  => mst_err_o(1),
      wb_rty_i  => mst_rty_o(1)
    );

  slv_addr_base(0) <= x"00000000";
  slv_addr_mask(0) <= x"FFFFFC00";
  slv_addr_base(1) <= x"00000400";
  slv_addr_mask(1) <= x"FFFFFC00";

  -- Connect the Wishbone interfaces to the MSI core.
  u_msi_wb : entity work.peripheral_msi_interface_wb
    generic map (PLEN => 32,
      XLEN            => 32,
      MASTERS         => MASTERS,
      SLAVES          => SLAVES)
    port map (
      wb_rst_i      => wb_rst_i,
      wb_clk_i      => wb_clk_i,
      mst_priority  => mst_priority,
      mst_adr_i     => mst_adr_i,
      mst_dat_i     => mst_dat_i,
      mst_dat_o     => mst_dat_o,
      mst_sel_i     => mst_sel_i,
      mst_we_i      => mst_we_i,
      mst_cyc_i     => mst_cyc_i,
      mst_stb_i     => mst_stb_i,
      mst_cti_i     => mst_cti_i,
      mst_bte_i     => mst_bte_i,
      mst_ack_o     => mst_ack_o,
      mst_err_o     => mst_err_o,
      mst_rty_o     => mst_rty_o,
      slv_addr_mask => slv_addr_mask,
      slv_addr_base => slv_addr_base,
      slv_adr_o     => slv_adr_o,
      slv_dat_o     => slv_dat_o,
      slv_dat_i     => slv_dat_i,
      slv_sel_o     => slv_sel_o,
      slv_we_o      => slv_we_o,
      slv_cyc_o     => slv_cyc_o,
      slv_stb_o     => slv_stb_o,
      slv_cti_o     => slv_cti_o,
      slv_bte_o     => slv_bte_o,
      slv_ack_i     => slv_ack_i,
      slv_err_i     => slv_err_i,
      slv_rty_i     => slv_rty_i
    );

  -- Connect the first target memory.
  u_slv0 : entity work.peripheral_bfm_slave_wb
    generic map (PLEN => 32,
      XLEN            => 32,
      MEM_DEPTH       => 256)
    port map (
      wb_rst_i => wb_rst_i,
      wb_clk_i => wb_clk_i,
      wb_adr_i => slv_adr_o(0),
      wb_dat_i => slv_dat_o(0),
      wb_dat_o => slv_dat_i(0),
      wb_sel_i => slv_sel_o(0),
      wb_we_i  => slv_we_o(0),
      wb_cyc_i => slv_cyc_o(0),
      wb_stb_i => slv_stb_o(0),
      wb_cti_i => slv_cti_o(0),
      wb_bte_i => slv_bte_o(0),
      wb_ack_o => slv_ack_i(0),
      wb_err_o => slv_err_i(0),
      wb_rty_o => slv_rty_i(0)
    );

  -- Connect the second target memory.
  u_slv1 : entity work.peripheral_bfm_slave_wb
    generic map (PLEN => 32,
      XLEN            => 32,
      MEM_DEPTH       => 256)
    port map (
      wb_rst_i => wb_rst_i,
      wb_clk_i => wb_clk_i,
      wb_adr_i => slv_adr_o(1),
      wb_dat_i => slv_dat_o(1),
      wb_dat_o => slv_dat_i(1),
      wb_sel_i => slv_sel_o(1),
      wb_we_i  => slv_we_o(1),
      wb_cyc_i => slv_cyc_o(1),
      wb_stb_i => slv_stb_o(1),
      wb_cti_i => slv_cti_o(1),
      wb_bte_i => slv_bte_o(1),
      wb_ack_o => slv_ack_i(1),
      wb_err_o => slv_err_i(1),
      wb_rty_o => slv_rty_i(1)
    );

end architecture rtl;
