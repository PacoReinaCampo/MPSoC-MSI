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

library osvvm;
  use osvvm.CoveragePkg.all;
  use work.peripheral_bb_pkg.all;

-- Define the BB reference interface and test support routines.
package peripheral_osvvm_model_pkg is

  component peripheral_osvvm_model is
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
  end component peripheral_osvvm_model;

  -- Index the transaction categories tracked by the coverage checks.
  constant COV_BIN_FULL_WRITE : natural := 0;
  constant COV_BIN_PART_WRITE : natural := 1;
  constant COV_BIN_READBACK   : natural := 2;
  constant COV_BIN_OR_BUS     : natural := 3;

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
  use work.peripheral_bb_pkg.all;

-- Model the expected BB data and responses for the testbench.

entity peripheral_osvvm_model is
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
end entity peripheral_osvvm_model;

-- Track memory contents and derive the expected response to each access.

architecture behavioral of peripheral_osvvm_model is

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
