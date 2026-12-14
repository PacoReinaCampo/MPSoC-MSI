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
use std.env.all;
library osvvm;
use osvvm.CoveragePkg.all;
use work.peripheral_apb4_pkg.all;
use work.peripheral_osvvm_design_pkg.all;
use work.peripheral_osvvm_model_pkg.all;

entity peripheral_osvvm_testbench is
end entity peripheral_osvvm_testbench;

architecture test of peripheral_osvvm_testbench is
  signal PCLK    : std_logic := '0';
  signal PRESETn : std_logic := '0';
  signal PSEL    : std_logic := '0';
  signal PENABLE : std_logic := '0';
  signal PADDR   : std_logic_vector(31 downto 0) := (others => '0');
  signal PWDATA  : std_logic_vector(31 downto 0) := (others => '0');
  signal PWRITE  : std_logic := '0';
  signal PSTRB   : std_logic_vector(3 downto 0)  := (others => '0');
  signal PPROT   : std_logic_vector(2 downto 0)  := PPROT_NORMAL;

  signal PRDATA_dut,  PRDATA_ref  : std_logic_vector(31 downto 0);
  signal PREADY_dut,  PREADY_ref  : std_logic;
  signal PSLVERR_dut, PSLVERR_ref : std_logic;
begin
  PCLK <= not PCLK after 5 ns;

  dut : entity work.peripheral_osvvm_design
    port map (
      PCLK => PCLK, PRESETn => PRESETn, PSEL => PSEL, PENABLE => PENABLE,
      PADDR => PADDR, PWDATA => PWDATA, PRDATA => PRDATA_dut, PWRITE => PWRITE,
      PSTRB => PSTRB, PPROT => PPROT, PREADY => PREADY_dut, PSLVERR => PSLVERR_dut
    );

  model : entity work.peripheral_osvvm_model
    port map (
      PCLK => PCLK, PRESETn => PRESETn, PSEL => PSEL, PENABLE => PENABLE,
      PADDR => PADDR, PWDATA => PWDATA, PRDATA => PRDATA_ref, PWRITE => PWRITE,
      PSTRB => PSTRB, PPROT => PPROT, PREADY => PREADY_ref, PSLVERR => PSLVERR_ref
    );

  stimulus : process
    variable cov : bus_cov_bins_t := init_bus_cov;
    procedure reset_bus is
    begin
      PRESETn <= '0'; PSEL <= '0'; PENABLE <= '0'; PADDR <= (others => '0'); PWDATA <= (others => '0');
      for c in 0 to 2 loop wait until falling_edge(PCLK); end loop;
      PRESETn <= '1';
      wait until falling_edge(PCLK);
      wait until falling_edge(PCLK);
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
      wait until falling_edge(PCLK);
      PSEL    <= '1';
      PENABLE <= '0';
      PADDR   <= addr;
      PWDATA  <= wdata;
      PWRITE  <= is_write;
      PSTRB   <= strb;
      wait until rising_edge(PCLK);

      wait until falling_edge(PCLK);
      PENABLE <= '1';
      wait until rising_edge(PCLK);
      while PREADY_dut /= '1' loop wait until rising_edge(PCLK); end loop;
      assert PSLVERR_dut = exp_err and PSLVERR_ref = exp_err
        report "APB4 err mismatch" severity failure;
      if is_write = '0' and exp_err = '0' then
        assert PRDATA_dut = exp_data and PRDATA_ref = exp_data
          report "APB4 read data mismatch" severity failure;
      end if;
      wait until falling_edge(PCLK);
      PSEL    <= '0';
      PENABLE <= '0';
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
      report "OSVVM PERIPHERAL APB4 coverage incomplete" severity failure;
    report "MPSoC-MSI osvvm PERIPHERAL APB4 PASS" severity note;
    finish;
    wait;
  end process;
end architecture test;
