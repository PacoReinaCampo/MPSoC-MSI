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
--              Types BFM Testbench                                           --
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
  signal wb_clk_i     : std_logic := '0';
  signal wb_rst_i     : std_logic := '1';
  signal req_valid : std_logic := '0';
  signal req_write : std_logic := '0';
  signal req_addr  : std_logic_vector(31 downto 0) := (others => '0');
  signal req_wdata : std_logic_vector(31 downto 0) := (others => '0');
  signal req_strb  : std_logic_vector(3 downto 0)  := (others => '0');

  signal req_ready_dut, req_ready_ref : std_logic;
  signal rsp_valid_dut, rsp_valid_ref : std_logic;
  signal rsp_rdata_dut, rsp_rdata_ref : std_logic_vector(31 downto 0);
  signal rsp_err_dut,   rsp_err_ref   : std_logic;
begin
  wb_clk_i <= not wb_clk_i after 5 ns;

  dut : entity work.peripheral_types_design
    port map (
      wb_clk_i     => wb_clk_i,
      wb_rst_i     => wb_rst_i,
      req_valid => req_valid,
      req_write => req_write,
      req_addr  => req_addr,
      req_wdata => req_wdata,
      req_strb  => req_strb,
      req_ready => req_ready_dut,
      rsp_valid => rsp_valid_dut,
      rsp_rdata => rsp_rdata_dut,
      rsp_err   => rsp_err_dut
    );

  model : entity work.peripheral_types_model
    port map (
      wb_clk_i     => wb_clk_i,
      wb_rst_i     => wb_rst_i,
      req_valid => req_valid,
      req_write => req_write,
      req_addr  => req_addr,
      req_wdata => req_wdata,
      req_strb  => req_strb,
      req_ready => req_ready_ref,
      rsp_valid => rsp_valid_ref,
      rsp_rdata => rsp_rdata_ref,
      rsp_err   => rsp_err_ref
    );

  stimulus : process
    procedure reset_bus is
    begin
      wb_rst_i     <= '1';
      req_valid <= '0';
      req_write <= '0';
      req_addr  <= (others => '0');
      req_wdata <= (others => '0');
      req_strb  <= (others => '0');
      for c in 0 to 2 loop
        wait until falling_edge(wb_clk_i);
      end loop;
      wb_rst_i <= '0';
      wait until falling_edge(wb_clk_i);
      wait until falling_edge(wb_clk_i);
    end procedure;

    procedure host_access(
      constant label_s  : in string;
      constant addr     : in std_logic_vector(31 downto 0);
      constant wdata    : in std_logic_vector(31 downto 0);
      constant strb     : in std_logic_vector(3 downto 0);
      constant is_write : in std_logic;
      constant exp_data : in std_logic_vector(31 downto 0);
      constant exp_err  : in std_logic
    ) is
      variable cycles : integer := 0;
    begin
      wait until falling_edge(wb_clk_i);
      while req_ready_dut /= '1' loop
        wait until falling_edge(wb_clk_i);
      end loop;
      req_valid <= '1';
      req_write <= is_write;
      req_addr  <= addr;
      req_wdata <= wdata;
      req_strb  <= strb;
      wait until rising_edge(wb_clk_i);
      wait until falling_edge(wb_clk_i);
      req_valid <= '0';

      wait until rising_edge(wb_clk_i);
      while rsp_valid_dut /= '1' and cycles < 32 loop
        wait until rising_edge(wb_clk_i);
        cycles := cycles + 1;
      end loop;
      assert rsp_valid_dut = '1' report "BFM WB timeout" severity failure;
      assert rsp_err_dut = exp_err and rsp_err_ref = exp_err
        report "BFM err mismatch" severity failure;
      if is_write = '0' and exp_err = '0' then
        assert rsp_rdata_dut = exp_data and rsp_rdata_ref = exp_data
          report "BFM read data mismatch" severity failure;
      end if;
    end procedure;
  begin
    reset_bus;
    for i in BUS_TEST_VECTOR'range loop
      if BUS_TEST_VECTOR(i).is_write then
        host_access("tx_wr", BUS_TEST_VECTOR(i).addr, BUS_TEST_VECTOR(i).wdata,
                    BUS_TEST_VECTOR(i).strb, '1', BUS_TEST_VECTOR(i).exp_data, BUS_TEST_VECTOR(i).exp_err);
      else
        host_access("tx_rd", BUS_TEST_VECTOR(i).addr, x"00000000",
                    BUS_TEST_VECTOR(i).strb, '0', BUS_TEST_VECTOR(i).exp_data, BUS_TEST_VECTOR(i).exp_err);
      end if;
    end loop;
    report "MPSoC-MSI types BFM WB PASS" severity note;
    finish;
    wait;
  end process;
end architecture test;
