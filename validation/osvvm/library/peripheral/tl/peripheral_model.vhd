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
--              Osvvm PERIPHERAL Model Package & Reference                    --
--              TileLink TL-UL Bus Interface                                  --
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

library osvvm;
  use osvvm.CoveragePkg.all;
  use work.peripheral_tl_pkg.all;

-- Define the TileLink reference interface and test support routines.
package peripheral_osvvm_model_pkg is

  component peripheral_osvvm_model is
    port (
      -- TileLink clock, reset and transfer signals.
      clk       : in    std_logic;
      rst       : in    std_logic;
      a_valid   : in    std_logic;
      a_ready   : out   std_logic;
      a_opcode  : in    std_logic_vector(2 downto 0);
      a_param   : in    std_logic_vector(2 downto 0);
      a_size    : in    std_logic_vector(2 downto 0);
      a_source  : in    std_logic_vector(7 downto 0);
      a_address : in    std_logic_vector(31 downto 0);
      a_mask    : in    std_logic_vector(3 downto 0);
      a_data    : in    std_logic_vector(31 downto 0);
      a_corrupt : in    std_logic;
      d_valid   : out   std_logic;
      d_ready   : in    std_logic;
      d_opcode  : out   std_logic_vector(2 downto 0);
      d_param   : out   std_logic_vector(1 downto 0);
      d_size    : out   std_logic_vector(2 downto 0);
      d_source  : out   std_logic_vector(7 downto 0);
      d_sink    : out   std_logic_vector(0 downto 0);
      d_denied  : out   std_logic;
      d_data    : out   std_logic_vector(31 downto 0);
      d_corrupt : out   std_logic
    );
  end component peripheral_osvvm_model;

  -- Index the transaction categories tracked by the coverage checks.
  constant COV_BIN_FULL_WRITE : natural := 0;
  constant COV_BIN_PART_WRITE : natural := 1;
  constant COV_BIN_READBACK   : natural := 2;
  constant COV_BIN_CORNER     : natural := 3;

  -- Track coverage for each defined transaction category.

  subtype bus_cov_bins_t is CovBinType(0 to 3);

  -- Initialize the transaction coverage bins.

  function init_bus_cov return bus_cov_bins_t;
  -- Record coverage for the selected transaction category.

  procedure mark_bus_bin (
    -- Accumulate coverage for the transaction categories.
    variable bins : inout bus_cov_bins_t;
    -- Select the coverage bin for this transaction.
    constant IDX : in natural
  );
  -- Check that each transaction category was exercised.

  function all_bus_bins_covered (
    -- Coverage counters to inspect.
    bins : bus_cov_bins_t
  ) return boolean;

end package peripheral_osvvm_model_pkg;

-- Initialize the transaction bins and track coverage during simulation.

package body peripheral_osvvm_model_pkg is

  -- Initialize the transaction coverage bins.

  function init_bus_cov return bus_cov_bins_t is

    -- Hold intermediate transaction results.
    variable res : bus_cov_bins_t;

  begin

    for i in res'range loop

      res(i) := (
                  BinVal  => (1 => (i, i)),
                  Action  => COV_COUNT,
                  Count   => 0,
                  AtLeast => 1,
                  Weight  => 1
                );

    end loop;

    return res;

  end function init_bus_cov;

  -- Record coverage for the selected transaction category.

  procedure mark_bus_bin (
    -- Accumulate coverage for the transaction categories.
    variable bins : inout bus_cov_bins_t;
    -- Select the coverage bin for this transaction.
    constant IDX : in natural
  ) is
  begin

    bins(IDX).Count := bins(IDX).Count + 1;

  end procedure mark_bus_bin;

  -- Check that each transaction category was exercised.

  function all_bus_bins_covered (
    -- Coverage counters to inspect.
    bins : bus_cov_bins_t
  ) return boolean is
  begin

    for i in bins'range loop

      if bins(i).Count < bins(i).AtLeast then
        return false;
      end if;

    end loop;

    return true;

  end function all_bus_bins_covered;

end package body peripheral_osvvm_model_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.peripheral_tl_pkg.all;

-- Model the expected TileLink data and responses for the testbench.

