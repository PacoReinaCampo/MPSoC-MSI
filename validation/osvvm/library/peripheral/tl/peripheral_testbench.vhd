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
--              TileLink TL-UL Bus Interface                                  --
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
  use work.peripheral_tl_pkg.all;
  use work.peripheral_osvvm_design_pkg.all;
  use work.peripheral_osvvm_model_pkg.all;

-- Drive the TileLink test sequence and compare the design with the reference model.

entity peripheral_osvvm_tb is
end entity peripheral_osvvm_tb;

-- Supply a common clock and stimulus to both implementations.

architecture test of peripheral_osvvm_tb is

  -- Clock, reset and stimulus shared by both TileLink instances.
  signal clk         : std_logic                     := '0';
  signal rst         : std_logic                     := '1';
  signal a_valid     : std_logic                     := '0';
  signal a_ready_dut : std_logic;
  signal a_ready_ref : std_logic;
  signal a_opcode    : std_logic_vector(2 downto 0)  := OPCODE_TL_A_GET;
  signal a_param     : std_logic_vector(2 downto 0)  := (others => '0');
  signal a_size      : std_logic_vector(2 downto 0)  := "010";
  signal a_source    : std_logic_vector(7 downto 0)  := x"03";
  signal a_address   : std_logic_vector(31 downto 0) := (others => '0');
  signal a_mask      : std_logic_vector(3 downto 0)  := (others => '0');
  signal a_data      : std_logic_vector(31 downto 0) := (others => '0');
  signal a_corrupt   : std_logic                     := '0';
  signal d_ready     : std_logic                     := '0';

  -- Observe the design and reference responses independently.
  signal d_valid_dut   : std_logic;
  signal d_valid_ref   : std_logic;
  signal d_opcode_dut  : std_logic_vector(2 downto 0);
  signal d_opcode_ref  : std_logic_vector(2 downto 0);
  signal d_param_dut   : std_logic_vector(1 downto 0);
  signal d_param_ref   : std_logic_vector(1 downto 0);
  signal d_size_dut    : std_logic_vector(2 downto 0);
  signal d_size_ref    : std_logic_vector(2 downto 0);
  signal d_source_dut  : std_logic_vector(7 downto 0);
  signal d_source_ref  : std_logic_vector(7 downto 0);
  signal d_sink_dut    : std_logic_vector(0 downto 0);
  signal d_sink_ref    : std_logic_vector(0 downto 0);
  signal d_denied_dut  : std_logic;
  signal d_denied_ref  : std_logic;
  signal d_data_dut    : std_logic_vector(31 downto 0);
  signal d_data_ref    : std_logic_vector(31 downto 0);
  signal d_corrupt_dut : std_logic;
  signal d_corrupt_ref : std_logic;

begin

  clk <= not clk after 5 ns;

  -- Apply the stimulus to the design under test.
  u_dut : entity work.peripheral_osvvm_design
    port map (
      clk       => clk,
      rst       => rst,
      a_valid   => a_valid,
      a_ready   => a_ready_dut,
      a_opcode  => a_opcode,
      a_param   => a_param,
      a_size    => a_size,
      a_source  => a_source,
      a_address => a_address,
      a_mask    => a_mask,
      a_data    => a_data,
      a_corrupt => a_corrupt,
      d_valid   => d_valid_dut,
      d_ready   => d_ready,
      d_opcode  => d_opcode_dut,
      d_param   => d_param_dut,
      d_size    => d_size_dut,
      d_source  => d_source_dut,
      d_sink    => d_sink_dut,
      d_denied  => d_denied_dut,
      d_data    => d_data_dut,
      d_corrupt => d_corrupt_dut
    );

  -- Compute the reference response from the same stimulus.
  u_model : entity work.peripheral_osvvm_model
    port map (
      clk       => clk,
      rst       => rst,
      a_valid   => a_valid,
      a_ready   => a_ready_ref,
      a_opcode  => a_opcode,
      a_param   => a_param,
      a_size    => a_size,
      a_source  => a_source,
      a_address => a_address,
      a_mask    => a_mask,
      a_data    => a_data,
      a_corrupt => a_corrupt,
      d_valid   => d_valid_ref,
      d_ready   => d_ready,
      d_opcode  => d_opcode_ref,
      d_param   => d_param_ref,
      d_size    => d_size_ref,
      d_source  => d_source_ref,
      d_sink    => d_sink_ref,
      d_denied  => d_denied_ref,
      d_data    => d_data_ref,
      d_corrupt => d_corrupt_ref
    );

  -- Drive transactions and check responses against expected values on rising clk edges.
  p_stimulus : process

    -- Track the transaction categories exercised by this test.
    variable cov : bus_cov_bins_t := init_bus_cov;
    -- Initialize the bus controls and release reset.

    procedure reset_bus is
    begin

      rst <= '1'; a_valid <= '0'; d_ready <= '0';

      for c in 0 to 2 loop wait until falling_edge(clk); end loop;

      rst <= '0';
      wait until falling_edge(clk);
      wait until falling_edge(clk);

    end procedure reset_bus;

    -- Drive one TileLink access and verify completion.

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

      wait until falling_edge(clk);
      a_valid   <= '1';
      a_address <= ADDR;
      a_mask    <= STRB;
      a_data    <= WDATA;

      if IS_WRITE = '1' then
        if STRB = "1111" then a_opcode <= OPCODE_TL_A_PUTFULLDATA; else a_opcode <= OPCODE_TL_A_PUTPARTIALDATA; end if;
      else
        a_opcode <= OPCODE_TL_A_GET;
      end if;

      wait until rising_edge(clk);

      while a_ready_dut /= '1' loop wait until rising_edge(clk); end loop;

      wait until falling_edge(clk);
      a_valid <= '0';
      d_ready <= '1';
      wait until rising_edge(clk);

      while d_valid_dut /= '1' loop wait until rising_edge(clk); end loop;

      -- Check the reported transfer status.
      a_d_denied_dut_match : assert d_denied_dut = EXP_ERR and d_denied_ref = EXP_ERR
        report "TL err mismatch" severity failure;

      if IS_WRITE = '0' and EXP_ERR = '0' then
        -- Verify the returned data against the expected value.
        a_d_data_dut_match : assert d_data_dut = EXP_DATA and d_data_ref = EXP_DATA
          report "TL read data mismatch" severity failure;
      end if;

      wait until falling_edge(clk);
      d_ready <= '0';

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
      report "OSVVM PERIPHERAL TL coverage incomplete" severity failure;
    report "MPSoC-MSI osvvm PERIPHERAL TL PASS" severity note;
    finish;
    wait;

  end process p_stimulus;

end architecture test;
