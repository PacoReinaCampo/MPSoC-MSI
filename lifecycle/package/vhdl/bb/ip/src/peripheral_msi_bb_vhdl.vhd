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
--              BB Bus Interface                                              --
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

entity peripheral_msi_bb_vhdl is
  port (
    -- Common and peripheral signals
    puc_rst                   : in  std_logic;
    mclk                      : in  std_logic;
    mst_priority              : in  std_logic_vector(14 downto 0);
    slv_addr_mask             : in  std_logic_vector(69 downto 0);
    slv_addr_base             : in  std_logic_vector(69 downto 0);

    -- BB master interface 0
    m00_bb_addr               : out std_logic_vector(13 downto 0);
    m00_bb_en                 : out std_logic;
    m00_bb_we                 : out std_logic_vector(1 downto 0);
    m00_bb_din                : out std_logic_vector(15 downto 0);
    m00_bb_dout               : in  std_logic_vector(15 downto 0);

    -- BB master interface 1
    m01_bb_addr               : out std_logic_vector(13 downto 0);
    m01_bb_en                 : out std_logic;
    m01_bb_we                 : out std_logic_vector(1 downto 0);
    m01_bb_din                : out std_logic_vector(15 downto 0);
    m01_bb_dout               : in  std_logic_vector(15 downto 0);

    -- BB master interface 2
    m02_bb_addr               : out std_logic_vector(13 downto 0);
    m02_bb_en                 : out std_logic;
    m02_bb_we                 : out std_logic_vector(1 downto 0);
    m02_bb_din                : out std_logic_vector(15 downto 0);
    m02_bb_dout               : in  std_logic_vector(15 downto 0);

    -- BB master interface 3
    m03_bb_addr               : out std_logic_vector(13 downto 0);
    m03_bb_en                 : out std_logic;
    m03_bb_we                 : out std_logic_vector(1 downto 0);
    m03_bb_din                : out std_logic_vector(15 downto 0);
    m03_bb_dout               : in  std_logic_vector(15 downto 0);

    -- BB master interface 4
    m04_bb_addr               : out std_logic_vector(13 downto 0);
    m04_bb_en                 : out std_logic;
    m04_bb_we                 : out std_logic_vector(1 downto 0);
    m04_bb_din                : out std_logic_vector(15 downto 0);
    m04_bb_dout               : in  std_logic_vector(15 downto 0);

    -- BB slave interface 0
    s00_bb_addr               : in  std_logic_vector(13 downto 0);
    s00_bb_en                 : in  std_logic;
    s00_bb_we                 : in  std_logic_vector(1 downto 0);
    s00_bb_din                : in  std_logic_vector(15 downto 0);
    s00_bb_dout               : out std_logic_vector(15 downto 0);

    -- BB slave interface 1
    s01_bb_addr               : in  std_logic_vector(13 downto 0);
    s01_bb_en                 : in  std_logic;
    s01_bb_we                 : in  std_logic_vector(1 downto 0);
    s01_bb_din                : in  std_logic_vector(15 downto 0);
    s01_bb_dout               : out std_logic_vector(15 downto 0);

    -- BB slave interface 2
    s02_bb_addr               : in  std_logic_vector(13 downto 0);
    s02_bb_en                 : in  std_logic;
    s02_bb_we                 : in  std_logic_vector(1 downto 0);
    s02_bb_din                : in  std_logic_vector(15 downto 0);
    s02_bb_dout               : out std_logic_vector(15 downto 0);

    -- BB slave interface 3
    s03_bb_addr               : in  std_logic_vector(13 downto 0);
    s03_bb_en                 : in  std_logic;
    s03_bb_we                 : in  std_logic_vector(1 downto 0);
    s03_bb_din                : in  std_logic_vector(15 downto 0);
    s03_bb_dout               : out std_logic_vector(15 downto 0);

    -- BB slave interface 4
    s04_bb_addr               : in  std_logic_vector(13 downto 0);
    s04_bb_en                 : in  std_logic;
    s04_bb_we                 : in  std_logic_vector(1 downto 0);
    s04_bb_din                : in  std_logic_vector(15 downto 0);
    s04_bb_dout               : out std_logic_vector(15 downto 0)
  );
