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
--              AMBA4 AXI4 Bus Interface                                      --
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

use work.peripheral_msi_axi4_types.all;

entity peripheral_msi_axi4_vhdl is
  port (
    -- Common signals and address decoding
    aclk              : in  std_logic;
    aresetn           : in  std_logic;
    mst_priority      : in  std_logic_vector(14 downto 0);
    slv_addr_base     : in  std_logic_vector(319 downto 0);
    slv_addr_mask     : in  std_logic_vector(319 downto 0);

    -- AXI4 Slave Interface 0
    s00_axi_awid      : in  std_logic_vector(3 downto 0);
    s00_axi_awaddr    : in  std_logic_vector(63 downto 0);
    s00_axi_awlen     : in  std_logic_vector(7 downto 0);
    s00_axi_awsize    : in  std_logic_vector(2 downto 0);
    s00_axi_awburst   : in  std_logic_vector(1 downto 0);
    s00_axi_awlock    : in  std_logic;
    s00_axi_awcache   : in  std_logic_vector(3 downto 0);
    s00_axi_awprot    : in  std_logic_vector(2 downto 0);
    s00_axi_awqos     : in  std_logic_vector(3 downto 0);
    s00_axi_awregion  : in  std_logic_vector(3 downto 0);
    s00_axi_awvalid   : in  std_logic;
    s00_axi_awready   : out std_logic;
    s00_axi_wdata     : in  std_logic_vector(63 downto 0);
    s00_axi_wstrb     : in  std_logic_vector(7 downto 0);
    s00_axi_wlast     : in  std_logic;
    s00_axi_wvalid    : in  std_logic;
    s00_axi_wready    : out std_logic;
    s00_axi_bid       : out std_logic_vector(3 downto 0);
    s00_axi_bresp     : out std_logic_vector(1 downto 0);
    s00_axi_bvalid    : out std_logic;
    s00_axi_bready    : in  std_logic;
    s00_axi_arid      : in  std_logic_vector(3 downto 0);
    s00_axi_araddr    : in  std_logic_vector(63 downto 0);
    s00_axi_arlen     : in  std_logic_vector(7 downto 0);
    s00_axi_arsize    : in  std_logic_vector(2 downto 0);
    s00_axi_arburst   : in  std_logic_vector(1 downto 0);
    s00_axi_arlock    : in  std_logic;
    s00_axi_arcache   : in  std_logic_vector(3 downto 0);
    s00_axi_arprot    : in  std_logic_vector(2 downto 0);
    s00_axi_arqos     : in  std_logic_vector(3 downto 0);
    s00_axi_arregion  : in  std_logic_vector(3 downto 0);
    s00_axi_arvalid   : in  std_logic;
    s00_axi_arready   : out std_logic;
    s00_axi_rid       : out std_logic_vector(3 downto 0);
    s00_axi_rdata     : out std_logic_vector(63 downto 0);
    s00_axi_rresp     : out std_logic_vector(1 downto 0);
    s00_axi_rlast     : out std_logic;
    s00_axi_rvalid    : out std_logic;
    s00_axi_rready    : in  std_logic;

    -- AXI4 Slave Interface 1
    s01_axi_awid      : in  std_logic_vector(3 downto 0);
    s01_axi_awaddr    : in  std_logic_vector(63 downto 0);
    s01_axi_awlen     : in  std_logic_vector(7 downto 0);
    s01_axi_awsize    : in  std_logic_vector(2 downto 0);
    s01_axi_awburst   : in  std_logic_vector(1 downto 0);
    s01_axi_awlock    : in  std_logic;
    s01_axi_awcache   : in  std_logic_vector(3 downto 0);
    s01_axi_awprot    : in  std_logic_vector(2 downto 0);
    s01_axi_awqos     : in  std_logic_vector(3 downto 0);
    s01_axi_awregion  : in  std_logic_vector(3 downto 0);
    s01_axi_awvalid   : in  std_logic;
    s01_axi_awready   : out std_logic;
    s01_axi_wdata     : in  std_logic_vector(63 downto 0);
    s01_axi_wstrb     : in  std_logic_vector(7 downto 0);
    s01_axi_wlast     : in  std_logic;
    s01_axi_wvalid    : in  std_logic;
    s01_axi_wready    : out std_logic;
    s01_axi_bid       : out std_logic_vector(3 downto 0);
    s01_axi_bresp     : out std_logic_vector(1 downto 0);
    s01_axi_bvalid    : out std_logic;
    s01_axi_bready    : in  std_logic;
    s01_axi_arid      : in  std_logic_vector(3 downto 0);
    s01_axi_araddr    : in  std_logic_vector(63 downto 0);
    s01_axi_arlen     : in  std_logic_vector(7 downto 0);
    s01_axi_arsize    : in  std_logic_vector(2 downto 0);
    s01_axi_arburst   : in  std_logic_vector(1 downto 0);
    s01_axi_arlock    : in  std_logic;
    s01_axi_arcache   : in  std_logic_vector(3 downto 0);
    s01_axi_arprot    : in  std_logic_vector(2 downto 0);
    s01_axi_arqos     : in  std_logic_vector(3 downto 0);
    s01_axi_arregion  : in  std_logic_vector(3 downto 0);
    s01_axi_arvalid   : in  std_logic;
    s01_axi_arready   : out std_logic;
    s01_axi_rid       : out std_logic_vector(3 downto 0);
    s01_axi_rdata     : out std_logic_vector(63 downto 0);
    s01_axi_rresp     : out std_logic_vector(1 downto 0);
    s01_axi_rlast     : out std_logic;
    s01_axi_rvalid    : out std_logic;
    s01_axi_rready    : in  std_logic;

    -- AXI4 Slave Interface 2
    s02_axi_awid      : in  std_logic_vector(3 downto 0);
    s02_axi_awaddr    : in  std_logic_vector(63 downto 0);
    s02_axi_awlen     : in  std_logic_vector(7 downto 0);
    s02_axi_awsize    : in  std_logic_vector(2 downto 0);
    s02_axi_awburst   : in  std_logic_vector(1 downto 0);
    s02_axi_awlock    : in  std_logic;
    s02_axi_awcache   : in  std_logic_vector(3 downto 0);
    s02_axi_awprot    : in  std_logic_vector(2 downto 0);
    s02_axi_awqos     : in  std_logic_vector(3 downto 0);
    s02_axi_awregion  : in  std_logic_vector(3 downto 0);
    s02_axi_awvalid   : in  std_logic;
    s02_axi_awready   : out std_logic;
    s02_axi_wdata     : in  std_logic_vector(63 downto 0);
    s02_axi_wstrb     : in  std_logic_vector(7 downto 0);
    s02_axi_wlast     : in  std_logic;
    s02_axi_wvalid    : in  std_logic;
    s02_axi_wready    : out std_logic;
    s02_axi_bid       : out std_logic_vector(3 downto 0);
    s02_axi_bresp     : out std_logic_vector(1 downto 0);
    s02_axi_bvalid    : out std_logic;
    s02_axi_bready    : in  std_logic;
    s02_axi_arid      : in  std_logic_vector(3 downto 0);
    s02_axi_araddr    : in  std_logic_vector(63 downto 0);
    s02_axi_arlen     : in  std_logic_vector(7 downto 0);
    s02_axi_arsize    : in  std_logic_vector(2 downto 0);
    s02_axi_arburst   : in  std_logic_vector(1 downto 0);
    s02_axi_arlock    : in  std_logic;
    s02_axi_arcache   : in  std_logic_vector(3 downto 0);
    s02_axi_arprot    : in  std_logic_vector(2 downto 0);
    s02_axi_arqos     : in  std_logic_vector(3 downto 0);
    s02_axi_arregion  : in  std_logic_vector(3 downto 0);
    s02_axi_arvalid   : in  std_logic;
    s02_axi_arready   : out std_logic;
    s02_axi_rid       : out std_logic_vector(3 downto 0);
    s02_axi_rdata     : out std_logic_vector(63 downto 0);
    s02_axi_rresp     : out std_logic_vector(1 downto 0);
    s02_axi_rlast     : out std_logic;
    s02_axi_rvalid    : out std_logic;
    s02_axi_rready    : in  std_logic;

    -- AXI4 Slave Interface 3
    s03_axi_awid      : in  std_logic_vector(3 downto 0);
    s03_axi_awaddr    : in  std_logic_vector(63 downto 0);
    s03_axi_awlen     : in  std_logic_vector(7 downto 0);
    s03_axi_awsize    : in  std_logic_vector(2 downto 0);
    s03_axi_awburst   : in  std_logic_vector(1 downto 0);
    s03_axi_awlock    : in  std_logic;
    s03_axi_awcache   : in  std_logic_vector(3 downto 0);
    s03_axi_awprot    : in  std_logic_vector(2 downto 0);
    s03_axi_awqos     : in  std_logic_vector(3 downto 0);
    s03_axi_awregion  : in  std_logic_vector(3 downto 0);
    s03_axi_awvalid   : in  std_logic;
    s03_axi_awready   : out std_logic;
    s03_axi_wdata     : in  std_logic_vector(63 downto 0);
    s03_axi_wstrb     : in  std_logic_vector(7 downto 0);
    s03_axi_wlast     : in  std_logic;
    s03_axi_wvalid    : in  std_logic;
    s03_axi_wready    : out std_logic;
    s03_axi_bid       : out std_logic_vector(3 downto 0);
    s03_axi_bresp     : out std_logic_vector(1 downto 0);
    s03_axi_bvalid    : out std_logic;
    s03_axi_bready    : in  std_logic;
    s03_axi_arid      : in  std_logic_vector(3 downto 0);
    s03_axi_araddr    : in  std_logic_vector(63 downto 0);
    s03_axi_arlen     : in  std_logic_vector(7 downto 0);
    s03_axi_arsize    : in  std_logic_vector(2 downto 0);
    s03_axi_arburst   : in  std_logic_vector(1 downto 0);
    s03_axi_arlock    : in  std_logic;
    s03_axi_arcache   : in  std_logic_vector(3 downto 0);
    s03_axi_arprot    : in  std_logic_vector(2 downto 0);
    s03_axi_arqos     : in  std_logic_vector(3 downto 0);
    s03_axi_arregion  : in  std_logic_vector(3 downto 0);
    s03_axi_arvalid   : in  std_logic;
    s03_axi_arready   : out std_logic;
    s03_axi_rid       : out std_logic_vector(3 downto 0);
    s03_axi_rdata     : out std_logic_vector(63 downto 0);
    s03_axi_rresp     : out std_logic_vector(1 downto 0);
    s03_axi_rlast     : out std_logic;
    s03_axi_rvalid    : out std_logic;
    s03_axi_rready    : in  std_logic;

    -- AXI4 Slave Interface 4
    s04_axi_awid      : in  std_logic_vector(3 downto 0);
    s04_axi_awaddr    : in  std_logic_vector(63 downto 0);
    s04_axi_awlen     : in  std_logic_vector(7 downto 0);
    s04_axi_awsize    : in  std_logic_vector(2 downto 0);
    s04_axi_awburst   : in  std_logic_vector(1 downto 0);
    s04_axi_awlock    : in  std_logic;
    s04_axi_awcache   : in  std_logic_vector(3 downto 0);
    s04_axi_awprot    : in  std_logic_vector(2 downto 0);
    s04_axi_awqos     : in  std_logic_vector(3 downto 0);
    s04_axi_awregion  : in  std_logic_vector(3 downto 0);
    s04_axi_awvalid   : in  std_logic;
    s04_axi_awready   : out std_logic;
    s04_axi_wdata     : in  std_logic_vector(63 downto 0);
    s04_axi_wstrb     : in  std_logic_vector(7 downto 0);
    s04_axi_wlast     : in  std_logic;
    s04_axi_wvalid    : in  std_logic;
    s04_axi_wready    : out std_logic;
    s04_axi_bid       : out std_logic_vector(3 downto 0);
    s04_axi_bresp     : out std_logic_vector(1 downto 0);
    s04_axi_bvalid    : out std_logic;
    s04_axi_bready    : in  std_logic;
    s04_axi_arid      : in  std_logic_vector(3 downto 0);
    s04_axi_araddr    : in  std_logic_vector(63 downto 0);
    s04_axi_arlen     : in  std_logic_vector(7 downto 0);
    s04_axi_arsize    : in  std_logic_vector(2 downto 0);
    s04_axi_arburst   : in  std_logic_vector(1 downto 0);
    s04_axi_arlock    : in  std_logic;
    s04_axi_arcache   : in  std_logic_vector(3 downto 0);
    s04_axi_arprot    : in  std_logic_vector(2 downto 0);
    s04_axi_arqos     : in  std_logic_vector(3 downto 0);
    s04_axi_arregion  : in  std_logic_vector(3 downto 0);
    s04_axi_arvalid   : in  std_logic;
    s04_axi_arready   : out std_logic;
    s04_axi_rid       : out std_logic_vector(3 downto 0);
    s04_axi_rdata     : out std_logic_vector(63 downto 0);
    s04_axi_rresp     : out std_logic_vector(1 downto 0);
    s04_axi_rlast     : out std_logic;
    s04_axi_rvalid    : out std_logic;
    s04_axi_rready    : in  std_logic;

    -- AXI4 Master Interface 0
    m00_axi_awid      : out std_logic_vector(3 downto 0);
    m00_axi_awaddr    : out std_logic_vector(63 downto 0);
    m00_axi_awlen     : out std_logic_vector(7 downto 0);
    m00_axi_awsize    : out std_logic_vector(2 downto 0);
    m00_axi_awburst   : out std_logic_vector(1 downto 0);
    m00_axi_awlock    : out std_logic;
    m00_axi_awcache   : out std_logic_vector(3 downto 0);
    m00_axi_awprot    : out std_logic_vector(2 downto 0);
    m00_axi_awqos     : out std_logic_vector(3 downto 0);
    m00_axi_awregion  : out std_logic_vector(3 downto 0);
    m00_axi_awvalid   : out std_logic;
    m00_axi_awready   : in  std_logic;
    m00_axi_wdata     : out std_logic_vector(63 downto 0);
    m00_axi_wstrb     : out std_logic_vector(7 downto 0);
    m00_axi_wlast     : out std_logic;
    m00_axi_wvalid    : out std_logic;
    m00_axi_wready    : in  std_logic;
    m00_axi_bid       : in  std_logic_vector(3 downto 0);
    m00_axi_bresp     : in  std_logic_vector(1 downto 0);
    m00_axi_bvalid    : in  std_logic;
    m00_axi_bready    : out std_logic;
    m00_axi_arid      : out std_logic_vector(3 downto 0);
    m00_axi_araddr    : out std_logic_vector(63 downto 0);
    m00_axi_arlen     : out std_logic_vector(7 downto 0);
    m00_axi_arsize    : out std_logic_vector(2 downto 0);
    m00_axi_arburst   : out std_logic_vector(1 downto 0);
    m00_axi_arlock    : out std_logic;
    m00_axi_arcache   : out std_logic_vector(3 downto 0);
    m00_axi_arprot    : out std_logic_vector(2 downto 0);
    m00_axi_arqos     : out std_logic_vector(3 downto 0);
    m00_axi_arregion  : out std_logic_vector(3 downto 0);
    m00_axi_arvalid   : out std_logic;
    m00_axi_arready   : in  std_logic;
    m00_axi_rid       : in  std_logic_vector(3 downto 0);
    m00_axi_rdata     : in  std_logic_vector(63 downto 0);
    m00_axi_rresp     : in  std_logic_vector(1 downto 0);
    m00_axi_rlast     : in  std_logic;
    m00_axi_rvalid    : in  std_logic;
    m00_axi_rready    : out std_logic;

    -- AXI4 Master Interface 1
    m01_axi_awid      : out std_logic_vector(3 downto 0);
    m01_axi_awaddr    : out std_logic_vector(63 downto 0);
    m01_axi_awlen     : out std_logic_vector(7 downto 0);
    m01_axi_awsize    : out std_logic_vector(2 downto 0);
    m01_axi_awburst   : out std_logic_vector(1 downto 0);
    m01_axi_awlock    : out std_logic;
    m01_axi_awcache   : out std_logic_vector(3 downto 0);
    m01_axi_awprot    : out std_logic_vector(2 downto 0);
    m01_axi_awqos     : out std_logic_vector(3 downto 0);
    m01_axi_awregion  : out std_logic_vector(3 downto 0);
    m01_axi_awvalid   : out std_logic;
    m01_axi_awready   : in  std_logic;
    m01_axi_wdata     : out std_logic_vector(63 downto 0);
    m01_axi_wstrb     : out std_logic_vector(7 downto 0);
    m01_axi_wlast     : out std_logic;
    m01_axi_wvalid    : out std_logic;
    m01_axi_wready    : in  std_logic;
    m01_axi_bid       : in  std_logic_vector(3 downto 0);
    m01_axi_bresp     : in  std_logic_vector(1 downto 0);
    m01_axi_bvalid    : in  std_logic;
    m01_axi_bready    : out std_logic;
    m01_axi_arid      : out std_logic_vector(3 downto 0);
    m01_axi_araddr    : out std_logic_vector(63 downto 0);
    m01_axi_arlen     : out std_logic_vector(7 downto 0);
    m01_axi_arsize    : out std_logic_vector(2 downto 0);
    m01_axi_arburst   : out std_logic_vector(1 downto 0);
    m01_axi_arlock    : out std_logic;
    m01_axi_arcache   : out std_logic_vector(3 downto 0);
    m01_axi_arprot    : out std_logic_vector(2 downto 0);
    m01_axi_arqos     : out std_logic_vector(3 downto 0);
    m01_axi_arregion  : out std_logic_vector(3 downto 0);
    m01_axi_arvalid   : out std_logic;
    m01_axi_arready   : in  std_logic;
    m01_axi_rid       : in  std_logic_vector(3 downto 0);
    m01_axi_rdata     : in  std_logic_vector(63 downto 0);
    m01_axi_rresp     : in  std_logic_vector(1 downto 0);
    m01_axi_rlast     : in  std_logic;
    m01_axi_rvalid    : in  std_logic;
    m01_axi_rready    : out std_logic;

    -- AXI4 Master Interface 2
    m02_axi_awid      : out std_logic_vector(3 downto 0);
    m02_axi_awaddr    : out std_logic_vector(63 downto 0);
    m02_axi_awlen     : out std_logic_vector(7 downto 0);
    m02_axi_awsize    : out std_logic_vector(2 downto 0);
    m02_axi_awburst   : out std_logic_vector(1 downto 0);
    m02_axi_awlock    : out std_logic;
    m02_axi_awcache   : out std_logic_vector(3 downto 0);
    m02_axi_awprot    : out std_logic_vector(2 downto 0);
    m02_axi_awqos     : out std_logic_vector(3 downto 0);
    m02_axi_awregion  : out std_logic_vector(3 downto 0);
    m02_axi_awvalid   : out std_logic;
    m02_axi_awready   : in  std_logic;
    m02_axi_wdata     : out std_logic_vector(63 downto 0);
    m02_axi_wstrb     : out std_logic_vector(7 downto 0);
    m02_axi_wlast     : out std_logic;
    m02_axi_wvalid    : out std_logic;
    m02_axi_wready    : in  std_logic;
    m02_axi_bid       : in  std_logic_vector(3 downto 0);
    m02_axi_bresp     : in  std_logic_vector(1 downto 0);
    m02_axi_bvalid    : in  std_logic;
    m02_axi_bready    : out std_logic;
    m02_axi_arid      : out std_logic_vector(3 downto 0);
    m02_axi_araddr    : out std_logic_vector(63 downto 0);
    m02_axi_arlen     : out std_logic_vector(7 downto 0);
    m02_axi_arsize    : out std_logic_vector(2 downto 0);
    m02_axi_arburst   : out std_logic_vector(1 downto 0);
    m02_axi_arlock    : out std_logic;
    m02_axi_arcache   : out std_logic_vector(3 downto 0);
    m02_axi_arprot    : out std_logic_vector(2 downto 0);
    m02_axi_arqos     : out std_logic_vector(3 downto 0);
    m02_axi_arregion  : out std_logic_vector(3 downto 0);
    m02_axi_arvalid   : out std_logic;
    m02_axi_arready   : in  std_logic;
    m02_axi_rid       : in  std_logic_vector(3 downto 0);
    m02_axi_rdata     : in  std_logic_vector(63 downto 0);
    m02_axi_rresp     : in  std_logic_vector(1 downto 0);
    m02_axi_rlast     : in  std_logic;
    m02_axi_rvalid    : in  std_logic;
    m02_axi_rready    : out std_logic;

    -- AXI4 Master Interface 3
    m03_axi_awid      : out std_logic_vector(3 downto 0);
    m03_axi_awaddr    : out std_logic_vector(63 downto 0);
    m03_axi_awlen     : out std_logic_vector(7 downto 0);
    m03_axi_awsize    : out std_logic_vector(2 downto 0);
    m03_axi_awburst   : out std_logic_vector(1 downto 0);
    m03_axi_awlock    : out std_logic;
    m03_axi_awcache   : out std_logic_vector(3 downto 0);
    m03_axi_awprot    : out std_logic_vector(2 downto 0);
    m03_axi_awqos     : out std_logic_vector(3 downto 0);
    m03_axi_awregion  : out std_logic_vector(3 downto 0);
    m03_axi_awvalid   : out std_logic;
    m03_axi_awready   : in  std_logic;
    m03_axi_wdata     : out std_logic_vector(63 downto 0);
    m03_axi_wstrb     : out std_logic_vector(7 downto 0);
    m03_axi_wlast     : out std_logic;
    m03_axi_wvalid    : out std_logic;
    m03_axi_wready    : in  std_logic;
    m03_axi_bid       : in  std_logic_vector(3 downto 0);
    m03_axi_bresp     : in  std_logic_vector(1 downto 0);
    m03_axi_bvalid    : in  std_logic;
    m03_axi_bready    : out std_logic;
    m03_axi_arid      : out std_logic_vector(3 downto 0);
    m03_axi_araddr    : out std_logic_vector(63 downto 0);
    m03_axi_arlen     : out std_logic_vector(7 downto 0);
    m03_axi_arsize    : out std_logic_vector(2 downto 0);
    m03_axi_arburst   : out std_logic_vector(1 downto 0);
    m03_axi_arlock    : out std_logic;
    m03_axi_arcache   : out std_logic_vector(3 downto 0);
    m03_axi_arprot    : out std_logic_vector(2 downto 0);
    m03_axi_arqos     : out std_logic_vector(3 downto 0);
    m03_axi_arregion  : out std_logic_vector(3 downto 0);
    m03_axi_arvalid   : out std_logic;
    m03_axi_arready   : in  std_logic;
    m03_axi_rid       : in  std_logic_vector(3 downto 0);
    m03_axi_rdata     : in  std_logic_vector(63 downto 0);
    m03_axi_rresp     : in  std_logic_vector(1 downto 0);
    m03_axi_rlast     : in  std_logic;
    m03_axi_rvalid    : in  std_logic;
    m03_axi_rready    : out std_logic;

    -- AXI4 Master Interface 4
    m04_axi_awid      : out std_logic_vector(3 downto 0);
    m04_axi_awaddr    : out std_logic_vector(63 downto 0);
    m04_axi_awlen     : out std_logic_vector(7 downto 0);
    m04_axi_awsize    : out std_logic_vector(2 downto 0);
    m04_axi_awburst   : out std_logic_vector(1 downto 0);
    m04_axi_awlock    : out std_logic;
    m04_axi_awcache   : out std_logic_vector(3 downto 0);
    m04_axi_awprot    : out std_logic_vector(2 downto 0);
    m04_axi_awqos     : out std_logic_vector(3 downto 0);
    m04_axi_awregion  : out std_logic_vector(3 downto 0);
    m04_axi_awvalid   : out std_logic;
    m04_axi_awready   : in  std_logic;
    m04_axi_wdata     : out std_logic_vector(63 downto 0);
    m04_axi_wstrb     : out std_logic_vector(7 downto 0);
    m04_axi_wlast     : out std_logic;
    m04_axi_wvalid    : out std_logic;
    m04_axi_wready    : in  std_logic;
    m04_axi_bid       : in  std_logic_vector(3 downto 0);
    m04_axi_bresp     : in  std_logic_vector(1 downto 0);
    m04_axi_bvalid    : in  std_logic;
    m04_axi_bready    : out std_logic;
    m04_axi_arid      : out std_logic_vector(3 downto 0);
    m04_axi_araddr    : out std_logic_vector(63 downto 0);
    m04_axi_arlen     : out std_logic_vector(7 downto 0);
    m04_axi_arsize    : out std_logic_vector(2 downto 0);
    m04_axi_arburst   : out std_logic_vector(1 downto 0);
    m04_axi_arlock    : out std_logic;
    m04_axi_arcache   : out std_logic_vector(3 downto 0);
    m04_axi_arprot    : out std_logic_vector(2 downto 0);
    m04_axi_arqos     : out std_logic_vector(3 downto 0);
    m04_axi_arregion  : out std_logic_vector(3 downto 0);
    m04_axi_arvalid   : out std_logic;
    m04_axi_arready   : in  std_logic;
    m04_axi_rid       : in  std_logic_vector(3 downto 0);
    m04_axi_rdata     : in  std_logic_vector(63 downto 0);
    m04_axi_rresp     : in  std_logic_vector(1 downto 0);
    m04_axi_rlast     : in  std_logic;
    m04_axi_rvalid    : in  std_logic;
    m04_axi_rready    : out std_logic
    );
