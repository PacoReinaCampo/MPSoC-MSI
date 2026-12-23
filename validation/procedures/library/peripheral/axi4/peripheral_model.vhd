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

-- Define the AXI4 reference interface and test support routines.
package peripheral_types_model_pkg is

  component peripheral_types_model is
    port (
      -- AXI4 clock, active-low reset and transfer signals.
      aclk     : in    std_logic;
      areset_n : in    std_logic;
      awid     : in    std_logic_vector(3 downto 0);
      awaddr   : in    std_logic_vector(31 downto 0);
      awlen    : in    std_logic_vector(7 downto 0);
      awsize   : in    std_logic_vector(2 downto 0);
      awburst  : in    std_logic_vector(1 downto 0);
      awlock   : in    std_logic;
      awcache  : in    std_logic_vector(3 downto 0);
      awprot   : in    std_logic_vector(2 downto 0);
      awqos    : in    std_logic_vector(3 downto 0);
      awregion : in    std_logic_vector(3 downto 0);
      awvalid  : in    std_logic;
      awready  : out   std_logic;
      wdata    : in    std_logic_vector(31 downto 0);
      wstrb    : in    std_logic_vector(3 downto 0);
      wlast    : in    std_logic;
      wvalid   : in    std_logic;
      wready   : out   std_logic;
      bid      : out   std_logic_vector(3 downto 0);
      bresp    : out   std_logic_vector(1 downto 0);
      bvalid   : out   std_logic;
      bready   : in    std_logic;
      arid     : in    std_logic_vector(3 downto 0);
      araddr   : in    std_logic_vector(31 downto 0);
      arlen    : in    std_logic_vector(7 downto 0);
      arsize   : in    std_logic_vector(2 downto 0);
      arburst  : in    std_logic_vector(1 downto 0);
      arlock   : in    std_logic;
      arcache  : in    std_logic_vector(3 downto 0);
      arprot   : in    std_logic_vector(2 downto 0);
      arqos    : in    std_logic_vector(3 downto 0);
      arregion : in    std_logic_vector(3 downto 0);
      arvalid  : in    std_logic;
      arready  : out   std_logic;
      rid      : out   std_logic_vector(3 downto 0);
      rdata    : out   std_logic_vector(31 downto 0);
      rresp    : out   std_logic_vector(1 downto 0);
      rlast    : out   std_logic;
      rvalid   : out   std_logic;
      rready   : in    std_logic
    );
  end component peripheral_types_model;

  -- Check status and applicable data against the expected result.

  procedure check_bus_resp (
    -- Identify the transfer and supply the values used for checking.
    constant LABEL_S    : in string;
    constant DUT_ERR    : in std_logic;
    constant REF_ERR    : in std_logic;
    constant EXP_ERR    : in std_logic;
    constant CHECK_DATA : in boolean;
    constant DUT_DATA   : in std_logic_vector(31 downto 0);
    constant REF_DATA   : in std_logic_vector(31 downto 0);
    constant EXP_DATA   : in std_logic_vector(31 downto 0)
  );

end package peripheral_types_model_pkg;

-- Check the observed responses against the expected values.

package body peripheral_types_model_pkg is

  -- Check status and applicable data against the expected result.

  procedure check_bus_resp (
    -- Identify the transfer and supply the values used for checking.
    constant LABEL_S    : in string;
    constant DUT_ERR    : in std_logic;
    constant REF_ERR    : in std_logic;
    constant EXP_ERR    : in std_logic;
    constant CHECK_DATA : in boolean;
    constant DUT_DATA   : in std_logic_vector(31 downto 0);
    constant REF_DATA   : in std_logic_vector(31 downto 0);
    constant EXP_DATA   : in std_logic_vector(31 downto 0)
  ) is
  begin

    -- Check the reported transfer status.
    a_dut_err_match : assert DUT_ERR = EXP_ERR and REF_ERR = EXP_ERR
      report "Bus error mismatch in " & LABEL_S severity failure;

    if CHECK_DATA and EXP_ERR = '0' then
      -- Verify the returned data against the expected value.
      a_dut_data_match : assert DUT_DATA = EXP_DATA and REF_DATA = EXP_DATA
        report "Bus data mismatch in " & LABEL_S &
               " dut=" & to_hstring(DUT_DATA) & " ref=" & to_hstring(REF_DATA) &
               " exp=" & to_hstring(EXP_DATA)
        severity failure;
    end if;

  end procedure check_bus_resp;

end package body peripheral_types_model_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.peripheral_axi4_pkg.all;

-- Model the expected AXI4 data and responses for the testbench.

