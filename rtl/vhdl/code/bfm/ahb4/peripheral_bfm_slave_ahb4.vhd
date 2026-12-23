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
--              AMBA4 AHB-Lite Bus Interface                                  --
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
  use work.peripheral_ahb4_pkg.all;

-- Service AHB4 transactions against a local memory.

entity peripheral_bfm_slave_ahb4 is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN      : integer := 64;
    XLEN      : integer := 64;
    MEM_DEPTH : integer := 256
  );
  port (
    -- Global Signals
    hreset_n : in    std_logic;
    hclk     : in    std_logic;

    -- AHB4 Slave Interface
    hsel      : in    std_logic;
    haddr     : in    std_logic_vector(PLEN - 1 downto 0);
    hwdata    : in    std_logic_vector(XLEN - 1 downto 0);
    hrdata    : out   std_logic_vector(XLEN - 1 downto 0);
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
end entity peripheral_bfm_slave_ahb4;

-- Implement the target address decode, memory access and bus response.

architecture rtl of peripheral_bfm_slave_ahb4 is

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
  signal active_q : std_logic;
  signal write_q  : std_logic;
  signal idx_q    : std_logic_vector(IDX_BITS - 1 downto 0);

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  hreadyout <= '1';
  hresp     <= HRESP_OKAY;

  -- Service transfers to the local memory on rising hclk edges with asynchronous reset.
  p_service_request : process (hclk, hreset_n)

    -- Index the selected memory location.
    variable addr_idx : integer;

  begin

    if (hreset_n = '0') then
      active_q <= '0';
      write_q  <= '0';
      idx_q    <= (others => '0');
      hrdata   <= (others => '0');
    elsif (rising_edge(hclk)) then
      if (hready = '1') then
        if (active_q = '1' and write_q = '1') then
          mem(to_integer(unsigned(idx_q))) <= hwdata;
        end if;

        if (hsel = '1' and (htrans = HTRANS_NONSEQ or htrans = HTRANS_SEQ)) then
          addr_idx := to_integer(unsigned(haddr(WORD_SHIFT + IDX_BITS - 1 downto WORD_SHIFT)));
          active_q <= '1';
          write_q  <= hwrite;
          idx_q    <= haddr(WORD_SHIFT + IDX_BITS - 1 downto WORD_SHIFT);
          if (hwrite = '0') then
            hrdata <= mem(addr_idx);
          end if;
        else
          active_q <= '0';
          write_q  <= '0';
        end if;
      end if;
    end if;

  end process p_service_request;

end architecture rtl;
