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
--              Procedures PERIPHERAL Model Package & Reference               --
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

package peripheral_types_model_pkg is
  component peripheral_types_model is
    port (
    HCLK      : in  std_logic;
    HRESETn   : in  std_logic;
    HSEL      : in  std_logic;
    HADDR     : in  std_logic_vector(31 downto 0);
    HWDATA    : in  std_logic_vector(31 downto 0);
    HRDATA    : out std_logic_vector(31 downto 0);
    HWRITE    : in  std_logic;
    HSIZE     : in  std_logic_vector(2 downto 0);
    HBURST    : in  std_logic_vector(2 downto 0);
    HPROT     : in  std_logic_vector(3 downto 0);
    HTRANS    : in  std_logic_vector(1 downto 0);
    HMASTLOCK : in  std_logic;
    HREADY    : in  std_logic;
    HREADYOUT : out std_logic;
    HRESP     : out std_logic
    );
  end component peripheral_types_model;

  procedure check_bus_resp(
    constant label_s    : in string;
    constant dut_err    : in std_logic;
    constant ref_err    : in std_logic;
    constant exp_err    : in std_logic;
    constant check_data : in boolean;
    constant dut_data   : in std_logic_vector(31 downto 0);
    constant ref_data   : in std_logic_vector(31 downto 0);
    constant exp_data   : in std_logic_vector(31 downto 0)
  );
end package peripheral_types_model_pkg;

package body peripheral_types_model_pkg is
  procedure check_bus_resp(
    constant label_s    : in string;
    constant dut_err    : in std_logic;
    constant ref_err    : in std_logic;
    constant exp_err    : in std_logic;
    constant check_data : in boolean;
    constant dut_data   : in std_logic_vector(31 downto 0);
    constant ref_data   : in std_logic_vector(31 downto 0);
    constant exp_data   : in std_logic_vector(31 downto 0)
  ) is
  begin
    assert dut_err = exp_err and ref_err = exp_err
      report "Bus error mismatch in " & label_s severity failure;
    if check_data and exp_err = '0' then
      assert dut_data = exp_data and ref_data = exp_data
        report "Bus data mismatch in " & label_s &
               " dut=" & to_hstring(dut_data) & " ref=" & to_hstring(ref_data) &
               " exp=" & to_hstring(exp_data)
        severity failure;
    end if;
  end procedure;
end package body peripheral_types_model_pkg;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.peripheral_ahb4_pkg.all;

entity peripheral_types_model is
  port (
    HCLK      : in  std_logic;
    HRESETn   : in  std_logic;
    HSEL      : in  std_logic;
    HADDR     : in  std_logic_vector(31 downto 0);
    HWDATA    : in  std_logic_vector(31 downto 0);
    HRDATA    : out std_logic_vector(31 downto 0);
    HWRITE    : in  std_logic;
    HSIZE     : in  std_logic_vector(2 downto 0);
    HBURST    : in  std_logic_vector(2 downto 0);
    HPROT     : in  std_logic_vector(3 downto 0);
    HTRANS    : in  std_logic_vector(1 downto 0);
    HMASTLOCK : in  std_logic;
    HREADY    : in  std_logic;
    HREADYOUT : out std_logic;
    HRESP     : out std_logic
  );
end entity peripheral_types_model;

architecture behavioral of peripheral_types_model is
  type mem_t is array (0 to 511) of std_logic_vector(31 downto 0);
  signal memory   : mem_t := (others => (others => '0'));
  signal active_q : std_logic := '0';
  signal write_q  : std_logic := '0';
  signal idx_q    : integer range 0 to 511 := 0;
  signal rdata_q  : std_logic_vector(31 downto 0) := (others => '0');
  signal resp_q   : std_logic := HRESP_OKAY;
begin
  HREADYOUT <= '1';
  HRESP     <= resp_q;
  HRDATA    <= rdata_q;

  process (HCLK, HRESETn)
    variable addr_oob : boolean;
    variable idx_in   : integer range 0 to 511;
  begin
    if (HRESETn = '0') then
      memory   <= (others => (others => '0'));
      active_q <= '0';
      write_q  <= '0';
      idx_q    <= 0;
      rdata_q  <= (others => '0');
      resp_q   <= HRESP_OKAY;
    elsif rising_edge(HCLK) then
      if (HREADY = '1') then
        if (active_q = '1' and write_q = '1') then
          memory(idx_q) <= HWDATA;
        end if;

        if (HSEL = '1' and (HTRANS = HTRANS_NONSEQ or HTRANS = HTRANS_SEQ)) then
          addr_oob := (HADDR(31 downto 11) /= (20 downto 0 => '0'));
          idx_in   := to_integer(unsigned(HADDR(10 downto 2)));
          if addr_oob then
            active_q <= '0';
            write_q  <= '0';
            resp_q   <= HRESP_ERROR;
            rdata_q  <= (others => '0');
          else
            active_q <= '1';
            write_q  <= HWRITE;
            idx_q    <= idx_in;
            resp_q   <= HRESP_OKAY;
            if (HWRITE = '0') then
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
  end process;
end architecture behavioral;
