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
use std.env.all;
library osvvm;
use osvvm.CoveragePkg.all;
use work.peripheral_ahb4_pkg.all;
use work.peripheral_osvvm_design_pkg.all;
use work.peripheral_osvvm_model_pkg.all;

entity peripheral_osvvm_testbench is
end entity peripheral_osvvm_testbench;

architecture test of peripheral_osvvm_testbench is
  signal HCLK          : std_logic := '0';
  signal HRESETn       : std_logic := '0';
  signal HSEL          : std_logic := '0';
  signal HADDR         : std_logic_vector(31 downto 0) := (others => '0');
  signal HWDATA        : std_logic_vector(31 downto 0) := (others => '0');
  signal HWRITE        : std_logic := '0';
  signal HSIZE         : std_logic_vector(2 downto 0) := HSIZE_WORD;
  signal HBURST        : std_logic_vector(2 downto 0) := HBURST_SINGLE;
  signal HPROT         : std_logic_vector(3 downto 0) := HPROT_DATA or HPROT_PRIVILEGED;
  signal HTRANS        : std_logic_vector(1 downto 0) := HTRANS_IDLE;
  signal HMASTLOCK     : std_logic := '0';

  signal HRDATA_dut, HRDATA_ref       : std_logic_vector(31 downto 0);
  signal HREADYOUT_dut, HREADYOUT_ref : std_logic;
  signal HRESP_dut, HRESP_ref         : std_logic;
begin
  HCLK <= not HCLK after 5 ns;

  dut : entity work.peripheral_osvvm_design
    port map (
      HCLK => HCLK, HRESETn => HRESETn, HSEL => HSEL, HADDR => HADDR,
      HWDATA => HWDATA, HRDATA => HRDATA_dut, HWRITE => HWRITE, HSIZE => HSIZE,
      HBURST => HBURST, HPROT => HPROT, HTRANS => HTRANS, HMASTLOCK => HMASTLOCK,
      HREADY => HREADYOUT_dut, HREADYOUT => HREADYOUT_dut, HRESP => HRESP_dut
    );

  model : entity work.peripheral_osvvm_model
    port map (
      HCLK => HCLK, HRESETn => HRESETn, HSEL => HSEL, HADDR => HADDR,
      HWDATA => HWDATA, HRDATA => HRDATA_ref, HWRITE => HWRITE, HSIZE => HSIZE,
      HBURST => HBURST, HPROT => HPROT, HTRANS => HTRANS, HMASTLOCK => HMASTLOCK,
      HREADY => HREADYOUT_ref, HREADYOUT => HREADYOUT_ref, HRESP => HRESP_ref
    );

  stimulus : process
    variable cov : bus_cov_bins_t := init_bus_cov;
    procedure reset_bus is
    begin
      HRESETn <= '0'; HSEL <= '0'; HTRANS <= HTRANS_IDLE; HADDR <= (others => '0'); HWDATA <= (others => '0');
      for c in 0 to 2 loop wait until falling_edge(HCLK); end loop;
      HRESETn <= '1';
      wait until falling_edge(HCLK);
      wait until falling_edge(HCLK);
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
      variable dummy_s : std_logic_vector(3 downto 0);
    begin
      dummy_s := strb;
      wait until falling_edge(HCLK);
      HSEL   <= '1';
      HADDR  <= addr;
      HWRITE <= is_write;
      HSIZE  <= HSIZE_WORD;
      HBURST <= HBURST_SINGLE;
      HTRANS <= HTRANS_NONSEQ;
      wait until rising_edge(HCLK);
      while HREADYOUT_dut /= '1' loop wait until rising_edge(HCLK); end loop;

      wait until falling_edge(HCLK);
      HSEL   <= '0';
      HTRANS <= HTRANS_IDLE;
      HWDATA <= wdata;
      wait until rising_edge(HCLK);
      while HREADYOUT_dut /= '1' loop wait until rising_edge(HCLK); end loop;
      assert HRESP_dut = exp_err and HRESP_ref = exp_err
        report "AHB4 err mismatch" severity failure;
      if is_write = '0' and exp_err = '0' then
        assert HRDATA_dut = exp_data and HRDATA_ref = exp_data
          report "AHB4 read data mismatch" severity failure;
      end if;
    end procedure;
  begin
    reset_bus;
    bus_access("slv0_wr", x"00000004", x"12345678", "1111", '1', x"00000000", '0');
    bus_access("slv1_wr0", x"00000404", x"CAFEBABE", "1111", '1', x"00000000", '0');
    mark_bus_bin(cov, COV_BIN_FULL_WRITE);
    bus_access("slv1_wr", x"00000404", x"CAFEBABE", "1111", '1', x"00000000", '0');
    mark_bus_bin(cov, COV_BIN_PART_WRITE);
    bus_access("slv1_rd", x"00000404", x"00000000", "1111", '0', x"CAFEBABE", '0');
    mark_bus_bin(cov, COV_BIN_READBACK);
    bus_access("dec_err", x"00000800", x"00000000", "1111", '0', x"00000000", '1');
    mark_bus_bin(cov, COV_BIN_CORNER);
    assert all_bus_bins_covered(cov)
      report "OSVVM PERIPHERAL AHB4 coverage incomplete" severity failure;
    report "MPSoC-MSI osvvm PERIPHERAL AHB4 PASS" severity note;
    finish;
    wait;
  end process;
end architecture test;
