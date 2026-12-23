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
  use work.peripheral_ahb4_pkg.all;
  use work.peripheral_types_design_pkg.all;
  use work.peripheral_types_model_pkg.all;

-- Drive the AHB4 test sequence and compare the design with the reference model.

entity peripheral_types_tb is
end entity peripheral_types_tb;

-- Supply a common clock and stimulus to both implementations.

architecture test of peripheral_types_tb is

  -- Clock, reset and stimulus shared by both AHB4 instances.
  signal hclk      : std_logic                     := '0';
  signal hreset_n  : std_logic                     := '0';
  signal req_valid : std_logic                     := '0';
  signal req_write : std_logic                     := '0';
  signal req_addr  : std_logic_vector(31 downto 0) := (others => '0');
  signal req_wdata : std_logic_vector(31 downto 0) := (others => '0');
  signal req_strb  : std_logic_vector(3 downto 0)  := (others => '0');

  -- Observe the design and reference responses independently.
  signal req_ready_dut : std_logic;
  signal req_ready_ref : std_logic;
  signal rsp_valid_dut : std_logic;
  signal rsp_valid_ref : std_logic;
  signal rsp_rdata_dut : std_logic_vector(31 downto 0);
  signal rsp_rdata_ref : std_logic_vector(31 downto 0);
  signal rsp_err_dut   : std_logic;
  signal rsp_err_ref   : std_logic;

begin

  hclk <= not hclk after 5 ns;

  -- Apply the stimulus to the design under test.
  u_dut : entity work.peripheral_types_design
    port map (
      hclk      => hclk,
      hreset_n  => hreset_n,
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

  -- Compute the reference response from the same stimulus.
  u_model : entity work.peripheral_types_model
    port map (
      hclk      => hclk,
      hreset_n  => hreset_n,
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

  -- Drive transactions and check responses against expected values on rising hclk edges.
  p_stimulus : process

    -- Initialize the bus controls and release reset.

    procedure reset_bus is
    begin

      hreset_n  <= '0';
      req_valid <= '0';
      req_write <= '0';
      req_addr  <= (others => '0');
      req_wdata <= (others => '0');
      req_strb  <= (others => '0');

      for c in 0 to 2 loop

        wait until falling_edge(hclk);

      end loop;

      hreset_n <= '1';
      wait until falling_edge(hclk);
      wait until falling_edge(hclk);

    end procedure reset_bus;

    -- Issue a host request and check its response.

    procedure host_access (
      -- Identify the transfer and supply the values used for checking.
      constant LABEL_S  : in string;
      constant ADDR     : in std_logic_vector(31 downto 0);
      constant WDATA    : in std_logic_vector(31 downto 0);
      constant STRB     : in std_logic_vector(3 downto 0);
      constant IS_WRITE : in std_logic;
      constant EXP_DATA : in std_logic_vector(31 downto 0);
      constant EXP_ERR  : in std_logic
    ) is

      -- Count clock cycles while waiting for completion.
      variable cycles : integer := 0;

    begin

      wait until falling_edge(hclk);

      while req_ready_dut /= '1' loop

        wait until falling_edge(hclk);

      end loop;

      req_valid <= '1';
      req_write <= IS_WRITE;
      req_addr  <= ADDR;
      req_wdata <= WDATA;
      req_strb  <= STRB;
      wait until rising_edge(hclk);
      wait until falling_edge(hclk);
      req_valid <= '0';

      wait until rising_edge(hclk);

      while rsp_valid_dut /= '1' and cycles < 32 loop

        wait until rising_edge(hclk);
        cycles := cycles + 1;

      end loop;

      -- Require a valid response before the wait limit expires.
      a_response_timeout : assert rsp_valid_dut = '1' report "BFM AHB4 timeout" severity failure;
      -- Check the reported transfer status.
      a_rsp_err_dut_match : assert rsp_err_dut = EXP_ERR and rsp_err_ref = EXP_ERR
        report "BFM err mismatch" severity failure;

      if IS_WRITE = '0' and EXP_ERR = '0' then
        -- Verify the returned data against the expected value.
        a_rsp_rdata_dut_match : assert rsp_rdata_dut = EXP_DATA and rsp_rdata_ref = EXP_DATA
          report "BFM read data mismatch" severity failure;
      end if;

    end procedure host_access;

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

    report "MPSoC-MSI types BFM AHB4 PASS" severity note;
    finish;
    wait;

  end process p_stimulus;

end architecture test;
