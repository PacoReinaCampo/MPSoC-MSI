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
--              MPSoC-RISCV CPU                                               --
--              Master Slave Interface Top                                    --
--              TileLink Bus Interface                                        --
--                                                                            --
--------------------------------------------------------------------------------

-- Copyright (c) 2018-2019 by the author(s)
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

-- Route TileLink transfers between the configured masters and slaves.

entity peripheral_msi_interface_tl is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN     : integer := 32;
    XLEN     : integer := 32;
    TL_SRCW  : integer := 8;
    TL_SINKW : integer := 1;
    TL_SZW   : integer := 3;
    MASTERS  : integer := 5;
    SLAVES   : integer := 5
  );
  port (
    -- Common signals
    rst : in    std_logic;
    clk : in    std_logic;

    -- Master Ports; TileLink initiators connect to these
    mst_priority  : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_a_valid   : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_a_ready   : out   std_logic_vector(MASTERS - 1 downto 0);
    mst_a_opcode  : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_a_param   : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_a_size    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(TL_SZW - 1 downto 0);
    mst_a_source  : in    std_logic_matrix_t(MASTERS - 1 downto 0)(TL_SRCW - 1 downto 0);
    mst_a_address : in    std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
    mst_a_mask    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN / 8 - 1 downto 0);
    mst_a_data    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
    mst_a_corrupt : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_d_valid   : out   std_logic_vector(MASTERS - 1 downto 0);
    mst_d_ready   : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_d_opcode  : out   std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_d_param   : out   std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
    mst_d_size    : out   std_logic_matrix_t(MASTERS - 1 downto 0)(TL_SZW - 1 downto 0);
    mst_d_source  : out   std_logic_matrix_t(MASTERS - 1 downto 0)(TL_SRCW - 1 downto 0);
    mst_d_sink    : out   std_logic_matrix_t(MASTERS - 1 downto 0)(TL_SINKW - 1 downto 0);
    mst_d_denied  : out   std_logic_vector(MASTERS - 1 downto 0);
    mst_d_data    : out   std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
    mst_d_corrupt : out   std_logic_vector(MASTERS - 1 downto 0);

    -- Slave Ports; TileLink targets connect to these
    slv_addr_mask : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_addr_base : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_a_valid   : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_a_ready   : in    std_logic_vector(SLAVES - 1 downto 0);
    slv_a_opcode  : out   std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
    slv_a_param   : out   std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
    slv_a_size    : out   std_logic_matrix_t(SLAVES - 1 downto 0)(TL_SZW - 1 downto 0);
    slv_a_source  : out   std_logic_matrix_t(SLAVES - 1 downto 0)(TL_SRCW - 1 downto 0);
    slv_a_address : out   std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_a_mask    : out   std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN / 8 - 1 downto 0);
    slv_a_data    : out   std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
    slv_a_corrupt : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_d_valid   : in    std_logic_vector(SLAVES - 1 downto 0);
    slv_d_ready   : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_d_opcode  : in    std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
    slv_d_param   : in    std_logic_matrix_t(SLAVES - 1 downto 0)(1 downto 0);
    slv_d_size    : in    std_logic_matrix_t(SLAVES - 1 downto 0)(TL_SZW - 1 downto 0);
    slv_d_source  : in    std_logic_matrix_t(SLAVES - 1 downto 0)(TL_SRCW - 1 downto 0);
    slv_d_sink    : in    std_logic_matrix_t(SLAVES - 1 downto 0)(TL_SINKW - 1 downto 0);
    slv_d_denied  : in    std_logic_vector(SLAVES - 1 downto 0);
    slv_d_data    : in    std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
    slv_d_corrupt : in    std_logic_vector(SLAVES - 1 downto 0)
  );
end entity peripheral_msi_interface_tl;

-- Connect the master and slave port arrays through the crossbar.

