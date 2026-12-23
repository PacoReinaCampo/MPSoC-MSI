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
--              Types PERIPHERAL MSI Crossbar Wrapper                         --
--              TileLink TL-UL Bus Interface                                  --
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
  use work.peripheral_tl_pkg.all;

-- Declare the TileLink test configuration for component instantiation.
package peripheral_types_design_pkg is

  component peripheral_types_design is
    port (
      -- TileLink clock, reset and transfer signals.
      clk       : in    std_logic;
      rst       : in    std_logic;
      a_valid   : in    std_logic;
      a_ready   : out   std_logic;
      a_opcode  : in    std_logic_vector(2 downto 0);
      a_param   : in    std_logic_vector(2 downto 0);
      a_size    : in    std_logic_vector(2 downto 0);
      a_source  : in    std_logic_vector(7 downto 0);
      a_address : in    std_logic_vector(31 downto 0);
      a_mask    : in    std_logic_vector(3 downto 0);
      a_data    : in    std_logic_vector(31 downto 0);
      a_corrupt : in    std_logic;
      d_valid   : out   std_logic;
      d_ready   : in    std_logic;
      d_opcode  : out   std_logic_vector(2 downto 0);
      d_param   : out   std_logic_vector(1 downto 0);
      d_size    : out   std_logic_vector(2 downto 0);
      d_source  : out   std_logic_vector(7 downto 0);
      d_sink    : out   std_logic_vector(0 downto 0);
      d_denied  : out   std_logic;
      d_data    : out   std_logic_vector(31 downto 0);
      d_corrupt : out   std_logic
    );
  end component peripheral_types_design;

end package peripheral_types_design_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.vhdl_pkg.all;
  use work.peripheral_tl_pkg.all;

-- Connect the TileLink design to the testbench stimulus and response checks.

entity peripheral_types_design is
  port (
    -- TileLink clock, reset and transfer signals.
    clk       : in    std_logic;
    rst       : in    std_logic;
    a_valid   : in    std_logic;
    a_ready   : out   std_logic;
    a_opcode  : in    std_logic_vector(2 downto 0);
    a_param   : in    std_logic_vector(2 downto 0);
    a_size    : in    std_logic_vector(2 downto 0);
    a_source  : in    std_logic_vector(7 downto 0);
    a_address : in    std_logic_vector(31 downto 0);
    a_mask    : in    std_logic_vector(3 downto 0);
    a_data    : in    std_logic_vector(31 downto 0);
    a_corrupt : in    std_logic;
    d_valid   : out   std_logic;
    d_ready   : in    std_logic;
    d_opcode  : out   std_logic_vector(2 downto 0);
    d_param   : out   std_logic_vector(1 downto 0);
    d_size    : out   std_logic_vector(2 downto 0);
    d_source  : out   std_logic_vector(7 downto 0);
    d_sink    : out   std_logic_vector(0 downto 0);
    d_denied  : out   std_logic;
    d_data    : out   std_logic_vector(31 downto 0);
    d_corrupt : out   std_logic
  );
end entity peripheral_types_design;

-- Wire the TileLink test configuration and return the design responses.

architecture rtl of peripheral_types_design is

  -- Configure the number of master and slave interfaces.
  constant MASTERS : integer := 2;
  constant SLAVES  : integer := 2;

  -- Master arbitration priorities and routing configuration.
  signal mst_priority  : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal mst_a_valid   : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_a_ready   : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_a_opcode  : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal mst_a_param   : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal mst_a_size    : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal mst_a_source  : std_logic_matrix_t(MASTERS - 1 downto 0)(7 downto 0);
  signal mst_a_address : std_logic_matrix_t(MASTERS - 1 downto 0)(31 downto 0);
  signal mst_a_mask    : std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
  signal mst_a_data    : std_logic_matrix_t(MASTERS - 1 downto 0)(31 downto 0);
  signal mst_a_corrupt : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_d_valid   : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_d_ready   : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_d_opcode  : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal mst_d_param   : std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
  signal mst_d_size    : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal mst_d_source  : std_logic_matrix_t(MASTERS - 1 downto 0)(7 downto 0);
  signal mst_d_sink    : std_logic_matrix_t(MASTERS - 1 downto 0)(0 downto 0);
  signal mst_d_denied  : std_logic_vector(MASTERS - 1 downto 0);
  signal mst_d_data    : std_logic_matrix_t(MASTERS - 1 downto 0)(31 downto 0);
  signal mst_d_corrupt : std_logic_vector(MASTERS - 1 downto 0);

  -- Address windows for target selection.
  signal slv_addr_mask : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_addr_base : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_a_valid   : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_a_ready   : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_a_opcode  : std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
  signal slv_a_param   : std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
  signal slv_a_size    : std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
  signal slv_a_source  : std_logic_matrix_t(SLAVES - 1 downto 0)(7 downto 0);
  signal slv_a_address : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_a_mask    : std_logic_matrix_t(SLAVES - 1 downto 0)(3 downto 0);
  signal slv_a_data    : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_a_corrupt : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_d_valid   : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_d_ready   : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_d_opcode  : std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
  signal slv_d_param   : std_logic_matrix_t(SLAVES - 1 downto 0)(1 downto 0);
  signal slv_d_size    : std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
  signal slv_d_source  : std_logic_matrix_t(SLAVES - 1 downto 0)(7 downto 0);
  signal slv_d_sink    : std_logic_matrix_t(SLAVES - 1 downto 0)(0 downto 0);
  signal slv_d_denied  : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_d_data    : std_logic_matrix_t(SLAVES - 1 downto 0)(31 downto 0);
  signal slv_d_corrupt : std_logic_vector(SLAVES - 1 downto 0);

