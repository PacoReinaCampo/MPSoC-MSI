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
--              AMBA4 APB4 Bus Interface                                      --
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
use work.peripheral_apb4_pkg.all;

package peripheral_osvvm_design_pkg is
  component peripheral_osvvm_design is
    port (
    PCLK     : in  std_logic;
    PRESETn     : in  std_logic;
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
  end component peripheral_osvvm_design;
end package peripheral_osvvm_design_pkg;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.vhdl_pkg.all;
use work.peripheral_apb4_pkg.all;

entity peripheral_osvvm_design is
  port (
    PCLK     : in  std_logic;
    PRESETn     : in  std_logic;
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
end entity peripheral_osvvm_design;

architecture rtl of peripheral_osvvm_design is
  signal PSEL        : std_logic;
  signal PENABLE     : std_logic;
  signal PADDR       : std_logic_vector(31 downto 0);
  signal PWDATA      : std_logic_vector(31 downto 0);
  signal PRDATA_slv  : std_logic_vector(31 downto 0);
  signal PRDATA      : std_logic_vector(31 downto 0);
  signal PWRITE      : std_logic;
  signal PSTRB       : std_logic_vector(3 downto 0);
  signal PPROT       : std_logic_vector(2 downto 0);
  signal PREADY_slv  : std_logic;
  signal PREADY      : std_logic;
  signal PSLVERR_slv : std_logic;
  signal PSLVERR     : std_logic;
  signal addr_oob    : std_logic;
  signal psel_slv    : std_logic;
begin
  addr_oob <= '1' when (PADDR(31 downto 10) /= (21 downto 0 => '0')) else '0';
  psel_slv <= PSEL and (not addr_oob);
  PREADY   <= '1' when (addr_oob = '1') else PREADY_slv;
  PSLVERR  <= PRESP_SLVERR when (addr_oob = '1') else PSLVERR_slv;
  PRDATA   <= (others => '0') when (addr_oob = '1') else PRDATA_slv;

  u_bfm_master : entity work.peripheral_bfm_master_apb4
    generic map (PLEN => 32, XLEN => 32)
    port map (
      PRESETn   => PRESETn,
      PCLK      => PCLK,
      req_valid => req_valid,
      req_write => req_write,
      req_addr  => req_addr,
      req_wdata => req_wdata,
      req_strb  => req_strb,
      req_ready => req_ready,
      rsp_valid => rsp_valid,
      rsp_rdata => rsp_rdata,
      rsp_err   => rsp_err,
      PSEL      => PSEL,
      PENABLE   => PENABLE,
      PADDR     => PADDR,
      PWDATA    => PWDATA,
      PRDATA    => PRDATA,
      PWRITE    => PWRITE,
      PSTRB     => PSTRB,
      PPROT     => PPROT,
      PREADY    => PREADY,
      PSLVERR   => PSLVERR
    );

  u_bfm_slave : entity work.peripheral_bfm_slave_apb4
    generic map (PLEN => 32, XLEN => 32, MEM_DEPTH => 256)
    port map (
      PRESETn => PRESETn,
      PCLK    => PCLK,
      PSEL    => psel_slv,
      PENABLE => PENABLE,
      PADDR   => PADDR,
      PWDATA  => PWDATA,
      PRDATA  => PRDATA_slv,
      PWRITE  => PWRITE,
      PSTRB   => PSTRB,
      PPROT   => PPROT,
      PREADY  => PREADY_slv,
      PSLVERR => PSLVERR_slv
    );
end architecture rtl;
