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
--              Types PERIPHERAL Testbench                                    --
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
use std.env.all;
use work.peripheral_wb_pkg.all;
use work.peripheral_types_design_pkg.all;
use work.peripheral_types_model_pkg.all;

entity peripheral_types_testbench is
end entity peripheral_types_testbench;

architecture test of peripheral_types_testbench is
  signal wb_clk_i : std_logic := '0';
  signal wb_rst_i : std_logic := '1';
  signal wb_adr_i : std_logic_vector(31 downto 0) := (others => '0');
  signal wb_dat_i : std_logic_vector(31 downto 0) := (others => '0');
  signal wb_sel_i : std_logic_vector(3 downto 0)  := (others => '0');
  signal wb_we_i  : std_logic := '0';
  signal wb_cyc_i : std_logic := '0';
  signal wb_stb_i : std_logic := '0';
  signal wb_cti_i : std_logic_vector(2 downto 0)  := CTI_CLASSIC;
  signal wb_bte_i : std_logic_vector(1 downto 0)  := BTE_LINEAR;

  signal wb_dat_o_dut, wb_dat_o_ref : std_logic_vector(31 downto 0);
  signal wb_ack_o_dut, wb_ack_o_ref : std_logic;
  signal wb_err_o_dut, wb_err_o_ref : std_logic;
  signal wb_rty_o_dut, wb_rty_o_ref : std_logic;
begin
  wb_clk_i <= not wb_clk_i after 5 ns;

  dut : entity work.peripheral_types_design
    port map (
      wb_clk_i => wb_clk_i, wb_rst_i => wb_rst_i, wb_adr_i => wb_adr_i,
      wb_dat_i => wb_dat_i, wb_sel_i => wb_sel_i, wb_we_i => wb_we_i,
      wb_cyc_i => wb_cyc_i, wb_stb_i => wb_stb_i, wb_cti_i => wb_cti_i, wb_bte_i => wb_bte_i,
      wb_dat_o => wb_dat_o_dut, wb_ack_o => wb_ack_o_dut, wb_err_o => wb_err_o_dut, wb_rty_o => wb_rty_o_dut
    );

  model : entity work.peripheral_types_model
    port map (
      wb_clk_i => wb_clk_i, wb_rst_i => wb_rst_i, wb_adr_i => wb_adr_i,
      wb_dat_i => wb_dat_i, wb_sel_i => wb_sel_i, wb_we_i => wb_we_i,
      wb_cyc_i => wb_cyc_i, wb_stb_i => wb_stb_i, wb_cti_i => wb_cti_i, wb_bte_i => wb_bte_i,
      wb_dat_o => wb_dat_o_ref, wb_ack_o => wb_ack_o_ref, wb_err_o => wb_err_o_ref, wb_rty_o => wb_rty_o_ref
    );

  stimulus : process
    procedure reset_bus is
    begin
      wb_rst_i <= '1'; wb_cyc_i <= '0'; wb_stb_i <= '0'; wb_we_i <= READING;
      for c in 0 to 2 loop wait until falling_edge(wb_clk_i); end loop;
      wb_rst_i <= '0';
      wait until falling_edge(wb_clk_i);
      wait until falling_edge(wb_clk_i);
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
      wait until falling_edge(wb_clk_i);
      wb_adr_i <= addr;
      wb_dat_i <= wdata;
      wb_sel_i <= strb;
      wb_we_i  <= is_write;
      wb_cyc_i <= '1';
      wb_stb_i <= '1';
      wait until rising_edge(wb_clk_i);
      while wb_ack_o_dut = '0' and wb_err_o_dut = '0' loop
        wait until rising_edge(wb_clk_i);
      end loop;
      assert wb_err_o_dut = exp_err and wb_err_o_ref = exp_err
        report "WB err mismatch" severity failure;
      if is_write = '0' and exp_err = '0' then
        assert wb_dat_o_dut = exp_data and wb_dat_o_ref = exp_data
          report "WB read data mismatch" severity failure;
      end if;
      wait until falling_edge(wb_clk_i);
      wb_cyc_i <= '0';
      wb_stb_i <= '0';
      wait until rising_edge(wb_clk_i);
    end procedure;
  begin
    reset_bus;
    for i in BUS_TEST_VECTOR'range loop
      if BUS_TEST_VECTOR(i).is_write then
        bus_access("tx_wr", BUS_TEST_VECTOR(i).addr, BUS_TEST_VECTOR(i).wdata,
                   BUS_TEST_VECTOR(i).strb, '1', BUS_TEST_VECTOR(i).exp_data, BUS_TEST_VECTOR(i).exp_err);
      else
        bus_access("tx_rd", BUS_TEST_VECTOR(i).addr, x"00000000",
                   BUS_TEST_VECTOR(i).strb, '0', BUS_TEST_VECTOR(i).exp_data, BUS_TEST_VECTOR(i).exp_err);
      end if;
    end loop;
    report "MPSoC-MSI types PERIPHERAL WB PASS" severity note;
    finish;
    wait;
  end process;
end architecture test;
