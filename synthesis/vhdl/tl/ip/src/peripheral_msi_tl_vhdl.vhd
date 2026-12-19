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
--              TileLink Bus Interface                                        --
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

entity peripheral_msi_tl_vhdl is
  port (
    -- Common and peripheral signals
    rst                       : in  std_logic;
    clk                       : in  std_logic;
    mst_priority              : in  std_logic_vector(14 downto 0);
    slv_addr_mask             : in  std_logic_vector(159 downto 0);
    slv_addr_base             : in  std_logic_vector(159 downto 0);

    -- TileLink master interface 0
    m00_tl_a_valid            : out std_logic;
    m00_tl_a_ready            : in  std_logic;
    m00_tl_a_opcode           : out std_logic_vector(2 downto 0);
    m00_tl_a_param            : out std_logic_vector(2 downto 0);
    m00_tl_a_size             : out std_logic_vector(2 downto 0);
    m00_tl_a_source           : out std_logic_vector(7 downto 0);
    m00_tl_a_address          : out std_logic_vector(31 downto 0);
    m00_tl_a_mask             : out std_logic_vector(3 downto 0);
    m00_tl_a_data             : out std_logic_vector(31 downto 0);
    m00_tl_a_corrupt          : out std_logic;
    m00_tl_d_valid            : in  std_logic;
    m00_tl_d_ready            : out std_logic;
    m00_tl_d_opcode           : in  std_logic_vector(2 downto 0);
    m00_tl_d_param            : in  std_logic_vector(1 downto 0);
    m00_tl_d_size             : in  std_logic_vector(2 downto 0);
    m00_tl_d_source           : in  std_logic_vector(7 downto 0);
    m00_tl_d_sink             : in  std_logic_vector(0 downto 0);
    m00_tl_d_denied           : in  std_logic;
    m00_tl_d_data             : in  std_logic_vector(31 downto 0);
    m00_tl_d_corrupt          : in  std_logic;

    -- TileLink master interface 1
    m01_tl_a_valid            : out std_logic;
    m01_tl_a_ready            : in  std_logic;
    m01_tl_a_opcode           : out std_logic_vector(2 downto 0);
    m01_tl_a_param            : out std_logic_vector(2 downto 0);
    m01_tl_a_size             : out std_logic_vector(2 downto 0);
    m01_tl_a_source           : out std_logic_vector(7 downto 0);
    m01_tl_a_address          : out std_logic_vector(31 downto 0);
    m01_tl_a_mask             : out std_logic_vector(3 downto 0);
    m01_tl_a_data             : out std_logic_vector(31 downto 0);
    m01_tl_a_corrupt          : out std_logic;
    m01_tl_d_valid            : in  std_logic;
    m01_tl_d_ready            : out std_logic;
    m01_tl_d_opcode           : in  std_logic_vector(2 downto 0);
    m01_tl_d_param            : in  std_logic_vector(1 downto 0);
    m01_tl_d_size             : in  std_logic_vector(2 downto 0);
    m01_tl_d_source           : in  std_logic_vector(7 downto 0);
    m01_tl_d_sink             : in  std_logic_vector(0 downto 0);
    m01_tl_d_denied           : in  std_logic;
    m01_tl_d_data             : in  std_logic_vector(31 downto 0);
    m01_tl_d_corrupt          : in  std_logic;

    -- TileLink master interface 2
    m02_tl_a_valid            : out std_logic;
    m02_tl_a_ready            : in  std_logic;
    m02_tl_a_opcode           : out std_logic_vector(2 downto 0);
    m02_tl_a_param            : out std_logic_vector(2 downto 0);
    m02_tl_a_size             : out std_logic_vector(2 downto 0);
    m02_tl_a_source           : out std_logic_vector(7 downto 0);
    m02_tl_a_address          : out std_logic_vector(31 downto 0);
    m02_tl_a_mask             : out std_logic_vector(3 downto 0);
    m02_tl_a_data             : out std_logic_vector(31 downto 0);
    m02_tl_a_corrupt          : out std_logic;
    m02_tl_d_valid            : in  std_logic;
    m02_tl_d_ready            : out std_logic;
    m02_tl_d_opcode           : in  std_logic_vector(2 downto 0);
    m02_tl_d_param            : in  std_logic_vector(1 downto 0);
    m02_tl_d_size             : in  std_logic_vector(2 downto 0);
    m02_tl_d_source           : in  std_logic_vector(7 downto 0);
    m02_tl_d_sink             : in  std_logic_vector(0 downto 0);
    m02_tl_d_denied           : in  std_logic;
    m02_tl_d_data             : in  std_logic_vector(31 downto 0);
    m02_tl_d_corrupt          : in  std_logic;

    -- TileLink master interface 3
    m03_tl_a_valid            : out std_logic;
    m03_tl_a_ready            : in  std_logic;
    m03_tl_a_opcode           : out std_logic_vector(2 downto 0);
    m03_tl_a_param            : out std_logic_vector(2 downto 0);
    m03_tl_a_size             : out std_logic_vector(2 downto 0);
    m03_tl_a_source           : out std_logic_vector(7 downto 0);
    m03_tl_a_address          : out std_logic_vector(31 downto 0);
    m03_tl_a_mask             : out std_logic_vector(3 downto 0);
    m03_tl_a_data             : out std_logic_vector(31 downto 0);
    m03_tl_a_corrupt          : out std_logic;
    m03_tl_d_valid            : in  std_logic;
    m03_tl_d_ready            : out std_logic;
    m03_tl_d_opcode           : in  std_logic_vector(2 downto 0);
    m03_tl_d_param            : in  std_logic_vector(1 downto 0);
    m03_tl_d_size             : in  std_logic_vector(2 downto 0);
    m03_tl_d_source           : in  std_logic_vector(7 downto 0);
    m03_tl_d_sink             : in  std_logic_vector(0 downto 0);
    m03_tl_d_denied           : in  std_logic;
    m03_tl_d_data             : in  std_logic_vector(31 downto 0);
    m03_tl_d_corrupt          : in  std_logic;

    -- TileLink master interface 4
    m04_tl_a_valid            : out std_logic;
    m04_tl_a_ready            : in  std_logic;
    m04_tl_a_opcode           : out std_logic_vector(2 downto 0);
    m04_tl_a_param            : out std_logic_vector(2 downto 0);
    m04_tl_a_size             : out std_logic_vector(2 downto 0);
    m04_tl_a_source           : out std_logic_vector(7 downto 0);
    m04_tl_a_address          : out std_logic_vector(31 downto 0);
    m04_tl_a_mask             : out std_logic_vector(3 downto 0);
    m04_tl_a_data             : out std_logic_vector(31 downto 0);
    m04_tl_a_corrupt          : out std_logic;
    m04_tl_d_valid            : in  std_logic;
    m04_tl_d_ready            : out std_logic;
    m04_tl_d_opcode           : in  std_logic_vector(2 downto 0);
    m04_tl_d_param            : in  std_logic_vector(1 downto 0);
    m04_tl_d_size             : in  std_logic_vector(2 downto 0);
    m04_tl_d_source           : in  std_logic_vector(7 downto 0);
    m04_tl_d_sink             : in  std_logic_vector(0 downto 0);
    m04_tl_d_denied           : in  std_logic;
    m04_tl_d_data             : in  std_logic_vector(31 downto 0);
    m04_tl_d_corrupt          : in  std_logic;

    -- TileLink slave interface 0
    s00_tl_a_valid            : in  std_logic;
    s00_tl_a_ready            : out std_logic;
    s00_tl_a_opcode           : in  std_logic_vector(2 downto 0);
    s00_tl_a_param            : in  std_logic_vector(2 downto 0);
    s00_tl_a_size             : in  std_logic_vector(2 downto 0);
    s00_tl_a_source           : in  std_logic_vector(7 downto 0);
    s00_tl_a_address          : in  std_logic_vector(31 downto 0);
    s00_tl_a_mask             : in  std_logic_vector(3 downto 0);
    s00_tl_a_data             : in  std_logic_vector(31 downto 0);
    s00_tl_a_corrupt          : in  std_logic;
    s00_tl_d_valid            : out std_logic;
    s00_tl_d_ready            : in  std_logic;
    s00_tl_d_opcode           : out std_logic_vector(2 downto 0);
    s00_tl_d_param            : out std_logic_vector(1 downto 0);
    s00_tl_d_size             : out std_logic_vector(2 downto 0);
    s00_tl_d_source           : out std_logic_vector(7 downto 0);
    s00_tl_d_sink             : out std_logic_vector(0 downto 0);
    s00_tl_d_denied           : out std_logic;
    s00_tl_d_data             : out std_logic_vector(31 downto 0);
    s00_tl_d_corrupt          : out std_logic;

    -- TileLink slave interface 1
    s01_tl_a_valid            : in  std_logic;
    s01_tl_a_ready            : out std_logic;
    s01_tl_a_opcode           : in  std_logic_vector(2 downto 0);
    s01_tl_a_param            : in  std_logic_vector(2 downto 0);
    s01_tl_a_size             : in  std_logic_vector(2 downto 0);
    s01_tl_a_source           : in  std_logic_vector(7 downto 0);
    s01_tl_a_address          : in  std_logic_vector(31 downto 0);
    s01_tl_a_mask             : in  std_logic_vector(3 downto 0);
    s01_tl_a_data             : in  std_logic_vector(31 downto 0);
    s01_tl_a_corrupt          : in  std_logic;
    s01_tl_d_valid            : out std_logic;
    s01_tl_d_ready            : in  std_logic;
    s01_tl_d_opcode           : out std_logic_vector(2 downto 0);
    s01_tl_d_param            : out std_logic_vector(1 downto 0);
    s01_tl_d_size             : out std_logic_vector(2 downto 0);
    s01_tl_d_source           : out std_logic_vector(7 downto 0);
    s01_tl_d_sink             : out std_logic_vector(0 downto 0);
    s01_tl_d_denied           : out std_logic;
    s01_tl_d_data             : out std_logic_vector(31 downto 0);
    s01_tl_d_corrupt          : out std_logic;

    -- TileLink slave interface 2
    s02_tl_a_valid            : in  std_logic;
    s02_tl_a_ready            : out std_logic;
    s02_tl_a_opcode           : in  std_logic_vector(2 downto 0);
    s02_tl_a_param            : in  std_logic_vector(2 downto 0);
    s02_tl_a_size             : in  std_logic_vector(2 downto 0);
    s02_tl_a_source           : in  std_logic_vector(7 downto 0);
    s02_tl_a_address          : in  std_logic_vector(31 downto 0);
    s02_tl_a_mask             : in  std_logic_vector(3 downto 0);
    s02_tl_a_data             : in  std_logic_vector(31 downto 0);
    s02_tl_a_corrupt          : in  std_logic;
    s02_tl_d_valid            : out std_logic;
    s02_tl_d_ready            : in  std_logic;
    s02_tl_d_opcode           : out std_logic_vector(2 downto 0);
    s02_tl_d_param            : out std_logic_vector(1 downto 0);
    s02_tl_d_size             : out std_logic_vector(2 downto 0);
    s02_tl_d_source           : out std_logic_vector(7 downto 0);
    s02_tl_d_sink             : out std_logic_vector(0 downto 0);
    s02_tl_d_denied           : out std_logic;
    s02_tl_d_data             : out std_logic_vector(31 downto 0);
    s02_tl_d_corrupt          : out std_logic;

    -- TileLink slave interface 3
    s03_tl_a_valid            : in  std_logic;
    s03_tl_a_ready            : out std_logic;
    s03_tl_a_opcode           : in  std_logic_vector(2 downto 0);
    s03_tl_a_param            : in  std_logic_vector(2 downto 0);
    s03_tl_a_size             : in  std_logic_vector(2 downto 0);
    s03_tl_a_source           : in  std_logic_vector(7 downto 0);
    s03_tl_a_address          : in  std_logic_vector(31 downto 0);
    s03_tl_a_mask             : in  std_logic_vector(3 downto 0);
    s03_tl_a_data             : in  std_logic_vector(31 downto 0);
    s03_tl_a_corrupt          : in  std_logic;
    s03_tl_d_valid            : out std_logic;
    s03_tl_d_ready            : in  std_logic;
    s03_tl_d_opcode           : out std_logic_vector(2 downto 0);
    s03_tl_d_param            : out std_logic_vector(1 downto 0);
    s03_tl_d_size             : out std_logic_vector(2 downto 0);
    s03_tl_d_source           : out std_logic_vector(7 downto 0);
    s03_tl_d_sink             : out std_logic_vector(0 downto 0);
    s03_tl_d_denied           : out std_logic;
    s03_tl_d_data             : out std_logic_vector(31 downto 0);
    s03_tl_d_corrupt          : out std_logic;

    -- TileLink slave interface 4
    s04_tl_a_valid            : in  std_logic;
    s04_tl_a_ready            : out std_logic;
    s04_tl_a_opcode           : in  std_logic_vector(2 downto 0);
    s04_tl_a_param            : in  std_logic_vector(2 downto 0);
    s04_tl_a_size             : in  std_logic_vector(2 downto 0);
    s04_tl_a_source           : in  std_logic_vector(7 downto 0);
    s04_tl_a_address          : in  std_logic_vector(31 downto 0);
    s04_tl_a_mask             : in  std_logic_vector(3 downto 0);
    s04_tl_a_data             : in  std_logic_vector(31 downto 0);
    s04_tl_a_corrupt          : in  std_logic;
    s04_tl_d_valid            : out std_logic;
    s04_tl_d_ready            : in  std_logic;
    s04_tl_d_opcode           : out std_logic_vector(2 downto 0);
    s04_tl_d_param            : out std_logic_vector(1 downto 0);
    s04_tl_d_size             : out std_logic_vector(2 downto 0);
    s04_tl_d_source           : out std_logic_vector(7 downto 0);
    s04_tl_d_sink             : out std_logic_vector(0 downto 0);
    s04_tl_d_denied           : out std_logic;
    s04_tl_d_data             : out std_logic_vector(31 downto 0);
    s04_tl_d_corrupt          : out std_logic
  );
