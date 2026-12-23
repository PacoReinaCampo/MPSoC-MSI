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

-- Drive the Wishbone test sequence and compare the design with the reference model.

entity peripheral_types_tb is
end entity peripheral_types_tb;

-- Supply a common clock and stimulus to both implementations.

architecture test of peripheral_types_tb is

  -- Clock, reset and stimulus shared by both Wishbone instances.
  signal wb_clk_i : std_logic                     := '0';
  signal wb_rst_i : std_logic                     := '1';
  signal wb_adr_i : std_logic_vector(31 downto 0) := (others => '0');
  signal wb_dat_i : std_logic_vector(31 downto 0) := (others => '0');
  signal wb_sel_i : std_logic_vector(3 downto 0)  := (others => '0');
  signal wb_we_i  : std_logic                     := '0';
  signal wb_cyc_i : std_logic                     := '0';
  signal wb_stb_i : std_logic                     := '0';
  signal wb_cti_i : std_logic_vector(2 downto 0)  := CTI_CLASSIC;
  signal wb_bte_i : std_logic_vector(1 downto 0)  := BTE_LINEAR;

  -- Observe the design and reference responses independently.
  signal wb_dat_o_dut : std_logic_vector(31 downto 0);
  signal wb_dat_o_ref : std_logic_vector(31 downto 0);
  signal wb_ack_o_dut : std_logic;
  signal wb_ack_o_ref : std_logic;
  signal wb_err_o_dut : std_logic;
  signal wb_err_o_ref : std_logic;
  signal wb_rty_o_dut : std_logic;
  signal wb_rty_o_ref : std_logic;

begin

  wb_clk_i <= not wb_clk_i after 5 ns;

  -- Apply the stimulus to the design under test.
  u_dut : entity work.peripheral_types_design
    port map (
      wb_clk_i => wb_clk_i,
      wb_rst_i => wb_rst_i,
      wb_adr_i => wb_adr_i,
      wb_dat_i => wb_dat_i,
      wb_sel_i => wb_sel_i,
      wb_we_i  => wb_we_i,
      wb_cyc_i => wb_cyc_i,
      wb_stb_i => wb_stb_i,
      wb_cti_i => wb_cti_i,
      wb_bte_i => wb_bte_i,
      wb_dat_o => wb_dat_o_dut,
      wb_ack_o => wb_ack_o_dut,
      wb_err_o => wb_err_o_dut,
      wb_rty_o => wb_rty_o_dut
    );

  -- Compute the reference response from the same stimulus.
  u_model : entity work.peripheral_types_model
    port map (
      wb_clk_i => wb_clk_i,
      wb_rst_i => wb_rst_i,
      wb_adr_i => wb_adr_i,
      wb_dat_i => wb_dat_i,
      wb_sel_i => wb_sel_i,
      wb_we_i  => wb_we_i,
      wb_cyc_i => wb_cyc_i,
      wb_stb_i => wb_stb_i,
      wb_cti_i => wb_cti_i,
      wb_bte_i => wb_bte_i,
      wb_dat_o => wb_dat_o_ref,
      wb_ack_o => wb_ack_o_ref,
      wb_err_o => wb_err_o_ref,
      wb_rty_o => wb_rty_o_ref
    );

  -- Drive transactions and check responses against expected values on rising wb_clk_i edges.
  p_stimulus : process

    -- Initialize the bus controls and release reset.

    procedure reset_bus is
    begin

      wb_rst_i <= '1'; wb_cyc_i <= '0'; wb_stb_i <= '0'; wb_we_i <= READING;

      for c in 0 to 2 loop wait until falling_edge(wb_clk_i); end loop;

      wb_rst_i <= '0';
      wait until falling_edge(wb_clk_i);
      wait until falling_edge(wb_clk_i);

    end procedure reset_bus;

    -- Drive one Wishbone access and verify completion.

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

      wait until falling_edge(wb_clk_i);
      wb_adr_i <= ADDR;
      wb_dat_i <= WDATA;
      wb_sel_i <= STRB;
      wb_we_i  <= IS_WRITE;
      wb_cyc_i <= '1';
      wb_stb_i <= '1';
      wait until rising_edge(wb_clk_i);

      while wb_ack_o_dut = '0' and wb_err_o_dut = '0' loop

        wait until rising_edge(wb_clk_i);

      end loop;

      -- Check the reported transfer status.
      a_wb_err_o_dut_match : assert wb_err_o_dut = EXP_ERR and wb_err_o_ref = EXP_ERR
        report "WB err mismatch" severity failure;

      if IS_WRITE = '0' and EXP_ERR = '0' then
        -- Verify the returned data against the expected value.
        a_wb_dat_o_dut_match : assert wb_dat_o_dut = EXP_DATA and wb_dat_o_ref = EXP_DATA
          report "WB read data mismatch" severity failure;
      end if;

      wait until falling_edge(wb_clk_i);
      wb_cyc_i <= '0';
      wb_stb_i <= '0';
      wait until rising_edge(wb_clk_i);

    end procedure bus_access;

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

  end process p_stimulus;

end architecture test;
