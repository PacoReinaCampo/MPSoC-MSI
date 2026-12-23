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
--              Peripheral-BFM for MPSoC                                      --
--              Bus Functional Model Slave                                    --
--              AMBA4 APB Bus Interface                                       --
--                                                                            --
--------------------------------------------------------------------------------

-- Copyright (c) 2018-2019 by the author(s)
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
  use work.vhdl_pkg.all;
  use work.peripheral_apb4_pkg.all;

-- Service APB4 transactions against a local memory.

entity peripheral_bfm_slave_apb4 is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN      : integer := 32;
    XLEN      : integer := 32;
    MEM_DEPTH : integer := 256
  );
  port (
    -- Global Signals
    preset_n : in    std_logic;
    pclk     : in    std_logic;

    -- APB4 Slave Interface
    psel    : in    std_logic;
    penable : in    std_logic;
    paddr   : in    std_logic_vector(PLEN - 1 downto 0);
    pwdata  : in    std_logic_vector(XLEN - 1 downto 0);
    prdata  : out   std_logic_vector(XLEN - 1 downto 0);
    pwrite  : in    std_logic;
    pstrb   : in    std_logic_vector(XLEN / 8 - 1 downto 0);
    pprot   : in    std_logic_vector(2 downto 0);
    pready  : out   std_logic;
    pslverr : out   std_logic
  );
end entity peripheral_bfm_slave_apb4;

-- Implement the target address decode, memory access and bus response.

architecture rtl of peripheral_bfm_slave_apb4 is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  -- Derive the memory geometry from the bus width.
  constant BYTES_PER_WORD : integer := XLEN / 8;
  constant WORD_SHIFT     : integer := sel_bits(BYTES_PER_WORD);
  constant IDX_BITS       : integer := sel_bits(MEM_DEPTH);

  ------------------------------------------------------------------------------
  -- Internal signals
  ------------------------------------------------------------------------------

  -- Local memory and bus response state.
  signal mem      : std_logic_matrix_t(0 to MEM_DEPTH - 1)(XLEN - 1 downto 0) := (others => (others => '0'));
  signal addr_idx : std_logic_vector(IDX_BITS - 1 downto 0);

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  addr_idx <= paddr(WORD_SHIFT + IDX_BITS - 1 downto WORD_SHIFT);

  pready  <= '1';
  pslverr <= PRESP_OKAY;
  prdata  <= mem(to_integer(unsigned(addr_idx))) when (psel = '1' and pwrite = '0') else (others => '0');

  -- Service transfers to the local memory on rising pclk edges.
  p_service_request : process (pclk)
  begin

    if (rising_edge(pclk)) then
      if (psel = '1' and penable = '1' and pwrite = '1') then

        for b in 0 to BYTES_PER_WORD - 1 loop

          if (pstrb(b) = '1') then
            mem(to_integer(unsigned(addr_idx)))((b + 1) * 8 - 1 downto b * 8) <= pwdata((b + 1) * 8 - 1 downto b * 8);
          end if;

        end loop;

      end if;
    end if;

  end process p_service_request;

end architecture rtl;
