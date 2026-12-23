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
--              TileLink Bus Interface                                        --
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
  use work.peripheral_tl_pkg.all;

-- Service TileLink transactions against a local memory.

entity peripheral_bfm_slave_tl is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN      : integer := 32;
    XLEN      : integer := 32;
    TL_SRCW   : integer := 8;
    TL_SINKW  : integer := 1;
    TL_SZW    : integer := 3;
    MEM_DEPTH : integer := 256
  );
  port (
    -- Global Signals
    rst : in    std_logic;
    clk : in    std_logic;

    -- Channel A Signals
    a_valid   : in    std_logic;
    a_ready   : out   std_logic;
    a_opcode  : in    std_logic_vector(2 downto 0);
    a_param   : in    std_logic_vector(2 downto 0);
    a_size    : in    std_logic_vector(TL_SZW - 1 downto 0);
    a_source  : in    std_logic_vector(TL_SRCW - 1 downto 0);
    a_address : in    std_logic_vector(PLEN - 1 downto 0);
    a_mask    : in    std_logic_vector(XLEN / 8 - 1 downto 0);
    a_data    : in    std_logic_vector(XLEN - 1 downto 0);
    a_corrupt : in    std_logic;

    -- Channel D Signals
    d_valid   : out   std_logic;
    d_ready   : in    std_logic;
    d_opcode  : out   std_logic_vector(2 downto 0);
    d_param   : out   std_logic_vector(1 downto 0);
    d_size    : out   std_logic_vector(TL_SZW - 1 downto 0);
    d_source  : out   std_logic_vector(TL_SRCW - 1 downto 0);
    d_sink    : out   std_logic_vector(TL_SINKW - 1 downto 0);
    d_denied  : out   std_logic;
    d_data    : out   std_logic_vector(XLEN - 1 downto 0);
    d_corrupt : out   std_logic
  );
end entity peripheral_bfm_slave_tl;

-- Implement the target address decode, memory access and bus response.

architecture rtl of peripheral_bfm_slave_tl is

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
  signal mem          : std_logic_matrix_t(0 to MEM_DEPTH - 1)(XLEN - 1 downto 0) := (others => (others => '0'));
  signal resp_pending : std_logic;

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  a_ready <= not resp_pending;
  d_valid <= resp_pending;

  -- Service transfers to the local memory on rising clk edges with asynchronous reset.
  p_service_request : process (clk, rst)

    -- Index the selected memory location.
    variable addr_idx : integer;

  begin

    if (rst = '1') then
      resp_pending <= '0';
      d_opcode     <= OPCODE_TL_D_ACCESSACK;
      d_param      <= (others => '0');
      d_size       <= (others => '0');
      d_source     <= (others => '0');
      d_sink       <= (others => '0');
      d_denied     <= '0';
      d_data       <= (others => '0');
      d_corrupt    <= '0';
    elsif (rising_edge(clk)) then
      if (resp_pending = '1' and d_ready = '1') then
        resp_pending <= '0';
      end if;

      if (a_valid = '1' and resp_pending = '0') then
        addr_idx     := to_integer(unsigned(a_address(WORD_SHIFT + IDX_BITS - 1 downto WORD_SHIFT)));
        resp_pending <= '1';
        d_param      <= (others => '0');
        d_size       <= a_size;
        d_source     <= a_source;
        d_sink       <= (others => '0');
        d_denied     <= '0';
        d_corrupt    <= '0';
        if (a_opcode = OPCODE_TL_A_GET) then
          d_opcode <= OPCODE_TL_D_ACCESSACKDATA;
          d_data   <= mem(addr_idx);
        else
          d_opcode <= OPCODE_TL_D_ACCESSACK;
          d_data   <= (others => '0');

          for b in 0 to BYTES_PER_WORD - 1 loop

            if (a_mask(b) = '1') then
              mem(addr_idx)((b + 1) * 8 - 1 downto b * 8) <= a_data((b + 1) * 8 - 1 downto b * 8);
            end if;

          end loop;

        end if;
      end if;
    end if;

  end process p_service_request;

end architecture rtl;