end entity peripheral_msi_tl_vhdl;

architecture rtl of peripheral_msi_tl_vhdl is
  signal mst_priority_s : std_logic_matrix(4 downto 0)(2 downto 0);
  signal slv_addr_mask_s : std_logic_matrix(4 downto 0)(31 downto 0);
  signal slv_addr_base_s : std_logic_matrix(4 downto 0)(31 downto 0);
begin

  gen_ctrl : for i in 0 to 4 generate
    mst_priority_s(i) <= mst_priority(3*i+2 downto 3*i);
    slv_addr_mask_s(i) <= slv_addr_mask(32*i+31 downto 32*i);
    slv_addr_base_s(i) <= slv_addr_base(32*i+31 downto 32*i);
  end generate;

  u_peripheral : entity work.peripheral_msi_interface_tl
    port map (
      rst                       => rst,
      clk                       => clk,
      mst_priority              => mst_priority_s,
      mst_a_valid(0)            => s00_tl_a_valid,
      mst_a_valid(1)            => s01_tl_a_valid,
      mst_a_valid(2)            => s02_tl_a_valid,
      mst_a_valid(3)            => s03_tl_a_valid,
      mst_a_valid(4)            => s04_tl_a_valid,
      mst_a_ready(0)            => s00_tl_a_ready,
      mst_a_ready(1)            => s01_tl_a_ready,
      mst_a_ready(2)            => s02_tl_a_ready,
      mst_a_ready(3)            => s03_tl_a_ready,
      mst_a_ready(4)            => s04_tl_a_ready,
      mst_a_opcode(0)           => s00_tl_a_opcode,
      mst_a_opcode(1)           => s01_tl_a_opcode,
      mst_a_opcode(2)           => s02_tl_a_opcode,
      mst_a_opcode(3)           => s03_tl_a_opcode,
      mst_a_opcode(4)           => s04_tl_a_opcode,
      mst_a_param(0)            => s00_tl_a_param,
      mst_a_param(1)            => s01_tl_a_param,
      mst_a_param(2)            => s02_tl_a_param,
      mst_a_param(3)            => s03_tl_a_param,
      mst_a_param(4)            => s04_tl_a_param,
      mst_a_size(0)             => s00_tl_a_size,
      mst_a_size(1)             => s01_tl_a_size,
      mst_a_size(2)             => s02_tl_a_size,
      mst_a_size(3)             => s03_tl_a_size,
      mst_a_size(4)             => s04_tl_a_size,
      mst_a_source(0)           => s00_tl_a_source,
      mst_a_source(1)           => s01_tl_a_source,
      mst_a_source(2)           => s02_tl_a_source,
      mst_a_source(3)           => s03_tl_a_source,
      mst_a_source(4)           => s04_tl_a_source,
      mst_a_address(0)          => s00_tl_a_address,
      mst_a_address(1)          => s01_tl_a_address,
      mst_a_address(2)          => s02_tl_a_address,
      mst_a_address(3)          => s03_tl_a_address,
      mst_a_address(4)          => s04_tl_a_address,
      mst_a_mask(0)             => s00_tl_a_mask,
      mst_a_mask(1)             => s01_tl_a_mask,
      mst_a_mask(2)             => s02_tl_a_mask,
      mst_a_mask(3)             => s03_tl_a_mask,
      mst_a_mask(4)             => s04_tl_a_mask,
      mst_a_data(0)             => s00_tl_a_data,
      mst_a_data(1)             => s01_tl_a_data,
      mst_a_data(2)             => s02_tl_a_data,
      mst_a_data(3)             => s03_tl_a_data,
      mst_a_data(4)             => s04_tl_a_data,
      mst_a_corrupt(0)          => s00_tl_a_corrupt,
      mst_a_corrupt(1)          => s01_tl_a_corrupt,
      mst_a_corrupt(2)          => s02_tl_a_corrupt,
      mst_a_corrupt(3)          => s03_tl_a_corrupt,
      mst_a_corrupt(4)          => s04_tl_a_corrupt,
      mst_d_valid(0)            => s00_tl_d_valid,
      mst_d_valid(1)            => s01_tl_d_valid,
      mst_d_valid(2)            => s02_tl_d_valid,
      mst_d_valid(3)            => s03_tl_d_valid,
      mst_d_valid(4)            => s04_tl_d_valid,
      mst_d_ready(0)            => s00_tl_d_ready,
      mst_d_ready(1)            => s01_tl_d_ready,
      mst_d_ready(2)            => s02_tl_d_ready,
      mst_d_ready(3)            => s03_tl_d_ready,
      mst_d_ready(4)            => s04_tl_d_ready,
      mst_d_opcode(0)           => s00_tl_d_opcode,
      mst_d_opcode(1)           => s01_tl_d_opcode,
      mst_d_opcode(2)           => s02_tl_d_opcode,
      mst_d_opcode(3)           => s03_tl_d_opcode,
      mst_d_opcode(4)           => s04_tl_d_opcode,
      mst_d_param(0)            => s00_tl_d_param,
      mst_d_param(1)            => s01_tl_d_param,
      mst_d_param(2)            => s02_tl_d_param,
      mst_d_param(3)            => s03_tl_d_param,
      mst_d_param(4)            => s04_tl_d_param,
      mst_d_size(0)             => s00_tl_d_size,
      mst_d_size(1)             => s01_tl_d_size,
      mst_d_size(2)             => s02_tl_d_size,
      mst_d_size(3)             => s03_tl_d_size,
      mst_d_size(4)             => s04_tl_d_size,
      mst_d_source(0)           => s00_tl_d_source,
      mst_d_source(1)           => s01_tl_d_source,
      mst_d_source(2)           => s02_tl_d_source,
      mst_d_source(3)           => s03_tl_d_source,
      mst_d_source(4)           => s04_tl_d_source,
      mst_d_sink(0)             => s00_tl_d_sink,
      mst_d_sink(1)             => s01_tl_d_sink,
      mst_d_sink(2)             => s02_tl_d_sink,
      mst_d_sink(3)             => s03_tl_d_sink,
      mst_d_sink(4)             => s04_tl_d_sink,
      mst_d_denied(0)           => s00_tl_d_denied,
      mst_d_denied(1)           => s01_tl_d_denied,
      mst_d_denied(2)           => s02_tl_d_denied,
      mst_d_denied(3)           => s03_tl_d_denied,
      mst_d_denied(4)           => s04_tl_d_denied,
      mst_d_data(0)             => s00_tl_d_data,
      mst_d_data(1)             => s01_tl_d_data,
      mst_d_data(2)             => s02_tl_d_data,
      mst_d_data(3)             => s03_tl_d_data,
      mst_d_data(4)             => s04_tl_d_data,
      mst_d_corrupt(0)          => s00_tl_d_corrupt,
      mst_d_corrupt(1)          => s01_tl_d_corrupt,
      mst_d_corrupt(2)          => s02_tl_d_corrupt,
      mst_d_corrupt(3)          => s03_tl_d_corrupt,
      mst_d_corrupt(4)          => s04_tl_d_corrupt,
      slv_addr_mask             => slv_addr_mask_s,
      slv_addr_base             => slv_addr_base_s,
      slv_a_valid(0)            => m00_tl_a_valid,
      slv_a_valid(1)            => m01_tl_a_valid,
      slv_a_valid(2)            => m02_tl_a_valid,
      slv_a_valid(3)            => m03_tl_a_valid,
      slv_a_valid(4)            => m04_tl_a_valid,
      slv_a_ready(0)            => m00_tl_a_ready,
      slv_a_ready(1)            => m01_tl_a_ready,
      slv_a_ready(2)            => m02_tl_a_ready,
      slv_a_ready(3)            => m03_tl_a_ready,
      slv_a_ready(4)            => m04_tl_a_ready,
      slv_a_opcode(0)           => m00_tl_a_opcode,
      slv_a_opcode(1)           => m01_tl_a_opcode,
      slv_a_opcode(2)           => m02_tl_a_opcode,
      slv_a_opcode(3)           => m03_tl_a_opcode,
      slv_a_opcode(4)           => m04_tl_a_opcode,
      slv_a_param(0)            => m00_tl_a_param,
      slv_a_param(1)            => m01_tl_a_param,
      slv_a_param(2)            => m02_tl_a_param,
      slv_a_param(3)            => m03_tl_a_param,
      slv_a_param(4)            => m04_tl_a_param,
      slv_a_size(0)             => m00_tl_a_size,
      slv_a_size(1)             => m01_tl_a_size,
      slv_a_size(2)             => m02_tl_a_size,
      slv_a_size(3)             => m03_tl_a_size,
      slv_a_size(4)             => m04_tl_a_size,
      slv_a_source(0)           => m00_tl_a_source,
      slv_a_source(1)           => m01_tl_a_source,
      slv_a_source(2)           => m02_tl_a_source,
      slv_a_source(3)           => m03_tl_a_source,
      slv_a_source(4)           => m04_tl_a_source,
      slv_a_address(0)          => m00_tl_a_address,
      slv_a_address(1)          => m01_tl_a_address,
      slv_a_address(2)          => m02_tl_a_address,
      slv_a_address(3)          => m03_tl_a_address,
      slv_a_address(4)          => m04_tl_a_address,
      slv_a_mask(0)             => m00_tl_a_mask,
      slv_a_mask(1)             => m01_tl_a_mask,
      slv_a_mask(2)             => m02_tl_a_mask,
      slv_a_mask(3)             => m03_tl_a_mask,
      slv_a_mask(4)             => m04_tl_a_mask,
      slv_a_data(0)             => m00_tl_a_data,
      slv_a_data(1)             => m01_tl_a_data,
      slv_a_data(2)             => m02_tl_a_data,
      slv_a_data(3)             => m03_tl_a_data,
      slv_a_data(4)             => m04_tl_a_data,
      slv_a_corrupt(0)          => m00_tl_a_corrupt,
      slv_a_corrupt(1)          => m01_tl_a_corrupt,
      slv_a_corrupt(2)          => m02_tl_a_corrupt,
      slv_a_corrupt(3)          => m03_tl_a_corrupt,
      slv_a_corrupt(4)          => m04_tl_a_corrupt,
      slv_d_valid(0)            => m00_tl_d_valid,
      slv_d_valid(1)            => m01_tl_d_valid,
      slv_d_valid(2)            => m02_tl_d_valid,
      slv_d_valid(3)            => m03_tl_d_valid,
      slv_d_valid(4)            => m04_tl_d_valid,
      slv_d_ready(0)            => m00_tl_d_ready,
      slv_d_ready(1)            => m01_tl_d_ready,
      slv_d_ready(2)            => m02_tl_d_ready,
      slv_d_ready(3)            => m03_tl_d_ready,
      slv_d_ready(4)            => m04_tl_d_ready,
      slv_d_opcode(0)           => m00_tl_d_opcode,
      slv_d_opcode(1)           => m01_tl_d_opcode,
      slv_d_opcode(2)           => m02_tl_d_opcode,
      slv_d_opcode(3)           => m03_tl_d_opcode,
      slv_d_opcode(4)           => m04_tl_d_opcode,
      slv_d_param(0)            => m00_tl_d_param,
      slv_d_param(1)            => m01_tl_d_param,
      slv_d_param(2)            => m02_tl_d_param,
      slv_d_param(3)            => m03_tl_d_param,
      slv_d_param(4)            => m04_tl_d_param,
      slv_d_size(0)             => m00_tl_d_size,
      slv_d_size(1)             => m01_tl_d_size,
      slv_d_size(2)             => m02_tl_d_size,
      slv_d_size(3)             => m03_tl_d_size,
      slv_d_size(4)             => m04_tl_d_size,
      slv_d_source(0)           => m00_tl_d_source,
      slv_d_source(1)           => m01_tl_d_source,
      slv_d_source(2)           => m02_tl_d_source,
      slv_d_source(3)           => m03_tl_d_source,
      slv_d_source(4)           => m04_tl_d_source,
      slv_d_sink(0)             => m00_tl_d_sink,
      slv_d_sink(1)             => m01_tl_d_sink,
      slv_d_sink(2)             => m02_tl_d_sink,
      slv_d_sink(3)             => m03_tl_d_sink,
      slv_d_sink(4)             => m04_tl_d_sink,
      slv_d_denied(0)           => m00_tl_d_denied,
      slv_d_denied(1)           => m01_tl_d_denied,
      slv_d_denied(2)           => m02_tl_d_denied,
      slv_d_denied(3)           => m03_tl_d_denied,
      slv_d_denied(4)           => m04_tl_d_denied,
      slv_d_data(0)             => m00_tl_d_data,
      slv_d_data(1)             => m01_tl_d_data,
      slv_d_data(2)             => m02_tl_d_data,
      slv_d_data(3)             => m03_tl_d_data,
      slv_d_data(4)             => m04_tl_d_data,
      slv_d_corrupt(0)          => m00_tl_d_corrupt,
      slv_d_corrupt(1)          => m01_tl_d_corrupt,
      slv_d_corrupt(2)          => m02_tl_d_corrupt,
      slv_d_corrupt(3)          => m03_tl_d_corrupt,
      slv_d_corrupt(4)          => m04_tl_d_corrupt
    );

end architecture rtl;
