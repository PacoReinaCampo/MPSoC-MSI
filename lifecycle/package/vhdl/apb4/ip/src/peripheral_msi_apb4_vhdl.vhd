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
--              Peripheral-MSI for MPSoC                                      --
--              Network on Chip for MPSoC                                     --
--              APB4 Bus Interface                                            --
--                                                                            --
--------------------------------------------------------------------------------
-- Copyright (c) 2018-2026 by the author(s)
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
  use work.vhdl_pkg.all;

-- Expose individual APB4 interfaces on the packaged MSI core.

entity peripheral_msi_apb4_vhdl is
  port (
    -- Common and peripheral signals
    PRESETn       : in    std_logic;
    PCLK          : in    std_logic;
    mst_priority  : in    std_logic_vector(14 downto 0);
    slv_addr_mask : in    std_logic_vector(159 downto 0);
    slv_addr_base : in    std_logic_vector(159 downto 0);

    -- APB4 master interface 0
    m00_apb4_psel    : out   std_logic;
    m00_apb4_penable : out   std_logic;
    m00_apb4_paddr   : out   std_logic_vector(31 downto 0);
    m00_apb4_pwdata  : out   std_logic_vector(31 downto 0);
    m00_apb4_prdata  : in    std_logic_vector(31 downto 0);
    m00_apb4_pwrite  : out   std_logic;
    m00_apb4_pstrb   : out   std_logic_vector(3 downto 0);
    m00_apb4_pprot   : out   std_logic_vector(2 downto 0);
    m00_apb4_pready  : in    std_logic;
    m00_apb4_pslverr : in    std_logic;

    -- APB4 master interface 1
    m01_apb4_psel    : out   std_logic;
    m01_apb4_penable : out   std_logic;
    m01_apb4_paddr   : out   std_logic_vector(31 downto 0);
    m01_apb4_pwdata  : out   std_logic_vector(31 downto 0);
    m01_apb4_prdata  : in    std_logic_vector(31 downto 0);
    m01_apb4_pwrite  : out   std_logic;
    m01_apb4_pstrb   : out   std_logic_vector(3 downto 0);
    m01_apb4_pprot   : out   std_logic_vector(2 downto 0);
    m01_apb4_pready  : in    std_logic;
    m01_apb4_pslverr : in    std_logic;

    -- APB4 master interface 2
    m02_apb4_psel    : out   std_logic;
    m02_apb4_penable : out   std_logic;
    m02_apb4_paddr   : out   std_logic_vector(31 downto 0);
    m02_apb4_pwdata  : out   std_logic_vector(31 downto 0);
    m02_apb4_prdata  : in    std_logic_vector(31 downto 0);
    m02_apb4_pwrite  : out   std_logic;
    m02_apb4_pstrb   : out   std_logic_vector(3 downto 0);
    m02_apb4_pprot   : out   std_logic_vector(2 downto 0);
    m02_apb4_pready  : in    std_logic;
    m02_apb4_pslverr : in    std_logic;

    -- APB4 master interface 3
    m03_apb4_psel    : out   std_logic;
    m03_apb4_penable : out   std_logic;
    m03_apb4_paddr   : out   std_logic_vector(31 downto 0);
    m03_apb4_pwdata  : out   std_logic_vector(31 downto 0);
    m03_apb4_prdata  : in    std_logic_vector(31 downto 0);
    m03_apb4_pwrite  : out   std_logic;
    m03_apb4_pstrb   : out   std_logic_vector(3 downto 0);
    m03_apb4_pprot   : out   std_logic_vector(2 downto 0);
    m03_apb4_pready  : in    std_logic;
    m03_apb4_pslverr : in    std_logic;

    -- APB4 master interface 4
    m04_apb4_psel    : out   std_logic;
    m04_apb4_penable : out   std_logic;
    m04_apb4_paddr   : out   std_logic_vector(31 downto 0);
    m04_apb4_pwdata  : out   std_logic_vector(31 downto 0);
    m04_apb4_prdata  : in    std_logic_vector(31 downto 0);
    m04_apb4_pwrite  : out   std_logic;
    m04_apb4_pstrb   : out   std_logic_vector(3 downto 0);
    m04_apb4_pprot   : out   std_logic_vector(2 downto 0);
    m04_apb4_pready  : in    std_logic;
    m04_apb4_pslverr : in    std_logic;

    -- APB4 slave interface 0
    s00_apb4_psel    : in    std_logic;
    s00_apb4_penable : in    std_logic;
    s00_apb4_paddr   : in    std_logic_vector(31 downto 0);
    s00_apb4_pwdata  : in    std_logic_vector(31 downto 0);
    s00_apb4_prdata  : out   std_logic_vector(31 downto 0);
    s00_apb4_pwrite  : in    std_logic;
    s00_apb4_pstrb   : in    std_logic_vector(3 downto 0);
    s00_apb4_pprot   : in    std_logic_vector(2 downto 0);
    s00_apb4_pready  : out   std_logic;
    s00_apb4_pslverr : out   std_logic;

    -- APB4 slave interface 1
    s01_apb4_psel    : in    std_logic;
    s01_apb4_penable : in    std_logic;
    s01_apb4_paddr   : in    std_logic_vector(31 downto 0);
    s01_apb4_pwdata  : in    std_logic_vector(31 downto 0);
    s01_apb4_prdata  : out   std_logic_vector(31 downto 0);
    s01_apb4_pwrite  : in    std_logic;
    s01_apb4_pstrb   : in    std_logic_vector(3 downto 0);
    s01_apb4_pprot   : in    std_logic_vector(2 downto 0);
    s01_apb4_pready  : out   std_logic;
    s01_apb4_pslverr : out   std_logic;

    -- APB4 slave interface 2
    s02_apb4_psel    : in    std_logic;
    s02_apb4_penable : in    std_logic;
    s02_apb4_paddr   : in    std_logic_vector(31 downto 0);
    s02_apb4_pwdata  : in    std_logic_vector(31 downto 0);
    s02_apb4_prdata  : out   std_logic_vector(31 downto 0);
    s02_apb4_pwrite  : in    std_logic;
    s02_apb4_pstrb   : in    std_logic_vector(3 downto 0);
    s02_apb4_pprot   : in    std_logic_vector(2 downto 0);
    s02_apb4_pready  : out   std_logic;
    s02_apb4_pslverr : out   std_logic;

    -- APB4 slave interface 3
    s03_apb4_psel    : in    std_logic;
    s03_apb4_penable : in    std_logic;
    s03_apb4_paddr   : in    std_logic_vector(31 downto 0);
    s03_apb4_pwdata  : in    std_logic_vector(31 downto 0);
    s03_apb4_prdata  : out   std_logic_vector(31 downto 0);
    s03_apb4_pwrite  : in    std_logic;
    s03_apb4_pstrb   : in    std_logic_vector(3 downto 0);
    s03_apb4_pprot   : in    std_logic_vector(2 downto 0);
    s03_apb4_pready  : out   std_logic;
    s03_apb4_pslverr : out   std_logic;

    -- APB4 slave interface 4
    s04_apb4_psel    : in    std_logic;
    s04_apb4_penable : in    std_logic;
    s04_apb4_paddr   : in    std_logic_vector(31 downto 0);
    s04_apb4_pwdata  : in    std_logic_vector(31 downto 0);
    s04_apb4_prdata  : out   std_logic_vector(31 downto 0);
    s04_apb4_pwrite  : in    std_logic;
    s04_apb4_pstrb   : in    std_logic_vector(3 downto 0);
    s04_apb4_pprot   : in    std_logic_vector(2 downto 0);
    s04_apb4_pready  : out   std_logic;
    s04_apb4_pslverr : out   std_logic
  );