architecture rtl of peripheral_msi_interface_tl is

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  component peripheral_msi_master_port_tl
    generic (
      -- Address and data widths for the attached bus interfaces.
      PLEN     : integer := 32;
      XLEN     : integer := 32;
      TL_SRCW  : integer := 8;
      TL_SINKW : integer := 1;
      TL_SZW   : integer := 3;
      MASTERS  : integer := 5;
      SLAVES   : integer := 5
    );
    port (
      -- TileLink clock, reset and transfer signals.
      rst            : in    std_logic;
      clk            : in    std_logic;
      mst_priority   : in    std_logic_vector(2 downto 0);
      mst_a_valid    : in    std_logic;
      mst_a_ready    : out   std_logic;
      mst_a_opcode   : in    std_logic_vector(2 downto 0);
      mst_a_param    : in    std_logic_vector(2 downto 0);
      mst_a_size     : in    std_logic_vector(TL_SZW - 1 downto 0);
      mst_a_source   : in    std_logic_vector(TL_SRCW - 1 downto 0);
      mst_a_address  : in    std_logic_vector(PLEN - 1 downto 0);
      mst_a_mask     : in    std_logic_vector(XLEN / 8 - 1 downto 0);
      mst_a_data     : in    std_logic_vector(XLEN - 1 downto 0);
      mst_a_corrupt  : in    std_logic;
      mst_d_valid    : out   std_logic;
      mst_d_ready    : in    std_logic;
      mst_d_opcode   : out   std_logic_vector(2 downto 0);
      mst_d_param    : out   std_logic_vector(1 downto 0);
      mst_d_size     : out   std_logic_vector(TL_SZW - 1 downto 0);
      mst_d_source   : out   std_logic_vector(TL_SRCW - 1 downto 0);
      mst_d_sink     : out   std_logic_vector(TL_SINKW - 1 downto 0);
      mst_d_denied   : out   std_logic;
      mst_d_data     : out   std_logic_vector(XLEN - 1 downto 0);
      mst_d_corrupt  : out   std_logic;
      slv_addr_mask  : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
      slv_addr_base  : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
      slv_priority   : out   std_logic_vector(2 downto 0);
      slv_a_req      : out   std_logic_vector(SLAVES - 1 downto 0);
      slv_a_valid    : out   std_logic;
      slv_a_ready    : in    std_logic_vector(SLAVES - 1 downto 0);
      slv_a_opcode   : out   std_logic_vector(2 downto 0);
      slv_a_param    : out   std_logic_vector(2 downto 0);
      slv_a_size     : out   std_logic_vector(TL_SZW - 1 downto 0);
      slv_a_source   : out   std_logic_vector(TL_SRCW - 1 downto 0);
      slv_a_address  : out   std_logic_vector(PLEN - 1 downto 0);
      slv_a_mask     : out   std_logic_vector(XLEN / 8 - 1 downto 0);
      slv_a_data     : out   std_logic_vector(XLEN - 1 downto 0);
      slv_a_corrupt  : out   std_logic;
      slv_d_valid    : in    std_logic_vector(SLAVES - 1 downto 0);
      slv_d_ready    : out   std_logic;
      slv_d_opcode   : in    std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
      slv_d_param    : in    std_logic_matrix_t(SLAVES - 1 downto 0)(1 downto 0);
      slv_d_size     : in    std_logic_matrix_t(SLAVES - 1 downto 0)(TL_SZW - 1 downto 0);
      slv_d_source   : in    std_logic_matrix_t(SLAVES - 1 downto 0)(TL_SRCW - 1 downto 0);
      slv_d_sink     : in    std_logic_matrix_t(SLAVES - 1 downto 0)(TL_SINKW - 1 downto 0);
      slv_d_denied   : in    std_logic_vector(SLAVES - 1 downto 0);
      slv_d_data     : in    std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
      slv_d_corrupt  : in    std_logic_vector(SLAVES - 1 downto 0);
      can_switch     : out   std_logic;
      master_granted : in    std_logic_vector(SLAVES - 1 downto 0)
    );
  end component peripheral_msi_master_port_tl;

  component peripheral_msi_slave_port_tl
    generic (
      -- Address and data widths for the attached bus interfaces.
      PLEN     : integer := 32;
      XLEN     : integer := 32;
      TL_SRCW  : integer := 8;
      TL_SINKW : integer := 1;
      TL_SZW   : integer := 3;
      MASTERS  : integer := 5;
      SLAVES   : integer := 5
    );
    port (
      -- TileLink clock, reset and transfer signals.
      rst            : in    std_logic;
      clk            : in    std_logic;
      mst_priority   : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
      mst_a_req      : in    std_logic_vector(MASTERS - 1 downto 0);
      mst_a_valid    : in    std_logic_vector(MASTERS - 1 downto 0);
      mst_a_ready    : out   std_logic;
      mst_a_opcode   : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
      mst_a_param    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
      mst_a_size     : in    std_logic_matrix_t(MASTERS - 1 downto 0)(TL_SZW - 1 downto 0);
      mst_a_source   : in    std_logic_matrix_t(MASTERS - 1 downto 0)(TL_SRCW - 1 downto 0);
      mst_a_address  : in    std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
      mst_a_mask     : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN / 8 - 1 downto 0);
      mst_a_data     : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
      mst_a_corrupt  : in    std_logic_vector(MASTERS - 1 downto 0);
      mst_d_valid    : out   std_logic;
      mst_d_ready    : in    std_logic_vector(MASTERS - 1 downto 0);
      mst_d_opcode   : out   std_logic_vector(2 downto 0);
      mst_d_param    : out   std_logic_vector(1 downto 0);
      mst_d_size     : out   std_logic_vector(TL_SZW - 1 downto 0);
      mst_d_source   : out   std_logic_vector(TL_SRCW - 1 downto 0);
      mst_d_sink     : out   std_logic_vector(TL_SINKW - 1 downto 0);
      mst_d_denied   : out   std_logic;
      mst_d_data     : out   std_logic_vector(XLEN - 1 downto 0);
      mst_d_corrupt  : out   std_logic;
      slv_a_valid    : out   std_logic;
      slv_a_ready    : in    std_logic;
      slv_a_opcode   : out   std_logic_vector(2 downto 0);
      slv_a_param    : out   std_logic_vector(2 downto 0);
      slv_a_size     : out   std_logic_vector(TL_SZW - 1 downto 0);
      slv_a_source   : out   std_logic_vector(TL_SRCW - 1 downto 0);
      slv_a_address  : out   std_logic_vector(PLEN - 1 downto 0);
      slv_a_mask     : out   std_logic_vector(XLEN / 8 - 1 downto 0);
      slv_a_data     : out   std_logic_vector(XLEN - 1 downto 0);
      slv_a_corrupt  : out   std_logic;
      slv_d_valid    : in    std_logic;
      slv_d_ready    : out   std_logic;
      slv_d_opcode   : in    std_logic_vector(2 downto 0);
      slv_d_param    : in    std_logic_vector(1 downto 0);
      slv_d_size     : in    std_logic_vector(TL_SZW - 1 downto 0);
      slv_d_source   : in    std_logic_vector(TL_SRCW - 1 downto 0);
      slv_d_sink     : in    std_logic_vector(TL_SINKW - 1 downto 0);
      slv_d_denied   : in    std_logic;
      slv_d_data     : in    std_logic_vector(XLEN - 1 downto 0);
      slv_d_corrupt  : in    std_logic;
      can_switch     : in    std_logic_vector(MASTERS - 1 downto 0);
      granted_master : out   std_logic_vector(MASTERS - 1 downto 0)
    );
  end component peripheral_msi_slave_port_tl;

  ------------------------------------------------------------------------------
  -- Internal signals
  ------------------------------------------------------------------------------

  -- Collect signals from the master ports.
  signal from_mst_priority   : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal from_mst_areq       : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);
  signal from_mst_avalid     : std_logic_vector(MASTERS - 1 downto 0);
  signal to_mst_aready       : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);
  signal from_mst_aopcode    : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal from_mst_aparam     : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
  signal from_mst_asize      : std_logic_matrix_t(MASTERS - 1 downto 0)(TL_SZW - 1 downto 0);
  signal from_mst_asource    : std_logic_matrix_t(MASTERS - 1 downto 0)(TL_SRCW - 1 downto 0);
  signal from_mst_aaddress   : std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
  signal from_mst_amask      : std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN / 8 - 1 downto 0);
  signal from_mst_adata      : std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
  signal from_mst_acorrupt   : std_logic_vector(MASTERS - 1 downto 0);
  signal to_mst_dvalid       : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);
  signal from_mst_dready     : std_logic_vector(MASTERS - 1 downto 0);
  signal to_mst_dopcode      : std_logic_3array_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0)(2 downto 0);
  signal to_mst_dparam       : std_logic_3array_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0)(1 downto 0);
  signal to_mst_dsize        : std_logic_3array_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0)(TL_SZW - 1 downto 0);
  signal to_mst_dsource      : std_logic_3array_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0)(TL_SRCW - 1 downto 0);
  signal to_mst_dsink        : std_logic_3array_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0)(TL_SINKW - 1 downto 0);
  signal to_mst_ddenied      : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);
  signal to_mst_ddata        : std_logic_3array_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
  signal to_mst_dcorrupt     : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);
  signal from_mst_can_switch : std_logic_vector(MASTERS - 1 downto 0);
  signal to_mst_grant        : std_logic_matrix_t(MASTERS - 1 downto 0)(SLAVES - 1 downto 0);

  -- Route signals to the slave ports.
  signal to_slv_priority   : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(2 downto 0);
  signal to_slv_areq       : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal to_slv_avalid     : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal from_slv_aready   : std_logic_vector(SLAVES - 1 downto 0);
  signal to_slv_aopcode    : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(2 downto 0);
  signal to_slv_aparam     : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(2 downto 0);
  signal to_slv_asize      : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(TL_SZW - 1 downto 0);
  signal to_slv_asource    : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(TL_SRCW - 1 downto 0);
  signal to_slv_aaddress   : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
  signal to_slv_amask      : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(XLEN / 8 - 1 downto 0);
  signal to_slv_adata      : std_logic_3array_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
  signal to_slv_acorrupt   : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal from_slv_dvalid   : std_logic_vector(SLAVES - 1 downto 0);
  signal to_slv_dready     : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal from_slv_dopcode  : std_logic_matrix_t(SLAVES - 1 downto 0)(2 downto 0);
  signal from_slv_dparam   : std_logic_matrix_t(SLAVES - 1 downto 0)(1 downto 0);
  signal from_slv_dsize    : std_logic_matrix_t(SLAVES - 1 downto 0)(TL_SZW - 1 downto 0);
  signal from_slv_dsource  : std_logic_matrix_t(SLAVES - 1 downto 0)(TL_SRCW - 1 downto 0);
  signal from_slv_dsink    : std_logic_matrix_t(SLAVES - 1 downto 0)(TL_SINKW - 1 downto 0);
  signal from_slv_ddenied  : std_logic_vector(SLAVES - 1 downto 0);
  signal from_slv_ddata    : std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
  signal from_slv_dcorrupt : std_logic_vector(SLAVES - 1 downto 0);
  signal to_slv_can_switch : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);
  signal from_slv_grant    : std_logic_matrix_t(SLAVES - 1 downto 0)(MASTERS - 1 downto 0);

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  -- Provide a request path for every master.

  gen_master_ports : for master_index in 0 to MASTERS - 1 generate
    -- Decode one master request stream.
    u_master_port : peripheral_msi_master_port_tl
      generic map (
        PLEN     => PLEN,
        XLEN     => XLEN,
        TL_SRCW  => TL_SRCW,
        TL_SINKW => TL_SINKW,
        TL_SZW   => TL_SZW,
        MASTERS  => MASTERS,
        SLAVES   => SLAVES
      )
      port map (
        rst            => rst,
        clk            => clk,
        mst_priority   => mst_priority(master_index),
        mst_a_valid    => mst_a_valid(master_index),
        mst_a_ready    => mst_a_ready(master_index),
        mst_a_opcode   => mst_a_opcode(master_index),
        mst_a_param    => mst_a_param(master_index),
        mst_a_size     => mst_a_size(master_index),
        mst_a_source   => mst_a_source(master_index),
        mst_a_address  => mst_a_address(master_index),
        mst_a_mask     => mst_a_mask(master_index),
        mst_a_data     => mst_a_data(master_index),
        mst_a_corrupt  => mst_a_corrupt(master_index),
        mst_d_valid    => mst_d_valid(master_index),
        mst_d_ready    => mst_d_ready(master_index),
        mst_d_opcode   => mst_d_opcode(master_index),
        mst_d_param    => mst_d_param(master_index),
        mst_d_size     => mst_d_size(master_index),
        mst_d_source   => mst_d_source(master_index),
        mst_d_sink     => mst_d_sink(master_index),
        mst_d_denied   => mst_d_denied(master_index),
        mst_d_data     => mst_d_data(master_index),
        mst_d_corrupt  => mst_d_corrupt(master_index),
        slv_addr_mask  => slv_addr_mask,
        slv_addr_base  => slv_addr_base,
        slv_priority   => from_mst_priority(master_index),
        slv_a_req      => from_mst_areq(master_index),
        slv_a_valid    => from_mst_avalid(master_index),
        slv_a_ready    => to_mst_aready(master_index),
        slv_a_opcode   => from_mst_aopcode(master_index),
        slv_a_param    => from_mst_aparam(master_index),
        slv_a_size     => from_mst_asize(master_index),
        slv_a_source   => from_mst_asource(master_index),
        slv_a_address  => from_mst_aaddress(master_index),
        slv_a_mask     => from_mst_amask(master_index),
        slv_a_data     => from_mst_adata(master_index),
        slv_a_corrupt  => from_mst_acorrupt(master_index),
        slv_d_valid    => to_mst_dvalid(master_index),
        slv_d_ready    => from_mst_dready(master_index),
        slv_d_opcode   => to_mst_dopcode(master_index),
        slv_d_param    => to_mst_dparam(master_index),
        slv_d_size     => to_mst_dsize(master_index),
        slv_d_source   => to_mst_dsource(master_index),
        slv_d_sink     => to_mst_dsink(master_index),
        slv_d_denied   => to_mst_ddenied(master_index),
        slv_d_data     => to_mst_ddata(master_index),
        slv_d_corrupt  => to_mst_dcorrupt(master_index),
        can_switch     => from_mst_can_switch(master_index),
        master_granted => to_mst_grant(master_index)
      );

  end generate gen_master_ports;

  -- Crossbar wire mangling: Master --> Slave

  gen_slave_requests : for slave_index in 0 to SLAVES - 1 generate
    -- Collect the request from each master for this target.

    gen_request_sources : for master_index in 0 to MASTERS - 1 generate
      to_slv_priority(slave_index)(master_index)   <= from_mst_priority(master_index);
      to_slv_areq(slave_index)(master_index)       <= from_mst_areq(master_index)(slave_index);
      to_slv_avalid(slave_index)(master_index)     <= from_mst_avalid(master_index) and from_mst_areq(master_index)(slave_index);
      to_slv_aopcode(slave_index)(master_index)    <= from_mst_aopcode(master_index);
      to_slv_aparam(slave_index)(master_index)     <= from_mst_aparam(master_index);
      to_slv_asize(slave_index)(master_index)      <= from_mst_asize(master_index);
      to_slv_asource(slave_index)(master_index)    <= from_mst_asource(master_index);
      to_slv_aaddress(slave_index)(master_index)   <= from_mst_aaddress(master_index);
      to_slv_amask(slave_index)(master_index)      <= from_mst_amask(master_index);
      to_slv_adata(slave_index)(master_index)      <= from_mst_adata(master_index);
      to_slv_acorrupt(slave_index)(master_index)   <= from_mst_acorrupt(master_index);
      to_slv_dready(slave_index)(master_index)     <= from_mst_dready(master_index);
      to_slv_can_switch(slave_index)(master_index) <= from_mst_can_switch(master_index);
    end generate gen_request_sources;

  end generate gen_slave_requests;

  -- Crossbar wire mangling: Slave --> Master

  gen_master_responses : for master_index in 0 to MASTERS - 1 generate
    -- Route each target response back to this master.

    gen_response_sources : for slave_index in 0 to SLAVES - 1 generate
      to_mst_grant(master_index)(slave_index)    <= from_slv_grant(slave_index)(master_index);
      to_mst_aready(master_index)(slave_index)   <= from_slv_aready(slave_index);
      to_mst_dvalid(master_index)(slave_index)   <= from_slv_dvalid(slave_index);
      to_mst_dopcode(master_index)(slave_index)  <= from_slv_dopcode(slave_index);
      to_mst_dparam(master_index)(slave_index)   <= from_slv_dparam(slave_index);
      to_mst_dsize(master_index)(slave_index)    <= from_slv_dsize(slave_index);
      to_mst_dsource(master_index)(slave_index)  <= from_slv_dsource(slave_index);
      to_mst_dsink(master_index)(slave_index)    <= from_slv_dsink(slave_index);
      to_mst_ddenied(master_index)(slave_index)  <= from_slv_ddenied(slave_index);
      to_mst_ddata(master_index)(slave_index)    <= from_slv_ddata(slave_index);
      to_mst_dcorrupt(master_index)(slave_index) <= from_slv_dcorrupt(slave_index);
    end generate gen_response_sources;

  end generate gen_master_responses;

  -- Provide an arbitration path for every slave.

  gen_slave_ports : for slave_index in 0 to SLAVES - 1 generate
    -- Arbitrate requests for one target.
    u_slave_port : peripheral_msi_slave_port_tl
      generic map (
        PLEN     => PLEN,
        XLEN     => XLEN,
        TL_SRCW  => TL_SRCW,
        TL_SINKW => TL_SINKW,
        TL_SZW   => TL_SZW,
        MASTERS  => MASTERS,
        SLAVES   => SLAVES
      )
      port map (
        rst            => rst,
        clk            => clk,
        mst_priority   => to_slv_priority(slave_index),
        mst_a_req      => to_slv_areq(slave_index),
        mst_a_valid    => to_slv_avalid(slave_index),
        mst_a_ready    => from_slv_aready(slave_index),
        mst_a_opcode   => to_slv_aopcode(slave_index),
        mst_a_param    => to_slv_aparam(slave_index),
        mst_a_size     => to_slv_asize(slave_index),
        mst_a_source   => to_slv_asource(slave_index),
        mst_a_address  => to_slv_aaddress(slave_index),
        mst_a_mask     => to_slv_amask(slave_index),
        mst_a_data     => to_slv_adata(slave_index),
        mst_a_corrupt  => to_slv_acorrupt(slave_index),
        mst_d_valid    => from_slv_dvalid(slave_index),
        mst_d_ready    => to_slv_dready(slave_index),
        mst_d_opcode   => from_slv_dopcode(slave_index),
        mst_d_param    => from_slv_dparam(slave_index),
        mst_d_size     => from_slv_dsize(slave_index),
        mst_d_source   => from_slv_dsource(slave_index),
        mst_d_sink     => from_slv_dsink(slave_index),
        mst_d_denied   => from_slv_ddenied(slave_index),
        mst_d_data     => from_slv_ddata(slave_index),
        mst_d_corrupt  => from_slv_dcorrupt(slave_index),
        slv_a_valid    => slv_a_valid(slave_index),
        slv_a_ready    => slv_a_ready(slave_index),
        slv_a_opcode   => slv_a_opcode(slave_index),
        slv_a_param    => slv_a_param(slave_index),
        slv_a_size     => slv_a_size(slave_index),
        slv_a_source   => slv_a_source(slave_index),
        slv_a_address  => slv_a_address(slave_index),
        slv_a_mask     => slv_a_mask(slave_index),
        slv_a_data     => slv_a_data(slave_index),
        slv_a_corrupt  => slv_a_corrupt(slave_index),
        slv_d_valid    => slv_d_valid(slave_index),
        slv_d_ready    => slv_d_ready(slave_index),
        slv_d_opcode   => slv_d_opcode(slave_index),
        slv_d_param    => slv_d_param(slave_index),
        slv_d_size     => slv_d_size(slave_index),
        slv_d_source   => slv_d_source(slave_index),
        slv_d_sink     => slv_d_sink(slave_index),
        slv_d_denied   => slv_d_denied(slave_index),
        slv_d_data     => slv_d_data(slave_index),
        slv_d_corrupt  => slv_d_corrupt(slave_index),
        can_switch     => to_slv_can_switch(slave_index),
        granted_master => from_slv_grant(slave_index)
      );

  end generate gen_slave_ports;

end architecture rtl;
