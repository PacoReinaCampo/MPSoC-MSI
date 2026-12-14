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
--              AMBA4 AXI4 Bus Interface                                      --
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
use work.peripheral_axi4_pkg.all;
use work.peripheral_osvvm_design_pkg.all;
use work.peripheral_osvvm_model_pkg.all;

entity peripheral_osvvm_testbench is
end entity peripheral_osvvm_testbench;

architecture test of peripheral_osvvm_testbench is
  signal ACLK     : std_logic := '0';
  signal ARESETn  : std_logic := '0';
  signal AWID     : std_logic_vector(3 downto 0)  := (others => '0');
  signal AWADDR   : std_logic_vector(31 downto 0) := (others => '0');
  signal AWLEN    : std_logic_vector(7 downto 0)  := (others => '0');
  signal AWSIZE   : std_logic_vector(2 downto 0)  := AXI_BURST_SIZE_WORD;
  signal AWBURST  : std_logic_vector(1 downto 0)  := AXI_BURST_TYPE_INCR;
  signal AWLOCK   : std_logic := '0';
  signal AWCACHE  : std_logic_vector(3 downto 0)  := (others => '0');
  signal AWPROT   : std_logic_vector(2 downto 0)  := AXI_PROTECTION_NORMAL;
  signal AWQOS    : std_logic_vector(3 downto 0)  := (others => '0');
  signal AWREGION : std_logic_vector(3 downto 0)  := (others => '0');
  signal AWVALID  : std_logic := '0';
  signal AWREADY_dut, AWREADY_ref : std_logic;
  signal WDATA    : std_logic_vector(31 downto 0) := (others => '0');
  signal WSTRB    : std_logic_vector(3 downto 0)  := (others => '0');
  signal WLAST    : std_logic := '0';
  signal WVALID   : std_logic := '0';
  signal WREADY_dut, WREADY_ref   : std_logic;
  signal BID_dut, BID_ref         : std_logic_vector(3 downto 0);
  signal BRESP_dut, BRESP_ref     : std_logic_vector(1 downto 0);
  signal BVALID_dut, BVALID_ref   : std_logic;
  signal BREADY   : std_logic := '0';
  signal ARID     : std_logic_vector(3 downto 0)  := (others => '0');
  signal ARADDR   : std_logic_vector(31 downto 0) := (others => '0');
  signal ARLEN    : std_logic_vector(7 downto 0)  := (others => '0');
  signal ARSIZE   : std_logic_vector(2 downto 0)  := AXI_BURST_SIZE_WORD;
  signal ARBURST  : std_logic_vector(1 downto 0)  := AXI_BURST_TYPE_INCR;
  signal ARLOCK   : std_logic := '0';
  signal ARCACHE  : std_logic_vector(3 downto 0)  := (others => '0');
  signal ARPROT   : std_logic_vector(2 downto 0)  := AXI_PROTECTION_NORMAL;
  signal ARQOS    : std_logic_vector(3 downto 0)  := (others => '0');
  signal ARREGION : std_logic_vector(3 downto 0)  := (others => '0');
  signal ARVALID  : std_logic := '0';
  signal ARREADY_dut, ARREADY_ref : std_logic;
  signal RID_dut, RID_ref         : std_logic_vector(3 downto 0);
  signal RDATA_dut, RDATA_ref     : std_logic_vector(31 downto 0);
  signal RRESP_dut, RRESP_ref     : std_logic_vector(1 downto 0);
  signal RLAST_dut, RLAST_ref     : std_logic;
  signal RVALID_dut, RVALID_ref   : std_logic;
  signal RREADY   : std_logic := '0';
