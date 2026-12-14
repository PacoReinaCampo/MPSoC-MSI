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
--              Procedures BFM Model Package & Reference                      --
--              WishBone B4 Bus Interface                                     --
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
use work.peripheral_wb_pkg.all;

package peripheral_types_model_pkg is
  component peripheral_types_model is
    port (
    wb_clk_i     : in  std_logic;
    wb_rst_i     : in  std_logic;
    req_valid : in  std_logic;
    req_write : in  std_logic;
    req_addr  : in  std_logic_vector(31 downto 0);
    req_wdata : in  std_logic_vector(31 downto 0);
    req_strb  : in  std_logic_vector(3 downto 0);
    req_ready : out std_logic;
    rsp_valid : out std_logic;
    rsp_rdata : out std_logic_vector(31 downto 0);
    rsp_err   : out std_logic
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
use work.peripheral_wb_pkg.all;

entity peripheral_types_model is
  port (
    wb_clk_i     : in  std_logic;
    wb_rst_i     : in  std_logic;
    req_valid : in  std_logic;
    req_write : in  std_logic;
    req_addr  : in  std_logic_vector(31 downto 0);
    req_wdata : in  std_logic_vector(31 downto 0);
    req_strb  : in  std_logic_vector(3 downto 0);
    req_ready : out std_logic;
    rsp_valid : out std_logic;
    rsp_rdata : out std_logic_vector(31 downto 0);
    rsp_err   : out std_logic
  );
end entity peripheral_types_model;

architecture behavioral of peripheral_types_model is
  type mem_t is array (0 to 255) of std_logic_vector(31 downto 0);
  signal memory    : mem_t := (others => (others => '0'));
  signal rdata_q   : std_logic_vector(31 downto 0) := (others => '0');
  signal err_q     : std_logic := '0';
  signal valid_q   : std_logic := '0';
begin
  req_ready <= '1';
  rsp_valid <= valid_q;
  rsp_rdata <= rdata_q;
  rsp_err   <= err_q;

  process (wb_clk_i, wb_rst_i)
    variable idx      : integer range 0 to 255;
    variable addr_oob : boolean;
    variable word_v   : std_logic_vector(31 downto 0);
  begin
    if (wb_rst_i = '1') then
      memory  <= (others => (others => '0'));
      rdata_q <= (others => '0');
      err_q   <= '0';
      valid_q <= '0';
    elsif rising_edge(wb_clk_i) then
      valid_q <= '0';
      if (req_valid = '1') then
        valid_q  <= '1';
        addr_oob := (req_addr(31 downto 10) /= (21 downto 0 => '0'));
        idx      := to_integer(unsigned(req_addr(9 downto 2)));
        if addr_oob then
          err_q   <= '1';
          rdata_q <= (others => '0');
        else
          err_q <= '0';
          if (req_write = '1') then
            word_v := memory(idx);
            for lane in 0 to 3 loop
              if req_strb(lane) = '1' then
                word_v(8 * lane + 7 downto 8 * lane) := req_wdata(8 * lane + 7 downto 8 * lane);
              end if;
            end loop;
            memory(idx) <= word_v;
          else
            rdata_q <= memory(idx);
          end if;
        end if;
      end if;
    end if;
  end process;
end architecture behavioral;
