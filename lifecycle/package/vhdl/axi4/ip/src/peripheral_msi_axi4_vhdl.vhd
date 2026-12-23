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
  use work.peripheral_msi_axi4_types_pkg.all;

-- Expose individual AXI4 interfaces on the packaged MSI core.

entity peripheral_msi_axi4_vhdl is
  port (
    -- Common signals and address decoding
    aclk          : in    std_logic;
    aresetn       : in    std_logic;
    mst_priority  : in    std_logic_vector(14 downto 0);
    slv_addr_base : in    std_logic_vector(319 downto 0);
    slv_addr_mask : in    std_logic_vector(319 downto 0);

    -- AXI4 Slave Interface 0
    s00_axi_awid     : in    std_logic_vector(3 downto 0);
    s00_axi_awaddr   : in    std_logic_vector(63 downto 0);
    s00_axi_awlen    : in    std_logic_vector(7 downto 0);
    s00_axi_awsize   : in    std_logic_vector(2 downto 0);
    s00_axi_awburst  : in    std_logic_vector(1 downto 0);
    s00_axi_awlock   : in    std_logic;
    s00_axi_awcache  : in    std_logic_vector(3 downto 0);
    s00_axi_awprot   : in    std_logic_vector(2 downto 0);
    s00_axi_awqos    : in    std_logic_vector(3 downto 0);
    s00_axi_awregion : in    std_logic_vector(3 downto 0);
    s00_axi_awvalid  : in    std_logic;
    s00_axi_awready  : out   std_logic;
    s00_axi_wdata    : in    std_logic_vector(63 downto 0);
    s00_axi_wstrb    : in    std_logic_vector(7 downto 0);
    s00_axi_wlast    : in    std_logic;
    s00_axi_wvalid   : in    std_logic;
    s00_axi_wready   : out   std_logic;
    s00_axi_bid      : out   std_logic_vector(3 downto 0);
    s00_axi_bresp    : out   std_logic_vector(1 downto 0);
    s00_axi_bvalid   : out   std_logic;
    s00_axi_bready   : in    std_logic;
    s00_axi_arid     : in    std_logic_vector(3 downto 0);
    s00_axi_araddr   : in    std_logic_vector(63 downto 0);
    s00_axi_arlen    : in    std_logic_vector(7 downto 0);
    s00_axi_arsize   : in    std_logic_vector(2 downto 0);
    s00_axi_arburst  : in    std_logic_vector(1 downto 0);
    s00_axi_arlock   : in    std_logic;
    s00_axi_arcache  : in    std_logic_vector(3 downto 0);
    s00_axi_arprot   : in    std_logic_vector(2 downto 0);
    s00_axi_arqos    : in    std_logic_vector(3 downto 0);
    s00_axi_arregion : in    std_logic_vector(3 downto 0);
    s00_axi_arvalid  : in    std_logic;
    s00_axi_arready  : out   std_logic;
    s00_axi_rid      : out   std_logic_vector(3 downto 0);
    s00_axi_rdata    : out   std_logic_vector(63 downto 0);
    s00_axi_rresp    : out   std_logic_vector(1 downto 0);
    s00_axi_rlast    : out   std_logic;
    s00_axi_rvalid   : out   std_logic;
    s00_axi_rready   : in    std_logic;

    -- AXI4 Slave Interface 1
    s01_axi_awid     : in    std_logic_vector(3 downto 0);
    s01_axi_awaddr   : in    std_logic_vector(63 downto 0);
    s01_axi_awlen    : in    std_logic_vector(7 downto 0);
    s01_axi_awsize   : in    std_logic_vector(2 downto 0);
    s01_axi_awburst  : in    std_logic_vector(1 downto 0);
    s01_axi_awlock   : in    std_logic;
    s01_axi_awcache  : in    std_logic_vector(3 downto 0);
    s01_axi_awprot   : in    std_logic_vector(2 downto 0);
    s01_axi_awqos    : in    std_logic_vector(3 downto 0);
    s01_axi_awregion : in    std_logic_vector(3 downto 0);
    s01_axi_awvalid  : in    std_logic;
    s01_axi_awready  : out   std_logic;
    s01_axi_wdata    : in    std_logic_vector(63 downto 0);
    s01_axi_wstrb    : in    std_logic_vector(7 downto 0);
    s01_axi_wlast    : in    std_logic;
    s01_axi_wvalid   : in    std_logic;
    s01_axi_wready   : out   std_logic;
    s01_axi_bid      : out   std_logic_vector(3 downto 0);
    s01_axi_bresp    : out   std_logic_vector(1 downto 0);
    s01_axi_bvalid   : out   std_logic;
    s01_axi_bready   : in    std_logic;
    s01_axi_arid     : in    std_logic_vector(3 downto 0);
    s01_axi_araddr   : in    std_logic_vector(63 downto 0);
    s01_axi_arlen    : in    std_logic_vector(7 downto 0);
    s01_axi_arsize   : in    std_logic_vector(2 downto 0);
    s01_axi_arburst  : in    std_logic_vector(1 downto 0);
    s01_axi_arlock   : in    std_logic;
    s01_axi_arcache  : in    std_logic_vector(3 downto 0);
    s01_axi_arprot   : in    std_logic_vector(2 downto 0);
    s01_axi_arqos    : in    std_logic_vector(3 downto 0);
    s01_axi_arregion : in    std_logic_vector(3 downto 0);
    s01_axi_arvalid  : in    std_logic;
    s01_axi_arready  : out   std_logic;
    s01_axi_rid      : out   std_logic_vector(3 downto 0);
    s01_axi_rdata    : out   std_logic_vector(63 downto 0);
    s01_axi_rresp    : out   std_logic_vector(1 downto 0);
    s01_axi_rlast    : out   std_logic;
    s01_axi_rvalid   : out   std_logic;
    s01_axi_rready   : in    std_logic;

    -- AXI4 Slave Interface 2
    s02_axi_awid     : in    std_logic_vector(3 downto 0);
    s02_axi_awaddr   : in    std_logic_vector(63 downto 0);
    s02_axi_awlen    : in    std_logic_vector(7 downto 0);
    s02_axi_awsize   : in    std_logic_vector(2 downto 0);
    s02_axi_awburst  : in    std_logic_vector(1 downto 0);
    s02_axi_awlock   : in    std_logic;
    s02_axi_awcache  : in    std_logic_vector(3 downto 0);
    s02_axi_awprot   : in    std_logic_vector(2 downto 0);
    s02_axi_awqos    : in    std_logic_vector(3 downto 0);
    s02_axi_awregion : in    std_logic_vector(3 downto 0);
    s02_axi_awvalid  : in    std_logic;
    s02_axi_awready  : out   std_logic;
    s02_axi_wdata    : in    std_logic_vector(63 downto 0);
    s02_axi_wstrb    : in    std_logic_vector(7 downto 0);
    s02_axi_wlast    : in    std_logic;
    s02_axi_wvalid   : in    std_logic;
    s02_axi_wready   : out   std_logic;
    s02_axi_bid      : out   std_logic_vector(3 downto 0);
    s02_axi_bresp    : out   std_logic_vector(1 downto 0);
    s02_axi_bvalid   : out   std_logic;
    s02_axi_bready   : in    std_logic;
    s02_axi_arid     : in    std_logic_vector(3 downto 0);
    s02_axi_araddr   : in    std_logic_vector(63 downto 0);
    s02_axi_arlen    : in    std_logic_vector(7 downto 0);
    s02_axi_arsize   : in    std_logic_vector(2 downto 0);
    s02_axi_arburst  : in    std_logic_vector(1 downto 0);
    s02_axi_arlock   : in    std_logic;
    s02_axi_arcache  : in    std_logic_vector(3 downto 0);
    s02_axi_arprot   : in    std_logic_vector(2 downto 0);
    s02_axi_arqos    : in    std_logic_vector(3 downto 0);
    s02_axi_arregion : in    std_logic_vector(3 downto 0);
    s02_axi_arvalid  : in    std_logic;
    s02_axi_arready  : out   std_logic;
    s02_axi_rid      : out   std_logic_vector(3 downto 0);
    s02_axi_rdata    : out   std_logic_vector(63 downto 0);
    s02_axi_rresp    : out   std_logic_vector(1 downto 0);
    s02_axi_rlast    : out   std_logic;
    s02_axi_rvalid   : out   std_logic;
    s02_axi_rready   : in    std_logic;

    -- AXI4 Slave Interface 3
    s03_axi_awid     : in    std_logic_vector(3 downto 0);
    s03_axi_awaddr   : in    std_logic_vector(63 downto 0);
    s03_axi_awlen    : in    std_logic_vector(7 downto 0);
    s03_axi_awsize   : in    std_logic_vector(2 downto 0);
    s03_axi_awburst  : in    std_logic_vector(1 downto 0);
    s03_axi_awlock   : in    std_logic;
    s03_axi_awcache  : in    std_logic_vector(3 downto 0);
    s03_axi_awprot   : in    std_logic_vector(2 downto 0);
    s03_axi_awqos    : in    std_logic_vector(3 downto 0);
    s03_axi_awregion : in    std_logic_vector(3 downto 0);
    s03_axi_awvalid  : in    std_logic;
    s03_axi_awready  : out   std_logic;
    s03_axi_wdata    : in    std_logic_vector(63 downto 0);
    s03_axi_wstrb    : in    std_logic_vector(7 downto 0);
    s03_axi_wlast    : in    std_logic;
    s03_axi_wvalid   : in    std_logic;
    s03_axi_wready   : out   std_logic;
    s03_axi_bid      : out   std_logic_vector(3 downto 0);
    s03_axi_bresp    : out   std_logic_vector(1 downto 0);
    s03_axi_bvalid   : out   std_logic;
    s03_axi_bready   : in    std_logic;
    s03_axi_arid     : in    std_logic_vector(3 downto 0);
    s03_axi_araddr   : in    std_logic_vector(63 downto 0);
    s03_axi_arlen    : in    std_logic_vector(7 downto 0);
    s03_axi_arsize   : in    std_logic_vector(2 downto 0);
    s03_axi_arburst  : in    std_logic_vector(1 downto 0);
    s03_axi_arlock   : in    std_logic;
    s03_axi_arcache  : in    std_logic_vector(3 downto 0);
    s03_axi_arprot   : in    std_logic_vector(2 downto 0);
    s03_axi_arqos    : in    std_logic_vector(3 downto 0);
    s03_axi_arregion : in    std_logic_vector(3 downto 0);
    s03_axi_arvalid  : in    std_logic;
    s03_axi_arready  : out   std_logic;
    s03_axi_rid      : out   std_logic_vector(3 downto 0);
    s03_axi_rdata    : out   std_logic_vector(63 downto 0);
    s03_axi_rresp    : out   std_logic_vector(1 downto 0);
    s03_axi_rlast    : out   std_logic;
    s03_axi_rvalid   : out   std_logic;
    s03_axi_rready   : in    std_logic;

    -- AXI4 Slave Interface 4
    s04_axi_awid     : in    std_logic_vector(3 downto 0);
    s04_axi_awaddr   : in    std_logic_vector(63 downto 0);
    s04_axi_awlen    : in    std_logic_vector(7 downto 0);
    s04_axi_awsize   : in    std_logic_vector(2 downto 0);
    s04_axi_awburst  : in    std_logic_vector(1 downto 0);
    s04_axi_awlock   : in    std_logic;
    s04_axi_awcache  : in    std_logic_vector(3 downto 0);
    s04_axi_awprot   : in    std_logic_vector(2 downto 0);
    s04_axi_awqos    : in    std_logic_vector(3 downto 0);
    s04_axi_awregion : in    std_logic_vector(3 downto 0);
    s04_axi_awvalid  : in    std_logic;
    s04_axi_awready  : out   std_logic;
    s04_axi_wdata    : in    std_logic_vector(63 downto 0);
    s04_axi_wstrb    : in    std_logic_vector(7 downto 0);
    s04_axi_wlast    : in    std_logic;
    s04_axi_wvalid   : in    std_logic;
    s04_axi_wready   : out   std_logic;
    s04_axi_bid      : out   std_logic_vector(3 downto 0);
    s04_axi_bresp    : out   std_logic_vector(1 downto 0);
    s04_axi_bvalid   : out   std_logic;
    s04_axi_bready   : in    std_logic;
    s04_axi_arid     : in    std_logic_vector(3 downto 0);
    s04_axi_araddr   : in    std_logic_vector(63 downto 0);
    s04_axi_arlen    : in    std_logic_vector(7 downto 0);
    s04_axi_arsize   : in    std_logic_vector(2 downto 0);
    s04_axi_arburst  : in    std_logic_vector(1 downto 0);
    s04_axi_arlock   : in    std_logic;
    s04_axi_arcache  : in    std_logic_vector(3 downto 0);
    s04_axi_arprot   : in    std_logic_vector(2 downto 0);
    s04_axi_arqos    : in    std_logic_vector(3 downto 0);
    s04_axi_arregion : in    std_logic_vector(3 downto 0);
    s04_axi_arvalid  : in    std_logic;
    s04_axi_arready  : out   std_logic;
    s04_axi_rid      : out   std_logic_vector(3 downto 0);
    s04_axi_rdata    : out   std_logic_vector(63 downto 0);
    s04_axi_rresp    : out   std_logic_vector(1 downto 0);
    s04_axi_rlast    : out   std_logic;
    s04_axi_rvalid   : out   std_logic;
    s04_axi_rready   : in    std_logic;

    -- AXI4 Master Interface 0
    m00_axi_awid     : out   std_logic_vector(3 downto 0);
    m00_axi_awaddr   : out   std_logic_vector(63 downto 0);
    m00_axi_awlen    : out   std_logic_vector(7 downto 0);
    m00_axi_awsize   : out   std_logic_vector(2 downto 0);
    m00_axi_awburst  : out   std_logic_vector(1 downto 0);
    m00_axi_awlock   : out   std_logic;
    m00_axi_awcache  : out   std_logic_vector(3 downto 0);
    m00_axi_awprot   : out   std_logic_vector(2 downto 0);
    m00_axi_awqos    : out   std_logic_vector(3 downto 0);
    m00_axi_awregion : out   std_logic_vector(3 downto 0);
    m00_axi_awvalid  : out   std_logic;
    m00_axi_awready  : in    std_logic;
    m00_axi_wdata    : out   std_logic_vector(63 downto 0);
    m00_axi_wstrb    : out   std_logic_vector(7 downto 0);
    m00_axi_wlast    : out   std_logic;
    m00_axi_wvalid   : out   std_logic;
    m00_axi_wready   : in    std_logic;
    m00_axi_bid      : in    std_logic_vector(3 downto 0);
    m00_axi_bresp    : in    std_logic_vector(1 downto 0);
    m00_axi_bvalid   : in    std_logic;
    m00_axi_bready   : out   std_logic;
    m00_axi_arid     : out   std_logic_vector(3 downto 0);
    m00_axi_araddr   : out   std_logic_vector(63 downto 0);
    m00_axi_arlen    : out   std_logic_vector(7 downto 0);
    m00_axi_arsize   : out   std_logic_vector(2 downto 0);
    m00_axi_arburst  : out   std_logic_vector(1 downto 0);
    m00_axi_arlock   : out   std_logic;
    m00_axi_arcache  : out   std_logic_vector(3 downto 0);
    m00_axi_arprot   : out   std_logic_vector(2 downto 0);
    m00_axi_arqos    : out   std_logic_vector(3 downto 0);
    m00_axi_arregion : out   std_logic_vector(3 downto 0);
    m00_axi_arvalid  : out   std_logic;
    m00_axi_arready  : in    std_logic;
    m00_axi_rid      : in    std_logic_vector(3 downto 0);
    m00_axi_rdata    : in    std_logic_vector(63 downto 0);
    m00_axi_rresp    : in    std_logic_vector(1 downto 0);
    m00_axi_rlast    : in    std_logic;
    m00_axi_rvalid   : in    std_logic;
    m00_axi_rready   : out   std_logic;

    -- AXI4 Master Interface 1
    m01_axi_awid     : out   std_logic_vector(3 downto 0);
    m01_axi_awaddr   : out   std_logic_vector(63 downto 0);
    m01_axi_awlen    : out   std_logic_vector(7 downto 0);
    m01_axi_awsize   : out   std_logic_vector(2 downto 0);
    m01_axi_awburst  : out   std_logic_vector(1 downto 0);
    m01_axi_awlock   : out   std_logic;
    m01_axi_awcache  : out   std_logic_vector(3 downto 0);
    m01_axi_awprot   : out   std_logic_vector(2 downto 0);
    m01_axi_awqos    : out   std_logic_vector(3 downto 0);
    m01_axi_awregion : out   std_logic_vector(3 downto 0);
    m01_axi_awvalid  : out   std_logic;
    m01_axi_awready  : in    std_logic;
    m01_axi_wdata    : out   std_logic_vector(63 downto 0);
    m01_axi_wstrb    : out   std_logic_vector(7 downto 0);
    m01_axi_wlast    : out   std_logic;
    m01_axi_wvalid   : out   std_logic;
    m01_axi_wready   : in    std_logic;
    m01_axi_bid      : in    std_logic_vector(3 downto 0);
    m01_axi_bresp    : in    std_logic_vector(1 downto 0);
    m01_axi_bvalid   : in    std_logic;
    m01_axi_bready   : out   std_logic;
    m01_axi_arid     : out   std_logic_vector(3 downto 0);
    m01_axi_araddr   : out   std_logic_vector(63 downto 0);
    m01_axi_arlen    : out   std_logic_vector(7 downto 0);
    m01_axi_arsize   : out   std_logic_vector(2 downto 0);
    m01_axi_arburst  : out   std_logic_vector(1 downto 0);
    m01_axi_arlock   : out   std_logic;
    m01_axi_arcache  : out   std_logic_vector(3 downto 0);
    m01_axi_arprot   : out   std_logic_vector(2 downto 0);
    m01_axi_arqos    : out   std_logic_vector(3 downto 0);
    m01_axi_arregion : out   std_logic_vector(3 downto 0);
    m01_axi_arvalid  : out   std_logic;
    m01_axi_arready  : in    std_logic;
    m01_axi_rid      : in    std_logic_vector(3 downto 0);
    m01_axi_rdata    : in    std_logic_vector(63 downto 0);
    m01_axi_rresp    : in    std_logic_vector(1 downto 0);
    m01_axi_rlast    : in    std_logic;
    m01_axi_rvalid   : in    std_logic;
    m01_axi_rready   : out   std_logic;

    -- AXI4 Master Interface 2
    m02_axi_awid     : out   std_logic_vector(3 downto 0);
    m02_axi_awaddr   : out   std_logic_vector(63 downto 0);
    m02_axi_awlen    : out   std_logic_vector(7 downto 0);
    m02_axi_awsize   : out   std_logic_vector(2 downto 0);
    m02_axi_awburst  : out   std_logic_vector(1 downto 0);
    m02_axi_awlock   : out   std_logic;
    m02_axi_awcache  : out   std_logic_vector(3 downto 0);
    m02_axi_awprot   : out   std_logic_vector(2 downto 0);
    m02_axi_awqos    : out   std_logic_vector(3 downto 0);
    m02_axi_awregion : out   std_logic_vector(3 downto 0);
    m02_axi_awvalid  : out   std_logic;
    m02_axi_awready  : in    std_logic;
    m02_axi_wdata    : out   std_logic_vector(63 downto 0);
    m02_axi_wstrb    : out   std_logic_vector(7 downto 0);
    m02_axi_wlast    : out   std_logic;
    m02_axi_wvalid   : out   std_logic;
    m02_axi_wready   : in    std_logic;
    m02_axi_bid      : in    std_logic_vector(3 downto 0);
    m02_axi_bresp    : in    std_logic_vector(1 downto 0);
    m02_axi_bvalid   : in    std_logic;
    m02_axi_bready   : out   std_logic;
    m02_axi_arid     : out   std_logic_vector(3 downto 0);
    m02_axi_araddr   : out   std_logic_vector(63 downto 0);
    m02_axi_arlen    : out   std_logic_vector(7 downto 0);
    m02_axi_arsize   : out   std_logic_vector(2 downto 0);
    m02_axi_arburst  : out   std_logic_vector(1 downto 0);
    m02_axi_arlock   : out   std_logic;
    m02_axi_arcache  : out   std_logic_vector(3 downto 0);
    m02_axi_arprot   : out   std_logic_vector(2 downto 0);
    m02_axi_arqos    : out   std_logic_vector(3 downto 0);
    m02_axi_arregion : out   std_logic_vector(3 downto 0);
    m02_axi_arvalid  : out   std_logic;
    m02_axi_arready  : in    std_logic;
    m02_axi_rid      : in    std_logic_vector(3 downto 0);
    m02_axi_rdata    : in    std_logic_vector(63 downto 0);
    m02_axi_rresp    : in    std_logic_vector(1 downto 0);
    m02_axi_rlast    : in    std_logic;
    m02_axi_rvalid   : in    std_logic;
    m02_axi_rready   : out   std_logic;

    -- AXI4 Master Interface 3
    m03_axi_awid     : out   std_logic_vector(3 downto 0);
    m03_axi_awaddr   : out   std_logic_vector(63 downto 0);
    m03_axi_awlen    : out   std_logic_vector(7 downto 0);
    m03_axi_awsize   : out   std_logic_vector(2 downto 0);
    m03_axi_awburst  : out   std_logic_vector(1 downto 0);
    m03_axi_awlock   : out   std_logic;
    m03_axi_awcache  : out   std_logic_vector(3 downto 0);
    m03_axi_awprot   : out   std_logic_vector(2 downto 0);
    m03_axi_awqos    : out   std_logic_vector(3 downto 0);
    m03_axi_awregion : out   std_logic_vector(3 downto 0);
    m03_axi_awvalid  : out   std_logic;
    m03_axi_awready  : in    std_logic;
    m03_axi_wdata    : out   std_logic_vector(63 downto 0);
    m03_axi_wstrb    : out   std_logic_vector(7 downto 0);
    m03_axi_wlast    : out   std_logic;
    m03_axi_wvalid   : out   std_logic;
    m03_axi_wready   : in    std_logic;
    m03_axi_bid      : in    std_logic_vector(3 downto 0);
    m03_axi_bresp    : in    std_logic_vector(1 downto 0);
    m03_axi_bvalid   : in    std_logic;
    m03_axi_bready   : out   std_logic;
    m03_axi_arid     : out   std_logic_vector(3 downto 0);
    m03_axi_araddr   : out   std_logic_vector(63 downto 0);
    m03_axi_arlen    : out   std_logic_vector(7 downto 0);
    m03_axi_arsize   : out   std_logic_vector(2 downto 0);
    m03_axi_arburst  : out   std_logic_vector(1 downto 0);
    m03_axi_arlock   : out   std_logic;
    m03_axi_arcache  : out   std_logic_vector(3 downto 0);
    m03_axi_arprot   : out   std_logic_vector(2 downto 0);
    m03_axi_arqos    : out   std_logic_vector(3 downto 0);
    m03_axi_arregion : out   std_logic_vector(3 downto 0);
    m03_axi_arvalid  : out   std_logic;
    m03_axi_arready  : in    std_logic;
    m03_axi_rid      : in    std_logic_vector(3 downto 0);
    m03_axi_rdata    : in    std_logic_vector(63 downto 0);
    m03_axi_rresp    : in    std_logic_vector(1 downto 0);
    m03_axi_rlast    : in    std_logic;
    m03_axi_rvalid   : in    std_logic;
    m03_axi_rready   : out   std_logic;

    -- AXI4 Master Interface 4
    m04_axi_awid     : out   std_logic_vector(3 downto 0);
    m04_axi_awaddr   : out   std_logic_vector(63 downto 0);
    m04_axi_awlen    : out   std_logic_vector(7 downto 0);
    m04_axi_awsize   : out   std_logic_vector(2 downto 0);
    m04_axi_awburst  : out   std_logic_vector(1 downto 0);
    m04_axi_awlock   : out   std_logic;
    m04_axi_awcache  : out   std_logic_vector(3 downto 0);
    m04_axi_awprot   : out   std_logic_vector(2 downto 0);
    m04_axi_awqos    : out   std_logic_vector(3 downto 0);
    m04_axi_awregion : out   std_logic_vector(3 downto 0);
    m04_axi_awvalid  : out   std_logic;
    m04_axi_awready  : in    std_logic;
    m04_axi_wdata    : out   std_logic_vector(63 downto 0);
    m04_axi_wstrb    : out   std_logic_vector(7 downto 0);
    m04_axi_wlast    : out   std_logic;
    m04_axi_wvalid   : out   std_logic;
    m04_axi_wready   : in    std_logic;
    m04_axi_bid      : in    std_logic_vector(3 downto 0);
    m04_axi_bresp    : in    std_logic_vector(1 downto 0);
    m04_axi_bvalid   : in    std_logic;
    m04_axi_bready   : out   std_logic;
    m04_axi_arid     : out   std_logic_vector(3 downto 0);
    m04_axi_araddr   : out   std_logic_vector(63 downto 0);
    m04_axi_arlen    : out   std_logic_vector(7 downto 0);
    m04_axi_arsize   : out   std_logic_vector(2 downto 0);
    m04_axi_arburst  : out   std_logic_vector(1 downto 0);
    m04_axi_arlock   : out   std_logic;
    m04_axi_arcache  : out   std_logic_vector(3 downto 0);
    m04_axi_arprot   : out   std_logic_vector(2 downto 0);
    m04_axi_arqos    : out   std_logic_vector(3 downto 0);
    m04_axi_arregion : out   std_logic_vector(3 downto 0);
    m04_axi_arvalid  : out   std_logic;
    m04_axi_arready  : in    std_logic;
    m04_axi_rid      : in    std_logic_vector(3 downto 0);
    m04_axi_rdata    : in    std_logic_vector(63 downto 0);
    m04_axi_rresp    : in    std_logic_vector(1 downto 0);
    m04_axi_rlast    : in    std_logic;
    m04_axi_rvalid   : in    std_logic;
    m04_axi_rready   : out   std_logic
  );
