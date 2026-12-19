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

entity peripheral_msi_apb4_vhdl is
  port (
    -- Common and peripheral signals
    PRESETn                   : in  std_logic;
    PCLK                      : in  std_logic;
    mst_priority              : in  std_logic_vector(14 downto 0);
    slv_addr_mask             : in  std_logic_vector(159 downto 0);
    slv_addr_base             : in  std_logic_vector(159 downto 0);

    -- APB4 master interface 0
    m00_apb4_psel             : out std_logic;
    m00_apb4_penable          : out std_logic;
    m00_apb4_paddr            : out std_logic_vector(31 downto 0);
    m00_apb4_pwdata           : out std_logic_vector(31 downto 0);
    m00_apb4_prdata           : in  std_logic_vector(31 downto 0);
    m00_apb4_pwrite           : out std_logic;
    m00_apb4_pstrb            : out std_logic_vector(3 downto 0);
    m00_apb4_pprot            : out std_logic_vector(2 downto 0);
    m00_apb4_pready           : in  std_logic;
    m00_apb4_pslverr          : in  std_logic;

    -- APB4 master interface 1
    m01_apb4_psel             : out std_logic;
    m01_apb4_penable          : out std_logic;
    m01_apb4_paddr            : out std_logic_vector(31 downto 0);
    m01_apb4_pwdata           : out std_logic_vector(31 downto 0);
    m01_apb4_prdata           : in  std_logic_vector(31 downto 0);
    m01_apb4_pwrite           : out std_logic;
    m01_apb4_pstrb            : out std_logic_vector(3 downto 0);
    m01_apb4_pprot            : out std_logic_vector(2 downto 0);
    m01_apb4_pready           : in  std_logic;
    m01_apb4_pslverr          : in  std_logic;

    -- APB4 master interface 2
    m02_apb4_psel             : out std_logic;
    m02_apb4_penable          : out std_logic;
    m02_apb4_paddr            : out std_logic_vector(31 downto 0);
    m02_apb4_pwdata           : out std_logic_vector(31 downto 0);
    m02_apb4_prdata           : in  std_logic_vector(31 downto 0);
    m02_apb4_pwrite           : out std_logic;
    m02_apb4_pstrb            : out std_logic_vector(3 downto 0);
    m02_apb4_pprot            : out std_logic_vector(2 downto 0);
    m02_apb4_pready           : in  std_logic;
    m02_apb4_pslverr          : in  std_logic;

    -- APB4 master interface 3
    m03_apb4_psel             : out std_logic;
    m03_apb4_penable          : out std_logic;
    m03_apb4_paddr            : out std_logic_vector(31 downto 0);
    m03_apb4_pwdata           : out std_logic_vector(31 downto 0);
    m03_apb4_prdata           : in  std_logic_vector(31 downto 0);
    m03_apb4_pwrite           : out std_logic;
    m03_apb4_pstrb            : out std_logic_vector(3 downto 0);
    m03_apb4_pprot            : out std_logic_vector(2 downto 0);
    m03_apb4_pready           : in  std_logic;
    m03_apb4_pslverr          : in  std_logic;

    -- APB4 master interface 4
    m04_apb4_psel             : out std_logic;
    m04_apb4_penable          : out std_logic;
    m04_apb4_paddr            : out std_logic_vector(31 downto 0);
    m04_apb4_pwdata           : out std_logic_vector(31 downto 0);
    m04_apb4_prdata           : in  std_logic_vector(31 downto 0);
    m04_apb4_pwrite           : out std_logic;
    m04_apb4_pstrb            : out std_logic_vector(3 downto 0);
    m04_apb4_pprot            : out std_logic_vector(2 downto 0);
    m04_apb4_pready           : in  std_logic;
    m04_apb4_pslverr          : in  std_logic;

    -- APB4 slave interface 0
    s00_apb4_psel             : in  std_logic;
    s00_apb4_penable          : in  std_logic;
    s00_apb4_paddr            : in  std_logic_vector(31 downto 0);
    s00_apb4_pwdata           : in  std_logic_vector(31 downto 0);
    s00_apb4_prdata           : out std_logic_vector(31 downto 0);
    s00_apb4_pwrite           : in  std_logic;
    s00_apb4_pstrb            : in  std_logic_vector(3 downto 0);
    s00_apb4_pprot            : in  std_logic_vector(2 downto 0);
    s00_apb4_pready           : out std_logic;
    s00_apb4_pslverr          : out std_logic;

    -- APB4 slave interface 1
    s01_apb4_psel             : in  std_logic;
    s01_apb4_penable          : in  std_logic;
    s01_apb4_paddr            : in  std_logic_vector(31 downto 0);
    s01_apb4_pwdata           : in  std_logic_vector(31 downto 0);
    s01_apb4_prdata           : out std_logic_vector(31 downto 0);
    s01_apb4_pwrite           : in  std_logic;
    s01_apb4_pstrb            : in  std_logic_vector(3 downto 0);
    s01_apb4_pprot            : in  std_logic_vector(2 downto 0);
    s01_apb4_pready           : out std_logic;
    s01_apb4_pslverr          : out std_logic;

    -- APB4 slave interface 2
    s02_apb4_psel             : in  std_logic;
    s02_apb4_penable          : in  std_logic;
    s02_apb4_paddr            : in  std_logic_vector(31 downto 0);
    s02_apb4_pwdata           : in  std_logic_vector(31 downto 0);
    s02_apb4_prdata           : out std_logic_vector(31 downto 0);
    s02_apb4_pwrite           : in  std_logic;
    s02_apb4_pstrb            : in  std_logic_vector(3 downto 0);
    s02_apb4_pprot            : in  std_logic_vector(2 downto 0);
    s02_apb4_pready           : out std_logic;
    s02_apb4_pslverr          : out std_logic;

    -- APB4 slave interface 3
    s03_apb4_psel             : in  std_logic;
    s03_apb4_penable          : in  std_logic;
    s03_apb4_paddr            : in  std_logic_vector(31 downto 0);
    s03_apb4_pwdata           : in  std_logic_vector(31 downto 0);
    s03_apb4_prdata           : out std_logic_vector(31 downto 0);
    s03_apb4_pwrite           : in  std_logic;
    s03_apb4_pstrb            : in  std_logic_vector(3 downto 0);
    s03_apb4_pprot            : in  std_logic_vector(2 downto 0);
    s03_apb4_pready           : out std_logic;
    s03_apb4_pslverr          : out std_logic;

    -- APB4 slave interface 4
    s04_apb4_psel             : in  std_logic;
    s04_apb4_penable          : in  std_logic;
    s04_apb4_paddr            : in  std_logic_vector(31 downto 0);
    s04_apb4_pwdata           : in  std_logic_vector(31 downto 0);
    s04_apb4_prdata           : out std_logic_vector(31 downto 0);
    s04_apb4_pwrite           : in  std_logic;
    s04_apb4_pstrb            : in  std_logic_vector(3 downto 0);
    s04_apb4_pprot            : in  std_logic_vector(2 downto 0);
    s04_apb4_pready           : out std_logic;
    s04_apb4_pslverr          : out std_logic
  );