end peripheral_msi_axi4_vhdl;

architecture rtl of peripheral_msi_axi4_vhdl is
  signal mst_priority_s  : axi4_ports_3;
  signal slv_addr_base_s : axi4_ports_64;
  signal slv_addr_mask_s : axi4_ports_64;
  signal mst_AWID_s      : axi4_ports_4;
  signal mst_AWADDR_s    : axi4_ports_64;
  signal mst_AWLEN_s     : axi4_ports_8;
  signal mst_AWSIZE_s    : axi4_ports_3;
  signal mst_AWBURST_s   : axi4_ports_2;
  signal mst_AWLOCK_s    : std_logic_vector(4 downto 0);
  signal mst_AWCACHE_s   : axi4_ports_4;
  signal mst_AWPROT_s    : axi4_ports_3;
  signal mst_AWQOS_s     : axi4_ports_4;
  signal mst_AWREGION_s  : axi4_ports_4;
  signal mst_AWVALID_s   : std_logic_vector(4 downto 0);
  signal mst_AWREADY_s   : std_logic_vector(4 downto 0);
  signal mst_WDATA_s     : axi4_ports_64;
  signal mst_WSTRB_s     : axi4_ports_8;
  signal mst_WLAST_s     : std_logic_vector(4 downto 0);
  signal mst_WVALID_s    : std_logic_vector(4 downto 0);
  signal mst_WREADY_s    : std_logic_vector(4 downto 0);
  signal mst_BID_s       : axi4_ports_4;
  signal mst_BRESP_s     : axi4_ports_2;
  signal mst_BVALID_s    : std_logic_vector(4 downto 0);
  signal mst_BREADY_s    : std_logic_vector(4 downto 0);
  signal mst_ARID_s      : axi4_ports_4;
  signal mst_ARADDR_s    : axi4_ports_64;
  signal mst_ARLEN_s     : axi4_ports_8;
  signal mst_ARSIZE_s    : axi4_ports_3;
  signal mst_ARBURST_s   : axi4_ports_2;
  signal mst_ARLOCK_s    : std_logic_vector(4 downto 0);
  signal mst_ARCACHE_s   : axi4_ports_4;
  signal mst_ARPROT_s    : axi4_ports_3;
  signal mst_ARQOS_s     : axi4_ports_4;
  signal mst_ARREGION_s  : axi4_ports_4;
  signal mst_ARVALID_s   : std_logic_vector(4 downto 0);
  signal mst_ARREADY_s   : std_logic_vector(4 downto 0);
  signal mst_RID_s       : axi4_ports_4;
  signal mst_RDATA_s     : axi4_ports_64;
  signal mst_RRESP_s     : axi4_ports_2;
  signal mst_RLAST_s     : std_logic_vector(4 downto 0);
  signal mst_RVALID_s    : std_logic_vector(4 downto 0);
  signal mst_RREADY_s    : std_logic_vector(4 downto 0);
  signal slv_AWID_s      : axi4_ports_4;
  signal slv_AWADDR_s    : axi4_ports_64;
  signal slv_AWLEN_s     : axi4_ports_8;
  signal slv_AWSIZE_s    : axi4_ports_3;
  signal slv_AWBURST_s   : axi4_ports_2;
  signal slv_AWLOCK_s    : std_logic_vector(4 downto 0);
  signal slv_AWCACHE_s   : axi4_ports_4;
  signal slv_AWPROT_s    : axi4_ports_3;
  signal slv_AWQOS_s     : axi4_ports_4;
  signal slv_AWREGION_s  : axi4_ports_4;
  signal slv_AWVALID_s   : std_logic_vector(4 downto 0);
  signal slv_AWREADY_s   : std_logic_vector(4 downto 0);
  signal slv_WDATA_s     : axi4_ports_64;
  signal slv_WSTRB_s     : axi4_ports_8;
  signal slv_WLAST_s     : std_logic_vector(4 downto 0);
  signal slv_WVALID_s    : std_logic_vector(4 downto 0);
  signal slv_WREADY_s    : std_logic_vector(4 downto 0);
  signal slv_BID_s       : axi4_ports_4;
  signal slv_BRESP_s     : axi4_ports_2;
  signal slv_BVALID_s    : std_logic_vector(4 downto 0);
  signal slv_BREADY_s    : std_logic_vector(4 downto 0);
  signal slv_ARID_s      : axi4_ports_4;
  signal slv_ARADDR_s    : axi4_ports_64;
  signal slv_ARLEN_s     : axi4_ports_8;
  signal slv_ARSIZE_s    : axi4_ports_3;
  signal slv_ARBURST_s   : axi4_ports_2;
  signal slv_ARLOCK_s    : std_logic_vector(4 downto 0);
  signal slv_ARCACHE_s   : axi4_ports_4;
  signal slv_ARPROT_s    : axi4_ports_3;
  signal slv_ARQOS_s     : axi4_ports_4;
  signal slv_ARREGION_s  : axi4_ports_4;
  signal slv_ARVALID_s   : std_logic_vector(4 downto 0);
  signal slv_ARREADY_s   : std_logic_vector(4 downto 0);
  signal slv_RID_s       : axi4_ports_4;
  signal slv_RDATA_s     : axi4_ports_64;
  signal slv_RRESP_s     : axi4_ports_2;
  signal slv_RLAST_s     : std_logic_vector(4 downto 0);
  signal slv_RVALID_s    : std_logic_vector(4 downto 0);
  signal slv_RREADY_s    : std_logic_vector(4 downto 0);
