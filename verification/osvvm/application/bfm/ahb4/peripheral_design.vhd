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
--              Osvvm BFM Design Wrapper                                      --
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
  use work.vhdl_pkg.all;
  use work.peripheral_ahb4_pkg.all;

-- Declare the AHB4 test configuration for component instantiation.
package peripheral_osvvm_design_pkg is

  component peripheral_osvvm_design is
    port (
      -- AHB4 clock, active-low reset and transfer signals.
      hclk      : in    std_logic;
      hreset_n  : in    std_logic;
      req_valid : in    std_logic;
      req_write : in    std_logic;
      req_addr  : in    std_logic_vector(31 downto 0);
      req_wdata : in    std_logic_vector(31 downto 0);
      req_strb  : in    std_logic_vector(3 downto 0);
      req_ready : out   std_logic;
      rsp_valid : out   std_logic;
      rsp_rdata : out   std_logic_vector(31 downto 0);
      rsp_err   : out   std_logic
    );
  end component peripheral_osvvm_design;

end package peripheral_osvvm_design_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.vhdl_pkg.all;
  use work.peripheral_ahb4_pkg.all;

-- Connect the AHB4 design to the testbench stimulus and response checks.

entity peripheral_osvvm_design is
  port (
    -- AHB4 clock, active-low reset and transfer signals.
    hclk      : in    std_logic;
    hreset_n  : in    std_logic;
    req_valid : in    std_logic;
    req_write : in    std_logic;
    req_addr  : in    std_logic_vector(31 downto 0);
    req_wdata : in    std_logic_vector(31 downto 0);
    req_strb  : in    std_logic_vector(3 downto 0);
    req_ready : out   std_logic;
    rsp_valid : out   std_logic;
    rsp_rdata : out   std_logic_vector(31 downto 0);
    rsp_err   : out   std_logic
  );
end entity peripheral_osvvm_design;

-- Wire the AHB4 test configuration and return the design responses.

architecture rtl of peripheral_osvvm_design is

  -- AHB request and response path.
  signal hsel          : std_logic;
  signal haddr         : std_logic_vector(31 downto 0);
  signal hwdata        : std_logic_vector(31 downto 0);
  signal hrdata_slv    : std_logic_vector(31 downto 0);
  signal hrdata        : std_logic_vector(31 downto 0);
  signal hwrite        : std_logic;
  signal hsize         : std_logic_vector(2 downto 0);
  signal hburst        : std_logic_vector(2 downto 0);
  signal hprot         : std_logic_vector(3 downto 0);
  signal htrans        : std_logic_vector(1 downto 0);
  signal hmastlock     : std_logic;
  signal hready        : std_logic;
  signal hreadyout_slv : std_logic;
  signal hresp_slv     : std_logic;
  signal hresp         : std_logic;
  signal addr_oob      : std_logic;
  signal oob_q         : std_logic := '0';
  signal hsel_slv      : std_logic;

begin

  addr_oob <= '1' when (haddr(31 downto 10) /= (21 downto 0 => '0')) else '0';
  hsel_slv <= hsel and (not addr_oob);
  hready   <= '1' when (oob_q = '1') else hreadyout_slv;
  hresp    <= HRESP_ERROR when (oob_q = '1') else hresp_slv;
  hrdata   <= (others => '0') when (oob_q = '1') else hrdata_slv;

  -- Track error responses for unmapped accesses on rising hclk edges with asynchronous reset.
  p_decode_error : process (hclk, hreset_n)
  begin

    if (hreset_n = '0') then
      oob_q <= '0';
    elsif rising_edge(hclk) then
      if (hready = '1') then
        if (hsel = '1' and (htrans = HTRANS_NONSEQ or htrans = HTRANS_SEQ) and addr_oob = '1') then
          oob_q <= '1';
        else
          oob_q <= '0';
        end if;
      end if;
    end if;

  end process p_decode_error;

  -- Convert host requests to bus transfers.
  u_bfm_master : entity work.peripheral_bfm_master_ahb4
    generic map (PLEN => 32,
      XLEN            => 32)
    port map (
      hreset_n  => hreset_n,
      hclk      => hclk,
      req_valid => req_valid,
      req_write => req_write,
      req_addr  => req_addr,
      req_wdata => req_wdata,
      req_size  => HSIZE_WORD,
      req_ready => req_ready,
      rsp_valid => rsp_valid,
      rsp_rdata => rsp_rdata,
      rsp_err   => rsp_err,
      hsel      => hsel,
      haddr     => haddr,
      hwdata    => hwdata,
      hrdata    => hrdata,
      hwrite    => hwrite,
      hsize     => hsize,
      hburst    => hburst,
      hprot     => hprot,
      htrans    => htrans,
      hmastlock => hmastlock,
      hready    => hready,
      hresp     => hresp
    );

  -- Terminate the bus with the memory model.
  u_bfm_slave : entity work.peripheral_bfm_slave_ahb4
    generic map (PLEN => 32,
      XLEN            => 32,
      MEM_DEPTH       => 256)
    port map (
      hreset_n  => hreset_n,
      hclk      => hclk,
      hsel      => hsel_slv,
      haddr     => haddr,
      hwdata    => hwdata,
      hrdata    => hrdata_slv,
      hwrite    => hwrite,
      hsize     => hsize,
      hburst    => hburst,
      hprot     => hprot,
      htrans    => htrans,
      hmastlock => hmastlock,
      hready    => hready,
      hreadyout => hreadyout_slv,
      hresp     => hresp_slv
    );

end architecture rtl;
