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

-- Drive the AXI4 test sequence and compare the design with the reference model.

entity peripheral_osvvm_tb is
end entity peripheral_osvvm_tb;

-- Supply a common clock and stimulus to both implementations.

architecture test of peripheral_osvvm_tb is

  -- Clock, reset and stimulus shared by both AXI4 instances.
  signal aclk        : std_logic                     := '0';
  signal areset_n    : std_logic                     := '0';
  signal awid        : std_logic_vector(3 downto 0)  := (others => '0');
  signal awaddr      : std_logic_vector(31 downto 0) := (others => '0');
  signal awlen       : std_logic_vector(7 downto 0)  := (others => '0');
  signal awsize      : std_logic_vector(2 downto 0)  := AXI_BURST_SIZE_WORD;
  signal awburst     : std_logic_vector(1 downto 0)  := AXI_BURST_TYPE_INCR;
  signal awlock      : std_logic                     := '0';
  signal awcache     : std_logic_vector(3 downto 0)  := (others => '0');
  signal awprot      : std_logic_vector(2 downto 0)  := AXI_PROTECTION_NORMAL;
  signal awqos       : std_logic_vector(3 downto 0)  := (others => '0');
  signal awregion    : std_logic_vector(3 downto 0)  := (others => '0');
  signal awvalid     : std_logic                     := '0';
  signal awready_dut : std_logic;
  signal awready_ref : std_logic;
  signal wdata       : std_logic_vector(31 downto 0) := (others => '0');
  signal wstrb       : std_logic_vector(3 downto 0)  := (others => '0');
  signal wlast       : std_logic                     := '0';
  signal wvalid      : std_logic                     := '0';
  signal wready_dut  : std_logic;
  signal wready_ref  : std_logic;
  signal bid_dut     : std_logic_vector(3 downto 0);
  signal bid_ref     : std_logic_vector(3 downto 0);
  signal bresp_dut   : std_logic_vector(1 downto 0);
  signal bresp_ref   : std_logic_vector(1 downto 0);
  signal bvalid_dut  : std_logic;
  signal bvalid_ref  : std_logic;
  signal bready      : std_logic                     := '0';
  signal arid        : std_logic_vector(3 downto 0)  := (others => '0');
  signal araddr      : std_logic_vector(31 downto 0) := (others => '0');
  signal arlen       : std_logic_vector(7 downto 0)  := (others => '0');
  signal arsize      : std_logic_vector(2 downto 0)  := AXI_BURST_SIZE_WORD;
  signal arburst     : std_logic_vector(1 downto 0)  := AXI_BURST_TYPE_INCR;
  signal arlock      : std_logic                     := '0';
  signal arcache     : std_logic_vector(3 downto 0)  := (others => '0');
  signal arprot      : std_logic_vector(2 downto 0)  := AXI_PROTECTION_NORMAL;
  signal arqos       : std_logic_vector(3 downto 0)  := (others => '0');
  signal arregion    : std_logic_vector(3 downto 0)  := (others => '0');
  signal arvalid     : std_logic                     := '0';
  signal arready_dut : std_logic;
  signal arready_ref : std_logic;
  signal rid_dut     : std_logic_vector(3 downto 0);
  signal rid_ref     : std_logic_vector(3 downto 0);
  signal rdata_dut   : std_logic_vector(31 downto 0);
  signal rdata_ref   : std_logic_vector(31 downto 0);
  signal rresp_dut   : std_logic_vector(1 downto 0);
  signal rresp_ref   : std_logic_vector(1 downto 0);
  signal rlast_dut   : std_logic;
  signal rlast_ref   : std_logic;
  signal rvalid_dut  : std_logic;
  signal rvalid_ref  : std_logic;
  signal rready      : std_logic                     := '0';

