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
--              Types PERIPHERAL Model Package & Reference                    --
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

-- Define the APB4 reference interface and transaction vectors.
package peripheral_types_model_pkg is

  component peripheral_types_model is
    port (
      -- APB4 clock, active-low reset and transfer signals.
      pclk     : in    std_logic;
      preset_n : in    std_logic;
      psel     : in    std_logic;
      penable  : in    std_logic;
      paddr    : in    std_logic_vector(31 downto 0);
      pwdata   : in    std_logic_vector(31 downto 0);
      prdata   : out   std_logic_vector(31 downto 0);
      pwrite   : in    std_logic;
      pstrb    : in    std_logic_vector(3 downto 0);
      pprot    : in    std_logic_vector(2 downto 0);
      pready   : out   std_logic;
      pslverr  : out   std_logic
    );
  end component peripheral_types_model;

  -- Bundle one test transfer with its expected result.

  type bus_tx_t is record
    -- Direction, address, payload and expected response.
    is_write : boolean;
    addr     : std_logic_vector(31 downto 0);
    strb     : std_logic_vector(3 downto 0);
    wdata    : std_logic_vector(31 downto 0);
    exp_data : std_logic_vector(31 downto 0);
    exp_err  : std_logic;
  end record;

  -- Keep the transactions in stimulus order.

  type bus_cases_t is array (natural range <>) of bus_tx_t;

  -- Apply the writes and readbacks in the specified order.
  constant BUS_TEST_VECTOR : bus_cases_t(0 to 6) := ((true,  x"00000004", "1111", x"12345678", x"00000000", '0'), (true,  x"00000404", "1111", x"CAFEBABE", x"00000000", '0'), (false, x"00000004", "1111", x"00000000", x"12345678", '0'), (false, x"00000404", "1111", x"00000000", x"CAFEBABE", '0'), (true,  x"00000404", "0101", x"00AA00BB", x"00000000", '0'), (false, x"00000404", "1111", x"00000000", x"CAAABABB", '0'), (false, x"00000800", "1111", x"00000000", x"00000000", '1'));

end package peripheral_types_model_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.peripheral_apb4_pkg.all;

-- Model the expected APB4 data and responses for the testbench.

entity peripheral_types_model is
  port (
    -- APB4 clock, active-low reset and transfer signals.
    pclk     : in    std_logic;
    preset_n : in    std_logic;
    psel     : in    std_logic;
    penable  : in    std_logic;
    paddr    : in    std_logic_vector(31 downto 0);
    pwdata   : in    std_logic_vector(31 downto 0);
    prdata   : out   std_logic_vector(31 downto 0);
    pwrite   : in    std_logic;
    pstrb    : in    std_logic_vector(3 downto 0);
    pprot    : in    std_logic_vector(2 downto 0);
    pready   : out   std_logic;
    pslverr  : out   std_logic
  );
end entity peripheral_types_model;

-- Track memory contents and derive the expected response to each access.

architecture behavioral of peripheral_types_model is

  -- Store the addressable words in the memory model.

  type mem_t is array (0 to 511) of std_logic_vector(31 downto 0);

  -- Reference storage and registered response signals.
  signal memory : mem_t := (others => (others => '0'));
  signal oob    : std_logic;
  signal idx    : integer range 0 to 511;

begin

  oob     <= '1' when (paddr(31 downto 11) /= (20 downto 0 => '0')) else '0';
  idx     <= to_integer(unsigned(paddr(10 downto 2)));
  pready  <= psel and penable;
  pslverr <= PRESP_SLVERR when (psel = '1' and oob = '1') else PRESP_OKAY;
  prdata  <= memory(idx) when (psel = '1' and pwrite = '0' and oob = '0') else (others => '0');

  -- Model the memory access and response on rising pclk edges with asynchronous reset.
  p_reference_memory : process (pclk, preset_n)

    -- Assemble the updated word from enabled bytes.
    variable word_v : std_logic_vector(31 downto 0);

  begin

    if (preset_n = '0') then
      memory <= (others => (others => '0'));
    elsif rising_edge(pclk) then
      if (psel = '1' and penable = '1' and pwrite = '1' and oob = '0') then
        word_v := memory(idx);

        for lane in 0 to 3 loop

          if pstrb(lane) = '1' then
            word_v(8 * lane + 7 downto 8 * lane) := pwdata(8 * lane + 7 downto 8 * lane);
          end if;

        end loop;

        memory(idx) <= word_v;
      end if;
    end if;

  end process p_reference_memory;

end architecture behavioral;
