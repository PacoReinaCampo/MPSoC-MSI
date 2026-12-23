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
  use work.peripheral_bb_pkg.all;

-- Declare the BB test configuration for component instantiation.
package peripheral_types_design_pkg is

  component peripheral_types_design is
    generic (
      -- Address and data widths for the attached bus interfaces.
      PLEN      : integer := BB_ADDR_WIDTH;
      XLEN      : integer := BB_DATA_WIDTH;
      MEM_DEPTH : integer := 4;
      BASE_ADDR : std_logic_vector(14 downto 0) := BB_BASE_ADDR
    );
    port (
      -- BB transfer control and response signals.
      per_dout : out   std_logic_vector(XLEN - 1 downto 0);
      mclk     : in    std_logic;
      per_addr : in    std_logic_vector(PLEN - 1 downto 0);
      per_din  : in    std_logic_vector(XLEN - 1 downto 0);
      per_en   : in    std_logic;
      per_we   : in    std_logic_vector(XLEN / 8 - 1 downto 0);
      puc_rst  : in    std_logic
    );
  end component peripheral_types_design;

end package peripheral_types_design_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.vhdl_pkg.all;
  use work.peripheral_bb_pkg.all;

-- Connect the BB design to the testbench stimulus and response checks.

entity peripheral_types_design is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN      : integer                       := BB_ADDR_WIDTH;
    XLEN      : integer                       := BB_DATA_WIDTH;
    MEM_DEPTH : integer                       := 4;
    BASE_ADDR : std_logic_vector(14 downto 0) := BB_BASE_ADDR
  );
  port (
    -- BB transfer control and response signals.
    per_dout : out   std_logic_vector(XLEN - 1 downto 0);
    mclk     : in    std_logic;
    per_addr : in    std_logic_vector(PLEN - 1 downto 0);
    per_din  : in    std_logic_vector(XLEN - 1 downto 0);
    per_en   : in    std_logic;
    per_we   : in    std_logic_vector(XLEN / 8 - 1 downto 0);
    puc_rst  : in    std_logic
  );
end entity peripheral_types_design;

-- Wire the BB test configuration and return the design responses.

architecture rtl of peripheral_types_design is

  -- Configure the number of master and slave interfaces.
  constant MASTERS : integer := 2;
  constant SLAVES  : integer := 2;

  -- Master arbitration priorities and routing configuration.
  signal mst_priority : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal mst_per_addr : std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
  signal mst_per_en   : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_per_we   : std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN / 8 - 1 downto 0);
  signal mst_per_din  : std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
  signal mst_per_dout : std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);

  -- Address windows for target selection.
  signal slv_addr_mask : std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
  signal slv_addr_base : std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
  signal slv_per_addr  : std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
  signal slv_per_en    : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_per_we    : std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN / 8 - 1 downto 0);
  signal slv_per_din   : std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
  signal slv_per_dout  : std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);

  -- Handshake with the second request source.
  signal m1_req_ready : std_logic;
  signal m1_rsp_valid : std_logic;
  signal m1_rsp_rdata : std_logic_vector(XLEN - 1 downto 0);

begin

  mst_priority(0) <= "111";
  mst_per_addr(0) <= per_addr;
  mst_per_en(0)   <= per_en;
  mst_per_we(0)   <= per_we;
  mst_per_din(0)  <= per_din;
  per_dout        <= mst_per_dout(0);

  mst_priority(1) <= "001";

  -- Drive the second master interface.
  u_mst1 : entity work.peripheral_bfm_master_bb
    generic map (PLEN => PLEN,
      XLEN            => XLEN)
    port map (
      puc_rst   => puc_rst,
      mclk      => mclk,
      req_valid => '0',
      req_write => '0',
      req_addr  => (others => '0'),
      req_wdata => (others => '0'),
      req_strb  => (others => '0'),
      req_ready => m1_req_ready,
      rsp_valid => m1_rsp_valid,
      rsp_rdata => m1_rsp_rdata,
      per_addr  => mst_per_addr(1),
      per_en    => mst_per_en(1),
      per_we    => mst_per_we(1),
      per_din   => mst_per_din(1),
      per_dout  => mst_per_dout(1)
    );

  -- Slave 0: BASE_ADDR(14 downto 1)..+3 (14'h00C8..14'h00CB); Slave 1: +4..+7 (14'h00CC..14'h00CF)
  slv_addr_mask(0) <= "11111111111100";
  slv_addr_base(0) <= BASE_ADDR(14 downto 1);
  slv_addr_mask(1) <= "11111111111100";
  slv_addr_base(1) <= std_logic_vector(unsigned(BASE_ADDR(14 downto 1)) + 4);

  -- Connect the BB interfaces to the MSI core.
  u_msi : entity work.peripheral_msi_interface_bb
    generic map (PLEN => PLEN,
      XLEN            => XLEN,
      MASTERS         => MASTERS,
      SLAVES          => SLAVES)
    port map (
      puc_rst       => puc_rst,
      mclk          => mclk,
      mst_priority  => mst_priority,
      mst_per_addr  => mst_per_addr,
      mst_per_en    => mst_per_en,
      mst_per_we    => mst_per_we,
      mst_per_din   => mst_per_din,
      mst_per_dout  => mst_per_dout,
      slv_addr_mask => slv_addr_mask,
      slv_addr_base => slv_addr_base,
      slv_per_addr  => slv_per_addr,
      slv_per_en    => slv_per_en,
      slv_per_we    => slv_per_we,
      slv_per_din   => slv_per_din,
      slv_per_dout  => slv_per_dout
    );

  -- Connect the first target memory.
  u_slv0 : entity work.peripheral_bfm_slave_bb
    generic map (PLEN => PLEN,
      XLEN            => XLEN,
      MEM_DEPTH       => MEM_DEPTH)
    port map (
      puc_rst  => puc_rst,
      mclk     => mclk,
      per_addr => slv_per_addr(0),
      per_en   => slv_per_en(0),
      per_we   => slv_per_we(0),
      per_din  => slv_per_din(0),
      per_dout => slv_per_dout(0)
    );

  -- Connect the second target memory.
  u_slv1 : entity work.peripheral_bfm_slave_bb
    generic map (PLEN => PLEN,
      XLEN            => XLEN,
      MEM_DEPTH       => MEM_DEPTH)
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