end entity peripheral_msi_bb_vhdl;

architecture rtl of peripheral_msi_bb_vhdl is
  signal mst_priority_s : std_logic_matrix(4 downto 0)(2 downto 0);
  signal slv_addr_mask_s : std_logic_matrix(4 downto 0)(13 downto 0);
  signal slv_addr_base_s : std_logic_matrix(4 downto 0)(13 downto 0);
begin

  gen_ctrl : for i in 0 to 4 generate
    mst_priority_s(i) <= mst_priority(3*i+2 downto 3*i);
    slv_addr_mask_s(i) <= slv_addr_mask(14*i+13 downto 14*i);
    slv_addr_base_s(i) <= slv_addr_base(14*i+13 downto 14*i);
  end generate;

  u_peripheral : entity work.peripheral_msi_interface_bb
    port map (
      puc_rst                   => puc_rst,
      mclk                      => mclk,
      mst_priority              => mst_priority_s,
      mst_per_addr(0)           => s00_bb_addr,
      mst_per_addr(1)           => s01_bb_addr,
      mst_per_addr(2)           => s02_bb_addr,
      mst_per_addr(3)           => s03_bb_addr,
      mst_per_addr(4)           => s04_bb_addr,
      mst_per_en(0)             => s00_bb_en,
      mst_per_en(1)             => s01_bb_en,
      mst_per_en(2)             => s02_bb_en,
      mst_per_en(3)             => s03_bb_en,
      mst_per_en(4)             => s04_bb_en,
      mst_per_we(0)             => s00_bb_we,
      mst_per_we(1)             => s01_bb_we,
      mst_per_we(2)             => s02_bb_we,
      mst_per_we(3)             => s03_bb_we,
      mst_per_we(4)             => s04_bb_we,
      mst_per_din(0)            => s00_bb_din,
      mst_per_din(1)            => s01_bb_din,
      mst_per_din(2)            => s02_bb_din,
      mst_per_din(3)            => s03_bb_din,
      mst_per_din(4)            => s04_bb_din,
      mst_per_dout(0)           => s00_bb_dout,
      mst_per_dout(1)           => s01_bb_dout,
      mst_per_dout(2)           => s02_bb_dout,
      mst_per_dout(3)           => s03_bb_dout,
      mst_per_dout(4)           => s04_bb_dout,
      slv_addr_mask             => slv_addr_mask_s,
      slv_addr_base             => slv_addr_base_s,
      slv_per_addr(0)           => m00_bb_addr,
      slv_per_addr(1)           => m01_bb_addr,
      slv_per_addr(2)           => m02_bb_addr,
      slv_per_addr(3)           => m03_bb_addr,
      slv_per_addr(4)           => m04_bb_addr,
      slv_per_en(0)             => m00_bb_en,
      slv_per_en(1)             => m01_bb_en,
      slv_per_en(2)             => m02_bb_en,
      slv_per_en(3)             => m03_bb_en,
      slv_per_en(4)             => m04_bb_en,
      slv_per_we(0)             => m00_bb_we,
      slv_per_we(1)             => m01_bb_we,
      slv_per_we(2)             => m02_bb_we,
      slv_per_we(3)             => m03_bb_we,
      slv_per_we(4)             => m04_bb_we,
      slv_per_din(0)            => m00_bb_din,
      slv_per_din(1)            => m01_bb_din,
      slv_per_din(2)            => m02_bb_din,
      slv_per_din(3)            => m03_bb_din,
      slv_per_din(4)            => m04_bb_din,
      slv_per_dout(0)           => m00_bb_dout,
      slv_per_dout(1)           => m01_bb_dout,
      slv_per_dout(2)           => m02_bb_dout,
      slv_per_dout(3)           => m03_bb_dout,
      slv_per_dout(4)           => m04_bb_dout
    );

end architecture rtl;
