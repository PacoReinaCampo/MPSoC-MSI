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
  use work.peripheral_ahb4_pkg.all;

-- Define the AHB4 reference interface and transaction vectors.
package peripheral_types_model_pkg is

  component peripheral_types_model is
    port (
      -- AHB4 clock, active-low reset and transfer signals.
      hclk      : in    std_logic;
      hreset_n  : in    std_logic;
      hsel      : in    std_logic;
      haddr     : in    std_logic_vector(31 downto 0);
      hwdata    : in    std_logic_vector(31 downto 0);
      hrdata    : out   std_logic_vector(31 downto 0);
      hwrite    : in    std_logic;
      hsize     : in    std_logic_vector(2 downto 0);
      hburst    : in    std_logic_vector(2 downto 0);
      hprot     : in    std_logic_vector(3 downto 0);
      htrans    : in    std_logic_vector(1 downto 0);
      hmastlock : in    std_logic;
      hready    : in    std_logic;
      hreadyout : out   std_logic;
      hresp     : out   std_logic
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
  constant BUS_TEST_VECTOR : bus_cases_t(0 to 6) := ((true,  x"00000004", "1111", x"12345678", x"00000000", '0'), (true,  x"00000008", "1111", x"96A55A69", x"00000000", '0'), (true,  x"00000404", "1111", x"CAFEBABE", x"00000000", '0'), (false, x"00000004", "1111", x"00000000", x"12345678", '0'), (false, x"00000008", "1111", x"00000000", x"96A55A69", '0'), (false, x"00000404", "1111", x"00000000", x"CAFEBABE", '0'), (false, x"00000800", "1111", x"00000000", x"00000000", '1'));

end package peripheral_types_model_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.peripheral_ahb4_pkg.all;

-- Model the expected AHB4 data and responses for the testbench.

entity peripheral_types_model is
  port (
    -- AHB4 clock, active-low reset and transfer signals.
    hclk      : in    std_logic;
    hreset_n  : in    std_logic;
    hsel      : in    std_logic;
    haddr     : in    std_logic_vector(31 downto 0);
    hwdata    : in    std_logic_vector(31 downto 0);
    hrdata    : out   std_logic_vector(31 downto 0);
    hwrite    : in    std_logic;
    hsize     : in    std_logic_vector(2 downto 0);
    hburst    : in    std_logic_vector(2 downto 0);
    hprot     : in    std_logic_vector(3 downto 0);
    htrans    : in    std_logic_vector(1 downto 0);
    hmastlock : in    std_logic;
    hready    : in    std_logic;
    hreadyout : out   std_logic;
    hresp     : out   std_logic
  );
end entity peripheral_types_model;

-- Track memory contents and derive the expected response to each access.

architecture behavioral of peripheral_types_model is

  -- Store the addressable words in the memory model.

  type mem_t is array (0 to 511) of std_logic_vector(31 downto 0);

  -- Reference storage and registered response signals.
  signal memory   : mem_t                         := (others => (others => '0'));
  signal active_q : std_logic                     := '0';
  signal write_q  : std_logic                     := '0';
  signal idx_q    : integer range 0 to 511        := 0;
  signal rdata_q  : std_logic_vector(31 downto 0) := (others => '0');
  signal resp_q   : std_logic                     := HRESP_OKAY;

begin

  hreadyout <= '1';
  hresp     <= resp_q;
  hrdata    <= rdata_q;

  -- Model the memory access and response on rising hclk edges with asynchronous reset.
  p_reference_memory : process (hclk, hreset_n)

    -- Detect addresses outside the memory window.
    variable addr_oob : boolean;
    variable idx_in   : integer range 0 to 511;

  begin

    if (hreset_n = '0') then
      memory   <= (others => (others => '0'));
      active_q <= '0';
      write_q  <= '0';
      idx_q    <= 0;
      rdata_q  <= (others => '0');
      resp_q   <= HRESP_OKAY;
    elsif rising_edge(hclk) then
      if (hready = '1') then
        if (active_q = '1' and write_q = '1') then
          memory(idx_q) <= hwdata;
        end if;

        if (hsel = '1' and (htrans = HTRANS_NONSEQ or htrans = HTRANS_SEQ)) then
          addr_oob := (haddr(31 downto 11) /= (20 downto 0 => '0'));
          idx_in   := to_integer(unsigned(haddr(10 downto 2)));
          if addr_oob then
            active_q <= '0';
            write_q  <= '0';
            resp_q   <= HRESP_ERROR;
            rdata_q  <= (others => '0');
          else
            active_q <= '1';
            write_q  <= hwrite;
            idx_q    <= idx_in;
            resp_q   <= HRESP_OKAY;
            if (hwrite = '0') then
              rdata_q <= memory(idx_in);
            end if;
          end if;
        else
          active_q <= '0';
          write_q  <= '0';
          resp_q   <= HRESP_OKAY;
        end if;
      end if;
    end if;

  end process p_reference_memory;

end architecture behavioral;