begin

  mst_priority(0)  <= "111";
  mst_a_valid(0)   <= a_valid;
  a_ready          <= mst_a_ready(0);
  mst_a_opcode(0)  <= a_opcode;
  mst_a_param(0)   <= a_param;
  mst_a_size(0)    <= a_size;
  mst_a_source(0)  <= a_source;
  mst_a_address(0) <= a_address;
  mst_a_mask(0)    <= a_mask;
  mst_a_data(0)    <= a_data;
  mst_a_corrupt(0) <= a_corrupt;
  d_valid          <= mst_d_valid(0);
  mst_d_ready(0)   <= d_ready;
  d_opcode         <= mst_d_opcode(0);
  d_param          <= mst_d_param(0);
  d_size           <= mst_d_size(0);
  d_source         <= mst_d_source(0);
  d_sink           <= mst_d_sink(0);
  d_denied         <= mst_d_denied(0);
  d_data           <= mst_d_data(0);
  d_corrupt        <= mst_d_corrupt(0);

  mst_priority(1) <= "001";

  -- Drive the second master interface.
  u_mst1 : entity work.peripheral_bfm_master_tl
    generic map (PLEN => 32,
      XLEN            => 32,
      TL_SRCW         => 8,
      TL_SINKW        => 1,
      TL_SZW          => 3)
    port map (
      rst        => rst,
      clk        => clk,
      req_valid  => '0',
      req_write  => '0',
      req_source => (others => '0'),
      req_addr   => (others => '0'),
      req_wdata  => (others => '0'),
      req_mask   => (others => '0'),
      req_ready  => open,
      rsp_valid  => open,
      rsp_rdata  => open,
      rsp_err    => open,
      a_valid    => mst_a_valid(1),
      a_ready    => mst_a_ready(1),
      a_opcode   => mst_a_opcode(1),
      a_param    => mst_a_param(1),
      a_size     => mst_a_size(1),
      a_source   => mst_a_source(1),
      a_address  => mst_a_address(1),
      a_mask     => mst_a_mask(1),
      a_data     => mst_a_data(1),
      a_corrupt  => mst_a_corrupt(1),
      d_valid    => mst_d_valid(1),
      d_ready    => mst_d_ready(1),
      d_opcode   => mst_d_opcode(1),
      d_param    => mst_d_param(1),
      d_size     => mst_d_size(1),
      d_source   => mst_d_source(1),
      d_sink     => mst_d_sink(1),
      d_denied   => mst_d_denied(1),
      d_data     => mst_d_data(1),
      d_corrupt  => mst_d_corrupt(1)
    );

  slv_addr_base(0) <= x"00000000";
  slv_addr_mask(0) <= x"FFFFFC00";
  slv_addr_base(1) <= x"00000400";
  slv_addr_mask(1) <= x"FFFFFC00";

  -- Connect the TileLink interfaces to the MSI core.
  u_msi_tl : entity work.peripheral_msi_interface_tl
    generic map (PLEN => 32,
      XLEN            => 32,
      TL_SRCW         => 8,
      TL_SINKW        => 1,
      TL_SZW          => 3,
      MASTERS         => MASTERS,
      SLAVES          => SLAVES)
    port map (
      rst           => rst,
      clk           => clk,
      mst_priority  => mst_priority,
      mst_a_valid   => mst_a_valid,
      mst_a_ready   => mst_a_ready,
      mst_a_opcode  => mst_a_opcode,
      mst_a_param   => mst_a_param,
      mst_a_size    => mst_a_size,
      mst_a_source  => mst_a_source,
      mst_a_address => mst_a_address,
      mst_a_mask    => mst_a_mask,
      mst_a_data    => mst_a_data,
      mst_a_corrupt => mst_a_corrupt,
      mst_d_valid   => mst_d_valid,
      mst_d_ready   => mst_d_ready,
      mst_d_opcode  => mst_d_opcode,
      mst_d_param   => mst_d_param,
      mst_d_size    => mst_d_size,
      mst_d_source  => mst_d_source,
      mst_d_sink    => mst_d_sink,
      mst_d_denied  => mst_d_denied,
      mst_d_data    => mst_d_data,
      mst_d_corrupt => mst_d_corrupt,
      slv_addr_mask => slv_addr_mask,
      slv_addr_base => slv_addr_base,
      slv_a_valid   => slv_a_valid,
      slv_a_ready   => slv_a_ready,
      slv_a_opcode  => slv_a_opcode,
      slv_a_param   => slv_a_param,
      slv_a_size    => slv_a_size,
      slv_a_source  => slv_a_source,
      slv_a_address => slv_a_address,
      slv_a_mask    => slv_a_mask,
      slv_a_data    => slv_a_data,
      slv_a_corrupt => slv_a_corrupt,
      slv_d_valid   => slv_d_valid,
      slv_d_ready   => slv_d_ready,
      slv_d_opcode  => slv_d_opcode,
      slv_d_param   => slv_d_param,
      slv_d_size    => slv_d_size,
      slv_d_source  => slv_d_source,
      slv_d_sink    => slv_d_sink,
      slv_d_denied  => slv_d_denied,
      slv_d_data    => slv_d_data,
      slv_d_corrupt => slv_d_corrupt
    );

  -- Connect the first target memory.
  u_slv0 : entity work.peripheral_bfm_slave_tl
    generic map (PLEN => 32,
      XLEN            => 32,
      TL_SRCW         => 8,
      TL_SINKW        => 1,
      TL_SZW          => 3,
      MEM_DEPTH       => 256)
    port map (
      rst       => rst,
      clk       => clk,
      a_valid   => slv_a_valid(0),
      a_ready   => slv_a_ready(0),
      a_opcode  => slv_a_opcode(0),
      a_param   => slv_a_param(0),
      a_size    => slv_a_size(0),
      a_source  => slv_a_source(0),
      a_address => slv_a_address(0),
      a_mask    => slv_a_mask(0),
      a_data    => slv_a_data(0),
      a_corrupt => slv_a_corrupt(0),
      d_valid   => slv_d_valid(0),
      d_ready   => slv_d_ready(0),
      d_opcode  => slv_d_opcode(0),
      d_param   => slv_d_param(0),
      d_size    => slv_d_size(0),
      d_source  => slv_d_source(0),
      d_sink    => slv_d_sink(0),
      d_denied  => slv_d_denied(0),
      d_data    => slv_d_data(0),
      d_corrupt => slv_d_corrupt(0)
    );

  -- Connect the second target memory.
  u_slv1 : entity work.peripheral_bfm_slave_tl
    generic map (PLEN => 32,
      XLEN            => 32,
      TL_SRCW         => 8,
      TL_SINKW        => 1,
      TL_SZW          => 3,
      MEM_DEPTH       => 256)
    port map (
      rst       => rst,
      clk       => clk,
      a_valid   => slv_a_valid(1),
      a_ready   => slv_a_ready(1),
      a_opcode  => slv_a_opcode(1),
      a_param   => slv_a_param(1),
      a_size    => slv_a_size(1),
      a_source  => slv_a_source(1),
      a_address => slv_a_address(1),
      a_mask    => slv_a_mask(1),
      a_data    => slv_a_data(1),
      a_corrupt => slv_a_corrupt(1),
      d_valid   => slv_d_valid(1),
      d_ready   => slv_d_ready(1),
      d_opcode  => slv_d_opcode(1),
      d_param   => slv_d_param(1),
      d_size    => slv_d_size(1),
      d_source  => slv_d_source(1),
      d_sink    => slv_d_sink(1),
      d_denied  => slv_d_denied(1),
      d_data    => slv_d_data(1),
      d_corrupt => slv_d_corrupt(1)
    );

end architecture rtl;
