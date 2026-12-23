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
--              Osvvm BFM Testbench                                           --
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
  signal mclk      : std_logic                                    := '0';
  signal puc_rst   : std_logic                                    := '1';
  signal req_valid : std_logic                                    := '0';
  signal req_write : std_logic                                    := '0';
  signal req_addr  : std_logic_vector(BB_ADDR_WIDTH - 1 downto 0) := (others => '0');
  signal req_wdata : std_logic_vector(BB_DATA_WIDTH - 1 downto 0) := (others => '0');
  signal req_strb  : std_logic_vector(BB_WE_WIDTH - 1 downto 0)   := (others => '0');

  -- Observe the design and reference responses independently.
  signal req_ready_dut : std_logic;
  signal req_ready_ref : std_logic;
  signal rsp_valid_dut : std_logic;
  signal rsp_valid_ref : std_logic;
  signal rsp_rdata_dut : std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
  signal rsp_rdata_ref : std_logic_vector(BB_DATA_WIDTH - 1 downto 0);

begin

  mclk <= not mclk after 5 ns;

  -- Apply the stimulus to the design under test.
  u_dut : entity work.peripheral_osvvm_design
    port map (
      mclk      => mclk,
      puc_rst   => puc_rst,
      req_valid => req_valid,
      req_write => req_write,
      req_addr  => req_addr,
      req_wdata => req_wdata,
      req_strb  => req_strb,
      req_ready => req_ready_dut,
      rsp_valid => rsp_valid_dut,
      rsp_rdata => rsp_rdata_dut
    );

  -- Compute the reference response from the same stimulus.
  u_model : entity work.peripheral_osvvm_model
    port map (
      mclk      => mclk,
      puc_rst   => puc_rst,
      req_valid => req_valid,
      req_write => req_write,
      req_addr  => req_addr,
      req_wdata => req_wdata,
      req_strb  => req_strb,
      req_ready => req_ready_ref,
      rsp_valid => rsp_valid_ref,
      rsp_rdata => rsp_rdata_ref
    );

  -- Drive transactions and check responses against expected values on rising mclk edges.
  p_stimulus : process

    -- Track coverage for the stimulus sequence.
    variable cov_bins : bus_cov_bins_t := init_bus_cov;

    -- Issue a host request and check its response.

    procedure host_access (
      -- Address and transfer arguments.
      constant ADDR     : in std_logic_vector(BB_ADDR_WIDTH - 1 downto 0);
      constant WDATA    : in std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
      constant STRB     : in std_logic_vector(BB_WE_WIDTH - 1 downto 0);
      constant IS_WRITE : in std_logic;
      constant EXP_DATA : in std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
      constant COV_BIN  : in natural
    ) is

      -- Count clock cycles while waiting for completion.
      variable cycles : integer := 0;

    begin

      wait until falling_edge(mclk);

      while req_ready_dut /= '1' loop wait until falling_edge(mclk); end loop;

      req_valid <= '1';
      req_write <= IS_WRITE;
      req_addr  <= ADDR;
      req_wdata <= WDATA;
      req_strb  <= STRB;
      wait until rising_edge(mclk);
      wait until falling_edge(mclk);
      req_valid <= '0';

      wait until rising_edge(mclk);

      while rsp_valid_dut /= '1' and cycles < 32 loop

        wait until rising_edge(mclk);
        cycles := cycles + 1;

      end loop;

      -- Require a valid response before the wait limit expires.
      a_response_timeout : assert rsp_valid_dut = '1' report "OSVVM BFM BB timeout" severity failure;
      -- Verify the returned data against the expected value.
      a_rsp_rdata_dut_match : assert rsp_rdata_dut = EXP_DATA report "OSVVM BFM BB DUT mismatch" severity failure;
      -- Verify the returned data against the expected value.
      a_rsp_rdata_ref_match : assert rsp_rdata_ref = EXP_DATA report "OSVVM BFM BB REF mismatch" severity failure;
      mark_bus_bin(cov_bins, COV_BIN);

    end procedure host_access;

  begin

    puc_rst <= '1'; req_valid <= '0'; req_write <= '0';

    for c in 0 to 2 loop wait until falling_edge(mclk); end loop;

    puc_rst <= '0';
    wait until falling_edge(mclk);
    wait until falling_edge(mclk);

    host_access(std_logic_vector(unsigned(BB_BASE_WORD) + 0), x"1234", "11", '1', x"0000", COV_BIN_FULL_WRITE);
    host_access(std_logic_vector(unsigned(BB_BASE_WORD) + 1), x"96A5", "11", '1', x"0000", COV_BIN_FULL_WRITE);
    host_access(std_logic_vector(unsigned(BB_BASE_WORD) + 0), x"0000", "00", '0', x"1234", COV_BIN_READBACK);
    host_access(std_logic_vector(unsigned(BB_BASE_WORD) + 0), x"00EF", "01", '1', x"0000", COV_BIN_PART_WRITE);
    host_access(std_logic_vector(unsigned(BB_BASE_WORD) + 0), x"0000", "00", '0', x"12EF", COV_BIN_READBACK);
    host_access(std_logic_vector(unsigned(BB_BASE_WORD) + 1), x"BE00", "10", '1', x"0000", COV_BIN_PART_WRITE);
    host_access(std_logic_vector(unsigned(BB_BASE_WORD) + 1), x"0000", "00", '0', x"BEA5", COV_BIN_READBACK);
    host_access("00000000010000",                             x"0000", "00", '0', x"0000", COV_BIN_OR_BUS);

    -- Require all planned transaction categories to be exercised.
    a_coverage_complete : assert all_bus_bins_covered(cov_bins)
      report "OSVVM BFM BB coverage goal not met"
      severity failure;
    report "MPSoC-MSI OSVVM BFM BB PASS" severity note;
    finish;
    wait;

  end process p_stimulus;

end architecture test;
