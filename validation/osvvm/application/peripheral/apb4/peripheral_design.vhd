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
--              Osvvm PERIPHERAL MSI Crossbar Wrapper                         --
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
    PCLK    : in  std_logic;
    PRESETn : in  std_logic;
    PSEL    : in  std_logic;
    PENABLE : in  std_logic;
    PADDR   : in  std_logic_vector(31 downto 0);
    PWDATA  : in  std_logic_vector(31 downto 0);
    PRDATA  : out std_logic_vector(31 downto 0);
    PWRITE  : in  std_logic;
    PSTRB   : in  std_logic_vector(3 downto 0);
    PPROT   : in  std_logic_vector(2 downto 0);
    PREADY  : out std_logic;
    PSLVERR : out std_logic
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
    PCLK    : in  std_logic;
    PRESETn : in  std_logic;
    PSEL    : in  std_logic;
    PENABLE : in  std_logic;
    PADDR   : in  std_logic_vector(31 downto 0);
    PWDATA  : in  std_logic_vector(31 downto 0);
    PRDATA  : out std_logic_vector(31 downto 0);
    PWRITE  : in  std_logic;
    PSTRB   : in  std_logic_vector(3 downto 0);
    PPROT   : in  std_logic_vector(2 downto 0);
    PREADY  : out std_logic;
    PSLVERR : out std_logic
  );
end entity peripheral_osvvm_design;

architecture rtl of peripheral_osvvm_design is
  constant MASTERS : integer := 2;
  constant SLAVES  : integer := 2;

  signal mst_priority  : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
  signal mst_PSEL      : std_logic_vector(MASTERS-1 downto 0);
  signal mst_PENABLE   : std_logic_vector(MASTERS-1 downto 0);
  signal mst_PADDR     : std_logic_matrix(MASTERS-1 downto 0)(31 downto 0);
  signal mst_PWDATA    : std_logic_matrix(MASTERS-1 downto 0)(31 downto 0);
  signal mst_PRDATA    : std_logic_matrix(MASTERS-1 downto 0)(31 downto 0);
  signal mst_PWRITE    : std_logic_vector(MASTERS-1 downto 0);
  signal mst_PSTRB     : std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
  signal mst_PPROT     : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
  signal mst_PREADY    : std_logic_vector(MASTERS-1 downto 0);
  signal mst_PSLVERR   : std_logic_vector(MASTERS-1 downto 0);

  signal slv_addr_mask : std_logic_matrix(SLAVES-1 downto 0)(31 downto 0);
  signal slv_addr_base : std_logic_matrix(SLAVES-1 downto 0)(31 downto 0);
  signal slv_PSEL      : std_logic_vector(SLAVES-1 downto 0);
  signal slv_PENABLE   : std_logic_vector(SLAVES-1 downto 0);
  signal slv_PADDR     : std_logic_matrix(SLAVES-1 downto 0)(31 downto 0);
  signal slv_PWDATA    : std_logic_matrix(SLAVES-1 downto 0)(31 downto 0);
  signal slv_PRDATA    : std_logic_matrix(SLAVES-1 downto 0)(31 downto 0);
  signal slv_PWRITE    : std_logic_vector(SLAVES-1 downto 0);
  signal slv_PSTRB     : std_logic_matrix(SLAVES-1 downto 0)(3 downto 0);
  signal slv_PPROT     : std_logic_matrix(SLAVES-1 downto 0)(2 downto 0);
  signal slv_PREADY    : std_logic_vector(SLAVES-1 downto 0);
  signal slv_PSLVERR   : std_logic_vector(SLAVES-1 downto 0);
