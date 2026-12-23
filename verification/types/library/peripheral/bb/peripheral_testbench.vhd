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

-- Drive the BB test sequence and compare the design with the reference model.

entity peripheral_types_tb is
end entity peripheral_types_tb;

-- Supply a common clock and stimulus to both implementations.

architecture test of peripheral_types_tb is

  -- Clock, reset and stimulus shared by both BB instances.
  signal mclk     : std_logic                                    := '0';
  signal puc_rst  : std_logic                                    := '1';
  signal per_addr : std_logic_vector(BB_ADDR_WIDTH - 1 downto 0) := (others => '0');
  signal per_en   : std_logic                                    := '0';
  signal per_we   : std_logic_vector(BB_WE_WIDTH - 1 downto 0)   := "00";
  signal per_din  : std_logic_vector(BB_DATA_WIDTH - 1 downto 0) := (others => '0');

  -- Observe the design and reference responses independently.
  signal per_dout_dut : std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
  signal per_dout_ref : std_logic_vector(BB_DATA_WIDTH - 1 downto 0);

begin

  mclk <= not mclk after 5 ns;

  -- Apply the stimulus to the design under test.
  u_dut : entity work.peripheral_types_design
    port map (
      per_dout => per_dout_dut,
      mclk     => mclk,
      per_addr => per_addr,
      per_din  => per_din,
      per_en   => per_en,
      per_we   => per_we,
      puc_rst  => puc_rst
    );

  -- Compute the reference response from the same stimulus.
  u_model : entity work.peripheral_types_model
    port map (
      per_dout => per_dout_ref,
      mclk     => mclk,
      per_addr => per_addr,
      per_din  => per_din,
      per_en   => per_en,
      per_we   => per_we,
      puc_rst  => puc_rst
    );

  -- Drive transactions and check responses against expected values on rising mclk edges.
  p_stimulus : process
  begin

    puc_rst <= '1'; per_en <= '0'; per_we <= "00"; per_addr <= (others => '0'); per_din <= (others => '0');

    for c in 0 to 2 loop wait until falling_edge(mclk); end loop;

    puc_rst <= '0';
    wait until falling_edge(mclk);
    wait until falling_edge(mclk);

    for i in BUS_TEST_VECTOR'range loop

      wait until falling_edge(mclk);
      per_addr <= BUS_TEST_VECTOR(i).addr;
      per_en   <= '1';
      per_din  <= BUS_TEST_VECTOR(i).wdata;

      if BUS_TEST_VECTOR(i).is_write then per_we <= BUS_TEST_VECTOR(i).strb; else per_we <= "00"; end if;

      wait for 1 ns;
      -- Verify the returned data against the expected value.
      a_per_dout_dut_match : assert per_dout_dut = BUS_TEST_VECTOR(i).exp_data report "Types PERIPHERAL BB DUT mismatch" severity failure;
      -- Verify the returned data against the expected value.
      a_per_dout_ref_match : assert per_dout_ref = BUS_TEST_VECTOR(i).exp_data report "Types PERIPHERAL BB REF mismatch" severity failure;
      wait until rising_edge(mclk);
      wait until falling_edge(mclk);
      per_en <= '0';
      per_we <= "00";

    end loop;

    report "MPSoC-MSI types PERIPHERAL BB PASS" severity note;
    finish;
    wait;

  end process p_stimulus;

end architecture test;
