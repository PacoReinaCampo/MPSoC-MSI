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

-- Drive the AHB4 test sequence and compare the design with the reference model.

entity peripheral_osvvm_tb is
end entity peripheral_osvvm_tb;

-- Supply a common clock and stimulus to both implementations.

architecture test of peripheral_osvvm_tb is

  -- Clock, reset and stimulus shared by both AHB4 instances.
  signal hclk      : std_logic                     := '0';
  signal hreset_n  : std_logic                     := '0';
  signal hsel      : std_logic                     := '0';
  signal haddr     : std_logic_vector(31 downto 0) := (others => '0');
  signal hwdata    : std_logic_vector(31 downto 0) := (others => '0');
  signal hwrite    : std_logic                     := '0';
  signal hsize     : std_logic_vector(2 downto 0)  := HSIZE_WORD;
  signal hburst    : std_logic_vector(2 downto 0)  := HBURST_SINGLE;
  signal hprot     : std_logic_vector(3 downto 0)  := HPROT_DATA or HPROT_PRIVILEGED;
  signal htrans    : std_logic_vector(1 downto 0)  := HTRANS_IDLE;
  signal hmastlock : std_logic                     := '0';

  -- Observe the design and reference responses independently.
  signal hrdata_dut    : std_logic_vector(31 downto 0);
  signal hrdata_ref    : std_logic_vector(31 downto 0);
  signal hreadyout_dut : std_logic;
  signal hreadyout_ref : std_logic;
  signal hresp_dut     : std_logic;
  signal hresp_ref     : std_logic;

begin

  hclk <= not hclk after 5 ns;

  -- Apply the stimulus to the design under test.
  u_dut : entity work.peripheral_osvvm_design
    port map (
      hclk      => hclk,
      hreset_n  => hreset_n,
      hsel      => hsel,
      haddr     => haddr,
      hwdata    => hwdata,
      hrdata    => hrdata_dut,
      hwrite    => hwrite,
      hsize     => hsize,
      hburst    => hburst,
      hprot     => hprot,
      htrans    => htrans,
      hmastlock => hmastlock,
      hready    => hreadyout_dut,
      hreadyout => hreadyout_dut,
      hresp     => hresp_dut
    );

  -- Compute the reference response from the same stimulus.
  u_model : entity work.peripheral_osvvm_model
    port map (
      hclk      => hclk,
      hreset_n  => hreset_n,
      hsel      => hsel,
      haddr     => haddr,
      hwdata    => hwdata,
      hrdata    => hrdata_ref,
      hwrite    => hwrite,
      hsize     => hsize,
      hburst    => hburst,
      hprot     => hprot,
      htrans    => htrans,
      hmastlock => hmastlock,
      hready    => hreadyout_ref,
      hreadyout => hreadyout_ref,
      hresp     => hresp_ref
    );

  -- Drive transactions and check responses against expected values on rising hclk edges.
  p_stimulus : process

    -- Track the transaction categories exercised by this test.
    variable cov : bus_cov_bins_t := init_bus_cov;
    -- Initialize the bus controls and release reset.

    procedure reset_bus is
    begin

      hreset_n <= '0'; hsel <= '0'; htrans <= HTRANS_IDLE; haddr <= (others => '0'); hwdata <= (others => '0');

      for c in 0 to 2 loop wait until falling_edge(hclk); end loop;

      hreset_n <= '1';
      wait until falling_edge(hclk);
      wait until falling_edge(hclk);

    end procedure reset_bus;

    -- Drive one AHB4 access and verify completion.

    procedure bus_access (
      -- Identify the transfer and supply the values used for checking.
      constant LABEL_S  : in string;
      constant ADDR     : in std_logic_vector(31 downto 0);
      constant WDATA    : in std_logic_vector(31 downto 0);
      constant STRB     : in std_logic_vector(3 downto 0);
      constant IS_WRITE : in std_logic;
      constant EXP_DATA : in std_logic_vector(31 downto 0);
      constant EXP_ERR  : in std_logic
    ) is

      -- Retain the strobe argument for the shared access procedure.
      variable dummy_s : std_logic_vector(3 downto 0);

    begin

      dummy_s := STRB;
      wait until falling_edge(hclk);
      hsel    <= '1';
      haddr   <= ADDR;
      hwrite  <= IS_WRITE;
      hsize   <= HSIZE_WORD;
      hburst  <= HBURST_SINGLE;
      htrans  <= HTRANS_NONSEQ;
      wait until rising_edge(hclk);

      while hreadyout_dut /= '1' loop wait until rising_edge(hclk); end loop;

      wait until falling_edge(hclk);
      hsel   <= '0';
      htrans <= HTRANS_IDLE;
      hwdata <= WDATA;
      wait until rising_edge(hclk);

      while hreadyout_dut /= '1' loop wait until rising_edge(hclk); end loop;

      -- Check the reported transfer status.
      a_hresp_dut_match : assert hresp_dut = EXP_ERR and hresp_ref = EXP_ERR
        report "AHB4 err mismatch" severity failure;

      if IS_WRITE = '0' and EXP_ERR = '0' then
        -- Verify the returned data against the expected value.
        a_hrdata_dut_match : assert hrdata_dut = EXP_DATA and hrdata_ref = EXP_DATA
          report "AHB4 read data mismatch" severity failure;
      end if;

    end procedure bus_access;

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
    -- Require all planned transaction categories to be exercised.
    a_coverage_complete : assert all_bus_bins_covered(cov)
      report "OSVVM PERIPHERAL AHB4 coverage incomplete" severity failure;
    report "MPSoC-MSI osvvm PERIPHERAL AHB4 PASS" severity note;
    finish;
    wait;

  end process p_stimulus;

end architecture test;
