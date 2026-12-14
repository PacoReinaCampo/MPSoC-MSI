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
use work.peripheral_apb4_pkg.all;

package peripheral_types_model_pkg is
  component peripheral_types_model is
    port (
    PCLK    : in  std_logic;
    PRESETn : in  std_logic;
    PSEL    : in  std_logic;
    PENABLE : in  std_logic;
    PADDR   : in  std_logic_vector(31 downto 0);
    PWDATA  : in  std_logic_vector(31 downto 0);
    PRDATA  : out std_logic_vector(31 downto 0);
    PWRITE  : in  std_logic;
    PSTRB   : in  std_logic_vector(3 downto 0);
    PPROT   : in  std_logic_vector(2 downto 0);
    PREADY  : out std_logic;
    PSLVERR : out std_logic
    );
  end component peripheral_types_model;

  procedure check_bus_resp(
    constant label_s    : in string;
    constant dut_err    : in std_logic;
    constant ref_err    : in std_logic;
    constant exp_err    : in std_logic;
    constant check_data : in boolean;
    constant dut_data   : in std_logic_vector(31 downto 0);
    constant ref_data   : in std_logic_vector(31 downto 0);
    constant exp_data   : in std_logic_vector(31 downto 0)
  );
end package peripheral_types_model_pkg;

package body peripheral_types_model_pkg is
  procedure check_bus_resp(
    constant label_s    : in string;
    constant dut_err    : in std_logic;
    constant ref_err    : in std_logic;
    constant exp_err    : in std_logic;
    constant check_data : in boolean;
    constant dut_data   : in std_logic_vector(31 downto 0);
    constant ref_data   : in std_logic_vector(31 downto 0);
    constant exp_data   : in std_logic_vector(31 downto 0)
  ) is
  begin
    assert dut_err = exp_err and ref_err = exp_err
      report "Bus error mismatch in " & label_s severity failure;
    if check_data and exp_err = '0' then
      assert dut_data = exp_data and ref_data = exp_data
        report "Bus data mismatch in " & label_s &
               " dut=" & to_hstring(dut_data) & " ref=" & to_hstring(ref_data) &
               " exp=" & to_hstring(exp_data)
        severity failure;
    end if;
  end procedure;
end package body peripheral_types_model_pkg;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.peripheral_apb4_pkg.all;

entity peripheral_types_model is
  port (
    PCLK    : in  std_logic;
    PRESETn : in  std_logic;
    PSEL    : in  std_logic;
    PENABLE : in  std_logic;
    PADDR   : in  std_logic_vector(31 downto 0);
    PWDATA  : in  std_logic_vector(31 downto 0);
    PRDATA  : out std_logic_vector(31 downto 0);
    PWRITE  : in  std_logic;
    PSTRB   : in  std_logic_vector(3 downto 0);
    PPROT   : in  std_logic_vector(2 downto 0);
    PREADY  : out std_logic;
    PSLVERR : out std_logic
  );
end entity peripheral_types_model;

architecture behavioral of peripheral_types_model is
  type mem_t is array (0 to 511) of std_logic_vector(31 downto 0);
  signal memory : mem_t := (others => (others => '0'));
  signal oob    : std_logic;
  signal idx    : integer range 0 to 511;
begin
  oob     <= '1' when (PADDR(31 downto 11) /= (20 downto 0 => '0')) else '0';
  idx     <= to_integer(unsigned(PADDR(10 downto 2)));
  PREADY  <= PSEL and PENABLE;
  PSLVERR <= PRESP_SLVERR when (PSEL = '1' and oob = '1') else PRESP_OKAY;
  PRDATA  <= memory(idx) when (PSEL = '1' and PWRITE = '0' and oob = '0') else (others => '0');

  process (PCLK, PRESETn)
    variable word_v : std_logic_vector(31 downto 0);
  begin
    if (PRESETn = '0') then
      memory <= (others => (others => '0'));
    elsif rising_edge(PCLK) then
      if (PSEL = '1' and PENABLE = '1' and PWRITE = '1' and oob = '0') then
        word_v := memory(idx);
        for lane in 0 to 3 loop
          if PSTRB(lane) = '1' then
            word_v(8 * lane + 7 downto 8 * lane) := PWDATA(8 * lane + 7 downto 8 * lane);
          end if;
        end loop;
        memory(idx) <= word_v;
      end if;
    end if;
  end process;
end architecture behavioral;