end entity peripheral_msi_axi4_vhdl;

-- Map the discrete interface pins to the indexed crossbar ports.

architecture rtl of peripheral_msi_axi4_vhdl is

  -- Priority configuration for the master ports.
  signal mst_priority_s  : axi4_ports_3_t;
  signal slv_addr_base_s : axi4_ports_64_t;
  signal slv_addr_mask_s : axi4_ports_64_t;
  signal mst_awid_s      : axi4_ports_4_t;
  signal mst_awaddr_s    : axi4_ports_64_t;
  signal mst_awlen_s     : axi4_ports_8_t;
  signal mst_awsize_s    : axi4_ports_3_t;
  signal mst_awburst_s   : axi4_ports_2_t;
  signal mst_awlock_s    : std_logic_vector(4 downto 0);
  signal mst_awcache_s   : axi4_ports_4_t;
  signal mst_awprot_s    : axi4_ports_3_t;
  signal mst_awqos_s     : axi4_ports_4_t;
  signal mst_awregion_s  : axi4_ports_4_t;
  signal mst_awvalid_s   : std_logic_vector(4 downto 0);
  signal mst_awready_s   : std_logic_vector(4 downto 0);
  signal mst_wdata_s     : axi4_ports_64_t;
  signal mst_wstrb_s     : axi4_ports_8_t;
  signal mst_wlast_s     : std_logic_vector(4 downto 0);
  signal mst_wvalid_s    : std_logic_vector(4 downto 0);
  signal mst_wready_s    : std_logic_vector(4 downto 0);
  signal mst_bid_s       : axi4_ports_4_t;
  signal mst_bresp_s     : axi4_ports_2_t;
  signal mst_bvalid_s    : std_logic_vector(4 downto 0);
  signal mst_bready_s    : std_logic_vector(4 downto 0);
  signal mst_arid_s      : axi4_ports_4_t;
  signal mst_araddr_s    : axi4_ports_64_t;
  signal mst_arlen_s     : axi4_ports_8_t;
  signal mst_arsize_s    : axi4_ports_3_t;
  signal mst_arburst_s   : axi4_ports_2_t;
  signal mst_arlock_s    : std_logic_vector(4 downto 0);
  signal mst_arcache_s   : axi4_ports_4_t;
  signal mst_arprot_s    : axi4_ports_3_t;
  signal mst_arqos_s     : axi4_ports_4_t;
  signal mst_arregion_s  : axi4_ports_4_t;
  signal mst_arvalid_s   : std_logic_vector(4 downto 0);
  signal mst_arready_s   : std_logic_vector(4 downto 0);
  signal mst_rid_s       : axi4_ports_4_t;
  signal mst_rdata_s     : axi4_ports_64_t;
  signal mst_rresp_s     : axi4_ports_2_t;
  signal mst_rlast_s     : std_logic_vector(4 downto 0);
  signal mst_rvalid_s    : std_logic_vector(4 downto 0);
  signal mst_rready_s    : std_logic_vector(4 downto 0);
  signal slv_awid_s      : axi4_ports_4_t;
  signal slv_awaddr_s    : axi4_ports_64_t;
  signal slv_awlen_s     : axi4_ports_8_t;
  signal slv_awsize_s    : axi4_ports_3_t;
  signal slv_awburst_s   : axi4_ports_2_t;
  signal slv_awlock_s    : std_logic_vector(4 downto 0);
  signal slv_awcache_s   : axi4_ports_4_t;
  signal slv_awprot_s    : axi4_ports_3_t;
  signal slv_awqos_s     : axi4_ports_4_t;
  signal slv_awregion_s  : axi4_ports_4_t;
  signal slv_awvalid_s   : std_logic_vector(4 downto 0);
  signal slv_awready_s   : std_logic_vector(4 downto 0);
  signal slv_wdata_s     : axi4_ports_64_t;
  signal slv_wstrb_s     : axi4_ports_8_t;
  signal slv_wlast_s     : std_logic_vector(4 downto 0);
  signal slv_wvalid_s    : std_logic_vector(4 downto 0);
  signal slv_wready_s    : std_logic_vector(4 downto 0);
  signal slv_bid_s       : axi4_ports_4_t;
  signal slv_bresp_s     : axi4_ports_2_t;
  signal slv_bvalid_s    : std_logic_vector(4 downto 0);
  signal slv_bready_s    : std_logic_vector(4 downto 0);
  signal slv_arid_s      : axi4_ports_4_t;
  signal slv_araddr_s    : axi4_ports_64_t;
  signal slv_arlen_s     : axi4_ports_8_t;
  signal slv_arsize_s    : axi4_ports_3_t;
  signal slv_arburst_s   : axi4_ports_2_t;
  signal slv_arlock_s    : std_logic_vector(4 downto 0);
  signal slv_arcache_s   : axi4_ports_4_t;
  signal slv_arprot_s    : axi4_ports_3_t;
  signal slv_arqos_s     : axi4_ports_4_t;
  signal slv_arregion_s  : axi4_ports_4_t;
  signal slv_arvalid_s   : std_logic_vector(4 downto 0);
  signal slv_arready_s   : std_logic_vector(4 downto 0);
  signal slv_rid_s       : axi4_ports_4_t;
  signal slv_rdata_s     : axi4_ports_64_t;
  signal slv_rresp_s     : axi4_ports_2_t;
  signal slv_rlast_s     : std_logic_vector(4 downto 0);
  signal slv_rvalid_s    : std_logic_vector(4 downto 0);
  signal slv_rready_s    : std_logic_vector(4 downto 0);

