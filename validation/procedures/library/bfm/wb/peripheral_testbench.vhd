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
--              Procedures BFM Testbench                                      --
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
      check_bus_resp(label_s, rsp_err_dut, rsp_err_ref, exp_err, is_write = '0', rsp_rdata_dut, rsp_rdata_ref, exp_data);
    end procedure;
  begin
    reset_bus;
    host_access("wr0", x"00000004", x"12345678", "1111", '1', x"00000000", '0');
    host_access("wr1", x"00000008", x"96A55A69", "1111", '1', x"00000000", '0');
    host_access("rd0", x"00000004", x"00000000", "1111", '0', x"12345678", '0');
    host_access("rd1", x"00000008", x"00000000", "1111", '0', x"96A55A69", '0');
    host_access("part_wr", x"00000004", x"00AA00BB", "0101", '1', x"00000000", '0');
    host_access("part_rd", x"00000004", x"00000000", "1111", '0', x"12AA56BB", '0');
    host_access("oob", x"00000400", x"00000000", "1111", '0', x"00000000", '1');
    report "MPSoC-MSI procedures BFM WB PASS" severity note;
    finish;
    wait;
  end process;
end architecture test;
