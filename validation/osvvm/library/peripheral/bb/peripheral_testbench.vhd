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
--              Osvvm PERIPHERAL Testbench                                    --
--              BackBone Bus Interface                                        --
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
  use std.env.all;
  use work.peripheral_bb_pkg.all;
  use work.peripheral_osvvm_design_pkg.all;
  use work.peripheral_osvvm_model_pkg.all;

-- Drive the BB test sequence and compare the design with the reference model.

entity peripheral_osvvm_tb is
end entity peripheral_osvvm_tb;

-- Supply a common clock and stimulus to both implementations.

architecture test of peripheral_osvvm_tb is

  -- Clock, reset and stimulus shared by both BB instances.
  signal mclk     : std_logic                                    := '0';
  signal puc_rst  : std_logic                                    := '1';
  signal per_addr : std_logic_vector(BB_ADDR_WIDTH - 1 downto 0) := (others => '0');
  signal per_en   : std_logic                                    := '0';
  signal per_we   : std_logic_vector(BB_WE_WIDTH - 1 downto 0)   := "00";
  signal per_din  : std_logic_vector(BB_DATA_WIDTH - 1 downto 0) := (others => '0');

  -- Observe the design and reference responses independently.
  signal per_dout_dut : std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
  signal per_dout_ref : std_logic_vector(BB_DATA_WIDTH - 1 downto 0);

begin

  mclk <= not mclk after 5 ns;

  -- Apply the stimulus to the design under test.
  u_dut : entity work.peripheral_osvvm_design
    port map (
      per_dout => per_dout_dut,
      mclk     => mclk,
      per_addr => per_addr,
      per_din  => per_din,
      per_en   => per_en,
      per_we   => per_we,
      puc_rst  => puc_rst
    );

  -- Compute the reference response from the same stimulus.
  u_model : entity work.peripheral_osvvm_model
    port map (
      per_dout => per_dout_ref,
      mclk     => mclk,
      per_addr => per_addr,
      per_din  => per_din,
      per_en   => per_en,
      per_we   => per_we,
      puc_rst  => puc_rst
    );

  -- Drive transactions and check responses against expected values on rising mclk edges.
  p_stimulus : process

    -- Track coverage for the stimulus sequence.
    variable cov_bins : bus_cov_bins_t := init_bus_cov;

    -- Apply a BB transfer and check its result.

    procedure bb_access (
      -- Address and transfer arguments.
      constant ADDR     : in std_logic_vector(BB_ADDR_WIDTH - 1 downto 0);
      constant WDATA    : in std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
      constant WE       : in std_logic_vector(BB_WE_WIDTH - 1 downto 0);
      constant EXP_DATA : in std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
      constant COV_BIN  : in natural
    ) is
    begin

      wait until falling_edge(mclk);
      per_addr <= ADDR;
      per_en   <= '1';
      per_din  <= WDATA;
      per_we   <= WE;
      wait for 1 ns;
      -- Verify the returned data against the expected value.
      a_per_dout_dut_match : assert per_dout_dut = EXP_DATA report "OSVVM PERIPHERAL BB DUT mismatch" severity failure;
      -- Verify the returned data against the expected value.
      a_per_dout_ref_match : assert per_dout_ref = EXP_DATA report "OSVVM PERIPHERAL BB REF mismatch" severity failure;
      wait until rising_edge(mclk);
      wait until falling_edge(mclk);
      per_en <= '0';
      per_we <= "00";
      mark_bus_bin(cov_bins, COV_BIN);

    end procedure bb_access;

  begin

    puc_rst <= '1'; per_en <= '0'; per_we <= "00"; per_addr <= (others => '0'); per_din <= (others => '0');

    for c in 0 to 2 loop wait until falling_edge(mclk); end loop;

    puc_rst <= '0';
    wait until falling_edge(mclk);
    wait until falling_edge(mclk);

    bb_access(std_logic_vector(unsigned(BB_BASE_WORD) + 0), x"1234", "11", x"0000", COV_BIN_FULL_WRITE);
    bb_access(std_logic_vector(unsigned(BB_BASE_WORD) + 4), x"CAFE", "11", x"0000", COV_BIN_FULL_WRITE);
    bb_access(std_logic_vector(unsigned(BB_BASE_WORD) + 0), x"0000", "00", x"1234", COV_BIN_READBACK);
    bb_access(std_logic_vector(unsigned(BB_BASE_WORD) + 4), x"0000", "00", x"CAFE", COV_BIN_READBACK);
    bb_access(std_logic_vector(unsigned(BB_BASE_WORD) + 0), x"00EF", "01", x"0000", COV_BIN_PART_WRITE);
    bb_access(std_logic_vector(unsigned(BB_BASE_WORD) + 0), x"0000", "00", x"12EF", COV_BIN_READBACK);
    bb_access(std_logic_vector(unsigned(BB_BASE_WORD) + 4), x"5A00", "10", x"0000", COV_BIN_PART_WRITE);
    bb_access(std_logic_vector(unsigned(BB_BASE_WORD) + 4), x"0000", "00", x"5AFE", COV_BIN_READBACK);
    bb_access("00000000010000",                             x"0000", "00", x"0000", COV_BIN_OR_BUS);

    -- Require all planned transaction categories to be exercised.
    a_coverage_complete : assert all_bus_bins_covered(cov_bins)
      report "OSVVM PERIPHERAL BB coverage goal not met"
      severity failure;
    report "MPSoC-MSI OSVVM PERIPHERAL BB PASS" severity note;
    finish;
    wait;

  end process p_stimulus;

end architecture test;
