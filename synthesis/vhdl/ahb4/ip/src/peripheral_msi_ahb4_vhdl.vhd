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
--              AHB4 Bus Interface                                            --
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

entity peripheral_msi_ahb4_vhdl is
  port (
    -- Common and peripheral signals
    HRESETn                   : in  std_logic;
    HCLK                      : in  std_logic;
    mst_priority              : in  std_logic_vector(14 downto 0);
    slv_addr_mask             : in  std_logic_vector(319 downto 0);
    slv_addr_base             : in  std_logic_vector(319 downto 0);

    -- AHB4 master interface 0
    m00_ahb4_hsel             : out std_logic;
    m00_ahb4_haddr            : out std_logic_vector(63 downto 0);
    m00_ahb4_hwdata           : out std_logic_vector(63 downto 0);
    m00_ahb4_hrdata           : in  std_logic_vector(63 downto 0);
    m00_ahb4_hwrite           : out std_logic;
    m00_ahb4_hsize            : out std_logic_vector(2 downto 0);
    m00_ahb4_hburst           : out std_logic_vector(2 downto 0);
    m00_ahb4_hprot            : out std_logic_vector(3 downto 0);
    m00_ahb4_htrans           : out std_logic_vector(1 downto 0);
    m00_ahb4_hmastlock        : out std_logic;
    m00_ahb4_hready           : in  std_logic;
    m00_ahb4_hreadyout        : out std_logic;
    m00_ahb4_hresp            : in  std_logic;

    -- AHB4 master interface 1
    m01_ahb4_hsel             : out std_logic;
    m01_ahb4_haddr            : out std_logic_vector(63 downto 0);
    m01_ahb4_hwdata           : out std_logic_vector(63 downto 0);
    m01_ahb4_hrdata           : in  std_logic_vector(63 downto 0);
    m01_ahb4_hwrite           : out std_logic;
    m01_ahb4_hsize            : out std_logic_vector(2 downto 0);
    m01_ahb4_hburst           : out std_logic_vector(2 downto 0);
    m01_ahb4_hprot            : out std_logic_vector(3 downto 0);
    m01_ahb4_htrans           : out std_logic_vector(1 downto 0);
    m01_ahb4_hmastlock        : out std_logic;
    m01_ahb4_hready           : in  std_logic;
    m01_ahb4_hreadyout        : out std_logic;
    m01_ahb4_hresp            : in  std_logic;

    -- AHB4 master interface 2
    m02_ahb4_hsel             : out std_logic;
    m02_ahb4_haddr            : out std_logic_vector(63 downto 0);
    m02_ahb4_hwdata           : out std_logic_vector(63 downto 0);
    m02_ahb4_hrdata           : in  std_logic_vector(63 downto 0);
    m02_ahb4_hwrite           : out std_logic;
    m02_ahb4_hsize            : out std_logic_vector(2 downto 0);
    m02_ahb4_hburst           : out std_logic_vector(2 downto 0);
    m02_ahb4_hprot            : out std_logic_vector(3 downto 0);
    m02_ahb4_htrans           : out std_logic_vector(1 downto 0);
    m02_ahb4_hmastlock        : out std_logic;
    m02_ahb4_hready           : in  std_logic;
    m02_ahb4_hreadyout        : out std_logic;
    m02_ahb4_hresp            : in  std_logic;

    -- AHB4 master interface 3
    m03_ahb4_hsel             : out std_logic;
    m03_ahb4_haddr            : out std_logic_vector(63 downto 0);
    m03_ahb4_hwdata           : out std_logic_vector(63 downto 0);
    m03_ahb4_hrdata           : in  std_logic_vector(63 downto 0);
    m03_ahb4_hwrite           : out std_logic;
    m03_ahb4_hsize            : out std_logic_vector(2 downto 0);
    m03_ahb4_hburst           : out std_logic_vector(2 downto 0);
    m03_ahb4_hprot            : out std_logic_vector(3 downto 0);
    m03_ahb4_htrans           : out std_logic_vector(1 downto 0);
    m03_ahb4_hmastlock        : out std_logic;
    m03_ahb4_hready           : in  std_logic;
    m03_ahb4_hreadyout        : out std_logic;
    m03_ahb4_hresp            : in  std_logic;

    -- AHB4 master interface 4
    m04_ahb4_hsel             : out std_logic;
    m04_ahb4_haddr            : out std_logic_vector(63 downto 0);
    m04_ahb4_hwdata           : out std_logic_vector(63 downto 0);
    m04_ahb4_hrdata           : in  std_logic_vector(63 downto 0);
    m04_ahb4_hwrite           : out std_logic;
    m04_ahb4_hsize            : out std_logic_vector(2 downto 0);
    m04_ahb4_hburst           : out std_logic_vector(2 downto 0);
    m04_ahb4_hprot            : out std_logic_vector(3 downto 0);
    m04_ahb4_htrans           : out std_logic_vector(1 downto 0);
    m04_ahb4_hmastlock        : out std_logic;
    m04_ahb4_hready           : in  std_logic;
    m04_ahb4_hreadyout        : out std_logic;
    m04_ahb4_hresp            : in  std_logic;

    -- AHB4 slave interface 0
    s00_ahb4_hsel             : in  std_logic;
    s00_ahb4_haddr            : in  std_logic_vector(63 downto 0);
    s00_ahb4_hwdata           : in  std_logic_vector(63 downto 0);
    s00_ahb4_hrdata           : out std_logic_vector(63 downto 0);
    s00_ahb4_hwrite           : in  std_logic;
    s00_ahb4_hsize            : in  std_logic_vector(2 downto 0);
    s00_ahb4_hburst           : in  std_logic_vector(2 downto 0);
    s00_ahb4_hprot            : in  std_logic_vector(3 downto 0);
    s00_ahb4_htrans           : in  std_logic_vector(1 downto 0);
    s00_ahb4_hmastlock        : in  std_logic;
    s00_ahb4_hready           : in  std_logic;
    s00_ahb4_hreadyout        : out std_logic;
    s00_ahb4_hresp            : out std_logic;

    -- AHB4 slave interface 1
    s01_ahb4_hsel             : in  std_logic;
    s01_ahb4_haddr            : in  std_logic_vector(63 downto 0);
    s01_ahb4_hwdata           : in  std_logic_vector(63 downto 0);
    s01_ahb4_hrdata           : out std_logic_vector(63 downto 0);
    s01_ahb4_hwrite           : in  std_logic;
    s01_ahb4_hsize            : in  std_logic_vector(2 downto 0);
    s01_ahb4_hburst           : in  std_logic_vector(2 downto 0);
    s01_ahb4_hprot            : in  std_logic_vector(3 downto 0);
    s01_ahb4_htrans           : in  std_logic_vector(1 downto 0);
    s01_ahb4_hmastlock        : in  std_logic;
    s01_ahb4_hready           : in  std_logic;
    s01_ahb4_hreadyout        : out std_logic;
    s01_ahb4_hresp            : out std_logic;

    -- AHB4 slave interface 2
    s02_ahb4_hsel             : in  std_logic;
    s02_ahb4_haddr            : in  std_logic_vector(63 downto 0);
    s02_ahb4_hwdata           : in  std_logic_vector(63 downto 0);
    s02_ahb4_hrdata           : out std_logic_vector(63 downto 0);
    s02_ahb4_hwrite           : in  std_logic;
    s02_ahb4_hsize            : in  std_logic_vector(2 downto 0);
    s02_ahb4_hburst           : in  std_logic_vector(2 downto 0);
    s02_ahb4_hprot            : in  std_logic_vector(3 downto 0);
    s02_ahb4_htrans           : in  std_logic_vector(1 downto 0);
    s02_ahb4_hmastlock        : in  std_logic;
    s02_ahb4_hready           : in  std_logic;
    s02_ahb4_hreadyout        : out std_logic;
    s02_ahb4_hresp            : out std_logic;

    -- AHB4 slave interface 3
    s03_ahb4_hsel             : in  std_logic;
    s03_ahb4_haddr            : in  std_logic_vector(63 downto 0);
    s03_ahb4_hwdata           : in  std_logic_vector(63 downto 0);
    s03_ahb4_hrdata           : out std_logic_vector(63 downto 0);
    s03_ahb4_hwrite           : in  std_logic;
    s03_ahb4_hsize            : in  std_logic_vector(2 downto 0);
    s03_ahb4_hburst           : in  std_logic_vector(2 downto 0);
    s03_ahb4_hprot            : in  std_logic_vector(3 downto 0);
    s03_ahb4_htrans           : in  std_logic_vector(1 downto 0);
    s03_ahb4_hmastlock        : in  std_logic;
    s03_ahb4_hready           : in  std_logic;
    s03_ahb4_hreadyout        : out std_logic;
    s03_ahb4_hresp            : out std_logic;

    -- AHB4 slave interface 4
    s04_ahb4_hsel             : in  std_logic;
    s04_ahb4_haddr            : in  std_logic_vector(63 downto 0);
    s04_ahb4_hwdata           : in  std_logic_vector(63 downto 0);
    s04_ahb4_hrdata           : out std_logic_vector(63 downto 0);
    s04_ahb4_hwrite           : in  std_logic;
    s04_ahb4_hsize            : in  std_logic_vector(2 downto 0);
    s04_ahb4_hburst           : in  std_logic_vector(2 downto 0);
    s04_ahb4_hprot            : in  std_logic_vector(3 downto 0);
    s04_ahb4_htrans           : in  std_logic_vector(1 downto 0);
    s04_ahb4_hmastlock        : in  std_logic;
    s04_ahb4_hready           : in  std_logic;
    s04_ahb4_hreadyout        : out std_logic;
    s04_ahb4_hresp            : out std_logic
  );
