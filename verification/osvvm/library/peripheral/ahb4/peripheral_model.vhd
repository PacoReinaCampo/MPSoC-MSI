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

library osvvm;
  use osvvm.CoveragePkg.all;
  use work.peripheral_ahb4_pkg.all;

-- Define the AHB4 reference interface and test support routines.
package peripheral_osvvm_model_pkg is

  component peripheral_osvvm_model is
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
  use work.peripheral_ahb4_pkg.all;

-- Model the expected AHB4 data and responses for the testbench.

entity peripheral_osvvm_model is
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
end entity peripheral_osvvm_model;

-- Track memory contents and derive the expected response to each access.

architecture behavioral of peripheral_osvvm_model is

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
