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
--              Wishbone Bus Interface                                        --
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

entity peripheral_msi_wb_vhdl is
  port (
    -- Common and peripheral signals
    wb_rst_i                  : in  std_logic;
    wb_clk_i                  : in  std_logic;
    mst_priority              : in  std_logic_vector(14 downto 0);
    slv_addr_mask             : in  std_logic_vector(159 downto 0);
    slv_addr_base             : in  std_logic_vector(159 downto 0);

    -- Wishbone master interface 0
    m00_wb_adr                : out std_logic_vector(31 downto 0);
    m00_wb_dat_mosi           : out std_logic_vector(31 downto 0);
    m00_wb_dat_miso           : in  std_logic_vector(31 downto 0);
    m00_wb_sel                : out std_logic_vector(3 downto 0);
    m00_wb_we                 : out std_logic;
    m00_wb_cyc                : out std_logic;
    m00_wb_stb                : out std_logic;
    m00_wb_cti                : out std_logic_vector(2 downto 0);
    m00_wb_bte                : out std_logic_vector(1 downto 0);
    m00_wb_ack                : in  std_logic;
    m00_wb_err                : in  std_logic;
    m00_wb_rty                : in  std_logic;

    -- Wishbone master interface 1
    m01_wb_adr                : out std_logic_vector(31 downto 0);
    m01_wb_dat_mosi           : out std_logic_vector(31 downto 0);
    m01_wb_dat_miso           : in  std_logic_vector(31 downto 0);
    m01_wb_sel                : out std_logic_vector(3 downto 0);
    m01_wb_we                 : out std_logic;
    m01_wb_cyc                : out std_logic;
    m01_wb_stb                : out std_logic;
    m01_wb_cti                : out std_logic_vector(2 downto 0);
    m01_wb_bte                : out std_logic_vector(1 downto 0);
    m01_wb_ack                : in  std_logic;
    m01_wb_err                : in  std_logic;
    m01_wb_rty                : in  std_logic;

    -- Wishbone master interface 2
    m02_wb_adr                : out std_logic_vector(31 downto 0);
    m02_wb_dat_mosi           : out std_logic_vector(31 downto 0);
    m02_wb_dat_miso           : in  std_logic_vector(31 downto 0);
    m02_wb_sel                : out std_logic_vector(3 downto 0);
    m02_wb_we                 : out std_logic;
    m02_wb_cyc                : out std_logic;
    m02_wb_stb                : out std_logic;
    m02_wb_cti                : out std_logic_vector(2 downto 0);
    m02_wb_bte                : out std_logic_vector(1 downto 0);
    m02_wb_ack                : in  std_logic;
    m02_wb_err                : in  std_logic;
    m02_wb_rty                : in  std_logic;

    -- Wishbone master interface 3
    m03_wb_adr                : out std_logic_vector(31 downto 0);
    m03_wb_dat_mosi           : out std_logic_vector(31 downto 0);
    m03_wb_dat_miso           : in  std_logic_vector(31 downto 0);
    m03_wb_sel                : out std_logic_vector(3 downto 0);
    m03_wb_we                 : out std_logic;
    m03_wb_cyc                : out std_logic;
    m03_wb_stb                : out std_logic;
    m03_wb_cti                : out std_logic_vector(2 downto 0);
    m03_wb_bte                : out std_logic_vector(1 downto 0);
    m03_wb_ack                : in  std_logic;
    m03_wb_err                : in  std_logic;
    m03_wb_rty                : in  std_logic;

    -- Wishbone master interface 4
    m04_wb_adr                : out std_logic_vector(31 downto 0);
    m04_wb_dat_mosi           : out std_logic_vector(31 downto 0);
    m04_wb_dat_miso           : in  std_logic_vector(31 downto 0);
    m04_wb_sel                : out std_logic_vector(3 downto 0);
    m04_wb_we                 : out std_logic;
    m04_wb_cyc                : out std_logic;
    m04_wb_stb                : out std_logic;
    m04_wb_cti                : out std_logic_vector(2 downto 0);
    m04_wb_bte                : out std_logic_vector(1 downto 0);
    m04_wb_ack                : in  std_logic;
    m04_wb_err                : in  std_logic;
    m04_wb_rty                : in  std_logic;

    -- Wishbone slave interface 0
    s00_wb_adr                : in  std_logic_vector(31 downto 0);
    s00_wb_dat_mosi           : in  std_logic_vector(31 downto 0);
    s00_wb_dat_miso           : out std_logic_vector(31 downto 0);
    s00_wb_sel                : in  std_logic_vector(3 downto 0);
    s00_wb_we                 : in  std_logic;
    s00_wb_cyc                : in  std_logic;
    s00_wb_stb                : in  std_logic;
    s00_wb_cti                : in  std_logic_vector(2 downto 0);
    s00_wb_bte                : in  std_logic_vector(1 downto 0);
    s00_wb_ack                : out std_logic;
    s00_wb_err                : out std_logic;
    s00_wb_rty                : out std_logic;

    -- Wishbone slave interface 1
    s01_wb_adr                : in  std_logic_vector(31 downto 0);
    s01_wb_dat_mosi           : in  std_logic_vector(31 downto 0);
    s01_wb_dat_miso           : out std_logic_vector(31 downto 0);
    s01_wb_sel                : in  std_logic_vector(3 downto 0);
    s01_wb_we                 : in  std_logic;
    s01_wb_cyc                : in  std_logic;
    s01_wb_stb                : in  std_logic;
    s01_wb_cti                : in  std_logic_vector(2 downto 0);
    s01_wb_bte                : in  std_logic_vector(1 downto 0);
    s01_wb_ack                : out std_logic;
    s01_wb_err                : out std_logic;
    s01_wb_rty                : out std_logic;

    -- Wishbone slave interface 2
    s02_wb_adr                : in  std_logic_vector(31 downto 0);
    s02_wb_dat_mosi           : in  std_logic_vector(31 downto 0);
    s02_wb_dat_miso           : out std_logic_vector(31 downto 0);
    s02_wb_sel                : in  std_logic_vector(3 downto 0);
    s02_wb_we                 : in  std_logic;
    s02_wb_cyc                : in  std_logic;
    s02_wb_stb                : in  std_logic;
    s02_wb_cti                : in  std_logic_vector(2 downto 0);
    s02_wb_bte                : in  std_logic_vector(1 downto 0);
    s02_wb_ack                : out std_logic;
    s02_wb_err                : out std_logic;
    s02_wb_rty                : out std_logic;

    -- Wishbone slave interface 3
    s03_wb_adr                : in  std_logic_vector(31 downto 0);
    s03_wb_dat_mosi           : in  std_logic_vector(31 downto 0);
    s03_wb_dat_miso           : out std_logic_vector(31 downto 0);
    s03_wb_sel                : in  std_logic_vector(3 downto 0);
    s03_wb_we                 : in  std_logic;
    s03_wb_cyc                : in  std_logic;
    s03_wb_stb                : in  std_logic;
    s03_wb_cti                : in  std_logic_vector(2 downto 0);
    s03_wb_bte                : in  std_logic_vector(1 downto 0);
    s03_wb_ack                : out std_logic;
    s03_wb_err                : out std_logic;
    s03_wb_rty                : out std_logic;

    -- Wishbone slave interface 4
    s04_wb_adr                : in  std_logic_vector(31 downto 0);
    s04_wb_dat_mosi           : in  std_logic_vector(31 downto 0);
    s04_wb_dat_miso           : out std_logic_vector(31 downto 0);
    s04_wb_sel                : in  std_logic_vector(3 downto 0);
    s04_wb_we                 : in  std_logic;
    s04_wb_cyc                : in  std_logic;
    s04_wb_stb                : in  std_logic;
    s04_wb_cti                : in  std_logic_vector(2 downto 0);
    s04_wb_bte                : in  std_logic_vector(1 downto 0);
    s04_wb_ack                : out std_logic;
    s04_wb_err                : out std_logic;
    s04_wb_rty                : out std_logic
  );
