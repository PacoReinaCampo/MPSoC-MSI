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
--              Procedures PERIPHERAL Model Package & Reference               --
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
  use work.peripheral_wb_pkg.all;

-- Define the Wishbone reference interface and test support routines.
package peripheral_types_model_pkg is

  component peripheral_types_model is
    port (
      -- Wishbone clock, reset and transfer signals.
      wb_clk_i : in    std_logic;
      wb_rst_i : in    std_logic;
      wb_adr_i : in    std_logic_vector(31 downto 0);
      wb_dat_i : in    std_logic_vector(31 downto 0);
      wb_dat_o : out   std_logic_vector(31 downto 0);
      wb_sel_i : in    std_logic_vector(3 downto 0);
      wb_we_i  : in    std_logic;
      wb_cyc_i : in    std_logic;
      wb_stb_i : in    std_logic;
      wb_cti_i : in    std_logic_vector(2 downto 0);
      wb_bte_i : in    std_logic_vector(1 downto 0);
      wb_ack_o : out   std_logic;
      wb_err_o : out   std_logic;
      wb_rty_o : out   std_logic
    );
  end component peripheral_types_model;

  -- Check status and applicable data against the expected result.

  procedure check_bus_resp (
    -- Identify the transfer and supply the values used for checking.
    constant LABEL_S    : in string;
    constant DUT_ERR    : in std_logic;
    constant REF_ERR    : in std_logic;
    constant EXP_ERR    : in std_logic;
    constant CHECK_DATA : in boolean;
    constant DUT_DATA   : in std_logic_vector(31 downto 0);
    constant REF_DATA   : in std_logic_vector(31 downto 0);
    constant EXP_DATA   : in std_logic_vector(31 downto 0)
  );

end package peripheral_types_model_pkg;

-- Check the observed responses against the expected values.

package body peripheral_types_model_pkg is

  -- Check status and applicable data against the expected result.

  procedure check_bus_resp (
    -- Identify the transfer and supply the values used for checking.
    constant LABEL_S    : in string;
    constant DUT_ERR    : in std_logic;
    constant REF_ERR    : in std_logic;
    constant EXP_ERR    : in std_logic;
    constant CHECK_DATA : in boolean;
    constant DUT_DATA   : in std_logic_vector(31 downto 0);
    constant REF_DATA   : in std_logic_vector(31 downto 0);
    constant EXP_DATA   : in std_logic_vector(31 downto 0)
  ) is
  begin

    -- Check the reported transfer status.
    a_dut_err_match : assert DUT_ERR = EXP_ERR and REF_ERR = EXP_ERR
      report "Bus error mismatch in " & LABEL_S severity failure;

    if CHECK_DATA and EXP_ERR = '0' then
      -- Verify the returned data against the expected value.
      a_dut_data_match : assert DUT_DATA = EXP_DATA and REF_DATA = EXP_DATA
        report "Bus data mismatch in " & LABEL_S &
               " dut=" & to_hstring(DUT_DATA) & " ref=" & to_hstring(REF_DATA) &
               " exp=" & to_hstring(EXP_DATA)
        severity failure;
    end if;

  end procedure check_bus_resp;

end package body peripheral_types_model_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.peripheral_wb_pkg.all;

-- Model the expected Wishbone data and responses for the testbench.

entity peripheral_types_model is
  port (
    -- Wishbone clock, reset and transfer signals.
    wb_clk_i : in    std_logic;
    wb_rst_i : in    std_logic;
    wb_adr_i : in    std_logic_vector(31 downto 0);
    wb_dat_i : in    std_logic_vector(31 downto 0);
    wb_dat_o : out   std_logic_vector(31 downto 0);
    wb_sel_i : in    std_logic_vector(3 downto 0);
    wb_we_i  : in    std_logic;
    wb_cyc_i : in    std_logic;
    wb_stb_i : in    std_logic;
    wb_cti_i : in    std_logic_vector(2 downto 0);
    wb_bte_i : in    std_logic_vector(1 downto 0);
    wb_ack_o : out   std_logic;
    wb_err_o : out   std_logic;
    wb_rty_o : out   std_logic
  );
end entity peripheral_types_model;

-- Track memory contents and derive the expected response to each access.

architecture behavioral of peripheral_types_model is

  -- Store the addressable words in the memory model.

  type mem_t is array (0 to 511) of std_logic_vector(31 downto 0);

  -- Reference storage and registered response signals.
  signal memory  : mem_t                         := (others => (others => '0'));
  signal dat_o_q : std_logic_vector(31 downto 0) := (others => '0');
  signal ack_o_q : std_logic                     := '0';
  signal err_o_q : std_logic                     := '0';

begin

  wb_dat_o <= dat_o_q;
  wb_ack_o <= ack_o_q;
  wb_err_o <= err_o_q;
  wb_rty_o <= '0';

  -- Model the memory access and response on rising wb_clk_i edges with asynchronous reset.
  p_reference_memory : process (wb_clk_i, wb_rst_i)

    -- Decoded word index and local memory access values.
    variable idx    : integer range 0 to 511;
    variable oob    : boolean;
    variable word_v : std_logic_vector(31 downto 0);

  begin

    if (wb_rst_i = '1') then
      memory  <= (others => (others => '0'));
      dat_o_q <= (others => '0');
      ack_o_q <= '0';
      err_o_q <= '0';
    elsif rising_edge(wb_clk_i) then
      ack_o_q <= '0';
      err_o_q <= '0';
      if (wb_cyc_i = '1' and wb_stb_i = '1' and ack_o_q = '0' and err_o_q = '0') then
        oob := (wb_adr_i(31 downto 11) /= (20 downto 0 => '0'));
        idx := to_integer(unsigned(wb_adr_i(10 downto 2)));
        if oob then
          err_o_q <= '1';
          dat_o_q <= (others => '0');
        else
          ack_o_q <= '1';
          if (wb_we_i = WRITING) then
            word_v := memory(idx);

            for lane in 0 to 3 loop

              if wb_sel_i(lane) = '1' then
                word_v(8 * lane + 7 downto 8 * lane) := wb_dat_i(8 * lane + 7 downto 8 * lane);
              end if;

            end loop;

            memory(idx) <= word_v;
          else
            dat_o_q <= memory(idx);
          end if;
        end if;
      end if;
    end if;

  end process p_reference_memory;

end architecture behavioral;