begin

  aclk <= not aclk after 5 ns;

  -- Apply the stimulus to the design under test.
  u_dut : entity work.peripheral_osvvm_design
    port map (
      aclk     => aclk,
      areset_n => areset_n,
      awid     => awid,
      awaddr   => awaddr,
      awlen    => awlen,
      awsize   => awsize,
      awburst  => awburst,
      awlock   => awlock,
      awcache  => awcache,
      awprot   => awprot,
      awqos    => awqos,
      awregion => awregion,
      awvalid  => awvalid,
      awready  => awready_dut,
      wdata    => wdata,
      wstrb    => wstrb,
      wlast    => wlast,
      wvalid   => wvalid,
      wready   => wready_dut,
      bid      => bid_dut,
      bresp    => bresp_dut,
      bvalid   => bvalid_dut,
      bready   => bready,
      arid     => arid,
      araddr   => araddr,
      arlen    => arlen,
      arsize   => arsize,
      arburst  => arburst,
      arlock   => arlock,
      arcache  => arcache,
      arprot   => arprot,
      arqos    => arqos,
      arregion => arregion,
      arvalid  => arvalid,
      arready  => arready_dut,
      rid      => rid_dut,
      rdata    => rdata_dut,
      rresp    => rresp_dut,
      rlast    => rlast_dut,
      rvalid   => rvalid_dut,
      rready   => rready
    );

  -- Compute the reference response from the same stimulus.
  u_model : entity work.peripheral_osvvm_model
    port map (
      aclk     => aclk,
      areset_n => areset_n,
      awid     => awid,
      awaddr   => awaddr,
      awlen    => awlen,
      awsize   => awsize,
      awburst  => awburst,
      awlock   => awlock,
      awcache  => awcache,
      awprot   => awprot,
      awqos    => awqos,
      awregion => awregion,
      awvalid  => awvalid,
      awready  => awready_ref,
      wdata    => wdata,
      wstrb    => wstrb,
      wlast    => wlast,
      wvalid   => wvalid,
      wready   => wready_ref,
      bid      => bid_ref,
      bresp    => bresp_ref,
      bvalid   => bvalid_ref,
      bready   => bready,
      arid     => arid,
      araddr   => araddr,
      arlen    => arlen,
      arsize   => arsize,
      arburst  => arburst,
      arlock   => arlock,
      arcache  => arcache,
      arprot   => arprot,
      arqos    => arqos,
      arregion => arregion,
      arvalid  => arvalid,
      arready  => arready_ref,
      rid      => rid_ref,
      rdata    => rdata_ref,
      rresp    => rresp_ref,
      rlast    => rlast_ref,
      rvalid   => rvalid_ref,
      rready   => rready
    );

  -- Drive transactions and check responses against expected values on rising aclk edges.
  p_stimulus : process

    -- Track the transaction categories exercised by this test.
    variable cov : bus_cov_bins_t := init_bus_cov;
    -- Initialize the bus controls and release reset.

    procedure reset_bus is
    begin

      areset_n <= '0'; awvalid <= '0'; wvalid <= '0'; wlast <= '0'; bready <= '0'; arvalid <= '0'; rready <= '0';

      for c in 0 to 2 loop wait until falling_edge(aclk); end loop;

      areset_n <= '1';
      wait until falling_edge(aclk);
      wait until falling_edge(aclk);

    end procedure reset_bus;

    -- Drive one AXI4 access and verify completion.

    procedure bus_access (
      -- Identify the transfer and supply the values used for checking.
      constant LABEL_S  : in string;
      constant ADDR     : in std_logic_vector(31 downto 0);
      constant WDATA_V  : in std_logic_vector(31 downto 0);
      constant STRB     : in std_logic_vector(3 downto 0);
      constant IS_WRITE : in std_logic;
      constant EXP_DATA : in std_logic_vector(31 downto 0);
      constant EXP_ERR  : in std_logic
    ) is

      -- Compare the design and reference status independently.
      variable err_d : std_logic;
      variable err_r : std_logic;

    begin

      if IS_WRITE = '1' then
        wait until falling_edge(aclk);
        awid <= x"1"; awaddr <= ADDR; awlen <= x"00"; awvalid <= '1';
        wait until rising_edge(aclk);

        while awready_dut /= '1' loop wait until rising_edge(aclk); end loop;

        wait until falling_edge(aclk);
        awvalid <= '0'; wdata <= WDATA_V; wstrb <= STRB; wlast <= '1'; wvalid <= '1';
        wait until rising_edge(aclk);

        while wready_dut /= '1' loop wait until rising_edge(aclk); end loop;

        wait until falling_edge(aclk);
        wvalid <= '0'; wlast <= '0'; bready <= '1';
        wait until rising_edge(aclk);

        while bvalid_dut /= '1' loop wait until rising_edge(aclk); end loop;

        if bresp_dut = AXI_RESPONSE_OKAY then err_d := '0'; else err_d := '1'; end if;
        if bresp_ref = AXI_RESPONSE_OKAY then err_r := '0'; else err_r := '1'; end if;
        -- Check the reported transfer status.
        a_write_err_d_match : assert err_d = EXP_ERR and err_r = EXP_ERR
          report "AXI4 err mismatch" severity failure;
        if IS_WRITE = '0' and EXP_ERR = '0' then
          -- Verify the returned data against the expected value.
          a_write_rdata_dut_match : assert rdata_dut = EXP_DATA and rdata_ref = EXP_DATA
            report "AXI4 read data mismatch" severity failure;
        end if;
        wait until falling_edge(aclk);
        bready <= '0';
      else
        wait until falling_edge(aclk);
        arid <= x"2"; araddr <= ADDR; arlen <= x"00"; arvalid <= '1';
        wait until rising_edge(aclk);

        while arready_dut /= '1' loop wait until rising_edge(aclk); end loop;

        wait until falling_edge(aclk);
        arvalid <= '0'; rready <= '1';
        wait until rising_edge(aclk);

        while rvalid_dut /= '1' loop wait until rising_edge(aclk); end loop;

        if rresp_dut = AXI_RESPONSE_OKAY then err_d := '0'; else err_d := '1'; end if;
        if rresp_ref = AXI_RESPONSE_OKAY then err_r := '0'; else err_r := '1'; end if;
        -- Check the reported transfer status.
        a_read_err_d_match : assert err_d = EXP_ERR and err_r = EXP_ERR
          report "AXI4 err mismatch" severity failure;
        if IS_WRITE = '0' and EXP_ERR = '0' then
          -- Verify the returned data against the expected value.
          a_read_rdata_dut_match : assert rdata_dut = EXP_DATA and rdata_ref = EXP_DATA
            report "AXI4 read data mismatch" severity failure;
        end if;
        wait until falling_edge(aclk);
        rready <= '0';
      end if;

    end procedure bus_access;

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
    -- Require all planned transaction categories to be exercised.
    a_coverage_complete : assert all_bus_bins_covered(cov)
      report "OSVVM PERIPHERAL AXI4 coverage incomplete" severity failure;
    report "MPSoC-MSI osvvm PERIPHERAL AXI4 PASS" severity note;
    finish;
    wait;

  end process p_stimulus;

end architecture test;
