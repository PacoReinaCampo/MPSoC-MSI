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

entity peripheral_bfm_slave_apb4 is
  generic (
    PLEN      : integer := 32;
    XLEN      : integer := 32;
    MEM_DEPTH : integer := 256
    );
  port (
    -- Global Signals
    PRESETn : in std_logic;
    PCLK    : in std_logic;

    -- APB4 Slave Interface
    PSEL    : in  std_logic;
    PENABLE : in  std_logic;
    PADDR   : in  std_logic_vector(PLEN-1 downto 0);
    PWDATA  : in  std_logic_vector(XLEN-1 downto 0);
    PRDATA  : out std_logic_vector(XLEN-1 downto 0);
    PWRITE  : in  std_logic;
    PSTRB   : in  std_logic_vector(XLEN/8-1 downto 0);
    PPROT   : in  std_logic_vector(2 downto 0);
    PREADY  : out std_logic;
    PSLVERR : out std_logic
    );
end peripheral_bfm_slave_apb4;

architecture rtl of peripheral_bfm_slave_apb4 is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  constant BYTES_PER_WORD : integer := XLEN / 8;
  constant WORD_SHIFT     : integer := sel_bits(BYTES_PER_WORD);
  constant IDX_BITS       : integer := sel_bits(MEM_DEPTH);

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------

  signal mem      : std_logic_matrix(0 to MEM_DEPTH-1)(XLEN-1 downto 0) := (others => (others => '0'));
  signal addr_idx : std_logic_vector(IDX_BITS-1 downto 0);

begin
  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  addr_idx <= PADDR(WORD_SHIFT+IDX_BITS-1 downto WORD_SHIFT);

  PREADY  <= '1';
  PSLVERR <= PRESP_OKAY;
  PRDATA  <= mem(to_integer(unsigned(addr_idx))) when (PSEL = '1' and PWRITE = '0') else (others => '0');

  processing_0 : process (PCLK)
  begin
    if (rising_edge(PCLK)) then
      if (PSEL = '1' and PENABLE = '1' and PWRITE = '1') then
        for b in 0 to BYTES_PER_WORD - 1 loop
          if (PSTRB(b) = '1') then
            mem(to_integer(unsigned(addr_idx)))((b+1)*8-1 downto b*8) <= PWDATA((b+1)*8-1 downto b*8);
          end if;
        end loop;
      end if;
    end if;
  end process;

end rtl;
