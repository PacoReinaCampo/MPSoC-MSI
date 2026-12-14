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
library osvvm;
use osvvm.CoveragePkg.all;
use work.peripheral_bb_pkg.all;
use work.peripheral_osvvm_design_pkg.all;
use work.peripheral_osvvm_model_pkg.all;

entity peripheral_osvvm_testbench is
end entity peripheral_osvvm_testbench;

architecture test of peripheral_osvvm_testbench is
  signal mclk     : std_logic := '0';
  signal puc_rst  : std_logic := '1';
  signal per_addr : std_logic_vector(31 downto 0) := (others => '0');
  signal per_en   : std_logic := '0';
  signal per_we   : std_logic_vector(3 downto 0)  := (others => '0');
  signal per_din  : std_logic_vector(31 downto 0) := (others => '0');

  signal per_dout_dut,  per_dout_ref  : std_logic_vector(31 downto 0);
  signal per_ready_dut, per_ready_ref : std_logic;
  signal per_error_dut, per_error_ref : std_logic;
begin
  mclk <= not mclk after 5 ns;

  dut : entity work.peripheral_osvvm_design
    port map (
      mclk => mclk, puc_rst => puc_rst, per_addr => per_addr, per_en => per_en,
      per_we => per_we, per_din => per_din, per_dout => per_dout_dut,
      per_ready => per_ready_dut, per_error => per_error_dut
    );

  model : entity work.peripheral_osvvm_model
    port map (
      mclk => mclk, puc_rst => puc_rst, per_addr => per_addr, per_en => per_en,
      per_we => per_we, per_din => per_din, per_dout => per_dout_ref,
      per_ready => per_ready_ref, per_error => per_error_ref
    );

  stimulus : process
    variable cov : bus_cov_bins_t := init_bus_cov;
    procedure reset_bus is
    begin
      puc_rst <= '1'; per_en <= '0'; per_we <= (others => '0'); per_addr <= (others => '0'); per_din <= (others => '0');
      for c in 0 to 2 loop wait until falling_edge(mclk); end loop;
      puc_rst <= '0';
      wait until falling_edge(mclk);
      wait until falling_edge(mclk);
    end procedure;

    procedure bus_access(
      constant label_s  : in string;
      constant addr     : in std_logic_vector(31 downto 0);
      constant wdata    : in std_logic_vector(31 downto 0);
      constant strb     : in std_logic_vector(3 downto 0);
      constant is_write : in std_logic;
      constant exp_data : in std_logic_vector(31 downto 0);
      constant exp_err  : in std_logic
    ) is
    begin
      wait until falling_edge(mclk);
      per_addr <= addr;
      per_en   <= '1';
      per_din  <= wdata;
      if is_write = '1' then per_we <= strb; else per_we <= "0000"; end if;
      wait until rising_edge(mclk);
      while per_ready_dut /= '1' loop wait until rising_edge(mclk); end loop;
      assert per_error_dut = exp_err and per_error_ref = exp_err
        report "BB err mismatch" severity failure;
      if is_write = '0' and exp_err = '0' then
        assert per_dout_dut = exp_data and per_dout_ref = exp_data
          report "BB read data mismatch" severity failure;
      end if;
      wait until falling_edge(mclk);
      per_en <= '0';
      per_we <= "0000";
    end procedure;
  begin
    reset_bus;
    bus_access("slv0_wr", x"00000004", x"12345678", "1111", '1', x"00000000", '0');
    bus_access("slv1_wr0", x"00000404", x"CAFEBABE", "1111", '1', x"00000000", '0');
    mark_bus_bin(cov, COV_BIN_FULL_WRITE);
    bus_access("part_wr", x"00000404", x"00AA00BB", "0101", '1', x"00000000", '0');
    mark_bus_bin(cov, COV_BIN_PART_WRITE);
    bus_access("slv1_rd", x"00000404", x"00000000", "1111", '0', x"CAAABABB", '0');
    mark_bus_bin(cov, COV_BIN_READBACK);
    bus_access("dec_err", x"00000800", x"00000000", "1111", '0', x"00000000", '1');
    mark_bus_bin(cov, COV_BIN_CORNER);
    assert all_bus_bins_covered(cov)
      report "OSVVM PERIPHERAL BB coverage incomplete" severity failure;
    report "MPSoC-MSI osvvm PERIPHERAL BB PASS" severity note;
    finish;
    wait;
  end process;
end architecture test;