begin

  -- Port zero occupies the least significant bits of each packed input.

  gen_config : for i in 0 to 4 generate
    mst_priority_s(i)  <= mst_priority(3 * i + 2 downto 3 * i);
    slv_addr_base_s(i) <= slv_addr_base(64 * i + 63 downto 64 * i);
    slv_addr_mask_s(i) <= slv_addr_mask(64 * i + 63 downto 64 * i);
  end generate gen_config;

  mst_awid_s(0)     <= s00_axi_awid;
  mst_awaddr_s(0)   <= s00_axi_awaddr;
  mst_awlen_s(0)    <= s00_axi_awlen;
  mst_awsize_s(0)   <= s00_axi_awsize;
  mst_awburst_s(0)  <= s00_axi_awburst;
  mst_awlock_s(0)   <= s00_axi_awlock;
  mst_awcache_s(0)  <= s00_axi_awcache;
  mst_awprot_s(0)   <= s00_axi_awprot;
  mst_awqos_s(0)    <= s00_axi_awqos;
  mst_awregion_s(0) <= s00_axi_awregion;
  mst_awvalid_s(0)  <= s00_axi_awvalid;
  s00_axi_awready   <= mst_awready_s(0);
  mst_wdata_s(0)    <= s00_axi_wdata;
  mst_wstrb_s(0)    <= s00_axi_wstrb;
  mst_wlast_s(0)    <= s00_axi_wlast;
  mst_wvalid_s(0)   <= s00_axi_wvalid;
  s00_axi_wready    <= mst_wready_s(0);
  s00_axi_bid       <= mst_bid_s(0);
  s00_axi_bresp     <= mst_bresp_s(0);
  s00_axi_bvalid    <= mst_bvalid_s(0);
  mst_bready_s(0)   <= s00_axi_bready;
  mst_arid_s(0)     <= s00_axi_arid;
  mst_araddr_s(0)   <= s00_axi_araddr;
  mst_arlen_s(0)    <= s00_axi_arlen;
  mst_arsize_s(0)   <= s00_axi_arsize;
  mst_arburst_s(0)  <= s00_axi_arburst;
  mst_arlock_s(0)   <= s00_axi_arlock;
  mst_arcache_s(0)  <= s00_axi_arcache;
  mst_arprot_s(0)   <= s00_axi_arprot;
  mst_arqos_s(0)    <= s00_axi_arqos;
  mst_arregion_s(0) <= s00_axi_arregion;
  mst_arvalid_s(0)  <= s00_axi_arvalid;
  s00_axi_arready   <= mst_arready_s(0);
  s00_axi_rid       <= mst_rid_s(0);
  s00_axi_rdata     <= mst_rdata_s(0);
  s00_axi_rresp     <= mst_rresp_s(0);
  s00_axi_rlast     <= mst_rlast_s(0);
  s00_axi_rvalid    <= mst_rvalid_s(0);
  mst_rready_s(0)   <= s00_axi_rready;

  m00_axi_awid     <= slv_awid_s(0);
  m00_axi_awaddr   <= slv_awaddr_s(0);
  m00_axi_awlen    <= slv_awlen_s(0);
  m00_axi_awsize   <= slv_awsize_s(0);
  m00_axi_awburst  <= slv_awburst_s(0);
  m00_axi_awlock   <= slv_awlock_s(0);
  m00_axi_awcache  <= slv_awcache_s(0);
  m00_axi_awprot   <= slv_awprot_s(0);
  m00_axi_awqos    <= slv_awqos_s(0);
  m00_axi_awregion <= slv_awregion_s(0);
  m00_axi_awvalid  <= slv_awvalid_s(0);
  slv_awready_s(0) <= m00_axi_awready;
  m00_axi_wdata    <= slv_wdata_s(0);
  m00_axi_wstrb    <= slv_wstrb_s(0);
  m00_axi_wlast    <= slv_wlast_s(0);
  m00_axi_wvalid   <= slv_wvalid_s(0);
  slv_wready_s(0)  <= m00_axi_wready;
  slv_bid_s(0)     <= m00_axi_bid;
  slv_bresp_s(0)   <= m00_axi_bresp;
  slv_bvalid_s(0)  <= m00_axi_bvalid;
  m00_axi_bready   <= slv_bready_s(0);
  m00_axi_arid     <= slv_arid_s(0);
  m00_axi_araddr   <= slv_araddr_s(0);
  m00_axi_arlen    <= slv_arlen_s(0);
  m00_axi_arsize   <= slv_arsize_s(0);
  m00_axi_arburst  <= slv_arburst_s(0);
  m00_axi_arlock   <= slv_arlock_s(0);
  m00_axi_arcache  <= slv_arcache_s(0);
  m00_axi_arprot   <= slv_arprot_s(0);
  m00_axi_arqos    <= slv_arqos_s(0);
  m00_axi_arregion <= slv_arregion_s(0);
  m00_axi_arvalid  <= slv_arvalid_s(0);
  slv_arready_s(0) <= m00_axi_arready;
  slv_rid_s(0)     <= m00_axi_rid;
  slv_rdata_s(0)   <= m00_axi_rdata;
  slv_rresp_s(0)   <= m00_axi_rresp;
  slv_rlast_s(0)   <= m00_axi_rlast;
  slv_rvalid_s(0)  <= m00_axi_rvalid;
  m00_axi_rready   <= slv_rready_s(0);

  mst_awid_s(1)     <= s01_axi_awid;
  mst_awaddr_s(1)   <= s01_axi_awaddr;
  mst_awlen_s(1)    <= s01_axi_awlen;
  mst_awsize_s(1)   <= s01_axi_awsize;
  mst_awburst_s(1)  <= s01_axi_awburst;
  mst_awlock_s(1)   <= s01_axi_awlock;
  mst_awcache_s(1)  <= s01_axi_awcache;
  mst_awprot_s(1)   <= s01_axi_awprot;
  mst_awqos_s(1)    <= s01_axi_awqos;
  mst_awregion_s(1) <= s01_axi_awregion;
  mst_awvalid_s(1)  <= s01_axi_awvalid;
  s01_axi_awready   <= mst_awready_s(1);
  mst_wdata_s(1)    <= s01_axi_wdata;
  mst_wstrb_s(1)    <= s01_axi_wstrb;
  mst_wlast_s(1)    <= s01_axi_wlast;
  mst_wvalid_s(1)   <= s01_axi_wvalid;
  s01_axi_wready    <= mst_wready_s(1);
  s01_axi_bid       <= mst_bid_s(1);
  s01_axi_bresp     <= mst_bresp_s(1);
  s01_axi_bvalid    <= mst_bvalid_s(1);
  mst_bready_s(1)   <= s01_axi_bready;
  mst_arid_s(1)     <= s01_axi_arid;
  mst_araddr_s(1)   <= s01_axi_araddr;
  mst_arlen_s(1)    <= s01_axi_arlen;
  mst_arsize_s(1)   <= s01_axi_arsize;
  mst_arburst_s(1)  <= s01_axi_arburst;
  mst_arlock_s(1)   <= s01_axi_arlock;
  mst_arcache_s(1)  <= s01_axi_arcache;
  mst_arprot_s(1)   <= s01_axi_arprot;
  mst_arqos_s(1)    <= s01_axi_arqos;
  mst_arregion_s(1) <= s01_axi_arregion;
  mst_arvalid_s(1)  <= s01_axi_arvalid;
  s01_axi_arready   <= mst_arready_s(1);
  s01_axi_rid       <= mst_rid_s(1);
  s01_axi_rdata     <= mst_rdata_s(1);
  s01_axi_rresp     <= mst_rresp_s(1);
  s01_axi_rlast     <= mst_rlast_s(1);
  s01_axi_rvalid    <= mst_rvalid_s(1);
  mst_rready_s(1)   <= s01_axi_rready;

  m01_axi_awid     <= slv_awid_s(1);
  m01_axi_awaddr   <= slv_awaddr_s(1);
  m01_axi_awlen    <= slv_awlen_s(1);
  m01_axi_awsize   <= slv_awsize_s(1);
  m01_axi_awburst  <= slv_awburst_s(1);
  m01_axi_awlock   <= slv_awlock_s(1);
  m01_axi_awcache  <= slv_awcache_s(1);
  m01_axi_awprot   <= slv_awprot_s(1);
  m01_axi_awqos    <= slv_awqos_s(1);
  m01_axi_awregion <= slv_awregion_s(1);
  m01_axi_awvalid  <= slv_awvalid_s(1);
  slv_awready_s(1) <= m01_axi_awready;
  m01_axi_wdata    <= slv_wdata_s(1);
  m01_axi_wstrb    <= slv_wstrb_s(1);
  m01_axi_wlast    <= slv_wlast_s(1);
  m01_axi_wvalid   <= slv_wvalid_s(1);
  slv_wready_s(1)  <= m01_axi_wready;
  slv_bid_s(1)     <= m01_axi_bid;
  slv_bresp_s(1)   <= m01_axi_bresp;
  slv_bvalid_s(1)  <= m01_axi_bvalid;
  m01_axi_bready   <= slv_bready_s(1);
  m01_axi_arid     <= slv_arid_s(1);
  m01_axi_araddr   <= slv_araddr_s(1);
  m01_axi_arlen    <= slv_arlen_s(1);
  m01_axi_arsize   <= slv_arsize_s(1);
  m01_axi_arburst  <= slv_arburst_s(1);
  m01_axi_arlock   <= slv_arlock_s(1);
  m01_axi_arcache  <= slv_arcache_s(1);
  m01_axi_arprot   <= slv_arprot_s(1);
  m01_axi_arqos    <= slv_arqos_s(1);
  m01_axi_arregion <= slv_arregion_s(1);
  m01_axi_arvalid  <= slv_arvalid_s(1);
  slv_arready_s(1) <= m01_axi_arready;
  slv_rid_s(1)     <= m01_axi_rid;
  slv_rdata_s(1)   <= m01_axi_rdata;
  slv_rresp_s(1)   <= m01_axi_rresp;
  slv_rlast_s(1)   <= m01_axi_rlast;
  slv_rvalid_s(1)  <= m01_axi_rvalid;
  m01_axi_rready   <= slv_rready_s(1);

  mst_awid_s(2)     <= s02_axi_awid;
  mst_awaddr_s(2)   <= s02_axi_awaddr;
  mst_awlen_s(2)    <= s02_axi_awlen;
  mst_awsize_s(2)   <= s02_axi_awsize;
  mst_awburst_s(2)  <= s02_axi_awburst;
  mst_awlock_s(2)   <= s02_axi_awlock;
  mst_awcache_s(2)  <= s02_axi_awcache;
  mst_awprot_s(2)   <= s02_axi_awprot;
  mst_awqos_s(2)    <= s02_axi_awqos;
  mst_awregion_s(2) <= s02_axi_awregion;
  mst_awvalid_s(2)  <= s02_axi_awvalid;
  s02_axi_awready   <= mst_awready_s(2);
  mst_wdata_s(2)    <= s02_axi_wdata;
  mst_wstrb_s(2)    <= s02_axi_wstrb;
  mst_wlast_s(2)    <= s02_axi_wlast;
  mst_wvalid_s(2)   <= s02_axi_wvalid;
  s02_axi_wready    <= mst_wready_s(2);
  s02_axi_bid       <= mst_bid_s(2);
  s02_axi_bresp     <= mst_bresp_s(2);
  s02_axi_bvalid    <= mst_bvalid_s(2);
  mst_bready_s(2)   <= s02_axi_bready;
  mst_arid_s(2)     <= s02_axi_arid;
  mst_araddr_s(2)   <= s02_axi_araddr;
  mst_arlen_s(2)    <= s02_axi_arlen;
  mst_arsize_s(2)   <= s02_axi_arsize;
  mst_arburst_s(2)  <= s02_axi_arburst;
  mst_arlock_s(2)   <= s02_axi_arlock;
  mst_arcache_s(2)  <= s02_axi_arcache;
  mst_arprot_s(2)   <= s02_axi_arprot;
  mst_arqos_s(2)    <= s02_axi_arqos;
  mst_arregion_s(2) <= s02_axi_arregion;
  mst_arvalid_s(2)  <= s02_axi_arvalid;
  s02_axi_arready   <= mst_arready_s(2);
  s02_axi_rid       <= mst_rid_s(2);
  s02_axi_rdata     <= mst_rdata_s(2);
  s02_axi_rresp     <= mst_rresp_s(2);
  s02_axi_rlast     <= mst_rlast_s(2);
  s02_axi_rvalid    <= mst_rvalid_s(2);
  mst_rready_s(2)   <= s02_axi_rready;

  m02_axi_awid     <= slv_awid_s(2);
  m02_axi_awaddr   <= slv_awaddr_s(2);
  m02_axi_awlen    <= slv_awlen_s(2);
  m02_axi_awsize   <= slv_awsize_s(2);
  m02_axi_awburst  <= slv_awburst_s(2);
  m02_axi_awlock   <= slv_awlock_s(2);
  m02_axi_awcache  <= slv_awcache_s(2);
  m02_axi_awprot   <= slv_awprot_s(2);
  m02_axi_awqos    <= slv_awqos_s(2);
  m02_axi_awregion <= slv_awregion_s(2);
  m02_axi_awvalid  <= slv_awvalid_s(2);
  slv_awready_s(2) <= m02_axi_awready;
  m02_axi_wdata    <= slv_wdata_s(2);
  m02_axi_wstrb    <= slv_wstrb_s(2);
  m02_axi_wlast    <= slv_wlast_s(2);
  m02_axi_wvalid   <= slv_wvalid_s(2);
  slv_wready_s(2)  <= m02_axi_wready;
  slv_bid_s(2)     <= m02_axi_bid;
  slv_bresp_s(2)   <= m02_axi_bresp;
  slv_bvalid_s(2)  <= m02_axi_bvalid;
  m02_axi_bready   <= slv_bready_s(2);
  m02_axi_arid     <= slv_arid_s(2);
  m02_axi_araddr   <= slv_araddr_s(2);
  m02_axi_arlen    <= slv_arlen_s(2);
  m02_axi_arsize   <= slv_arsize_s(2);
  m02_axi_arburst  <= slv_arburst_s(2);
  m02_axi_arlock   <= slv_arlock_s(2);
  m02_axi_arcache  <= slv_arcache_s(2);
  m02_axi_arprot   <= slv_arprot_s(2);
  m02_axi_arqos    <= slv_arqos_s(2);
  m02_axi_arregion <= slv_arregion_s(2);
  m02_axi_arvalid  <= slv_arvalid_s(2);
  slv_arready_s(2) <= m02_axi_arready;
  slv_rid_s(2)     <= m02_axi_rid;
  slv_rdata_s(2)   <= m02_axi_rdata;
  slv_rresp_s(2)   <= m02_axi_rresp;
  slv_rlast_s(2)   <= m02_axi_rlast;
  slv_rvalid_s(2)  <= m02_axi_rvalid;
  m02_axi_rready   <= slv_rready_s(2);

  mst_awid_s(3)     <= s03_axi_awid;
  mst_awaddr_s(3)   <= s03_axi_awaddr;
  mst_awlen_s(3)    <= s03_axi_awlen;
  mst_awsize_s(3)   <= s03_axi_awsize;
  mst_awburst_s(3)  <= s03_axi_awburst;
  mst_awlock_s(3)   <= s03_axi_awlock;
  mst_awcache_s(3)  <= s03_axi_awcache;
  mst_awprot_s(3)   <= s03_axi_awprot;
  mst_awqos_s(3)    <= s03_axi_awqos;
  mst_awregion_s(3) <= s03_axi_awregion;
  mst_awvalid_s(3)  <= s03_axi_awvalid;
  s03_axi_awready   <= mst_awready_s(3);
  mst_wdata_s(3)    <= s03_axi_wdata;
  mst_wstrb_s(3)    <= s03_axi_wstrb;
  mst_wlast_s(3)    <= s03_axi_wlast;
  mst_wvalid_s(3)   <= s03_axi_wvalid;
  s03_axi_wready    <= mst_wready_s(3);
  s03_axi_bid       <= mst_bid_s(3);
  s03_axi_bresp     <= mst_bresp_s(3);
  s03_axi_bvalid    <= mst_bvalid_s(3);
  mst_bready_s(3)   <= s03_axi_bready;
  mst_arid_s(3)     <= s03_axi_arid;
  mst_araddr_s(3)   <= s03_axi_araddr;
  mst_arlen_s(3)    <= s03_axi_arlen;
  mst_arsize_s(3)   <= s03_axi_arsize;
  mst_arburst_s(3)  <= s03_axi_arburst;
  mst_arlock_s(3)   <= s03_axi_arlock;
  mst_arcache_s(3)  <= s03_axi_arcache;
  mst_arprot_s(3)   <= s03_axi_arprot;
  mst_arqos_s(3)    <= s03_axi_arqos;
  mst_arregion_s(3) <= s03_axi_arregion;
  mst_arvalid_s(3)  <= s03_axi_arvalid;
  s03_axi_arready   <= mst_arready_s(3);
  s03_axi_rid       <= mst_rid_s(3);
  s03_axi_rdata     <= mst_rdata_s(3);
  s03_axi_rresp     <= mst_rresp_s(3);
  s03_axi_rlast     <= mst_rlast_s(3);
  s03_axi_rvalid    <= mst_rvalid_s(3);
  mst_rready_s(3)   <= s03_axi_rready;

  m03_axi_awid     <= slv_awid_s(3);
  m03_axi_awaddr   <= slv_awaddr_s(3);
  m03_axi_awlen    <= slv_awlen_s(3);
  m03_axi_awsize   <= slv_awsize_s(3);
  m03_axi_awburst  <= slv_awburst_s(3);
  m03_axi_awlock   <= slv_awlock_s(3);
  m03_axi_awcache  <= slv_awcache_s(3);
  m03_axi_awprot   <= slv_awprot_s(3);
  m03_axi_awqos    <= slv_awqos_s(3);
  m03_axi_awregion <= slv_awregion_s(3);
  m03_axi_awvalid  <= slv_awvalid_s(3);
  slv_awready_s(3) <= m03_axi_awready;
  m03_axi_wdata    <= slv_wdata_s(3);
  m03_axi_wstrb    <= slv_wstrb_s(3);
  m03_axi_wlast    <= slv_wlast_s(3);
  m03_axi_wvalid   <= slv_wvalid_s(3);
  slv_wready_s(3)  <= m03_axi_wready;
  slv_bid_s(3)     <= m03_axi_bid;
  slv_bresp_s(3)   <= m03_axi_bresp;
  slv_bvalid_s(3)  <= m03_axi_bvalid;
  m03_axi_bready   <= slv_bready_s(3);
  m03_axi_arid     <= slv_arid_s(3);
  m03_axi_araddr   <= slv_araddr_s(3);
  m03_axi_arlen    <= slv_arlen_s(3);
  m03_axi_arsize   <= slv_arsize_s(3);
  m03_axi_arburst  <= slv_arburst_s(3);
  m03_axi_arlock   <= slv_arlock_s(3);
  m03_axi_arcache  <= slv_arcache_s(3);
  m03_axi_arprot   <= slv_arprot_s(3);
  m03_axi_arqos    <= slv_arqos_s(3);
  m03_axi_arregion <= slv_arregion_s(3);
  m03_axi_arvalid  <= slv_arvalid_s(3);
  slv_arready_s(3) <= m03_axi_arready;
  slv_rid_s(3)     <= m03_axi_rid;
  slv_rdata_s(3)   <= m03_axi_rdata;
  slv_rresp_s(3)   <= m03_axi_rresp;
  slv_rlast_s(3)   <= m03_axi_rlast;
  slv_rvalid_s(3)  <= m03_axi_rvalid;
  m03_axi_rready   <= slv_rready_s(3);

  mst_awid_s(4)     <= s04_axi_awid;
  mst_awaddr_s(4)   <= s04_axi_awaddr;
  mst_awlen_s(4)    <= s04_axi_awlen;
  mst_awsize_s(4)   <= s04_axi_awsize;
  mst_awburst_s(4)  <= s04_axi_awburst;
  mst_awlock_s(4)   <= s04_axi_awlock;
  mst_awcache_s(4)  <= s04_axi_awcache;
  mst_awprot_s(4)   <= s04_axi_awprot;
  mst_awqos_s(4)    <= s04_axi_awqos;
  mst_awregion_s(4) <= s04_axi_awregion;
  mst_awvalid_s(4)  <= s04_axi_awvalid;
  s04_axi_awready   <= mst_awready_s(4);
  mst_wdata_s(4)    <= s04_axi_wdata;
  mst_wstrb_s(4)    <= s04_axi_wstrb;
  mst_wlast_s(4)    <= s04_axi_wlast;
  mst_wvalid_s(4)   <= s04_axi_wvalid;
  s04_axi_wready    <= mst_wready_s(4);
  s04_axi_bid       <= mst_bid_s(4);
  s04_axi_bresp     <= mst_bresp_s(4);
  s04_axi_bvalid    <= mst_bvalid_s(4);
  mst_bready_s(4)   <= s04_axi_bready;
  mst_arid_s(4)     <= s04_axi_arid;
  mst_araddr_s(4)   <= s04_axi_araddr;
  mst_arlen_s(4)    <= s04_axi_arlen;
  mst_arsize_s(4)   <= s04_axi_arsize;
  mst_arburst_s(4)  <= s04_axi_arburst;
  mst_arlock_s(4)   <= s04_axi_arlock;
  mst_arcache_s(4)  <= s04_axi_arcache;
  mst_arprot_s(4)   <= s04_axi_arprot;
  mst_arqos_s(4)    <= s04_axi_arqos;
  mst_arregion_s(4) <= s04_axi_arregion;
  mst_arvalid_s(4)  <= s04_axi_arvalid;
  s04_axi_arready   <= mst_arready_s(4);
  s04_axi_rid       <= mst_rid_s(4);
  s04_axi_rdata     <= mst_rdata_s(4);
  s04_axi_rresp     <= mst_rresp_s(4);
  s04_axi_rlast     <= mst_rlast_s(4);
  s04_axi_rvalid    <= mst_rvalid_s(4);
  mst_rready_s(4)   <= s04_axi_rready;

  m04_axi_awid     <= slv_awid_s(4);
  m04_axi_awaddr   <= slv_awaddr_s(4);
  m04_axi_awlen    <= slv_awlen_s(4);
  m04_axi_awsize   <= slv_awsize_s(4);
  m04_axi_awburst  <= slv_awburst_s(4);
  m04_axi_awlock   <= slv_awlock_s(4);
  m04_axi_awcache  <= slv_awcache_s(4);
  m04_axi_awprot   <= slv_awprot_s(4);
  m04_axi_awqos    <= slv_awqos_s(4);
  m04_axi_awregion <= slv_awregion_s(4);
  m04_axi_awvalid  <= slv_awvalid_s(4);
  slv_awready_s(4) <= m04_axi_awready;
  m04_axi_wdata    <= slv_wdata_s(4);
  m04_axi_wstrb    <= slv_wstrb_s(4);
  m04_axi_wlast    <= slv_wlast_s(4);
  m04_axi_wvalid   <= slv_wvalid_s(4);
  slv_wready_s(4)  <= m04_axi_wready;
  slv_bid_s(4)     <= m04_axi_bid;
  slv_bresp_s(4)   <= m04_axi_bresp;
  slv_bvalid_s(4)  <= m04_axi_bvalid;
  m04_axi_bready   <= slv_bready_s(4);
  m04_axi_arid     <= slv_arid_s(4);
  m04_axi_araddr   <= slv_araddr_s(4);
  m04_axi_arlen    <= slv_arlen_s(4);
  m04_axi_arsize   <= slv_arsize_s(4);
  m04_axi_arburst  <= slv_arburst_s(4);
  m04_axi_arlock   <= slv_arlock_s(4);
  m04_axi_arcache  <= slv_arcache_s(4);
  m04_axi_arprot   <= slv_arprot_s(4);
  m04_axi_arqos    <= slv_arqos_s(4);
  m04_axi_arregion <= slv_arregion_s(4);
  m04_axi_arvalid  <= slv_arvalid_s(4);
  slv_arready_s(4) <= m04_axi_arready;
  slv_rid_s(4)     <= m04_axi_rid;
  slv_rdata_s(4)   <= m04_axi_rdata;
  slv_rresp_s(4)   <= m04_axi_rresp;
  slv_rlast_s(4)   <= m04_axi_rlast;
  slv_rvalid_s(4)  <= m04_axi_rvalid;
  m04_axi_rready   <= slv_rready_s(4);

  -- Connect the AXI4 interfaces to the MSI core.
  u_msi_axi4 : entity work.peripheral_msi_interface_axi4
    port map (
      aclk          => aclk,
      areset_n      => aresetn,
      mst_priority  => mst_priority_s,
      slv_addr_base => slv_addr_base_s,
      slv_addr_mask => slv_addr_mask_s,
      mst_awid      => mst_awid_s,
      mst_awaddr    => mst_awaddr_s,
      mst_awlen     => mst_awlen_s,
      mst_awsize    => mst_awsize_s,
      mst_awburst   => mst_awburst_s,
      mst_awlock    => mst_awlock_s,
      mst_awcache   => mst_awcache_s,
      mst_awprot    => mst_awprot_s,
      mst_awqos     => mst_awqos_s,
      mst_awregion  => mst_awregion_s,
      mst_awvalid   => mst_awvalid_s,
      mst_awready   => mst_awready_s,
      mst_wdata     => mst_wdata_s,
      mst_wstrb     => mst_wstrb_s,
      mst_wlast     => mst_wlast_s,
      mst_wvalid    => mst_wvalid_s,
      mst_wready    => mst_wready_s,
      mst_bid       => mst_bid_s,
      mst_bresp     => mst_bresp_s,
      mst_bvalid    => mst_bvalid_s,
      mst_bready    => mst_bready_s,
      mst_arid      => mst_arid_s,
      mst_araddr    => mst_araddr_s,
      mst_arlen     => mst_arlen_s,
      mst_arsize    => mst_arsize_s,
      mst_arburst   => mst_arburst_s,
      mst_arlock    => mst_arlock_s,
      mst_arcache   => mst_arcache_s,
      mst_arprot    => mst_arprot_s,
      mst_arqos     => mst_arqos_s,
      mst_arregion  => mst_arregion_s,
      mst_arvalid   => mst_arvalid_s,
      mst_arready   => mst_arready_s,
      mst_rid       => mst_rid_s,
      mst_rdata     => mst_rdata_s,
      mst_rresp     => mst_rresp_s,
      mst_rlast     => mst_rlast_s,
      mst_rvalid    => mst_rvalid_s,
      mst_rready    => mst_rready_s,
      slv_awid      => slv_awid_s,
      slv_awaddr    => slv_awaddr_s,
      slv_awlen     => slv_awlen_s,
      slv_awsize    => slv_awsize_s,
      slv_awburst   => slv_awburst_s,
      slv_awlock    => slv_awlock_s,
      slv_awcache   => slv_awcache_s,
      slv_awprot    => slv_awprot_s,
      slv_awqos     => slv_awqos_s,
      slv_awregion  => slv_awregion_s,
      slv_awvalid   => slv_awvalid_s,
      slv_awready   => slv_awready_s,
      slv_wdata     => slv_wdata_s,
      slv_wstrb     => slv_wstrb_s,
      slv_wlast     => slv_wlast_s,
      slv_wvalid    => slv_wvalid_s,
      slv_wready    => slv_wready_s,
      slv_bid       => slv_bid_s,
      slv_bresp     => slv_bresp_s,
      slv_bvalid    => slv_bvalid_s,
      slv_bready    => slv_bready_s,
      slv_arid      => slv_arid_s,
      slv_araddr    => slv_araddr_s,
      slv_arlen     => slv_arlen_s,
      slv_arsize    => slv_arsize_s,
      slv_arburst   => slv_arburst_s,
      slv_arlock    => slv_arlock_s,
      slv_arcache   => slv_arcache_s,
      slv_arprot    => slv_arprot_s,
      slv_arqos     => slv_arqos_s,
      slv_arregion  => slv_arregion_s,
      slv_arvalid   => slv_arvalid_s,
      slv_arready   => slv_arready_s,
      slv_rid       => slv_rid_s,
      slv_rdata     => slv_rdata_s,
      slv_rresp     => slv_rresp_s,
      slv_rlast     => slv_rlast_s,
      slv_rvalid    => slv_rvalid_s,
      slv_rready    => slv_rready_s
    );

end architecture rtl;