begin
  mst_priority(0) <= "111";
  mst_PSEL(0)     <= PSEL;
  mst_PENABLE(0)  <= PENABLE;
  mst_PADDR(0)    <= PADDR;
  mst_PWDATA(0)   <= PWDATA;
  mst_PWRITE(0)   <= PWRITE;
  mst_PSTRB(0)    <= PSTRB;
  mst_PPROT(0)    <= PPROT;
  PRDATA          <= mst_PRDATA(0);
  PREADY          <= mst_PREADY(0);
  PSLVERR         <= mst_PSLVERR(0);

  mst_priority(1) <= "001";

  u_mst1 : entity work.peripheral_bfm_master_apb4
    generic map (PLEN => 32, XLEN => 32)
    port map (
      PRESETn   => PRESETn,
      PCLK      => PCLK,
      req_valid => '0',
      req_write => '0',
      req_addr  => (others => '0'),
      req_wdata => (others => '0'),
      req_strb  => (others => '0'),
      req_ready => open,
      rsp_valid => open,
      rsp_rdata => open,
      rsp_err   => open,
      PSEL      => mst_PSEL(1),
      PENABLE   => mst_PENABLE(1),
      PADDR     => mst_PADDR(1),
      PWDATA    => mst_PWDATA(1),
      PRDATA    => mst_PRDATA(1),
      PWRITE    => mst_PWRITE(1),
      PSTRB     => mst_PSTRB(1),
      PPROT     => mst_PPROT(1),
      PREADY    => mst_PREADY(1),
      PSLVERR   => mst_PSLVERR(1)
    );

  slv_addr_base(0) <= x"00000000";
  slv_addr_mask(0) <= x"FFFFFC00";
  slv_addr_base(1) <= x"00000400";
  slv_addr_mask(1) <= x"FFFFFC00";

  u_msi_apb4 : entity work.peripheral_msi_interface_apb4
    generic map (PLEN => 32, XLEN => 32, MASTERS => MASTERS, SLAVES => SLAVES)
    port map (
      PRESETn       => PRESETn,
      PCLK          => PCLK,
      mst_priority  => mst_priority,
      mst_PSEL      => mst_PSEL,
      mst_PENABLE   => mst_PENABLE,
      mst_PADDR     => mst_PADDR,
      mst_PWDATA    => mst_PWDATA,
      mst_PRDATA    => mst_PRDATA,
      mst_PWRITE    => mst_PWRITE,
      mst_PSTRB     => mst_PSTRB,
      mst_PPROT     => mst_PPROT,
      mst_PREADY    => mst_PREADY,
      mst_PSLVERR   => mst_PSLVERR,
      slv_addr_mask => slv_addr_mask,
      slv_addr_base => slv_addr_base,
      slv_PSEL      => slv_PSEL,
      slv_PENABLE   => slv_PENABLE,
      slv_PADDR     => slv_PADDR,
      slv_PWDATA    => slv_PWDATA,
      slv_PRDATA    => slv_PRDATA,
      slv_PWRITE    => slv_PWRITE,
      slv_PSTRB     => slv_PSTRB,
      slv_PPROT     => slv_PPROT,
      slv_PREADY    => slv_PREADY,
      slv_PSLVERR   => slv_PSLVERR
    );

  u_slv0 : entity work.peripheral_bfm_slave_apb4
    generic map (PLEN => 32, XLEN => 32, MEM_DEPTH => 256)
    port map (
      PRESETn => PRESETn,
      PCLK    => PCLK,
      PSEL    => slv_PSEL(0),
      PENABLE => slv_PENABLE(0),
      PADDR   => slv_PADDR(0),
      PWDATA  => slv_PWDATA(0),
      PRDATA  => slv_PRDATA(0),
      PWRITE  => slv_PWRITE(0),
      PSTRB   => slv_PSTRB(0),
      PPROT   => slv_PPROT(0),
      PREADY  => slv_PREADY(0),
      PSLVERR => slv_PSLVERR(0)
    );

  u_slv1 : entity work.peripheral_bfm_slave_apb4
    generic map (PLEN => 32, XLEN => 32, MEM_DEPTH => 256)
    port map (
      PRESETn => PRESETn,
      PCLK    => PCLK,
      PSEL    => slv_PSEL(1),
      PENABLE => slv_PENABLE(1),
      PADDR   => slv_PADDR(1),
      PWDATA  => slv_PWDATA(1),
      PRDATA  => slv_PRDATA(1),
      PWRITE  => slv_PWRITE(1),
      PSTRB   => slv_PSTRB(1),
      PPROT   => slv_PPROT(1),
      PREADY  => slv_PREADY(1),
      PSLVERR => slv_PSLVERR(1)
    );
end architecture rtl;