entity peripheral_osvvm_model is
  port (
    -- TileLink clock, reset and transfer signals.
    clk       : in    std_logic;
    rst       : in    std_logic;
    a_valid   : in    std_logic;
    a_ready   : out   std_logic;
    a_opcode  : in    std_logic_vector(2 downto 0);
    a_param   : in    std_logic_vector(2 downto 0);
    a_size    : in    std_logic_vector(2 downto 0);
    a_source  : in    std_logic_vector(7 downto 0);
    a_address : in    std_logic_vector(31 downto 0);
    a_mask    : in    std_logic_vector(3 downto 0);
    a_data    : in    std_logic_vector(31 downto 0);
    a_corrupt : in    std_logic;
    d_valid   : out   std_logic;
    d_ready   : in    std_logic;
    d_opcode  : out   std_logic_vector(2 downto 0);
    d_param   : out   std_logic_vector(1 downto 0);
    d_size    : out   std_logic_vector(2 downto 0);
    d_source  : out   std_logic_vector(7 downto 0);
    d_sink    : out   std_logic_vector(0 downto 0);
    d_denied  : out   std_logic;
    d_data    : out   std_logic_vector(31 downto 0);
    d_corrupt : out   std_logic
  );
end entity peripheral_osvvm_model;

-- Track memory contents and derive the expected response to each access.

architecture behavioral of peripheral_osvvm_model is

  -- Store the addressable words in the memory model.

  type mem_t is array (0 to 511) of std_logic_vector(31 downto 0);

  -- Reference storage and registered response signals.
  signal memory   : mem_t                         := (others => (others => '0'));
  signal dvalid_q : std_logic                     := '0';
  signal dop_q    : std_logic_vector(2 downto 0)  := OPCODE_TL_D_ACCESSACK;
  signal dsize_q  : std_logic_vector(2 downto 0)  := (others => '0');
  signal dsrc_q   : std_logic_vector(7 downto 0)  := (others => '0');
  signal dden_q   : std_logic                     := '0';
  signal ddata_q  : std_logic_vector(31 downto 0) := (others => '0');

begin

  a_ready   <= not dvalid_q;
  d_valid   <= dvalid_q;
  d_opcode  <= dop_q;
  d_param   <= (others => '0');
  d_size    <= dsize_q;
  d_source  <= dsrc_q;
  d_sink    <= (others => '0');
  d_denied  <= dden_q;
  d_data    <= ddata_q;
  d_corrupt <= '0';

  -- Model the memory access and response on rising clk edges with asynchronous reset.
  p_reference_memory : process (clk, rst)

    -- Decoded word index and local memory access values.
    variable idx    : integer range 0 to 511;
    variable oob    : boolean;
    variable word_v : std_logic_vector(31 downto 0);

  begin

    if (rst = '1') then
      memory   <= (others => (others => '0'));
      dvalid_q <= '0';
      dop_q    <= OPCODE_TL_D_ACCESSACK;
      dsize_q  <= (others => '0');
      dsrc_q   <= (others => '0');
      dden_q   <= '0';
      ddata_q  <= (others => '0');
    elsif rising_edge(clk) then
      if (dvalid_q = '1' and d_ready = '1') then
        dvalid_q <= '0';
      end if;
      if (a_valid = '1' and dvalid_q = '0') then
        dvalid_q <= '1';
        dsize_q  <= a_size;
        dsrc_q   <= a_source;
        oob      := (a_address(31 downto 11) /= (20 downto 0 => '0'));
        idx      := to_integer(unsigned(a_address(10 downto 2)));
        if oob then
          dden_q  <= '1';
          ddata_q <= (others => '0');
          if (a_opcode = OPCODE_TL_A_GET) then
            dop_q <= OPCODE_TL_D_ACCESSACKDATA;
          else
            dop_q <= OPCODE_TL_D_ACCESSACK;
          end if;
        else
          dden_q <= '0';
          if (a_opcode = OPCODE_TL_A_GET) then
            dop_q   <= OPCODE_TL_D_ACCESSACKDATA;
            ddata_q <= memory(idx);
          else
            dop_q   <= OPCODE_TL_D_ACCESSACK;
            ddata_q <= (others => '0');
            word_v  := memory(idx);

            for lane in 0 to 3 loop

              if a_mask(lane) = '1' then
                word_v(8 * lane + 7 downto 8 * lane) := a_data(8 * lane + 7 downto 8 * lane);
              end if;

            end loop;

            memory(idx) <= word_v;
          end if;
        end if;
      end if;
    end if;

  end process p_reference_memory;

end architecture behavioral;