entity peripheral_types_model is
  port (
    -- AXI4 clock, active-low reset and transfer signals.
    aclk     : in    std_logic;
    areset_n : in    std_logic;
    awid     : in    std_logic_vector(3 downto 0);
    awaddr   : in    std_logic_vector(31 downto 0);
    awlen    : in    std_logic_vector(7 downto 0);
    awsize   : in    std_logic_vector(2 downto 0);
    awburst  : in    std_logic_vector(1 downto 0);
    awlock   : in    std_logic;
    awcache  : in    std_logic_vector(3 downto 0);
    awprot   : in    std_logic_vector(2 downto 0);
    awqos    : in    std_logic_vector(3 downto 0);
    awregion : in    std_logic_vector(3 downto 0);
    awvalid  : in    std_logic;
    awready  : out   std_logic;
    wdata    : in    std_logic_vector(31 downto 0);
    wstrb    : in    std_logic_vector(3 downto 0);
    wlast    : in    std_logic;
    wvalid   : in    std_logic;
    wready   : out   std_logic;
    bid      : out   std_logic_vector(3 downto 0);
    bresp    : out   std_logic_vector(1 downto 0);
    bvalid   : out   std_logic;
    bready   : in    std_logic;
    arid     : in    std_logic_vector(3 downto 0);
    araddr   : in    std_logic_vector(31 downto 0);
    arlen    : in    std_logic_vector(7 downto 0);
    arsize   : in    std_logic_vector(2 downto 0);
    arburst  : in    std_logic_vector(1 downto 0);
    arlock   : in    std_logic;
    arcache  : in    std_logic_vector(3 downto 0);
    arprot   : in    std_logic_vector(2 downto 0);
    arqos    : in    std_logic_vector(3 downto 0);
    arregion : in    std_logic_vector(3 downto 0);
    arvalid  : in    std_logic;
    arready  : out   std_logic;
    rid      : out   std_logic_vector(3 downto 0);
    rdata    : out   std_logic_vector(31 downto 0);
    rresp    : out   std_logic_vector(1 downto 0);
    rlast    : out   std_logic;
    rvalid   : out   std_logic;
    rready   : in    std_logic
  );
end entity peripheral_types_model;

-- Track memory contents and derive the expected response to each access.

architecture behavioral of peripheral_types_model is

  -- Store the addressable words in the memory model.

  type mem_t is array (0 to 511) of std_logic_vector(31 downto 0);

  -- Reference storage and registered response signals.
  signal memory   : mem_t                         := (others => (others => '0'));
  signal w_addr_q : std_logic_vector(31 downto 0) := (others => '0');
  signal w_id_q   : std_logic_vector(3 downto 0)  := (others => '0');
  signal w_oob_q  : std_logic                     := '0';
  signal bvalid_q : std_logic                     := '0';
  signal bresp_q  : std_logic_vector(1 downto 0)  := AXI_RESPONSE_OKAY;
  signal r_id_q   : std_logic_vector(3 downto 0)  := (others => '0');
  signal rdata_q  : std_logic_vector(31 downto 0) := (others => '0');
  signal rresp_q  : std_logic_vector(1 downto 0)  := AXI_RESPONSE_OKAY;
  signal rvalid_q : std_logic                     := '0';

begin

  awready <= '1';
  wready  <= '1';
  bid     <= w_id_q;
  bresp   <= bresp_q;
  bvalid  <= bvalid_q;
  arready <= '1';
  rid     <= r_id_q;
  rdata   <= rdata_q;
  rresp   <= rresp_q;
  rlast   <= rvalid_q;
  rvalid  <= rvalid_q;

  -- Model the memory access and response on rising aclk edges with asynchronous reset.
  p_reference_memory : process (aclk, areset_n)

    -- Decoded word index and local memory access values.
    variable idx    : integer range 0 to 511;
    variable word_v : std_logic_vector(31 downto 0);

  begin

    if (areset_n = '0') then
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
    elsif rising_edge(aclk) then
      if (awvalid = '1') then
        w_addr_q <= awaddr;
        w_id_q   <= awid;
        if (awaddr(31 downto 11) /= (20 downto 0 => '0')) then
          w_oob_q <= '1';
        else
          w_oob_q <= '0';
        end if;
      end if;

      if (wvalid = '1') then
        if (w_oob_q = '0') then
          idx    := to_integer(unsigned(w_addr_q(10 downto 2)));
          word_v := memory(idx);

          for lane in 0 to 3 loop

            if wstrb(lane) = '1' then
              word_v(8 * lane + 7 downto 8 * lane) := wdata(8 * lane + 7 downto 8 * lane);
            end if;

          end loop;

          memory(idx) <= word_v;
          bresp_q     <= AXI_RESPONSE_OKAY;
        else
          bresp_q <= AXI_RESPONSE_DECODE_ERROR;
        end if;
        if (wlast = '1') then
          bvalid_q <= '1';
        end if;
      elsif (bvalid_q = '1' and bready = '1') then
        bvalid_q <= '0';
      end if;

      if (arvalid = '1') then
        r_id_q   <= arid;
        rvalid_q <= '1';
        if (araddr(31 downto 11) /= (20 downto 0 => '0')) then
          rresp_q <= AXI_RESPONSE_DECODE_ERROR;
          rdata_q <= (others => '0');
        else
          idx     := to_integer(unsigned(araddr(10 downto 2)));
          rresp_q <= AXI_RESPONSE_OKAY;
          rdata_q <= memory(idx);
        end if;
      elsif (rvalid_q = '1' and rready = '1') then
        rvalid_q <= '0';
      end if;
    end if;

  end process p_reference_memory;

end architecture behavioral;
