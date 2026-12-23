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

-- Drive the APB4 test sequence and compare the design with the reference model.

entity peripheral_osvvm_tb is
end entity peripheral_osvvm_tb;

-- Supply a common clock and stimulus to both implementations.

architecture test of peripheral_osvvm_tb is

  -- Clock, reset and stimulus shared by both APB4 instances.
  signal pclk     : std_logic                     := '0';
  signal preset_n : std_logic                     := '0';
  signal psel     : std_logic                     := '0';
  signal penable  : std_logic                     := '0';
  signal paddr    : std_logic_vector(31 downto 0) := (others => '0');
  signal pwdata   : std_logic_vector(31 downto 0) := (others => '0');
  signal pwrite   : std_logic                     := '0';
  signal pstrb    : std_logic_vector(3 downto 0)  := (others => '0');
  signal pprot    : std_logic_vector(2 downto 0)  := PPROT_NORMAL;

  -- Observe the design and reference responses independently.
  signal prdata_dut  : std_logic_vector(31 downto 0);
  signal prdata_ref  : std_logic_vector(31 downto 0);
  signal pready_dut  : std_logic;
  signal pready_ref  : std_logic;
  signal pslverr_dut : std_logic;
  signal pslverr_ref : std_logic;

begin

  pclk <= not pclk after 5 ns;

  -- Apply the stimulus to the design under test.
  u_dut : entity work.peripheral_osvvm_design
    port map (
      pclk     => pclk,
      preset_n => preset_n,
      psel     => psel,
      penable  => penable,
      paddr    => paddr,
      pwdata   => pwdata,
      prdata   => prdata_dut,
      pwrite   => pwrite,
      pstrb    => pstrb,
      pprot    => pprot,
      pready   => pready_dut,
      pslverr  => pslverr_dut
    );

  -- Compute the reference response from the same stimulus.
  u_model : entity work.peripheral_osvvm_model
    port map (
      pclk     => pclk,
      preset_n => preset_n,
      psel     => psel,
      penable  => penable,
      paddr    => paddr,
      pwdata   => pwdata,
      prdata   => prdata_ref,
      pwrite   => pwrite,
      pstrb    => pstrb,
      pprot    => pprot,
      pready   => pready_ref,
      pslverr  => pslverr_ref
    );

  -- Drive transactions and check responses against expected values on rising pclk edges.
  p_stimulus : process

    -- Track the transaction categories exercised by this test.
    variable cov : bus_cov_bins_t := init_bus_cov;
    -- Initialize the bus controls and release reset.

    procedure reset_bus is
    begin

      preset_n <= '0'; psel <= '0'; penable <= '0'; paddr <= (others => '0'); pwdata <= (others => '0');

      for c in 0 to 2 loop wait until falling_edge(pclk); end loop;

      preset_n <= '1';
      wait until falling_edge(pclk);
      wait until falling_edge(pclk);

    end procedure reset_bus;

    -- Drive one APB4 access and verify completion.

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
    begin

      wait until falling_edge(pclk);
      psel    <= '1';
      penable <= '0';
      paddr   <= ADDR;
      pwdata  <= WDATA;
      pwrite  <= IS_WRITE;
      pstrb   <= STRB;
      wait until rising_edge(pclk);

      wait until falling_edge(pclk);
      penable <= '1';
      wait until rising_edge(pclk);

      while pready_dut /= '1' loop wait until rising_edge(pclk); end loop;

      -- Check the reported transfer status.
      a_pslverr_dut_match : assert pslverr_dut = EXP_ERR and pslverr_ref = EXP_ERR
        report "APB4 err mismatch" severity failure;

      if IS_WRITE = '0' and EXP_ERR = '0' then
        -- Verify the returned data against the expected value.
        a_prdata_dut_match : assert prdata_dut = EXP_DATA and prdata_ref = EXP_DATA
          report "APB4 read data mismatch" severity failure;
      end if;

      wait until falling_edge(pclk);
      psel    <= '0';
      penable <= '0';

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
      report "OSVVM PERIPHERAL APB4 coverage incomplete" severity failure;
    report "MPSoC-MSI osvvm PERIPHERAL APB4 PASS" severity note;
    finish;
    wait;

  end process p_stimulus;

end architecture test;
