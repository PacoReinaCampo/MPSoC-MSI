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

-- Expose individual AHB4 interfaces on the packaged MSI core.

entity peripheral_msi_ahb4_vhdl is
  port (
    -- Common and peripheral signals
    HRESETn       : in    std_logic;
    HCLK          : in    std_logic;
    mst_priority  : in    std_logic_vector(14 downto 0);
    slv_addr_mask : in    std_logic_vector(319 downto 0);
    slv_addr_base : in    std_logic_vector(319 downto 0);

    -- AHB4 master interface 0
    m00_ahb4_hsel      : out   std_logic;
    m00_ahb4_haddr     : out   std_logic_vector(63 downto 0);
    m00_ahb4_hwdata    : out   std_logic_vector(63 downto 0);
    m00_ahb4_hrdata    : in    std_logic_vector(63 downto 0);
    m00_ahb4_hwrite    : out   std_logic;
    m00_ahb4_hsize     : out   std_logic_vector(2 downto 0);
    m00_ahb4_hburst    : out   std_logic_vector(2 downto 0);
    m00_ahb4_hprot     : out   std_logic_vector(3 downto 0);
    m00_ahb4_htrans    : out   std_logic_vector(1 downto 0);
    m00_ahb4_hmastlock : out   std_logic;
    m00_ahb4_hready    : in    std_logic;
    m00_ahb4_hreadyout : out   std_logic;
    m00_ahb4_hresp     : in    std_logic;

    -- AHB4 master interface 1
    m01_ahb4_hsel      : out   std_logic;
    m01_ahb4_haddr     : out   std_logic_vector(63 downto 0);
    m01_ahb4_hwdata    : out   std_logic_vector(63 downto 0);
    m01_ahb4_hrdata    : in    std_logic_vector(63 downto 0);
    m01_ahb4_hwrite    : out   std_logic;
    m01_ahb4_hsize     : out   std_logic_vector(2 downto 0);
    m01_ahb4_hburst    : out   std_logic_vector(2 downto 0);
    m01_ahb4_hprot     : out   std_logic_vector(3 downto 0);
    m01_ahb4_htrans    : out   std_logic_vector(1 downto 0);
    m01_ahb4_hmastlock : out   std_logic;
    m01_ahb4_hready    : in    std_logic;
    m01_ahb4_hreadyout : out   std_logic;
    m01_ahb4_hresp     : in    std_logic;

    -- AHB4 master interface 2
    m02_ahb4_hsel      : out   std_logic;
    m02_ahb4_haddr     : out   std_logic_vector(63 downto 0);
    m02_ahb4_hwdata    : out   std_logic_vector(63 downto 0);
    m02_ahb4_hrdata    : in    std_logic_vector(63 downto 0);
    m02_ahb4_hwrite    : out   std_logic;
    m02_ahb4_hsize     : out   std_logic_vector(2 downto 0);
    m02_ahb4_hburst    : out   std_logic_vector(2 downto 0);
    m02_ahb4_hprot     : out   std_logic_vector(3 downto 0);
    m02_ahb4_htrans    : out   std_logic_vector(1 downto 0);
    m02_ahb4_hmastlock : out   std_logic;
    m02_ahb4_hready    : in    std_logic;
    m02_ahb4_hreadyout : out   std_logic;
    m02_ahb4_hresp     : in    std_logic;

    -- AHB4 master interface 3
    m03_ahb4_hsel      : out   std_logic;
    m03_ahb4_haddr     : out   std_logic_vector(63 downto 0);
    m03_ahb4_hwdata    : out   std_logic_vector(63 downto 0);
    m03_ahb4_hrdata    : in    std_logic_vector(63 downto 0);
    m03_ahb4_hwrite    : out   std_logic;
    m03_ahb4_hsize     : out   std_logic_vector(2 downto 0);
    m03_ahb4_hburst    : out   std_logic_vector(2 downto 0);
    m03_ahb4_hprot     : out   std_logic_vector(3 downto 0);
    m03_ahb4_htrans    : out   std_logic_vector(1 downto 0);
    m03_ahb4_hmastlock : out   std_logic;
    m03_ahb4_hready    : in    std_logic;
    m03_ahb4_hreadyout : out   std_logic;
    m03_ahb4_hresp     : in    std_logic;

    -- AHB4 master interface 4
    m04_ahb4_hsel      : out   std_logic;
    m04_ahb4_haddr     : out   std_logic_vector(63 downto 0);
    m04_ahb4_hwdata    : out   std_logic_vector(63 downto 0);
    m04_ahb4_hrdata    : in    std_logic_vector(63 downto 0);
    m04_ahb4_hwrite    : out   std_logic;
    m04_ahb4_hsize     : out   std_logic_vector(2 downto 0);
    m04_ahb4_hburst    : out   std_logic_vector(2 downto 0);
    m04_ahb4_hprot     : out   std_logic_vector(3 downto 0);
    m04_ahb4_htrans    : out   std_logic_vector(1 downto 0);
    m04_ahb4_hmastlock : out   std_logic;
    m04_ahb4_hready    : in    std_logic;
    m04_ahb4_hreadyout : out   std_logic;
    m04_ahb4_hresp     : in    std_logic;

    -- AHB4 slave interface 0
    s00_ahb4_hsel      : in    std_logic;
    s00_ahb4_haddr     : in    std_logic_vector(63 downto 0);
    s00_ahb4_hwdata    : in    std_logic_vector(63 downto 0);
    s00_ahb4_hrdata    : out   std_logic_vector(63 downto 0);
    s00_ahb4_hwrite    : in    std_logic;
    s00_ahb4_hsize     : in    std_logic_vector(2 downto 0);
    s00_ahb4_hburst    : in    std_logic_vector(2 downto 0);
    s00_ahb4_hprot     : in    std_logic_vector(3 downto 0);
    s00_ahb4_htrans    : in    std_logic_vector(1 downto 0);
    s00_ahb4_hmastlock : in    std_logic;
    s00_ahb4_hready    : in    std_logic;
    s00_ahb4_hreadyout : out   std_logic;
    s00_ahb4_hresp     : out   std_logic;

    -- AHB4 slave interface 1
    s01_ahb4_hsel      : in    std_logic;
    s01_ahb4_haddr     : in    std_logic_vector(63 downto 0);
    s01_ahb4_hwdata    : in    std_logic_vector(63 downto 0);
    s01_ahb4_hrdata    : out   std_logic_vector(63 downto 0);
    s01_ahb4_hwrite    : in    std_logic;
    s01_ahb4_hsize     : in    std_logic_vector(2 downto 0);
    s01_ahb4_hburst    : in    std_logic_vector(2 downto 0);
    s01_ahb4_hprot     : in    std_logic_vector(3 downto 0);
    s01_ahb4_htrans    : in    std_logic_vector(1 downto 0);
    s01_ahb4_hmastlock : in    std_logic;
    s01_ahb4_hready    : in    std_logic;
    s01_ahb4_hreadyout : out   std_logic;
    s01_ahb4_hresp     : out   std_logic;

    -- AHB4 slave interface 2
    s02_ahb4_hsel      : in    std_logic;
    s02_ahb4_haddr     : in    std_logic_vector(63 downto 0);
    s02_ahb4_hwdata    : in    std_logic_vector(63 downto 0);
    s02_ahb4_hrdata    : out   std_logic_vector(63 downto 0);
    s02_ahb4_hwrite    : in    std_logic;
    s02_ahb4_hsize     : in    std_logic_vector(2 downto 0);
    s02_ahb4_hburst    : in    std_logic_vector(2 downto 0);
    s02_ahb4_hprot     : in    std_logic_vector(3 downto 0);
    s02_ahb4_htrans    : in    std_logic_vector(1 downto 0);
    s02_ahb4_hmastlock : in    std_logic;
    s02_ahb4_hready    : in    std_logic;
    s02_ahb4_hreadyout : out   std_logic;
    s02_ahb4_hresp     : out   std_logic;

    -- AHB4 slave interface 3
    s03_ahb4_hsel      : in    std_logic;
    s03_ahb4_haddr     : in    std_logic_vector(63 downto 0);
    s03_ahb4_hwdata    : in    std_logic_vector(63 downto 0);
    s03_ahb4_hrdata    : out   std_logic_vector(63 downto 0);
    s03_ahb4_hwrite    : in    std_logic;
    s03_ahb4_hsize     : in    std_logic_vector(2 downto 0);
    s03_ahb4_hburst    : in    std_logic_vector(2 downto 0);
    s03_ahb4_hprot     : in    std_logic_vector(3 downto 0);
    s03_ahb4_htrans    : in    std_logic_vector(1 downto 0);
    s03_ahb4_hmastlock : in    std_logic;
    s03_ahb4_hready    : in    std_logic;
    s03_ahb4_hreadyout : out   std_logic;
    s03_ahb4_hresp     : out   std_logic;

    -- AHB4 slave interface 4
    s04_ahb4_hsel      : in    std_logic;
    s04_ahb4_haddr     : in    std_logic_vector(63 downto 0);
    s04_ahb4_hwdata    : in    std_logic_vector(63 downto 0);
    s04_ahb4_hrdata    : out   std_logic_vector(63 downto 0);
    s04_ahb4_hwrite    : in    std_logic;
    s04_ahb4_hsize     : in    std_logic_vector(2 downto 0);
    s04_ahb4_hburst    : in    std_logic_vector(2 downto 0);
    s04_ahb4_hprot     : in    std_logic_vector(3 downto 0);
    s04_ahb4_htrans    : in    std_logic_vector(1 downto 0);
    s04_ahb4_hmastlock : in    std_logic;
    s04_ahb4_hready    : in    std_logic;
    s04_ahb4_hreadyout : out   std_logic;
    s04_ahb4_hresp     : out   std_logic
  );
