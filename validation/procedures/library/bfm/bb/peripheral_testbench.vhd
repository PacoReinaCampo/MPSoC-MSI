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
use work.peripheral_types_design_pkg.all;
use work.peripheral_types_model_pkg.all;

entity peripheral_types_testbench is
end entity peripheral_types_testbench;

architecture test of peripheral_types_testbench is
  signal mclk      : std_logic := '0';
  signal puc_rst   : std_logic := '1';
  signal req_valid : std_logic := '0';
  signal req_write : std_logic := '0';
  signal req_addr  : std_logic_vector(BB_ADDR_WIDTH-1 downto 0) := (others => '0');
  signal req_wdata : std_logic_vector(BB_DATA_WIDTH-1 downto 0) := (others => '0');
  signal req_strb  : std_logic_vector(BB_WE_WIDTH-1 downto 0)   := (others => '0');

  signal req_ready_dut, req_ready_ref : std_logic;
  signal rsp_valid_dut, rsp_valid_ref : std_logic;
  signal rsp_rdata_dut, rsp_rdata_ref : std_logic_vector(BB_DATA_WIDTH-1 downto 0);
begin
  mclk <= not mclk after 5 ns;

  dut : entity work.peripheral_types_design
    port map (
      mclk => mclk, puc_rst => puc_rst, req_valid => req_valid, req_write => req_write,
      req_addr => req_addr, req_wdata => req_wdata, req_strb => req_strb,
      req_ready => req_ready_dut, rsp_valid => rsp_valid_dut, rsp_rdata => rsp_rdata_dut
    );

  model : entity work.peripheral_types_model
    port map (
      mclk => mclk, puc_rst => puc_rst, req_valid => req_valid, req_write => req_write,
      req_addr => req_addr, req_wdata => req_wdata, req_strb => req_strb,
      req_ready => req_ready_ref, rsp_valid => rsp_valid_ref, rsp_rdata => rsp_rdata_ref
    );

  stimulus : process
    procedure reset_bus is
    begin
      puc_rst   <= '1';
      req_valid <= '0';
      req_write <= '0';
      req_addr  <= (others => '0');
      req_wdata <= (others => '0');
      req_strb  <= (others => '0');
      for c in 0 to 2 loop wait until falling_edge(mclk); end loop;
      puc_rst <= '0';
      wait until falling_edge(mclk);
      wait until falling_edge(mclk);
    end procedure;

    procedure host_access(
      constant label_s  : in string;
      constant addr     : in std_logic_vector(BB_ADDR_WIDTH-1 downto 0);
      constant wdata    : in std_logic_vector(BB_DATA_WIDTH-1 downto 0);
      constant strb     : in std_logic_vector(BB_WE_WIDTH-1 downto 0);
      constant is_write : in std_logic;
      constant exp_data : in std_logic_vector(BB_DATA_WIDTH-1 downto 0)
    ) is
      variable cycles : integer := 0;
    begin
      wait until falling_edge(mclk);
      while req_ready_dut /= '1' loop wait until falling_edge(mclk); end loop;
      req_valid <= '1';
      req_write <= is_write;
      req_addr  <= addr;
      req_wdata <= wdata;
      req_strb  <= strb;
      wait until rising_edge(mclk);
      wait until falling_edge(mclk);
      req_valid <= '0';

      wait until rising_edge(mclk);
      while rsp_valid_dut /= '1' and cycles < 32 loop
        wait until rising_edge(mclk);
        cycles := cycles + 1;
      end loop;
      assert rsp_valid_dut = '1' report "BFM BB timeout" severity failure;
      check_bb_word(label_s, rsp_rdata_dut, rsp_rdata_ref, exp_data);
    end procedure;
  begin
    reset_bus;
    host_access("rst0",    std_logic_vector(unsigned(BB_BASE_WORD) + 0), x"0000", "00", '0', x"0000");
    host_access("wr0",     std_logic_vector(unsigned(BB_BASE_WORD) + 0), x"1234", "11", '1', x"0000");
    host_access("wr1",     std_logic_vector(unsigned(BB_BASE_WORD) + 1), x"96A5", "11", '1', x"0000");
    host_access("wr2",     std_logic_vector(unsigned(BB_BASE_WORD) + 2), x"5A69", "11", '1', x"0000");
    host_access("wr3",     std_logic_vector(unsigned(BB_BASE_WORD) + 3), x"ABCD", "11", '1', x"0000");
    host_access("rd0",     std_logic_vector(unsigned(BB_BASE_WORD) + 0), x"0000", "00", '0', x"1234");
    host_access("rd1",     std_logic_vector(unsigned(BB_BASE_WORD) + 1), x"0000", "00", '0', x"96A5");
    host_access("rd2",     std_logic_vector(unsigned(BB_BASE_WORD) + 2), x"0000", "00", '0', x"5A69");
    host_access("rd3",     std_logic_vector(unsigned(BB_BASE_WORD) + 3), x"0000", "00", '0', x"ABCD");
    host_access("wr_lo",   std_logic_vector(unsigned(BB_BASE_WORD) + 0), x"00EF", "01", '1', x"0000");
    host_access("rd_lo",   std_logic_vector(unsigned(BB_BASE_WORD) + 0), x"0000", "00", '0', x"12EF");
    host_access("wr_hi",   std_logic_vector(unsigned(BB_BASE_WORD) + 1), x"BE00", "10", '1', x"0000");
    host_access("rd_hi",   std_logic_vector(unsigned(BB_BASE_WORD) + 1), x"0000", "00", '0', x"BEA5");
    host_access("unsel",   "00000000010000",                             x"0000", "00", '0', x"0000");
    report "MPSoC-MSI procedures BFM BB PASS" severity note;
    finish;
    wait;
  end process;
end architecture test;