begin
  -- Port zero occupies the least significant bits of each packed input.
  gen_config : for i in 0 to 4 generate
    mst_priority_s(i) <= mst_priority(3*i+2 downto 3*i);
    slv_addr_base_s(i) <= slv_addr_base(64*i+63 downto 64*i);
    slv_addr_mask_s(i) <= slv_addr_mask(64*i+63 downto 64*i);
  end generate;

  mst_AWID_s(0)       <= s00_axi_awid;
  mst_AWADDR_s(0)     <= s00_axi_awaddr;
  mst_AWLEN_s(0)      <= s00_axi_awlen;
  mst_AWSIZE_s(0)     <= s00_axi_awsize;
  mst_AWBURST_s(0)    <= s00_axi_awburst;
  mst_AWLOCK_s(0)     <= s00_axi_awlock;
  mst_AWCACHE_s(0)    <= s00_axi_awcache;
  mst_AWPROT_s(0)     <= s00_axi_awprot;
  mst_AWQOS_s(0)      <= s00_axi_awqos;
  mst_AWREGION_s(0)   <= s00_axi_awregion;
  mst_AWVALID_s(0)    <= s00_axi_awvalid;
  s00_axi_awready     <= mst_AWREADY_s(0);
  mst_WDATA_s(0)      <= s00_axi_wdata;
  mst_WSTRB_s(0)      <= s00_axi_wstrb;
  mst_WLAST_s(0)      <= s00_axi_wlast;
  mst_WVALID_s(0)     <= s00_axi_wvalid;
  s00_axi_wready      <= mst_WREADY_s(0);
  s00_axi_bid         <= mst_BID_s(0);
  s00_axi_bresp       <= mst_BRESP_s(0);
  s00_axi_bvalid      <= mst_BVALID_s(0);
  mst_BREADY_s(0)     <= s00_axi_bready;
  mst_ARID_s(0)       <= s00_axi_arid;
  mst_ARADDR_s(0)     <= s00_axi_araddr;
  mst_ARLEN_s(0)      <= s00_axi_arlen;
  mst_ARSIZE_s(0)     <= s00_axi_arsize;
  mst_ARBURST_s(0)    <= s00_axi_arburst;
  mst_ARLOCK_s(0)     <= s00_axi_arlock;
  mst_ARCACHE_s(0)    <= s00_axi_arcache;
  mst_ARPROT_s(0)     <= s00_axi_arprot;
  mst_ARQOS_s(0)      <= s00_axi_arqos;
  mst_ARREGION_s(0)   <= s00_axi_arregion;
  mst_ARVALID_s(0)    <= s00_axi_arvalid;
  s00_axi_arready     <= mst_ARREADY_s(0);
  s00_axi_rid         <= mst_RID_s(0);
  s00_axi_rdata       <= mst_RDATA_s(0);
  s00_axi_rresp       <= mst_RRESP_s(0);
  s00_axi_rlast       <= mst_RLAST_s(0);
  s00_axi_rvalid      <= mst_RVALID_s(0);
  mst_RREADY_s(0)     <= s00_axi_rready;

  m00_axi_awid        <= slv_AWID_s(0);
  m00_axi_awaddr      <= slv_AWADDR_s(0);
  m00_axi_awlen       <= slv_AWLEN_s(0);
  m00_axi_awsize      <= slv_AWSIZE_s(0);
  m00_axi_awburst     <= slv_AWBURST_s(0);
  m00_axi_awlock      <= slv_AWLOCK_s(0);
  m00_axi_awcache     <= slv_AWCACHE_s(0);
  m00_axi_awprot      <= slv_AWPROT_s(0);
  m00_axi_awqos       <= slv_AWQOS_s(0);
  m00_axi_awregion    <= slv_AWREGION_s(0);
  m00_axi_awvalid     <= slv_AWVALID_s(0);
  slv_AWREADY_s(0)    <= m00_axi_awready;
  m00_axi_wdata       <= slv_WDATA_s(0);
  m00_axi_wstrb       <= slv_WSTRB_s(0);
  m00_axi_wlast       <= slv_WLAST_s(0);
  m00_axi_wvalid      <= slv_WVALID_s(0);
  slv_WREADY_s(0)     <= m00_axi_wready;
  slv_BID_s(0)        <= m00_axi_bid;
  slv_BRESP_s(0)      <= m00_axi_bresp;
  slv_BVALID_s(0)     <= m00_axi_bvalid;
  m00_axi_bready      <= slv_BREADY_s(0);
  m00_axi_arid        <= slv_ARID_s(0);
  m00_axi_araddr      <= slv_ARADDR_s(0);
  m00_axi_arlen       <= slv_ARLEN_s(0);
  m00_axi_arsize      <= slv_ARSIZE_s(0);
  m00_axi_arburst     <= slv_ARBURST_s(0);
  m00_axi_arlock      <= slv_ARLOCK_s(0);
  m00_axi_arcache     <= slv_ARCACHE_s(0);
  m00_axi_arprot      <= slv_ARPROT_s(0);
  m00_axi_arqos       <= slv_ARQOS_s(0);
  m00_axi_arregion    <= slv_ARREGION_s(0);
  m00_axi_arvalid     <= slv_ARVALID_s(0);
  slv_ARREADY_s(0)    <= m00_axi_arready;
  slv_RID_s(0)        <= m00_axi_rid;
  slv_RDATA_s(0)      <= m00_axi_rdata;
  slv_RRESP_s(0)      <= m00_axi_rresp;
  slv_RLAST_s(0)      <= m00_axi_rlast;
  slv_RVALID_s(0)     <= m00_axi_rvalid;
  m00_axi_rready      <= slv_RREADY_s(0);

  mst_AWID_s(1)       <= s01_axi_awid;
  mst_AWADDR_s(1)     <= s01_axi_awaddr;
  mst_AWLEN_s(1)      <= s01_axi_awlen;
  mst_AWSIZE_s(1)     <= s01_axi_awsize;
  mst_AWBURST_s(1)    <= s01_axi_awburst;
  mst_AWLOCK_s(1)     <= s01_axi_awlock;
  mst_AWCACHE_s(1)    <= s01_axi_awcache;
  mst_AWPROT_s(1)     <= s01_axi_awprot;
  mst_AWQOS_s(1)      <= s01_axi_awqos;
  mst_AWREGION_s(1)   <= s01_axi_awregion;
  mst_AWVALID_s(1)    <= s01_axi_awvalid;
  s01_axi_awready     <= mst_AWREADY_s(1);
  mst_WDATA_s(1)      <= s01_axi_wdata;
  mst_WSTRB_s(1)      <= s01_axi_wstrb;
  mst_WLAST_s(1)      <= s01_axi_wlast;
  mst_WVALID_s(1)     <= s01_axi_wvalid;
  s01_axi_wready      <= mst_WREADY_s(1);
  s01_axi_bid         <= mst_BID_s(1);
  s01_axi_bresp       <= mst_BRESP_s(1);
  s01_axi_bvalid      <= mst_BVALID_s(1);
  mst_BREADY_s(1)     <= s01_axi_bready;
  mst_ARID_s(1)       <= s01_axi_arid;
  mst_ARADDR_s(1)     <= s01_axi_araddr;
  mst_ARLEN_s(1)      <= s01_axi_arlen;
  mst_ARSIZE_s(1)     <= s01_axi_arsize;
  mst_ARBURST_s(1)    <= s01_axi_arburst;
  mst_ARLOCK_s(1)     <= s01_axi_arlock;
  mst_ARCACHE_s(1)    <= s01_axi_arcache;
  mst_ARPROT_s(1)     <= s01_axi_arprot;
  mst_ARQOS_s(1)      <= s01_axi_arqos;
  mst_ARREGION_s(1)   <= s01_axi_arregion;
  mst_ARVALID_s(1)    <= s01_axi_arvalid;
  s01_axi_arready     <= mst_ARREADY_s(1);
  s01_axi_rid         <= mst_RID_s(1);
  s01_axi_rdata       <= mst_RDATA_s(1);
  s01_axi_rresp       <= mst_RRESP_s(1);
  s01_axi_rlast       <= mst_RLAST_s(1);
  s01_axi_rvalid      <= mst_RVALID_s(1);
  mst_RREADY_s(1)     <= s01_axi_rready;

  m01_axi_awid        <= slv_AWID_s(1);
  m01_axi_awaddr      <= slv_AWADDR_s(1);
  m01_axi_awlen       <= slv_AWLEN_s(1);
  m01_axi_awsize      <= slv_AWSIZE_s(1);
  m01_axi_awburst     <= slv_AWBURST_s(1);
  m01_axi_awlock      <= slv_AWLOCK_s(1);
  m01_axi_awcache     <= slv_AWCACHE_s(1);
  m01_axi_awprot      <= slv_AWPROT_s(1);
  m01_axi_awqos       <= slv_AWQOS_s(1);
  m01_axi_awregion    <= slv_AWREGION_s(1);
  m01_axi_awvalid     <= slv_AWVALID_s(1);
  slv_AWREADY_s(1)    <= m01_axi_awready;
  m01_axi_wdata       <= slv_WDATA_s(1);
  m01_axi_wstrb       <= slv_WSTRB_s(1);
  m01_axi_wlast       <= slv_WLAST_s(1);
  m01_axi_wvalid      <= slv_WVALID_s(1);
  slv_WREADY_s(1)     <= m01_axi_wready;
  slv_BID_s(1)        <= m01_axi_bid;
  slv_BRESP_s(1)      <= m01_axi_bresp;
  slv_BVALID_s(1)     <= m01_axi_bvalid;
  m01_axi_bready      <= slv_BREADY_s(1);
  m01_axi_arid        <= slv_ARID_s(1);
  m01_axi_araddr      <= slv_ARADDR_s(1);
  m01_axi_arlen       <= slv_ARLEN_s(1);
  m01_axi_arsize      <= slv_ARSIZE_s(1);
  m01_axi_arburst     <= slv_ARBURST_s(1);
  m01_axi_arlock      <= slv_ARLOCK_s(1);
  m01_axi_arcache     <= slv_ARCACHE_s(1);
  m01_axi_arprot      <= slv_ARPROT_s(1);
  m01_axi_arqos       <= slv_ARQOS_s(1);
  m01_axi_arregion    <= slv_ARREGION_s(1);
  m01_axi_arvalid     <= slv_ARVALID_s(1);
  slv_ARREADY_s(1)    <= m01_axi_arready;
  slv_RID_s(1)        <= m01_axi_rid;
  slv_RDATA_s(1)      <= m01_axi_rdata;
  slv_RRESP_s(1)      <= m01_axi_rresp;
  slv_RLAST_s(1)      <= m01_axi_rlast;
  slv_RVALID_s(1)     <= m01_axi_rvalid;
  m01_axi_rready      <= slv_RREADY_s(1);

  mst_AWID_s(2)       <= s02_axi_awid;
  mst_AWADDR_s(2)     <= s02_axi_awaddr;
  mst_AWLEN_s(2)      <= s02_axi_awlen;
  mst_AWSIZE_s(2)     <= s02_axi_awsize;
  mst_AWBURST_s(2)    <= s02_axi_awburst;
  mst_AWLOCK_s(2)     <= s02_axi_awlock;
  mst_AWCACHE_s(2)    <= s02_axi_awcache;
  mst_AWPROT_s(2)     <= s02_axi_awprot;
  mst_AWQOS_s(2)      <= s02_axi_awqos;
  mst_AWREGION_s(2)   <= s02_axi_awregion;
  mst_AWVALID_s(2)    <= s02_axi_awvalid;
  s02_axi_awready     <= mst_AWREADY_s(2);
  mst_WDATA_s(2)      <= s02_axi_wdata;
  mst_WSTRB_s(2)      <= s02_axi_wstrb;
  mst_WLAST_s(2)      <= s02_axi_wlast;
  mst_WVALID_s(2)     <= s02_axi_wvalid;
  s02_axi_wready      <= mst_WREADY_s(2);
  s02_axi_bid         <= mst_BID_s(2);
  s02_axi_bresp       <= mst_BRESP_s(2);
  s02_axi_bvalid      <= mst_BVALID_s(2);
  mst_BREADY_s(2)     <= s02_axi_bready;
  mst_ARID_s(2)       <= s02_axi_arid;
  mst_ARADDR_s(2)     <= s02_axi_araddr;
  mst_ARLEN_s(2)      <= s02_axi_arlen;
  mst_ARSIZE_s(2)     <= s02_axi_arsize;
  mst_ARBURST_s(2)    <= s02_axi_arburst;
  mst_ARLOCK_s(2)     <= s02_axi_arlock;
  mst_ARCACHE_s(2)    <= s02_axi_arcache;
  mst_ARPROT_s(2)     <= s02_axi_arprot;
  mst_ARQOS_s(2)      <= s02_axi_arqos;
  mst_ARREGION_s(2)   <= s02_axi_arregion;
  mst_ARVALID_s(2)    <= s02_axi_arvalid;
  s02_axi_arready     <= mst_ARREADY_s(2);
  s02_axi_rid         <= mst_RID_s(2);
  s02_axi_rdata       <= mst_RDATA_s(2);
  s02_axi_rresp       <= mst_RRESP_s(2);
  s02_axi_rlast       <= mst_RLAST_s(2);
  s02_axi_rvalid      <= mst_RVALID_s(2);
  mst_RREADY_s(2)     <= s02_axi_rready;

  m02_axi_awid        <= slv_AWID_s(2);
  m02_axi_awaddr      <= slv_AWADDR_s(2);
  m02_axi_awlen       <= slv_AWLEN_s(2);
  m02_axi_awsize      <= slv_AWSIZE_s(2);
  m02_axi_awburst     <= slv_AWBURST_s(2);
  m02_axi_awlock      <= slv_AWLOCK_s(2);
  m02_axi_awcache     <= slv_AWCACHE_s(2);
  m02_axi_awprot      <= slv_AWPROT_s(2);
  m02_axi_awqos       <= slv_AWQOS_s(2);
  m02_axi_awregion    <= slv_AWREGION_s(2);
  m02_axi_awvalid     <= slv_AWVALID_s(2);
  slv_AWREADY_s(2)    <= m02_axi_awready;
  m02_axi_wdata       <= slv_WDATA_s(2);
  m02_axi_wstrb       <= slv_WSTRB_s(2);
  m02_axi_wlast       <= slv_WLAST_s(2);
  m02_axi_wvalid      <= slv_WVALID_s(2);
  slv_WREADY_s(2)     <= m02_axi_wready;
  slv_BID_s(2)        <= m02_axi_bid;
  slv_BRESP_s(2)      <= m02_axi_bresp;
  slv_BVALID_s(2)     <= m02_axi_bvalid;
  m02_axi_bready      <= slv_BREADY_s(2);
  m02_axi_arid        <= slv_ARID_s(2);
  m02_axi_araddr      <= slv_ARADDR_s(2);
  m02_axi_arlen       <= slv_ARLEN_s(2);
  m02_axi_arsize      <= slv_ARSIZE_s(2);
  m02_axi_arburst     <= slv_ARBURST_s(2);
  m02_axi_arlock      <= slv_ARLOCK_s(2);
  m02_axi_arcache     <= slv_ARCACHE_s(2);
  m02_axi_arprot      <= slv_ARPROT_s(2);
  m02_axi_arqos       <= slv_ARQOS_s(2);
  m02_axi_arregion    <= slv_ARREGION_s(2);
  m02_axi_arvalid     <= slv_ARVALID_s(2);
  slv_ARREADY_s(2)    <= m02_axi_arready;
  slv_RID_s(2)        <= m02_axi_rid;
  slv_RDATA_s(2)      <= m02_axi_rdata;
  slv_RRESP_s(2)      <= m02_axi_rresp;
  slv_RLAST_s(2)      <= m02_axi_rlast;
  slv_RVALID_s(2)     <= m02_axi_rvalid;
  m02_axi_rready      <= slv_RREADY_s(2);

  mst_AWID_s(3)       <= s03_axi_awid;
  mst_AWADDR_s(3)     <= s03_axi_awaddr;
  mst_AWLEN_s(3)      <= s03_axi_awlen;
  mst_AWSIZE_s(3)     <= s03_axi_awsize;
  mst_AWBURST_s(3)    <= s03_axi_awburst;
  mst_AWLOCK_s(3)     <= s03_axi_awlock;
  mst_AWCACHE_s(3)    <= s03_axi_awcache;
  mst_AWPROT_s(3)     <= s03_axi_awprot;
  mst_AWQOS_s(3)      <= s03_axi_awqos;
  mst_AWREGION_s(3)   <= s03_axi_awregion;
  mst_AWVALID_s(3)    <= s03_axi_awvalid;
  s03_axi_awready     <= mst_AWREADY_s(3);
  mst_WDATA_s(3)      <= s03_axi_wdata;
  mst_WSTRB_s(3)      <= s03_axi_wstrb;
  mst_WLAST_s(3)      <= s03_axi_wlast;
  mst_WVALID_s(3)     <= s03_axi_wvalid;
  s03_axi_wready      <= mst_WREADY_s(3);
  s03_axi_bid         <= mst_BID_s(3);
  s03_axi_bresp       <= mst_BRESP_s(3);
  s03_axi_bvalid      <= mst_BVALID_s(3);
  mst_BREADY_s(3)     <= s03_axi_bready;
  mst_ARID_s(3)       <= s03_axi_arid;
  mst_ARADDR_s(3)     <= s03_axi_araddr;
  mst_ARLEN_s(3)      <= s03_axi_arlen;
  mst_ARSIZE_s(3)     <= s03_axi_arsize;
  mst_ARBURST_s(3)    <= s03_axi_arburst;
  mst_ARLOCK_s(3)     <= s03_axi_arlock;
  mst_ARCACHE_s(3)    <= s03_axi_arcache;
  mst_ARPROT_s(3)     <= s03_axi_arprot;
  mst_ARQOS_s(3)      <= s03_axi_arqos;
  mst_ARREGION_s(3)   <= s03_axi_arregion;
  mst_ARVALID_s(3)    <= s03_axi_arvalid;
  s03_axi_arready     <= mst_ARREADY_s(3);
  s03_axi_rid         <= mst_RID_s(3);
  s03_axi_rdata       <= mst_RDATA_s(3);
  s03_axi_rresp       <= mst_RRESP_s(3);
  s03_axi_rlast       <= mst_RLAST_s(3);
  s03_axi_rvalid      <= mst_RVALID_s(3);
  mst_RREADY_s(3)     <= s03_axi_rready;

  m03_axi_awid        <= slv_AWID_s(3);
  m03_axi_awaddr      <= slv_AWADDR_s(3);
  m03_axi_awlen       <= slv_AWLEN_s(3);
  m03_axi_awsize      <= slv_AWSIZE_s(3);
  m03_axi_awburst     <= slv_AWBURST_s(3);
  m03_axi_awlock      <= slv_AWLOCK_s(3);
  m03_axi_awcache     <= slv_AWCACHE_s(3);
  m03_axi_awprot      <= slv_AWPROT_s(3);
  m03_axi_awqos       <= slv_AWQOS_s(3);
  m03_axi_awregion    <= slv_AWREGION_s(3);
  m03_axi_awvalid     <= slv_AWVALID_s(3);
  slv_AWREADY_s(3)    <= m03_axi_awready;
  m03_axi_wdata       <= slv_WDATA_s(3);
  m03_axi_wstrb       <= slv_WSTRB_s(3);
  m03_axi_wlast       <= slv_WLAST_s(3);
  m03_axi_wvalid      <= slv_WVALID_s(3);
  slv_WREADY_s(3)     <= m03_axi_wready;
  slv_BID_s(3)        <= m03_axi_bid;
  slv_BRESP_s(3)      <= m03_axi_bresp;
  slv_BVALID_s(3)     <= m03_axi_bvalid;
  m03_axi_bready      <= slv_BREADY_s(3);
  m03_axi_arid        <= slv_ARID_s(3);
  m03_axi_araddr      <= slv_ARADDR_s(3);
  m03_axi_arlen       <= slv_ARLEN_s(3);
  m03_axi_arsize      <= slv_ARSIZE_s(3);
  m03_axi_arburst     <= slv_ARBURST_s(3);
  m03_axi_arlock      <= slv_ARLOCK_s(3);
  m03_axi_arcache     <= slv_ARCACHE_s(3);
  m03_axi_arprot      <= slv_ARPROT_s(3);
  m03_axi_arqos       <= slv_ARQOS_s(3);
  m03_axi_arregion    <= slv_ARREGION_s(3);
  m03_axi_arvalid     <= slv_ARVALID_s(3);
  slv_ARREADY_s(3)    <= m03_axi_arready;
  slv_RID_s(3)        <= m03_axi_rid;
  slv_RDATA_s(3)      <= m03_axi_rdata;
  slv_RRESP_s(3)      <= m03_axi_rresp;
  slv_RLAST_s(3)      <= m03_axi_rlast;
  slv_RVALID_s(3)     <= m03_axi_rvalid;
  m03_axi_rready      <= slv_RREADY_s(3);

  mst_AWID_s(4)       <= s04_axi_awid;
  mst_AWADDR_s(4)     <= s04_axi_awaddr;
  mst_AWLEN_s(4)      <= s04_axi_awlen;
  mst_AWSIZE_s(4)     <= s04_axi_awsize;
  mst_AWBURST_s(4)    <= s04_axi_awburst;
  mst_AWLOCK_s(4)     <= s04_axi_awlock;
  mst_AWCACHE_s(4)    <= s04_axi_awcache;
  mst_AWPROT_s(4)     <= s04_axi_awprot;
  mst_AWQOS_s(4)      <= s04_axi_awqos;
  mst_AWREGION_s(4)   <= s04_axi_awregion;
  mst_AWVALID_s(4)    <= s04_axi_awvalid;
  s04_axi_awready     <= mst_AWREADY_s(4);
  mst_WDATA_s(4)      <= s04_axi_wdata;
  mst_WSTRB_s(4)      <= s04_axi_wstrb;
  mst_WLAST_s(4)      <= s04_axi_wlast;
  mst_WVALID_s(4)     <= s04_axi_wvalid;
  s04_axi_wready      <= mst_WREADY_s(4);
  s04_axi_bid         <= mst_BID_s(4);
  s04_axi_bresp       <= mst_BRESP_s(4);
  s04_axi_bvalid      <= mst_BVALID_s(4);
  mst_BREADY_s(4)     <= s04_axi_bready;
  mst_ARID_s(4)       <= s04_axi_arid;
  mst_ARADDR_s(4)     <= s04_axi_araddr;
  mst_ARLEN_s(4)      <= s04_axi_arlen;
  mst_ARSIZE_s(4)     <= s04_axi_arsize;
  mst_ARBURST_s(4)    <= s04_axi_arburst;
  mst_ARLOCK_s(4)     <= s04_axi_arlock;
  mst_ARCACHE_s(4)    <= s04_axi_arcache;
  mst_ARPROT_s(4)     <= s04_axi_arprot;
  mst_ARQOS_s(4)      <= s04_axi_arqos;
  mst_ARREGION_s(4)   <= s04_axi_arregion;
  mst_ARVALID_s(4)    <= s04_axi_arvalid;
  s04_axi_arready     <= mst_ARREADY_s(4);
  s04_axi_rid         <= mst_RID_s(4);
  s04_axi_rdata       <= mst_RDATA_s(4);
  s04_axi_rresp       <= mst_RRESP_s(4);
  s04_axi_rlast       <= mst_RLAST_s(4);
  s04_axi_rvalid      <= mst_RVALID_s(4);
  mst_RREADY_s(4)     <= s04_axi_rready;

  m04_axi_awid        <= slv_AWID_s(4);
  m04_axi_awaddr      <= slv_AWADDR_s(4);
  m04_axi_awlen       <= slv_AWLEN_s(4);
  m04_axi_awsize      <= slv_AWSIZE_s(4);
  m04_axi_awburst     <= slv_AWBURST_s(4);
  m04_axi_awlock      <= slv_AWLOCK_s(4);
  m04_axi_awcache     <= slv_AWCACHE_s(4);
  m04_axi_awprot      <= slv_AWPROT_s(4);
  m04_axi_awqos       <= slv_AWQOS_s(4);
  m04_axi_awregion    <= slv_AWREGION_s(4);
  m04_axi_awvalid     <= slv_AWVALID_s(4);
  slv_AWREADY_s(4)    <= m04_axi_awready;
  m04_axi_wdata       <= slv_WDATA_s(4);
  m04_axi_wstrb       <= slv_WSTRB_s(4);
  m04_axi_wlast       <= slv_WLAST_s(4);
  m04_axi_wvalid      <= slv_WVALID_s(4);
  slv_WREADY_s(4)     <= m04_axi_wready;
  slv_BID_s(4)        <= m04_axi_bid;
  slv_BRESP_s(4)      <= m04_axi_bresp;
  slv_BVALID_s(4)     <= m04_axi_bvalid;
  m04_axi_bready      <= slv_BREADY_s(4);
  m04_axi_arid        <= slv_ARID_s(4);
  m04_axi_araddr      <= slv_ARADDR_s(4);
  m04_axi_arlen       <= slv_ARLEN_s(4);
  m04_axi_arsize      <= slv_ARSIZE_s(4);
  m04_axi_arburst     <= slv_ARBURST_s(4);
  m04_axi_arlock      <= slv_ARLOCK_s(4);
  m04_axi_arcache     <= slv_ARCACHE_s(4);
  m04_axi_arprot      <= slv_ARPROT_s(4);
  m04_axi_arqos       <= slv_ARQOS_s(4);
  m04_axi_arregion    <= slv_ARREGION_s(4);
  m04_axi_arvalid     <= slv_ARVALID_s(4);
  slv_ARREADY_s(4)    <= m04_axi_arready;
  slv_RID_s(4)        <= m04_axi_rid;
  slv_RDATA_s(4)      <= m04_axi_rdata;
  slv_RRESP_s(4)      <= m04_axi_rresp;
  slv_RLAST_s(4)      <= m04_axi_rlast;
  slv_RVALID_s(4)     <= m04_axi_rvalid;
  m04_axi_rready      <= slv_RREADY_s(4);

  peripheral_msi_interface_axi4_i : entity work.peripheral_msi_interface_axi4
    port map (
      ACLK          => aclk,
      ARESETn       => aresetn,
      mst_priority  => mst_priority_s,
      slv_addr_base => slv_addr_base_s,
      slv_addr_mask => slv_addr_mask_s,
      mst_AWID      => mst_AWID_s,
      mst_AWADDR    => mst_AWADDR_s,
      mst_AWLEN     => mst_AWLEN_s,
      mst_AWSIZE    => mst_AWSIZE_s,
      mst_AWBURST   => mst_AWBURST_s,
      mst_AWLOCK    => mst_AWLOCK_s,
      mst_AWCACHE   => mst_AWCACHE_s,
      mst_AWPROT    => mst_AWPROT_s,
      mst_AWQOS     => mst_AWQOS_s,
      mst_AWREGION  => mst_AWREGION_s,
      mst_AWVALID   => mst_AWVALID_s,
      mst_AWREADY   => mst_AWREADY_s,
      mst_WDATA     => mst_WDATA_s,
      mst_WSTRB     => mst_WSTRB_s,
      mst_WLAST     => mst_WLAST_s,
      mst_WVALID    => mst_WVALID_s,
      mst_WREADY    => mst_WREADY_s,
      mst_BID       => mst_BID_s,
      mst_BRESP     => mst_BRESP_s,
      mst_BVALID    => mst_BVALID_s,
      mst_BREADY    => mst_BREADY_s,
      mst_ARID      => mst_ARID_s,
      mst_ARADDR    => mst_ARADDR_s,
      mst_ARLEN     => mst_ARLEN_s,
      mst_ARSIZE    => mst_ARSIZE_s,
      mst_ARBURST   => mst_ARBURST_s,
      mst_ARLOCK    => mst_ARLOCK_s,
      mst_ARCACHE   => mst_ARCACHE_s,
      mst_ARPROT    => mst_ARPROT_s,
      mst_ARQOS     => mst_ARQOS_s,
      mst_ARREGION  => mst_ARREGION_s,
      mst_ARVALID   => mst_ARVALID_s,
      mst_ARREADY   => mst_ARREADY_s,
      mst_RID       => mst_RID_s,
      mst_RDATA     => mst_RDATA_s,
      mst_RRESP     => mst_RRESP_s,
      mst_RLAST     => mst_RLAST_s,
      mst_RVALID    => mst_RVALID_s,
      mst_RREADY    => mst_RREADY_s,
      slv_AWID      => slv_AWID_s,
      slv_AWADDR    => slv_AWADDR_s,
      slv_AWLEN     => slv_AWLEN_s,
      slv_AWSIZE    => slv_AWSIZE_s,
      slv_AWBURST   => slv_AWBURST_s,
      slv_AWLOCK    => slv_AWLOCK_s,
      slv_AWCACHE   => slv_AWCACHE_s,
      slv_AWPROT    => slv_AWPROT_s,
      slv_AWQOS     => slv_AWQOS_s,
      slv_AWREGION  => slv_AWREGION_s,
      slv_AWVALID   => slv_AWVALID_s,
      slv_AWREADY   => slv_AWREADY_s,
      slv_WDATA     => slv_WDATA_s,
      slv_WSTRB     => slv_WSTRB_s,
      slv_WLAST     => slv_WLAST_s,
      slv_WVALID    => slv_WVALID_s,
      slv_WREADY    => slv_WREADY_s,
      slv_BID       => slv_BID_s,
      slv_BRESP     => slv_BRESP_s,
      slv_BVALID    => slv_BVALID_s,
      slv_BREADY    => slv_BREADY_s,
      slv_ARID      => slv_ARID_s,
      slv_ARADDR    => slv_ARADDR_s,
      slv_ARLEN     => slv_ARLEN_s,
      slv_ARSIZE    => slv_ARSIZE_s,
      slv_ARBURST   => slv_ARBURST_s,
      slv_ARLOCK    => slv_ARLOCK_s,
      slv_ARCACHE   => slv_ARCACHE_s,
      slv_ARPROT    => slv_ARPROT_s,
      slv_ARQOS     => slv_ARQOS_s,
      slv_ARREGION  => slv_ARREGION_s,
      slv_ARVALID   => slv_ARVALID_s,
      slv_ARREADY   => slv_ARREADY_s,
      slv_RID       => slv_RID_s,
      slv_RDATA     => slv_RDATA_s,
      slv_RRESP     => slv_RRESP_s,
      slv_RLAST     => slv_RLAST_s,
      slv_RVALID    => slv_RVALID_s,
      slv_RREADY    => slv_RREADY_s
      );
end rtl;