end entity peripheral_msi_ahb4_vhdl;

-- Map the discrete interface pins to the indexed crossbar ports.

architecture rtl of peripheral_msi_ahb4_vhdl is

  -- Priority configuration for the master ports.
  signal mst_priority_s  : std_logic_matrix_t(4 downto 0)(2 downto 0);
  signal slv_addr_mask_s : std_logic_matrix_t(4 downto 0)(63 downto 0);
  signal slv_addr_base_s : std_logic_matrix_t(4 downto 0)(63 downto 0);

begin

  -- Distribute control signals by port.

  gen_ctrl : for i in 0 to 4 generate
    mst_priority_s(i)  <= mst_priority(3 * i + 2 downto 3 * i);
    slv_addr_mask_s(i) <= slv_addr_mask(64 * i + 63 downto 64 * i);
    slv_addr_base_s(i) <= slv_addr_base(64 * i + 63 downto 64 * i);
  end generate gen_ctrl;

  -- Connect the AHB4 interfaces to the MSI core.
  u_peripheral : entity work.peripheral_msi_interface_ahb4
    port map (
      hreset_n         => HRESETn,
      hclk             => HCLK,
      mst_priority     => mst_priority_s,
      mst_hsel(0)      => s00_ahb4_hsel,
      mst_hsel(1)      => s01_ahb4_hsel,
      mst_hsel(2)      => s02_ahb4_hsel,
      mst_hsel(3)      => s03_ahb4_hsel,
      mst_hsel(4)      => s04_ahb4_hsel,
      mst_haddr(0)     => s00_ahb4_haddr,
      mst_haddr(1)     => s01_ahb4_haddr,
      mst_haddr(2)     => s02_ahb4_haddr,
      mst_haddr(3)     => s03_ahb4_haddr,
      mst_haddr(4)     => s04_ahb4_haddr,
      mst_hwdata(0)    => s00_ahb4_hwdata,
      mst_hwdata(1)    => s01_ahb4_hwdata,
      mst_hwdata(2)    => s02_ahb4_hwdata,
      mst_hwdata(3)    => s03_ahb4_hwdata,
      mst_hwdata(4)    => s04_ahb4_hwdata,
      mst_hrdata(0)    => s00_ahb4_hrdata,
      mst_hrdata(1)    => s01_ahb4_hrdata,
      mst_hrdata(2)    => s02_ahb4_hrdata,
      mst_hrdata(3)    => s03_ahb4_hrdata,
      mst_hrdata(4)    => s04_ahb4_hrdata,
      mst_hwrite(0)    => s00_ahb4_hwrite,
      mst_hwrite(1)    => s01_ahb4_hwrite,
      mst_hwrite(2)    => s02_ahb4_hwrite,
      mst_hwrite(3)    => s03_ahb4_hwrite,
      mst_hwrite(4)    => s04_ahb4_hwrite,
      mst_hsize(0)     => s00_ahb4_hsize,
      mst_hsize(1)     => s01_ahb4_hsize,
      mst_hsize(2)     => s02_ahb4_hsize,
      mst_hsize(3)     => s03_ahb4_hsize,
      mst_hsize(4)     => s04_ahb4_hsize,
      mst_hburst(0)    => s00_ahb4_hburst,
      mst_hburst(1)    => s01_ahb4_hburst,
      mst_hburst(2)    => s02_ahb4_hburst,
      mst_hburst(3)    => s03_ahb4_hburst,
      mst_hburst(4)    => s04_ahb4_hburst,
      mst_hprot(0)     => s00_ahb4_hprot,
      mst_hprot(1)     => s01_ahb4_hprot,
      mst_hprot(2)     => s02_ahb4_hprot,
      mst_hprot(3)     => s03_ahb4_hprot,
      mst_hprot(4)     => s04_ahb4_hprot,
      mst_htrans(0)    => s00_ahb4_htrans,
      mst_htrans(1)    => s01_ahb4_htrans,
      mst_htrans(2)    => s02_ahb4_htrans,
      mst_htrans(3)    => s03_ahb4_htrans,
      mst_htrans(4)    => s04_ahb4_htrans,
      mst_hmastlock(0) => s00_ahb4_hmastlock,
      mst_hmastlock(1) => s01_ahb4_hmastlock,
      mst_hmastlock(2) => s02_ahb4_hmastlock,
      mst_hmastlock(3) => s03_ahb4_hmastlock,
      mst_hmastlock(4) => s04_ahb4_hmastlock,
      mst_hready(0)    => s00_ahb4_hready,
      mst_hready(1)    => s01_ahb4_hready,
      mst_hready(2)    => s02_ahb4_hready,
      mst_hready(3)    => s03_ahb4_hready,
      mst_hready(4)    => s04_ahb4_hready,
      mst_hreadyout(0) => s00_ahb4_hreadyout,
      mst_hreadyout(1) => s01_ahb4_hreadyout,
      mst_hreadyout(2) => s02_ahb4_hreadyout,
      mst_hreadyout(3) => s03_ahb4_hreadyout,
      mst_hreadyout(4) => s04_ahb4_hreadyout,
      mst_hresp(0)     => s00_ahb4_hresp,
      mst_hresp(1)     => s01_ahb4_hresp,
      mst_hresp(2)     => s02_ahb4_hresp,
      mst_hresp(3)     => s03_ahb4_hresp,
      mst_hresp(4)     => s04_ahb4_hresp,
      slv_addr_mask    => slv_addr_mask_s,
      slv_addr_base    => slv_addr_base_s,
      slv_hsel(0)      => m00_ahb4_hsel,
      slv_hsel(1)      => m01_ahb4_hsel,
      slv_hsel(2)      => m02_ahb4_hsel,
      slv_hsel(3)      => m03_ahb4_hsel,
      slv_hsel(4)      => m04_ahb4_hsel,
      slv_haddr(0)     => m00_ahb4_haddr,
      slv_haddr(1)     => m01_ahb4_haddr,
      slv_haddr(2)     => m02_ahb4_haddr,
      slv_haddr(3)     => m03_ahb4_haddr,
      slv_haddr(4)     => m04_ahb4_haddr,
      slv_hwdata(0)    => m00_ahb4_hwdata,
      slv_hwdata(1)    => m01_ahb4_hwdata,
      slv_hwdata(2)    => m02_ahb4_hwdata,
      slv_hwdata(3)    => m03_ahb4_hwdata,
      slv_hwdata(4)    => m04_ahb4_hwdata,
      slv_hrdata(0)    => m00_ahb4_hrdata,
      slv_hrdata(1)    => m01_ahb4_hrdata,
      slv_hrdata(2)    => m02_ahb4_hrdata,
      slv_hrdata(3)    => m03_ahb4_hrdata,
      slv_hrdata(4)    => m04_ahb4_hrdata,
      slv_hwrite(0)    => m00_ahb4_hwrite,
      slv_hwrite(1)    => m01_ahb4_hwrite,
      slv_hwrite(2)    => m02_ahb4_hwrite,
      slv_hwrite(3)    => m03_ahb4_hwrite,
      slv_hwrite(4)    => m04_ahb4_hwrite,
      slv_hsize(0)     => m00_ahb4_hsize,
      slv_hsize(1)     => m01_ahb4_hsize,
      slv_hsize(2)     => m02_ahb4_hsize,
      slv_hsize(3)     => m03_ahb4_hsize,
      slv_hsize(4)     => m04_ahb4_hsize,
      slv_hburst(0)    => m00_ahb4_hburst,
      slv_hburst(1)    => m01_ahb4_hburst,
      slv_hburst(2)    => m02_ahb4_hburst,
      slv_hburst(3)    => m03_ahb4_hburst,
      slv_hburst(4)    => m04_ahb4_hburst,
      slv_hprot(0)     => m00_ahb4_hprot,
      slv_hprot(1)     => m01_ahb4_hprot,
      slv_hprot(2)     => m02_ahb4_hprot,
      slv_hprot(3)     => m03_ahb4_hprot,
      slv_hprot(4)     => m04_ahb4_hprot,
      slv_htrans(0)    => m00_ahb4_htrans,
      slv_htrans(1)    => m01_ahb4_htrans,
      slv_htrans(2)    => m02_ahb4_htrans,
      slv_htrans(3)    => m03_ahb4_htrans,
      slv_htrans(4)    => m04_ahb4_htrans,
      slv_hmastlock(0) => m00_ahb4_hmastlock,
      slv_hmastlock(1) => m01_ahb4_hmastlock,
      slv_hmastlock(2) => m02_ahb4_hmastlock,
      slv_hmastlock(3) => m03_ahb4_hmastlock,
      slv_hmastlock(4) => m04_ahb4_hmastlock,
      slv_hready(0)    => m00_ahb4_hready,
      slv_hready(1)    => m01_ahb4_hready,
      slv_hready(2)    => m02_ahb4_hready,
      slv_hready(3)    => m03_ahb4_hready,
      slv_hready(4)    => m04_ahb4_hready,
      slv_hreadyout(0) => m00_ahb4_hreadyout,
      slv_hreadyout(1) => m01_ahb4_hreadyout,
      slv_hreadyout(2) => m02_ahb4_hreadyout,
      slv_hreadyout(3) => m03_ahb4_hreadyout,
      slv_hreadyout(4) => m04_ahb4_hreadyout,
      slv_hresp(0)     => m00_ahb4_hresp,
      slv_hresp(1)     => m01_ahb4_hresp,
      slv_hresp(2)     => m02_ahb4_hresp,
      slv_hresp(3)     => m03_ahb4_hresp,
      slv_hresp(4)     => m04_ahb4_hresp
    );

end architecture rtl;