end entity peripheral_msi_apb4_vhdl;

-- Map the discrete interface pins to the indexed crossbar ports.

architecture rtl of peripheral_msi_apb4_vhdl is

  -- Priority configuration for the master ports.
  signal mst_priority_s  : std_logic_matrix_t(4 downto 0)(2 downto 0);
  signal slv_addr_mask_s : std_logic_matrix_t(4 downto 0)(31 downto 0);
  signal slv_addr_base_s : std_logic_matrix_t(4 downto 0)(31 downto 0);

begin

  -- Distribute control signals by port.

  gen_ctrl : for i in 0 to 4 generate
    mst_priority_s(i)  <= mst_priority(3 * i + 2 downto 3 * i);
    slv_addr_mask_s(i) <= slv_addr_mask(32 * i + 31 downto 32 * i);
    slv_addr_base_s(i) <= slv_addr_base(32 * i + 31 downto 32 * i);
  end generate gen_ctrl;

  -- Connect the APB4 interfaces to the MSI core.
  u_peripheral : entity work.peripheral_msi_interface_apb4
    port map (
      preset_n       => PRESETn,
      pclk           => PCLK,
      mst_priority   => mst_priority_s,
      mst_psel(0)    => s00_apb4_psel,
      mst_psel(1)    => s01_apb4_psel,
      mst_psel(2)    => s02_apb4_psel,
      mst_psel(3)    => s03_apb4_psel,
      mst_psel(4)    => s04_apb4_psel,
      mst_penable(0) => s00_apb4_penable,
      mst_penable(1) => s01_apb4_penable,
      mst_penable(2) => s02_apb4_penable,
      mst_penable(3) => s03_apb4_penable,
      mst_penable(4) => s04_apb4_penable,
      mst_paddr(0)   => s00_apb4_paddr,
      mst_paddr(1)   => s01_apb4_paddr,
      mst_paddr(2)   => s02_apb4_paddr,
      mst_paddr(3)   => s03_apb4_paddr,
      mst_paddr(4)   => s04_apb4_paddr,
      mst_pwdata(0)  => s00_apb4_pwdata,
      mst_pwdata(1)  => s01_apb4_pwdata,
      mst_pwdata(2)  => s02_apb4_pwdata,
      mst_pwdata(3)  => s03_apb4_pwdata,
      mst_pwdata(4)  => s04_apb4_pwdata,
      mst_prdata(0)  => s00_apb4_prdata,
      mst_prdata(1)  => s01_apb4_prdata,
      mst_prdata(2)  => s02_apb4_prdata,
      mst_prdata(3)  => s03_apb4_prdata,
      mst_prdata(4)  => s04_apb4_prdata,
      mst_pwrite(0)  => s00_apb4_pwrite,
      mst_pwrite(1)  => s01_apb4_pwrite,
      mst_pwrite(2)  => s02_apb4_pwrite,
      mst_pwrite(3)  => s03_apb4_pwrite,
      mst_pwrite(4)  => s04_apb4_pwrite,
      mst_pstrb(0)   => s00_apb4_pstrb,
      mst_pstrb(1)   => s01_apb4_pstrb,
      mst_pstrb(2)   => s02_apb4_pstrb,
      mst_pstrb(3)   => s03_apb4_pstrb,
      mst_pstrb(4)   => s04_apb4_pstrb,
      mst_pprot(0)   => s00_apb4_pprot,
      mst_pprot(1)   => s01_apb4_pprot,
      mst_pprot(2)   => s02_apb4_pprot,
      mst_pprot(3)   => s03_apb4_pprot,
      mst_pprot(4)   => s04_apb4_pprot,
      mst_pready(0)  => s00_apb4_pready,
      mst_pready(1)  => s01_apb4_pready,
      mst_pready(2)  => s02_apb4_pready,
      mst_pready(3)  => s03_apb4_pready,
      mst_pready(4)  => s04_apb4_pready,
      mst_pslverr(0) => s00_apb4_pslverr,
      mst_pslverr(1) => s01_apb4_pslverr,
      mst_pslverr(2) => s02_apb4_pslverr,
      mst_pslverr(3) => s03_apb4_pslverr,
      mst_pslverr(4) => s04_apb4_pslverr,
      slv_addr_mask  => slv_addr_mask_s,
      slv_addr_base  => slv_addr_base_s,
      slv_psel(0)    => m00_apb4_psel,
      slv_psel(1)    => m01_apb4_psel,
      slv_psel(2)    => m02_apb4_psel,
      slv_psel(3)    => m03_apb4_psel,
      slv_psel(4)    => m04_apb4_psel,
      slv_penable(0) => m00_apb4_penable,
      slv_penable(1) => m01_apb4_penable,
      slv_penable(2) => m02_apb4_penable,
      slv_penable(3) => m03_apb4_penable,
      slv_penable(4) => m04_apb4_penable,
      slv_paddr(0)   => m00_apb4_paddr,
      slv_paddr(1)   => m01_apb4_paddr,
      slv_paddr(2)   => m02_apb4_paddr,
      slv_paddr(3)   => m03_apb4_paddr,
      slv_paddr(4)   => m04_apb4_paddr,
      slv_pwdata(0)  => m00_apb4_pwdata,
      slv_pwdata(1)  => m01_apb4_pwdata,
      slv_pwdata(2)  => m02_apb4_pwdata,
      slv_pwdata(3)  => m03_apb4_pwdata,
      slv_pwdata(4)  => m04_apb4_pwdata,
      slv_prdata(0)  => m00_apb4_prdata,
      slv_prdata(1)  => m01_apb4_prdata,
      slv_prdata(2)  => m02_apb4_prdata,
      slv_prdata(3)  => m03_apb4_prdata,
      slv_prdata(4)  => m04_apb4_prdata,
      slv_pwrite(0)  => m00_apb4_pwrite,
      slv_pwrite(1)  => m01_apb4_pwrite,
      slv_pwrite(2)  => m02_apb4_pwrite,
      slv_pwrite(3)  => m03_apb4_pwrite,
      slv_pwrite(4)  => m04_apb4_pwrite,
      slv_pstrb(0)   => m00_apb4_pstrb,
      slv_pstrb(1)   => m01_apb4_pstrb,
      slv_pstrb(2)   => m02_apb4_pstrb,
      slv_pstrb(3)   => m03_apb4_pstrb,
      slv_pstrb(4)   => m04_apb4_pstrb,
      slv_pprot(0)   => m00_apb4_pprot,
      slv_pprot(1)   => m01_apb4_pprot,
      slv_pprot(2)   => m02_apb4_pprot,
      slv_pprot(3)   => m03_apb4_pprot,
      slv_pprot(4)   => m04_apb4_pprot,
      slv_pready(0)  => m00_apb4_pready,
      slv_pready(1)  => m01_apb4_pready,
      slv_pready(2)  => m02_apb4_pready,
      slv_pready(3)  => m03_apb4_pready,
      slv_pready(4)  => m04_apb4_pready,
      slv_pslverr(0) => m00_apb4_pslverr,
      slv_pslverr(1) => m01_apb4_pslverr,
      slv_pslverr(2) => m02_apb4_pslverr,
      slv_pslverr(3) => m03_apb4_pslverr,
      slv_pslverr(4) => m04_apb4_pslverr
    );

end architecture rtl;