begin
  ACLK <= not ACLK after 5 ns;

  dut : entity work.peripheral_osvvm_design
    port map (
      ACLK => ACLK, ARESETn => ARESETn,
      AWID => AWID, AWADDR => AWADDR, AWLEN => AWLEN, AWSIZE => AWSIZE, AWBURST => AWBURST,
      AWLOCK => AWLOCK, AWCACHE => AWCACHE, AWPROT => AWPROT, AWQOS => AWQOS, AWREGION => AWREGION,
      AWVALID => AWVALID, AWREADY => AWREADY_dut,
      WDATA => WDATA, WSTRB => WSTRB, WLAST => WLAST, WVALID => WVALID, WREADY => WREADY_dut,
      BID => BID_dut, BRESP => BRESP_dut, BVALID => BVALID_dut, BREADY => BREADY,
      ARID => ARID, ARADDR => ARADDR, ARLEN => ARLEN, ARSIZE => ARSIZE, ARBURST => ARBURST,
      ARLOCK => ARLOCK, ARCACHE => ARCACHE, ARPROT => ARPROT, ARQOS => ARQOS, ARREGION => ARREGION,
      ARVALID => ARVALID, ARREADY => ARREADY_dut,
      RID => RID_dut, RDATA => RDATA_dut, RRESP => RRESP_dut, RLAST => RLAST_dut, RVALID => RVALID_dut, RREADY => RREADY
    );

  model : entity work.peripheral_osvvm_model
    port map (
      ACLK => ACLK, ARESETn => ARESETn,
      AWID => AWID, AWADDR => AWADDR, AWLEN => AWLEN, AWSIZE => AWSIZE, AWBURST => AWBURST,
      AWLOCK => AWLOCK, AWCACHE => AWCACHE, AWPROT => AWPROT, AWQOS => AWQOS, AWREGION => AWREGION,
      AWVALID => AWVALID, AWREADY => AWREADY_ref,
      WDATA => WDATA, WSTRB => WSTRB, WLAST => WLAST, WVALID => WVALID, WREADY => WREADY_ref,
      BID => BID_ref, BRESP => BRESP_ref, BVALID => BVALID_ref, BREADY => BREADY,
      ARID => ARID, ARADDR => ARADDR, ARLEN => ARLEN, ARSIZE => ARSIZE, ARBURST => ARBURST,
      ARLOCK => ARLOCK, ARCACHE => ARCACHE, ARPROT => ARPROT, ARQOS => ARQOS, ARREGION => ARREGION,
      ARVALID => ARVALID, ARREADY => ARREADY_ref,
      RID => RID_ref, RDATA => RDATA_ref, RRESP => RRESP_ref, RLAST => RLAST_ref, RVALID => RVALID_ref, RREADY => RREADY
    );

  stimulus : process
    variable cov : bus_cov_bins_t := init_bus_cov;
    procedure reset_bus is
    begin
      ARESETn <= '0'; AWVALID <= '0'; WVALID <= '0'; WLAST <= '0'; BREADY <= '0'; ARVALID <= '0'; RREADY <= '0';
      for c in 0 to 2 loop wait until falling_edge(ACLK); end loop;
      ARESETn <= '1';
      wait until falling_edge(ACLK);
      wait until falling_edge(ACLK);
    end procedure;

    procedure bus_access(
      constant label_s  : in string;
      constant addr     : in std_logic_vector(31 downto 0);
      constant wdata_v  : in std_logic_vector(31 downto 0);
      constant strb     : in std_logic_vector(3 downto 0);
      constant is_write : in std_logic;
      constant exp_data : in std_logic_vector(31 downto 0);
      constant exp_err  : in std_logic
    ) is
      variable err_d : std_logic;
      variable err_r : std_logic;
    begin
      if is_write = '1' then
        wait until falling_edge(ACLK);
        AWID <= x"1"; AWADDR <= addr; AWLEN <= x"00"; AWVALID <= '1';
        wait until rising_edge(ACLK);
        while AWREADY_dut /= '1' loop wait until rising_edge(ACLK); end loop;
        wait until falling_edge(ACLK);
        AWVALID <= '0'; WDATA <= wdata_v; WSTRB <= strb; WLAST <= '1'; WVALID <= '1';
        wait until rising_edge(ACLK);
        while WREADY_dut /= '1' loop wait until rising_edge(ACLK); end loop;
        wait until falling_edge(ACLK);
        WVALID <= '0'; WLAST <= '0'; BREADY <= '1';
        wait until rising_edge(ACLK);
        while BVALID_dut /= '1' loop wait until rising_edge(ACLK); end loop;
        if BRESP_dut = AXI_RESPONSE_OKAY then err_d := '0'; else err_d := '1'; end if;
        if BRESP_ref = AXI_RESPONSE_OKAY then err_r := '0'; else err_r := '1'; end if;
      assert err_d = exp_err and err_r = exp_err
        report "AXI4 err mismatch" severity failure;
      if is_write = '0' and exp_err = '0' then
        assert RDATA_dut = exp_data and RDATA_ref = exp_data
          report "AXI4 read data mismatch" severity failure;
      end if;
        wait until falling_edge(ACLK);
        BREADY <= '0';
      else
        wait until falling_edge(ACLK);
        ARID <= x"2"; ARADDR <= addr; ARLEN <= x"00"; ARVALID <= '1';
        wait until rising_edge(ACLK);
        while ARREADY_dut /= '1' loop wait until rising_edge(ACLK); end loop;
        wait until falling_edge(ACLK);
        ARVALID <= '0'; RREADY <= '1';
        wait until rising_edge(ACLK);
        while RVALID_dut /= '1' loop wait until rising_edge(ACLK); end loop;
        if RRESP_dut = AXI_RESPONSE_OKAY then err_d := '0'; else err_d := '1'; end if;
        if RRESP_ref = AXI_RESPONSE_OKAY then err_r := '0'; else err_r := '1'; end if;
      assert err_d = exp_err and err_r = exp_err
        report "AXI4 err mismatch" severity failure;
      if is_write = '0' and exp_err = '0' then
        assert RDATA_dut = exp_data and RDATA_ref = exp_data
          report "AXI4 read data mismatch" severity failure;
      end if;
        wait until falling_edge(ACLK);
        RREADY <= '0';
      end if;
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
      report "OSVVM PERIPHERAL AXI4 coverage incomplete" severity failure;
    report "MPSoC-MSI osvvm PERIPHERAL AXI4 PASS" severity note;
    finish;
    wait;
  end process;
end architecture test;
