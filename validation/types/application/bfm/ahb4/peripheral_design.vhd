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
--              Types BFM Design Wrapper                                      --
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

package peripheral_types_design_pkg is
  component peripheral_types_design is
    port (
    HCLK     : in  std_logic;
    HRESETn     : in  std_logic;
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
  end component peripheral_types_design;
end package peripheral_types_design_pkg;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.vhdl_pkg.all;
use work.peripheral_ahb4_pkg.all;

entity peripheral_types_design is
  port (
    HCLK     : in  std_logic;
    HRESETn     : in  std_logic;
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
end entity peripheral_types_design;

architecture rtl of peripheral_types_design is
  signal HSEL          : std_logic;
  signal HADDR         : std_logic_vector(31 downto 0);
  signal HWDATA        : std_logic_vector(31 downto 0);
  signal HRDATA_slv    : std_logic_vector(31 downto 0);
  signal HRDATA        : std_logic_vector(31 downto 0);
  signal HWRITE        : std_logic;
  signal HSIZE         : std_logic_vector(2 downto 0);
  signal HBURST        : std_logic_vector(2 downto 0);
  signal HPROT         : std_logic_vector(3 downto 0);
  signal HTRANS        : std_logic_vector(1 downto 0);
  signal HMASTLOCK     : std_logic;
  signal HREADY        : std_logic;
  signal HREADYOUT_slv : std_logic;
  signal HRESP_slv     : std_logic;
  signal HRESP         : std_logic;
  signal addr_oob      : std_logic;
  signal oob_q         : std_logic := '0';
  signal hsel_slv      : std_logic;
begin
  addr_oob <= '1' when (HADDR(31 downto 10) /= (21 downto 0 => '0')) else '0';
  hsel_slv <= HSEL and (not addr_oob);
  HREADY   <= '1' when (oob_q = '1') else HREADYOUT_slv;
  HRESP    <= HRESP_ERROR when (oob_q = '1') else HRESP_slv;
  HRDATA   <= (others => '0') when (oob_q = '1') else HRDATA_slv;

  process (HCLK, HRESETn)
  begin
    if (HRESETn = '0') then
      oob_q <= '0';
    elsif rising_edge(HCLK) then
      if (HREADY = '1') then
        if (HSEL = '1' and (HTRANS = HTRANS_NONSEQ or HTRANS = HTRANS_SEQ) and addr_oob = '1') then
          oob_q <= '1';
        else
          oob_q <= '0';
        end if;
      end if;
    end if;
  end process;

  u_bfm_master : entity work.peripheral_bfm_master_ahb4
    generic map (PLEN => 32, XLEN => 32)
    port map (
      HRESETn   => HRESETn,
      HCLK      => HCLK,
      req_valid => req_valid,
      req_write => req_write,
      req_addr  => req_addr,
      req_wdata => req_wdata,
      req_size  => HSIZE_WORD,
      req_ready => req_ready,
      rsp_valid => rsp_valid,
      rsp_rdata => rsp_rdata,
      rsp_err   => rsp_err,
      HSEL      => HSEL,
      HADDR     => HADDR,
      HWDATA    => HWDATA,
      HRDATA    => HRDATA,
      HWRITE    => HWRITE,
      HSIZE     => HSIZE,
      HBURST    => HBURST,
      HPROT     => HPROT,
      HTRANS    => HTRANS,
      HMASTLOCK => HMASTLOCK,
      HREADY    => HREADY,
      HRESP     => HRESP
    );

  u_bfm_slave : entity work.peripheral_bfm_slave_ahb4
    generic map (PLEN => 32, XLEN => 32, MEM_DEPTH => 256)
    port map (
      HRESETn   => HRESETn,
      HCLK      => HCLK,
      HSEL      => hsel_slv,
      HADDR     => HADDR,
      HWDATA    => HWDATA,
      HRDATA    => HRDATA_slv,
      HWRITE    => HWRITE,
      HSIZE     => HSIZE,
      HBURST    => HBURST,
      HPROT     => HPROT,
      HTRANS    => HTRANS,
      HMASTLOCK => HMASTLOCK,
      HREADY    => HREADY,
      HREADYOUT => HREADYOUT_slv,
      HRESP     => HRESP_slv
    );
end architecture rtl;
