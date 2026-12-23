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
--              WishBone Bus Interface                                        --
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

-- Service Wishbone transactions against a local memory.

entity peripheral_bfm_slave_wb is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN      : integer := 32;
    XLEN      : integer := 32;
    MEM_DEPTH : integer := 256
  );
  port (
    -- Global Signals
    wb_rst_i : in    std_logic;
    wb_clk_i : in    std_logic;

    -- Wishbone Slave Interface
    wb_adr_i : in    std_logic_vector(PLEN - 1 downto 0);
    wb_dat_i : in    std_logic_vector(XLEN - 1 downto 0);
    wb_dat_o : out   std_logic_vector(XLEN - 1 downto 0);
    wb_sel_i : in    std_logic_vector(XLEN / 8 - 1 downto 0);
    wb_we_i  : in    std_logic;
    wb_cyc_i : in    std_logic;
    wb_stb_i : in    std_logic;
    wb_cti_i : in    std_logic_vector(2 downto 0);
    wb_bte_i : in    std_logic_vector(1 downto 0);
    wb_ack_o : out   std_logic;
    wb_err_o : out   std_logic;
    wb_rty_o : out   std_logic
  );
end entity peripheral_bfm_slave_wb;

-- Implement the target address decode, memory access and bus response.

architecture rtl of peripheral_bfm_slave_wb is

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

  -- Store the addressable words in the memory model.

  type mem_t is array (0 to MEM_DEPTH - 1) of std_logic_vector(XLEN - 1 downto 0);

  -- Local memory and bus response state.
  signal mem        : mem_t := (others => (others => '0'));
  signal addr_idx   : std_logic_vector(IDX_BITS - 1 downto 0);
  signal wb_ack_sgn : std_logic;

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  addr_idx <= wb_adr_i(WORD_SHIFT + IDX_BITS - 1 downto WORD_SHIFT);

  wb_ack_o <= wb_ack_sgn;
  wb_err_o <= '0';
  wb_rty_o <= '0';

  -- Generate the target acknowledgement on rising wb_clk_i edges with asynchronous reset.
  p_slave_response : process (wb_clk_i, wb_rst_i)
  begin

    if (wb_rst_i = '1') then
      wb_ack_sgn <= '0';
      wb_dat_o   <= (others => '0');
    elsif (rising_edge(wb_clk_i)) then
      if (wb_cyc_i = '1' and wb_stb_i = '1' and wb_ack_sgn = '0') then
        wb_ack_sgn <= '1';
        if (wb_we_i = '0') then
          wb_dat_o <= mem(to_integer(unsigned(addr_idx)));
        end if;
      else
        wb_ack_sgn <= '0';
      end if;
    end if;

  end process p_slave_response;

  -- Commit the enabled memory updates on rising wb_clk_i edges.
  p_memory_write : process (wb_clk_i)
  begin

    if (rising_edge(wb_clk_i)) then
      if (wb_cyc_i = '1' and wb_stb_i = '1' and wb_ack_sgn = '0' and wb_we_i = '1') then

        for b in 0 to BYTES_PER_WORD - 1 loop

          if (wb_sel_i(b) = '1') then
            mem(to_integer(unsigned(addr_idx)))((b + 1) * 8 - 1 downto b * 8) <= wb_dat_i((b + 1) * 8 - 1 downto b * 8);
          end if;

        end loop;

      end if;
    end if;

  end process p_memory_write;

end architecture rtl;
