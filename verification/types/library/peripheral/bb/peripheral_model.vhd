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
  use work.peripheral_bb_pkg.all;

-- Define the BB reference interface and transaction vectors.
package peripheral_types_model_pkg is

  component peripheral_types_model is
    generic (
      -- Address window and storage configuration for the reference target.
      BASE_ADDR : std_logic_vector(14 downto 0) := BB_BASE_ADDR
    );
    port (
      -- BB transfer control and response signals.
      per_dout : out   std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
      mclk     : in    std_logic;
      per_addr : in    std_logic_vector(BB_ADDR_WIDTH - 1 downto 0);
      per_din  : in    std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
      per_en   : in    std_logic;
      per_we   : in    std_logic_vector(BB_WE_WIDTH - 1 downto 0);
      puc_rst  : in    std_logic
    );
  end component peripheral_types_model;

  -- Bundle one test transfer with its expected result.

  type bus_tx_t is record
    -- Direction, address, payload and expected response.
    is_write : boolean;
    addr     : std_logic_vector(BB_ADDR_WIDTH - 1 downto 0);
    strb     : std_logic_vector(BB_WE_WIDTH - 1 downto 0);
    wdata    : std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
    exp_data : std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
  end record;

  -- Keep the transactions in stimulus order.

  type bus_cases_t is array (natural range <>) of bus_tx_t;

  -- Apply the writes and readbacks in the specified order.
  constant BUS_TEST_VECTOR : bus_cases_t(0 to 9) := ((false, "00000011001000", "00", x"0000", x"0000"), (true,  "00000011001000", "11", x"1234", x"0000"), (true,  "00000011001100", "11", x"CAFE", x"0000"), (false, "00000011001000", "00", x"0000", x"1234"), (false, "00000011001100", "00", x"0000", x"CAFE"), (true,  "00000011001000", "01", x"00EF", x"0000"), (false, "00000011001000", "00", x"0000", x"12EF"), (true,  "00000011001100", "10", x"5A00", x"0000"), (false, "00000011001100", "00", x"0000", x"5AFE"), (false, "00000000010000", "00", x"0000", x"0000"));

end package peripheral_types_model_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.peripheral_bb_pkg.all;

-- Model the expected BB data and responses for the testbench.

entity peripheral_types_model is
  generic (
    -- Address window and storage configuration for the reference target.
    BASE_ADDR : std_logic_vector(14 downto 0) := BB_BASE_ADDR
  );
  port (
    -- BB transfer control and response signals.
    per_dout : out   std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
    mclk     : in    std_logic;
    per_addr : in    std_logic_vector(BB_ADDR_WIDTH - 1 downto 0);
    per_din  : in    std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
    per_en   : in    std_logic;
    per_we   : in    std_logic_vector(BB_WE_WIDTH - 1 downto 0);
    puc_rst  : in    std_logic
  );
end entity peripheral_types_model;

-- Track memory contents and derive the expected response to each access.

architecture behavioral of peripheral_types_model is

  -- Store the addressable words in the memory model.

  type mem_t is array (0 to 7) of std_logic_vector(BB_DATA_WIDTH - 1 downto 0);

  -- Reference storage and registered response signals.
  signal memory : mem_t := (others => (others => '0'));
  signal sel    : std_logic;
  signal idx    : integer range 0 to 7;

begin

  sel <= '1' when (unsigned(per_addr) >= unsigned(BASE_ADDR(14 downto 1))
                    and unsigned(per_addr) < (unsigned(BASE_ADDR(14 downto 1)) + 8))
           else '0';
  idx <= to_integer(unsigned(per_addr) - unsigned(BASE_ADDR(14 downto 1)))
         when (unsigned(per_addr) >= unsigned(BASE_ADDR(14 downto 1))
                and unsigned(per_addr) < (unsigned(BASE_ADDR(14 downto 1)) + 8))
           else 0;

  per_dout <= memory(idx) when (per_en = '1' and per_we = "00" and sel = '1') else (others => '0');

  -- Model the memory access and response on rising mclk edges with asynchronous reset.
  p_reference_memory : process (mclk, puc_rst)

    -- Assemble the updated word from enabled bytes.
    variable word_v : std_logic_vector(BB_DATA_WIDTH - 1 downto 0);

  begin

    if (puc_rst = '1') then
      memory <= (others => (others => '0'));
    elsif rising_edge(mclk) then
      if (per_en = '1' and per_we /= "00" and sel = '1') then
        word_v := memory(idx);
        if per_we(0) = '1' then word_v( 7 downto 0) := per_din( 7 downto 0); end if;
        if per_we(1) = '1' then word_v(15 downto 8) := per_din(15 downto 8); end if;
        memory(idx)                                 <= word_v;
      end if;
    end if;

  end process p_reference_memory;

end architecture behavioral;