end entity peripheral_msi_apb4_vhdl;

architecture rtl of peripheral_msi_apb4_vhdl is
  signal mst_priority_s : std_logic_matrix(4 downto 0)(2 downto 0);
  signal slv_addr_mask_s : std_logic_matrix(4 downto 0)(31 downto 0);
  signal slv_addr_base_s : std_logic_matrix(4 downto 0)(31 downto 0);
begin

  gen_ctrl : for i in 0 to 4 generate
    mst_priority_s(i) <= mst_priority(3*i+2 downto 3*i);
    slv_addr_mask_s(i) <= slv_addr_mask(32*i+31 downto 32*i);
    slv_addr_base_s(i) <= slv_addr_base(32*i+31 downto 32*i);
  end generate;

  u_peripheral : entity work.peripheral_msi_interface_apb4
    port map (
      PRESETn                   => PRESETn,
      PCLK                      => PCLK,
      mst_priority              => mst_priority_s,
      mst_PSEL(0)               => s00_apb4_psel,
      mst_PSEL(1)               => s01_apb4_psel,
      mst_PSEL(2)               => s02_apb4_psel,
      mst_PSEL(3)               => s03_apb4_psel,
      mst_PSEL(4)               => s04_apb4_psel,
      mst_PENABLE(0)            => s00_apb4_penable,
      mst_PENABLE(1)            => s01_apb4_penable,
      mst_PENABLE(2)            => s02_apb4_penable,
      mst_PENABLE(3)            => s03_apb4_penable,
      mst_PENABLE(4)            => s04_apb4_penable,
      mst_PADDR(0)              => s00_apb4_paddr,
      mst_PADDR(1)              => s01_apb4_paddr,
      mst_PADDR(2)              => s02_apb4_paddr,
      mst_PADDR(3)              => s03_apb4_paddr,
      mst_PADDR(4)              => s04_apb4_paddr,
      mst_PWDATA(0)             => s00_apb4_pwdata,
      mst_PWDATA(1)             => s01_apb4_pwdata,
      mst_PWDATA(2)             => s02_apb4_pwdata,
      mst_PWDATA(3)             => s03_apb4_pwdata,
      mst_PWDATA(4)             => s04_apb4_pwdata,
      mst_PRDATA(0)             => s00_apb4_prdata,
      mst_PRDATA(1)             => s01_apb4_prdata,
      mst_PRDATA(2)             => s02_apb4_prdata,
      mst_PRDATA(3)             => s03_apb4_prdata,
      mst_PRDATA(4)             => s04_apb4_prdata,
      mst_PWRITE(0)             => s00_apb4_pwrite,
      mst_PWRITE(1)             => s01_apb4_pwrite,
      mst_PWRITE(2)             => s02_apb4_pwrite,
      mst_PWRITE(3)             => s03_apb4_pwrite,
      mst_PWRITE(4)             => s04_apb4_pwrite,
      mst_PSTRB(0)              => s00_apb4_pstrb,
      mst_PSTRB(1)              => s01_apb4_pstrb,
      mst_PSTRB(2)              => s02_apb4_pstrb,
      mst_PSTRB(3)              => s03_apb4_pstrb,
      mst_PSTRB(4)              => s04_apb4_pstrb,
      mst_PPROT(0)              => s00_apb4_pprot,
      mst_PPROT(1)              => s01_apb4_pprot,
      mst_PPROT(2)              => s02_apb4_pprot,
      mst_PPROT(3)              => s03_apb4_pprot,
      mst_PPROT(4)              => s04_apb4_pprot,
      mst_PREADY(0)             => s00_apb4_pready,
      mst_PREADY(1)             => s01_apb4_pready,
      mst_PREADY(2)             => s02_apb4_pready,
      mst_PREADY(3)             => s03_apb4_pready,
      mst_PREADY(4)             => s04_apb4_pready,
      mst_PSLVERR(0)            => s00_apb4_pslverr,
      mst_PSLVERR(1)            => s01_apb4_pslverr,
      mst_PSLVERR(2)            => s02_apb4_pslverr,
      mst_PSLVERR(3)            => s03_apb4_pslverr,
      mst_PSLVERR(4)            => s04_apb4_pslverr,
      slv_addr_mask             => slv_addr_mask_s,
      slv_addr_base             => slv_addr_base_s,
      slv_PSEL(0)               => m00_apb4_psel,
      slv_PSEL(1)               => m01_apb4_psel,
      slv_PSEL(2)               => m02_apb4_psel,
      slv_PSEL(3)               => m03_apb4_psel,
      slv_PSEL(4)               => m04_apb4_psel,
      slv_PENABLE(0)            => m00_apb4_penable,
      slv_PENABLE(1)            => m01_apb4_penable,
      slv_PENABLE(2)            => m02_apb4_penable,
      slv_PENABLE(3)            => m03_apb4_penable,
      slv_PENABLE(4)            => m04_apb4_penable,
      slv_PADDR(0)              => m00_apb4_paddr,
      slv_PADDR(1)              => m01_apb4_paddr,
      slv_PADDR(2)              => m02_apb4_paddr,
      slv_PADDR(3)              => m03_apb4_paddr,
      slv_PADDR(4)              => m04_apb4_paddr,
      slv_PWDATA(0)             => m00_apb4_pwdata,
      slv_PWDATA(1)             => m01_apb4_pwdata,
      slv_PWDATA(2)             => m02_apb4_pwdata,
      slv_PWDATA(3)             => m03_apb4_pwdata,
      slv_PWDATA(4)             => m04_apb4_pwdata,
      slv_PRDATA(0)             => m00_apb4_prdata,
      slv_PRDATA(1)             => m01_apb4_prdata,
      slv_PRDATA(2)             => m02_apb4_prdata,
      slv_PRDATA(3)             => m03_apb4_prdata,
      slv_PRDATA(4)             => m04_apb4_prdata,
      slv_PWRITE(0)             => m00_apb4_pwrite,
      slv_PWRITE(1)             => m01_apb4_pwrite,
      slv_PWRITE(2)             => m02_apb4_pwrite,
      slv_PWRITE(3)             => m03_apb4_pwrite,
      slv_PWRITE(4)             => m04_apb4_pwrite,
      slv_PSTRB(0)              => m00_apb4_pstrb,
      slv_PSTRB(1)              => m01_apb4_pstrb,
      slv_PSTRB(2)              => m02_apb4_pstrb,
      slv_PSTRB(3)              => m03_apb4_pstrb,
      slv_PSTRB(4)              => m04_apb4_pstrb,
      slv_PPROT(0)              => m00_apb4_pprot,
      slv_PPROT(1)              => m01_apb4_pprot,
      slv_PPROT(2)              => m02_apb4_pprot,
      slv_PPROT(3)              => m03_apb4_pprot,
      slv_PPROT(4)              => m04_apb4_pprot,
      slv_PREADY(0)             => m00_apb4_pready,
      slv_PREADY(1)             => m01_apb4_pready,
      slv_PREADY(2)             => m02_apb4_pready,
      slv_PREADY(3)             => m03_apb4_pready,
      slv_PREADY(4)             => m04_apb4_pready,
      slv_PSLVERR(0)            => m00_apb4_pslverr,
      slv_PSLVERR(1)            => m01_apb4_pslverr,
      slv_PSLVERR(2)            => m02_apb4_pslverr,
      slv_PSLVERR(3)            => m03_apb4_pslverr,
      slv_PSLVERR(4)            => m04_apb4_pslverr
    );

end architecture rtl;