end entity peripheral_msi_wb_vhdl;

architecture rtl of peripheral_msi_wb_vhdl is
  signal mst_priority_s : std_logic_matrix(4 downto 0)(2 downto 0);
  signal slv_addr_mask_s : std_logic_matrix(4 downto 0)(31 downto 0);
  signal slv_addr_base_s : std_logic_matrix(4 downto 0)(31 downto 0);
begin

  gen_ctrl : for i in 0 to 4 generate
    mst_priority_s(i) <= mst_priority(3*i+2 downto 3*i);
    slv_addr_mask_s(i) <= slv_addr_mask(32*i+31 downto 32*i);
    slv_addr_base_s(i) <= slv_addr_base(32*i+31 downto 32*i);
  end generate;

  u_peripheral : entity work.peripheral_msi_interface_wb
    port map (
      wb_rst_i                  => wb_rst_i,
      wb_clk_i                  => wb_clk_i,
      mst_priority              => mst_priority_s,
      mst_adr_i(0)              => s00_wb_adr,
      mst_adr_i(1)              => s01_wb_adr,
      mst_adr_i(2)              => s02_wb_adr,
      mst_adr_i(3)              => s03_wb_adr,
      mst_adr_i(4)              => s04_wb_adr,
      mst_dat_i(0)              => s00_wb_dat_mosi,
      mst_dat_i(1)              => s01_wb_dat_mosi,
      mst_dat_i(2)              => s02_wb_dat_mosi,
      mst_dat_i(3)              => s03_wb_dat_mosi,
      mst_dat_i(4)              => s04_wb_dat_mosi,
      mst_dat_o(0)              => s00_wb_dat_miso,
      mst_dat_o(1)              => s01_wb_dat_miso,
      mst_dat_o(2)              => s02_wb_dat_miso,
      mst_dat_o(3)              => s03_wb_dat_miso,
      mst_dat_o(4)              => s04_wb_dat_miso,
      mst_sel_i(0)              => s00_wb_sel,
      mst_sel_i(1)              => s01_wb_sel,
      mst_sel_i(2)              => s02_wb_sel,
      mst_sel_i(3)              => s03_wb_sel,
      mst_sel_i(4)              => s04_wb_sel,
      mst_we_i(0)               => s00_wb_we,
      mst_we_i(1)               => s01_wb_we,
      mst_we_i(2)               => s02_wb_we,
      mst_we_i(3)               => s03_wb_we,
      mst_we_i(4)               => s04_wb_we,
      mst_cyc_i(0)              => s00_wb_cyc,
      mst_cyc_i(1)              => s01_wb_cyc,
      mst_cyc_i(2)              => s02_wb_cyc,
      mst_cyc_i(3)              => s03_wb_cyc,
      mst_cyc_i(4)              => s04_wb_cyc,
      mst_stb_i(0)              => s00_wb_stb,
      mst_stb_i(1)              => s01_wb_stb,
      mst_stb_i(2)              => s02_wb_stb,
      mst_stb_i(3)              => s03_wb_stb,
      mst_stb_i(4)              => s04_wb_stb,
      mst_cti_i(0)              => s00_wb_cti,
      mst_cti_i(1)              => s01_wb_cti,
      mst_cti_i(2)              => s02_wb_cti,
      mst_cti_i(3)              => s03_wb_cti,
      mst_cti_i(4)              => s04_wb_cti,
      mst_bte_i(0)              => s00_wb_bte,
      mst_bte_i(1)              => s01_wb_bte,
      mst_bte_i(2)              => s02_wb_bte,
      mst_bte_i(3)              => s03_wb_bte,
      mst_bte_i(4)              => s04_wb_bte,
      mst_ack_o(0)              => s00_wb_ack,
      mst_ack_o(1)              => s01_wb_ack,
      mst_ack_o(2)              => s02_wb_ack,
      mst_ack_o(3)              => s03_wb_ack,
      mst_ack_o(4)              => s04_wb_ack,
      mst_err_o(0)              => s00_wb_err,
      mst_err_o(1)              => s01_wb_err,
      mst_err_o(2)              => s02_wb_err,
      mst_err_o(3)              => s03_wb_err,
      mst_err_o(4)              => s04_wb_err,
      mst_rty_o(0)              => s00_wb_rty,
      mst_rty_o(1)              => s01_wb_rty,
      mst_rty_o(2)              => s02_wb_rty,
      mst_rty_o(3)              => s03_wb_rty,
      mst_rty_o(4)              => s04_wb_rty,
      slv_addr_mask             => slv_addr_mask_s,
      slv_addr_base             => slv_addr_base_s,
      slv_adr_o(0)              => m00_wb_adr,
      slv_adr_o(1)              => m01_wb_adr,
      slv_adr_o(2)              => m02_wb_adr,
      slv_adr_o(3)              => m03_wb_adr,
      slv_adr_o(4)              => m04_wb_adr,
      slv_dat_o(0)              => m00_wb_dat_mosi,
      slv_dat_o(1)              => m01_wb_dat_mosi,
      slv_dat_o(2)              => m02_wb_dat_mosi,
      slv_dat_o(3)              => m03_wb_dat_mosi,
      slv_dat_o(4)              => m04_wb_dat_mosi,
      slv_dat_i(0)              => m00_wb_dat_miso,
      slv_dat_i(1)              => m01_wb_dat_miso,
      slv_dat_i(2)              => m02_wb_dat_miso,
      slv_dat_i(3)              => m03_wb_dat_miso,
      slv_dat_i(4)              => m04_wb_dat_miso,
      slv_sel_o(0)              => m00_wb_sel,
      slv_sel_o(1)              => m01_wb_sel,
      slv_sel_o(2)              => m02_wb_sel,
      slv_sel_o(3)              => m03_wb_sel,
      slv_sel_o(4)              => m04_wb_sel,
      slv_we_o(0)               => m00_wb_we,
      slv_we_o(1)               => m01_wb_we,
      slv_we_o(2)               => m02_wb_we,
      slv_we_o(3)               => m03_wb_we,
      slv_we_o(4)               => m04_wb_we,
      slv_cyc_o(0)              => m00_wb_cyc,
      slv_cyc_o(1)              => m01_wb_cyc,
      slv_cyc_o(2)              => m02_wb_cyc,
      slv_cyc_o(3)              => m03_wb_cyc,
      slv_cyc_o(4)              => m04_wb_cyc,
      slv_stb_o(0)              => m00_wb_stb,
      slv_stb_o(1)              => m01_wb_stb,
      slv_stb_o(2)              => m02_wb_stb,
      slv_stb_o(3)              => m03_wb_stb,
      slv_stb_o(4)              => m04_wb_stb,
      slv_cti_o(0)              => m00_wb_cti,
      slv_cti_o(1)              => m01_wb_cti,
      slv_cti_o(2)              => m02_wb_cti,
      slv_cti_o(3)              => m03_wb_cti,
      slv_cti_o(4)              => m04_wb_cti,
      slv_bte_o(0)              => m00_wb_bte,
      slv_bte_o(1)              => m01_wb_bte,
      slv_bte_o(2)              => m02_wb_bte,
      slv_bte_o(3)              => m03_wb_bte,
      slv_bte_o(4)              => m04_wb_bte,
      slv_ack_i(0)              => m00_wb_ack,
      slv_ack_i(1)              => m01_wb_ack,
      slv_ack_i(2)              => m02_wb_ack,
      slv_ack_i(3)              => m03_wb_ack,
      slv_ack_i(4)              => m04_wb_ack,
      slv_err_i(0)              => m00_wb_err,
      slv_err_i(1)              => m01_wb_err,
      slv_err_i(2)              => m02_wb_err,
      slv_err_i(3)              => m03_wb_err,
      slv_err_i(4)              => m04_wb_err,
      slv_rty_i(0)              => m00_wb_rty,
      slv_rty_i(1)              => m01_wb_rty,
      slv_rty_i(2)              => m02_wb_rty,
      slv_rty_i(3)              => m03_wb_rty,
      slv_rty_i(4)              => m04_wb_rty
    );

end architecture rtl;
