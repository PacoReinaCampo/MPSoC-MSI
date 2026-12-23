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
--              BackBone Bus Interface                                        --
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

-- Service BB transactions against a local memory.

entity peripheral_bfm_slave_bb is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN      : integer := 14;
    XLEN      : integer := 16;
    MEM_DEPTH : integer := 256
  );
  port (
    -- Global Signals
    puc_rst : in    std_logic;
    mclk    : in    std_logic;

    -- BackBone Bus Target Interface
    per_addr : in    std_logic_vector(PLEN - 1 downto 0);
    per_en   : in    std_logic;
    per_we   : in    std_logic_vector(XLEN / 8 - 1 downto 0);
    per_din  : in    std_logic_vector(XLEN - 1 downto 0);
    per_dout : out   std_logic_vector(XLEN - 1 downto 0)
  );
end entity peripheral_bfm_slave_bb;

-- Implement the target address decode, memory access and bus response.

architecture rtl of peripheral_bfm_slave_bb is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  -- Derive the memory geometry from the bus width.
  constant BYTES_PER_WORD : integer := XLEN / 8;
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

  -- BackBone Bus per_addr is a 14-bit word address (logical byte address = {per_addr, 1'b0})
  addr_idx <= per_addr(IDX_BITS - 1 downto 0);

  -- BackBone Bus OR-bus combinational read: drives 0 when unselected or during write
  per_dout <= mem(to_integer(unsigned(addr_idx))) when (per_en = '1' and reduce_or(per_we) = '0') else (others => '0');

  -- Service transfers to the local memory on rising mclk edges with asynchronous reset.
  p_service_request : process (mclk, puc_rst)
  begin

    if (puc_rst = '1') then
      mem <= (others => (others => '0'));
    elsif (rising_edge(mclk)) then
      if (per_en = '1' and reduce_or(per_we) = '1') then

        for b in 0 to BYTES_PER_WORD - 1 loop

          if (per_we(b) = '1') then
            mem(to_integer(unsigned(addr_idx)))((b + 1) * 8 - 1 downto b * 8) <= per_din((b + 1) * 8 - 1 downto b * 8);
          end if;

        end loop;

      end if;
    end if;

  end process p_service_request;

end architecture rtl;