end entity peripheral_msi_ahb4_vhdl;

architecture rtl of peripheral_msi_ahb4_vhdl is
  signal mst_priority_s : std_logic_matrix(4 downto 0)(2 downto 0);
  signal slv_addr_mask_s : std_logic_matrix(4 downto 0)(63 downto 0);
  signal slv_addr_base_s : std_logic_matrix(4 downto 0)(63 downto 0);
begin

  gen_ctrl : for i in 0 to 4 generate
    mst_priority_s(i) <= mst_priority(3*i+2 downto 3*i);
    slv_addr_mask_s(i) <= slv_addr_mask(64*i+63 downto 64*i);
    slv_addr_base_s(i) <= slv_addr_base(64*i+63 downto 64*i);
  end generate;

  u_peripheral : entity work.peripheral_msi_interface_ahb4
    port map (
      HRESETn                   => HRESETn,
      HCLK                      => HCLK,
      mst_priority              => mst_priority_s,
      mst_HSEL(0)               => s00_ahb4_hsel,
      mst_HSEL(1)               => s01_ahb4_hsel,
      mst_HSEL(2)               => s02_ahb4_hsel,
      mst_HSEL(3)               => s03_ahb4_hsel,
      mst_HSEL(4)               => s04_ahb4_hsel,
      mst_HADDR(0)              => s00_ahb4_haddr,
      mst_HADDR(1)              => s01_ahb4_haddr,
      mst_HADDR(2)              => s02_ahb4_haddr,
      mst_HADDR(3)              => s03_ahb4_haddr,
      mst_HADDR(4)              => s04_ahb4_haddr,
      mst_HWDATA(0)             => s00_ahb4_hwdata,
      mst_HWDATA(1)             => s01_ahb4_hwdata,
      mst_HWDATA(2)             => s02_ahb4_hwdata,
      mst_HWDATA(3)             => s03_ahb4_hwdata,
      mst_HWDATA(4)             => s04_ahb4_hwdata,
      mst_HRDATA(0)             => s00_ahb4_hrdata,
      mst_HRDATA(1)             => s01_ahb4_hrdata,
      mst_HRDATA(2)             => s02_ahb4_hrdata,
      mst_HRDATA(3)             => s03_ahb4_hrdata,
      mst_HRDATA(4)             => s04_ahb4_hrdata,
      mst_HWRITE(0)             => s00_ahb4_hwrite,
      mst_HWRITE(1)             => s01_ahb4_hwrite,
      mst_HWRITE(2)             => s02_ahb4_hwrite,
      mst_HWRITE(3)             => s03_ahb4_hwrite,
      mst_HWRITE(4)             => s04_ahb4_hwrite,
      mst_HSIZE(0)              => s00_ahb4_hsize,
      mst_HSIZE(1)              => s01_ahb4_hsize,
      mst_HSIZE(2)              => s02_ahb4_hsize,
      mst_HSIZE(3)              => s03_ahb4_hsize,
      mst_HSIZE(4)              => s04_ahb4_hsize,
      mst_HBURST(0)             => s00_ahb4_hburst,
      mst_HBURST(1)             => s01_ahb4_hburst,
      mst_HBURST(2)             => s02_ahb4_hburst,
      mst_HBURST(3)             => s03_ahb4_hburst,
      mst_HBURST(4)             => s04_ahb4_hburst,
      mst_HPROT(0)              => s00_ahb4_hprot,
      mst_HPROT(1)              => s01_ahb4_hprot,
      mst_HPROT(2)              => s02_ahb4_hprot,
      mst_HPROT(3)              => s03_ahb4_hprot,
      mst_HPROT(4)              => s04_ahb4_hprot,
      mst_HTRANS(0)             => s00_ahb4_htrans,
      mst_HTRANS(1)             => s01_ahb4_htrans,
      mst_HTRANS(2)             => s02_ahb4_htrans,
      mst_HTRANS(3)             => s03_ahb4_htrans,
      mst_HTRANS(4)             => s04_ahb4_htrans,
      mst_HMASTLOCK(0)          => s00_ahb4_hmastlock,
      mst_HMASTLOCK(1)          => s01_ahb4_hmastlock,
      mst_HMASTLOCK(2)          => s02_ahb4_hmastlock,
      mst_HMASTLOCK(3)          => s03_ahb4_hmastlock,
      mst_HMASTLOCK(4)          => s04_ahb4_hmastlock,
      mst_HREADY(0)             => s00_ahb4_hready,
      mst_HREADY(1)             => s01_ahb4_hready,
      mst_HREADY(2)             => s02_ahb4_hready,
      mst_HREADY(3)             => s03_ahb4_hready,
      mst_HREADY(4)             => s04_ahb4_hready,
      mst_HREADYOUT(0)          => s00_ahb4_hreadyout,
      mst_HREADYOUT(1)          => s01_ahb4_hreadyout,
      mst_HREADYOUT(2)          => s02_ahb4_hreadyout,
      mst_HREADYOUT(3)          => s03_ahb4_hreadyout,
      mst_HREADYOUT(4)          => s04_ahb4_hreadyout,
      mst_HRESP(0)              => s00_ahb4_hresp,
      mst_HRESP(1)              => s01_ahb4_hresp,
      mst_HRESP(2)              => s02_ahb4_hresp,
      mst_HRESP(3)              => s03_ahb4_hresp,
      mst_HRESP(4)              => s04_ahb4_hresp,
      slv_addr_mask             => slv_addr_mask_s,
      slv_addr_base             => slv_addr_base_s,
      slv_HSEL(0)               => m00_ahb4_hsel,
      slv_HSEL(1)               => m01_ahb4_hsel,
      slv_HSEL(2)               => m02_ahb4_hsel,
      slv_HSEL(3)               => m03_ahb4_hsel,
      slv_HSEL(4)               => m04_ahb4_hsel,
      slv_HADDR(0)              => m00_ahb4_haddr,
      slv_HADDR(1)              => m01_ahb4_haddr,
      slv_HADDR(2)              => m02_ahb4_haddr,
      slv_HADDR(3)              => m03_ahb4_haddr,
      slv_HADDR(4)              => m04_ahb4_haddr,
      slv_HWDATA(0)             => m00_ahb4_hwdata,
      slv_HWDATA(1)             => m01_ahb4_hwdata,
      slv_HWDATA(2)             => m02_ahb4_hwdata,
      slv_HWDATA(3)             => m03_ahb4_hwdata,
      slv_HWDATA(4)             => m04_ahb4_hwdata,
      slv_HRDATA(0)             => m00_ahb4_hrdata,
      slv_HRDATA(1)             => m01_ahb4_hrdata,
      slv_HRDATA(2)             => m02_ahb4_hrdata,
      slv_HRDATA(3)             => m03_ahb4_hrdata,
      slv_HRDATA(4)             => m04_ahb4_hrdata,
      slv_HWRITE(0)             => m00_ahb4_hwrite,
      slv_HWRITE(1)             => m01_ahb4_hwrite,
      slv_HWRITE(2)             => m02_ahb4_hwrite,
      slv_HWRITE(3)             => m03_ahb4_hwrite,
      slv_HWRITE(4)             => m04_ahb4_hwrite,
      slv_HSIZE(0)              => m00_ahb4_hsize,
      slv_HSIZE(1)              => m01_ahb4_hsize,
      slv_HSIZE(2)              => m02_ahb4_hsize,
      slv_HSIZE(3)              => m03_ahb4_hsize,
      slv_HSIZE(4)              => m04_ahb4_hsize,
      slv_HBURST(0)             => m00_ahb4_hburst,
      slv_HBURST(1)             => m01_ahb4_hburst,
      slv_HBURST(2)             => m02_ahb4_hburst,
      slv_HBURST(3)             => m03_ahb4_hburst,
      slv_HBURST(4)             => m04_ahb4_hburst,
      slv_HPROT(0)              => m00_ahb4_hprot,
      slv_HPROT(1)              => m01_ahb4_hprot,
      slv_HPROT(2)              => m02_ahb4_hprot,
      slv_HPROT(3)              => m03_ahb4_hprot,
      slv_HPROT(4)              => m04_ahb4_hprot,
      slv_HTRANS(0)             => m00_ahb4_htrans,
      slv_HTRANS(1)             => m01_ahb4_htrans,
      slv_HTRANS(2)             => m02_ahb4_htrans,
      slv_HTRANS(3)             => m03_ahb4_htrans,
      slv_HTRANS(4)             => m04_ahb4_htrans,
      slv_HMASTLOCK(0)          => m00_ahb4_hmastlock,
      slv_HMASTLOCK(1)          => m01_ahb4_hmastlock,
      slv_HMASTLOCK(2)          => m02_ahb4_hmastlock,
      slv_HMASTLOCK(3)          => m03_ahb4_hmastlock,
      slv_HMASTLOCK(4)          => m04_ahb4_hmastlock,
      slv_HREADY(0)             => m00_ahb4_hready,
      slv_HREADY(1)             => m01_ahb4_hready,
      slv_HREADY(2)             => m02_ahb4_hready,
      slv_HREADY(3)             => m03_ahb4_hready,
      slv_HREADY(4)             => m04_ahb4_hready,
      slv_HREADYOUT(0)          => m00_ahb4_hreadyout,
      slv_HREADYOUT(1)          => m01_ahb4_hreadyout,
      slv_HREADYOUT(2)          => m02_ahb4_hreadyout,
      slv_HREADYOUT(3)          => m03_ahb4_hreadyout,
      slv_HREADYOUT(4)          => m04_ahb4_hreadyout,
      slv_HRESP(0)              => m00_ahb4_hresp,
      slv_HRESP(1)              => m01_ahb4_hresp,
      slv_HRESP(2)              => m02_ahb4_hresp,
      slv_HRESP(3)              => m03_ahb4_hresp,
      slv_HRESP(4)              => m04_ahb4_hresp
    );

end architecture rtl;
