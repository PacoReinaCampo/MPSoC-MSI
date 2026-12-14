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
--              Procedures PERIPHERAL MSI Crossbar Wrapper                    --
--              BackBone Bus Interface                                        --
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
use work.peripheral_bb_pkg.all;

package peripheral_types_design_pkg is
  component peripheral_types_design is
    port (
    mclk      : in  std_logic;
    puc_rst   : in  std_logic;
    per_addr  : in  std_logic_vector(31 downto 0);
    per_en    : in  std_logic;
    per_we    : in  std_logic_vector(3 downto 0);
    per_din   : in  std_logic_vector(31 downto 0);
    per_dout  : out std_logic_vector(31 downto 0);
    per_ready : out std_logic;
    per_error : out std_logic
    );
  end component peripheral_types_design;
end package peripheral_types_design_pkg;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.vhdl_pkg.all;
use work.peripheral_bb_pkg.all;

entity peripheral_types_design is
  port (
    mclk      : in  std_logic;
    puc_rst   : in  std_logic;
    per_addr  : in  std_logic_vector(31 downto 0);
    per_en    : in  std_logic;
    per_we    : in  std_logic_vector(3 downto 0);
    per_din   : in  std_logic_vector(31 downto 0);
    per_dout  : out std_logic_vector(31 downto 0);
    per_ready : out std_logic;
    per_error : out std_logic
  );
end entity peripheral_types_design;

architecture rtl of peripheral_types_design is
  constant MASTERS : integer := 2;
  constant SLAVES  : integer := 2;

  signal mst_priority  : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
  signal mst_per_addr  : std_logic_matrix(MASTERS-1 downto 0)(31 downto 0);
  signal mst_per_en    : std_logic_vector(MASTERS-1 downto 0);
  signal mst_per_we    : std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
  signal mst_per_din   : std_logic_matrix(MASTERS-1 downto 0)(31 downto 0);
  signal mst_per_dout  : std_logic_matrix(MASTERS-1 downto 0)(31 downto 0);
  signal mst_per_ready : std_logic_vector(MASTERS-1 downto 0);
  signal mst_per_error : std_logic_vector(MASTERS-1 downto 0);

  signal slv_addr_mask : std_logic_matrix(SLAVES-1 downto 0)(31 downto 0);
  signal slv_addr_base : std_logic_matrix(SLAVES-1 downto 0)(31 downto 0);
  signal slv_per_addr  : std_logic_matrix(SLAVES-1 downto 0)(31 downto 0);
  signal slv_per_en    : std_logic_vector(SLAVES-1 downto 0);
  signal slv_per_we    : std_logic_matrix(SLAVES-1 downto 0)(3 downto 0);
  signal slv_per_din   : std_logic_matrix(SLAVES-1 downto 0)(31 downto 0);
  signal slv_per_dout  : std_logic_matrix(SLAVES-1 downto 0)(31 downto 0);
begin
  mst_priority(0) <= "111";
  mst_per_addr(0) <= per_addr;
  mst_per_en(0)   <= per_en;
  mst_per_we(0)   <= per_we;
  mst_per_din(0)  <= per_din;
  per_dout        <= mst_per_dout(0);
  per_ready       <= mst_per_ready(0);
  per_error       <= mst_per_error(0);

  mst_priority(1) <= "001";

  u_mst1 : entity work.peripheral_bfm_master_bb
    generic map (PLEN => 32, XLEN => 32)
    port map (
      puc_rst   => puc_rst,
      mclk      => mclk,
      req_valid => '0',
      req_write => '0',
      req_addr  => (others => '0'),
      req_wdata => (others => '0'),
      req_strb  => (others => '0'),
      req_ready => open,
      rsp_valid => open,
      rsp_rdata => open,
      rsp_err   => open,
      per_addr  => mst_per_addr(1),
      per_en    => mst_per_en(1),
      per_we    => mst_per_we(1),
      per_din   => mst_per_din(1),
      per_dout  => mst_per_dout(1),
      per_ready => mst_per_ready(1),
      per_error => mst_per_error(1)
    );

  slv_addr_base(0) <= x"00000000";
  slv_addr_mask(0) <= x"FFFFFC00";
  slv_addr_base(1) <= x"00000400";
  slv_addr_mask(1) <= x"FFFFFC00";

  u_msi_bb : entity work.peripheral_msi_interface_bb
    generic map (PLEN => 32, XLEN => 32, MASTERS => MASTERS, SLAVES => SLAVES)
    port map (
      puc_rst       => puc_rst,
      mclk          => mclk,
      mst_priority  => mst_priority,
      mst_per_addr  => mst_per_addr,
      mst_per_en    => mst_per_en,
      mst_per_we    => mst_per_we,
      mst_per_din   => mst_per_din,
      mst_per_dout  => mst_per_dout,
      mst_per_ready => mst_per_ready,
      mst_per_error => mst_per_error,
      slv_addr_mask => slv_addr_mask,
      slv_addr_base => slv_addr_base,
      slv_per_addr  => slv_per_addr,
      slv_per_en    => slv_per_en,
      slv_per_we    => slv_per_we,
      slv_per_din   => slv_per_din,
      slv_per_dout  => slv_per_dout
    );

  u_slv0 : entity work.peripheral_bfm_slave_bb
    generic map (PLEN => 32, XLEN => 32, MEM_DEPTH => 256)
    port map (
      puc_rst  => puc_rst,
      mclk     => mclk,
      per_addr => slv_per_addr(0),
      per_en   => slv_per_en(0),
      per_we   => slv_per_we(0),
      per_din  => slv_per_din(0),
      per_dout => slv_per_dout(0)
    );

  u_slv1 : entity work.peripheral_bfm_slave_bb
    generic map (PLEN => 32, XLEN => 32, MEM_DEPTH => 256)
    port map (
      puc_rst  => puc_rst,
      mclk     => mclk,
      per_addr => slv_per_addr(1),
      per_en   => slv_per_en(1),
      per_we   => slv_per_we(1),
      per_din  => slv_per_din(1),
      per_dout => slv_per_dout(1)
    );
end architecture rtl;
