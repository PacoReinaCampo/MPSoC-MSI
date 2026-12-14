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
--              AMBA4 AXI4 Bus Interface                                      --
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
use work.peripheral_axi4_pkg.all;

package peripheral_types_model_pkg is
  component peripheral_types_model is
    port (
    ACLK     : in  std_logic;
    ARESETn  : in  std_logic;
    AWID     : in  std_logic_vector(3 downto 0);
    AWADDR   : in  std_logic_vector(31 downto 0);
    AWLEN    : in  std_logic_vector(7 downto 0);
    AWSIZE   : in  std_logic_vector(2 downto 0);
    AWBURST  : in  std_logic_vector(1 downto 0);
    AWLOCK   : in  std_logic;
    AWCACHE  : in  std_logic_vector(3 downto 0);
    AWPROT   : in  std_logic_vector(2 downto 0);
    AWQOS    : in  std_logic_vector(3 downto 0);
    AWREGION : in  std_logic_vector(3 downto 0);
    AWVALID  : in  std_logic;
    AWREADY  : out std_logic;
    WDATA    : in  std_logic_vector(31 downto 0);
    WSTRB    : in  std_logic_vector(3 downto 0);
    WLAST    : in  std_logic;
    WVALID   : in  std_logic;
    WREADY   : out std_logic;
    BID      : out std_logic_vector(3 downto 0);
    BRESP    : out std_logic_vector(1 downto 0);
    BVALID   : out std_logic;
    BREADY   : in  std_logic;
    ARID     : in  std_logic_vector(3 downto 0);
    ARADDR   : in  std_logic_vector(31 downto 0);
    ARLEN    : in  std_logic_vector(7 downto 0);
    ARSIZE   : in  std_logic_vector(2 downto 0);
    ARBURST  : in  std_logic_vector(1 downto 0);
    ARLOCK   : in  std_logic;
    ARCACHE  : in  std_logic_vector(3 downto 0);
    ARPROT   : in  std_logic_vector(2 downto 0);
    ARQOS    : in  std_logic_vector(3 downto 0);
    ARREGION : in  std_logic_vector(3 downto 0);
    ARVALID  : in  std_logic;
    ARREADY  : out std_logic;
    RID      : out std_logic_vector(3 downto 0);
    RDATA    : out std_logic_vector(31 downto 0);
    RRESP    : out std_logic_vector(1 downto 0);
    RLAST    : out std_logic;
    RVALID   : out std_logic;
    RREADY   : in  std_logic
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
use work.peripheral_axi4_pkg.all;

entity peripheral_types_model is
  port (
    ACLK     : in  std_logic;
    ARESETn  : in  std_logic;
    AWID     : in  std_logic_vector(3 downto 0);
    AWADDR   : in  std_logic_vector(31 downto 0);
    AWLEN    : in  std_logic_vector(7 downto 0);
    AWSIZE   : in  std_logic_vector(2 downto 0);
    AWBURST  : in  std_logic_vector(1 downto 0);
    AWLOCK   : in  std_logic;
    AWCACHE  : in  std_logic_vector(3 downto 0);
    AWPROT   : in  std_logic_vector(2 downto 0);
    AWQOS    : in  std_logic_vector(3 downto 0);
    AWREGION : in  std_logic_vector(3 downto 0);
    AWVALID  : in  std_logic;
    AWREADY  : out std_logic;
    WDATA    : in  std_logic_vector(31 downto 0);
    WSTRB    : in  std_logic_vector(3 downto 0);
    WLAST    : in  std_logic;
    WVALID   : in  std_logic;
    WREADY   : out std_logic;
    BID      : out std_logic_vector(3 downto 0);
    BRESP    : out std_logic_vector(1 downto 0);
    BVALID   : out std_logic;
    BREADY   : in  std_logic;
    ARID     : in  std_logic_vector(3 downto 0);
    ARADDR   : in  std_logic_vector(31 downto 0);
    ARLEN    : in  std_logic_vector(7 downto 0);
    ARSIZE   : in  std_logic_vector(2 downto 0);
    ARBURST  : in  std_logic_vector(1 downto 0);
    ARLOCK   : in  std_logic;
    ARCACHE  : in  std_logic_vector(3 downto 0);
    ARPROT   : in  std_logic_vector(2 downto 0);
    ARQOS    : in  std_logic_vector(3 downto 0);
    ARREGION : in  std_logic_vector(3 downto 0);
    ARVALID  : in  std_logic;
    ARREADY  : out std_logic;
    RID      : out std_logic_vector(3 downto 0);
    RDATA    : out std_logic_vector(31 downto 0);
    RRESP    : out std_logic_vector(1 downto 0);
    RLAST    : out std_logic;
    RVALID   : out std_logic;
    RREADY   : in  std_logic
  );
end entity peripheral_types_model;

architecture behavioral of peripheral_types_model is
  type mem_t is array (0 to 511) of std_logic_vector(31 downto 0);
  signal memory   : mem_t := (others => (others => '0'));
  signal w_addr_q : std_logic_vector(31 downto 0) := (others => '0');
  signal w_id_q   : std_logic_vector(3 downto 0)  := (others => '0');
  signal w_oob_q  : std_logic := '0';
  signal bvalid_q : std_logic := '0';
  signal bresp_q  : std_logic_vector(1 downto 0)  := AXI_RESPONSE_OKAY;
  signal r_id_q   : std_logic_vector(3 downto 0)  := (others => '0');
  signal rdata_q  : std_logic_vector(31 downto 0) := (others => '0');
  signal rresp_q  : std_logic_vector(1 downto 0)  := AXI_RESPONSE_OKAY;
  signal rvalid_q : std_logic := '0';
begin
  AWREADY <= '1';
  WREADY  <= '1';
  BID     <= w_id_q;
  BRESP   <= bresp_q;
  BVALID  <= bvalid_q;
  ARREADY <= '1';
  RID     <= r_id_q;
  RDATA   <= rdata_q;
  RRESP   <= rresp_q;
  RLAST   <= rvalid_q;
  RVALID  <= rvalid_q;

  process (ACLK, ARESETn)
    variable idx    : integer range 0 to 511;
    variable word_v : std_logic_vector(31 downto 0);
  begin
    if (ARESETn = '0') then
      memory   <= (others => (others => '0'));
      w_addr_q <= (others => '0');
      w_id_q   <= (others => '0');
      w_oob_q  <= '0';
      bvalid_q <= '0';
      bresp_q  <= AXI_RESPONSE_OKAY;
      r_id_q   <= (others => '0');
      rdata_q  <= (others => '0');
      rresp_q  <= AXI_RESPONSE_OKAY;
      rvalid_q <= '0';
    elsif rising_edge(ACLK) then
      if (AWVALID = '1') then
        w_addr_q <= AWADDR;
        w_id_q   <= AWID;
        if (AWADDR(31 downto 11) /= (20 downto 0 => '0')) then
          w_oob_q <= '1';
        else
          w_oob_q <= '0';
        end if;
      end if;

      if (WVALID = '1') then
        if (w_oob_q = '0') then
          idx    := to_integer(unsigned(w_addr_q(10 downto 2)));
          word_v := memory(idx);
          for lane in 0 to 3 loop
            if WSTRB(lane) = '1' then
              word_v(8 * lane + 7 downto 8 * lane) := WDATA(8 * lane + 7 downto 8 * lane);
            end if;
          end loop;
          memory(idx) <= word_v;
          bresp_q <= AXI_RESPONSE_OKAY;
        else
          bresp_q <= AXI_RESPONSE_DECODE_ERROR;
        end if;
        if (WLAST = '1') then
          bvalid_q <= '1';
        end if;
      elsif (bvalid_q = '1' and BREADY = '1') then
        bvalid_q <= '0';
      end if;

      if (ARVALID = '1') then
        r_id_q   <= ARID;
        rvalid_q <= '1';
        if (ARADDR(31 downto 11) /= (20 downto 0 => '0')) then
          rresp_q <= AXI_RESPONSE_DECODE_ERROR;
          rdata_q <= (others => '0');
        else
          idx     := to_integer(unsigned(ARADDR(10 downto 2)));
          rresp_q <= AXI_RESPONSE_OKAY;
          rdata_q <= memory(idx);
        end if;
      elsif (rvalid_q = '1' and RREADY = '1') then
        rvalid_q <= '0';
      end if;
    end if;
  end process;
end architecture behavioral;
