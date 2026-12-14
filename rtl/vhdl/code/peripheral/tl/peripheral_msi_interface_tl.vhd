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

entity peripheral_msi_interface_tl is
  generic (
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
    rst : in std_logic;
    clk : in std_logic;

    -- Master Ports; TileLink initiators connect to these
    mst_priority  : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
    mst_a_valid   : in  std_logic_vector(MASTERS-1 downto 0);
    mst_a_ready   : out std_logic_vector(MASTERS-1 downto 0);
    mst_a_opcode  : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
    mst_a_param   : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
    mst_a_size    : in  std_logic_matrix(MASTERS-1 downto 0)(TL_SZW-1 downto 0);
    mst_a_source  : in  std_logic_matrix(MASTERS-1 downto 0)(TL_SRCW-1 downto 0);
    mst_a_address : in  std_logic_matrix(MASTERS-1 downto 0)(PLEN-1 downto 0);
    mst_a_mask    : in  std_logic_matrix(MASTERS-1 downto 0)(XLEN/8-1 downto 0);
    mst_a_data    : in  std_logic_matrix(MASTERS-1 downto 0)(XLEN-1 downto 0);
    mst_a_corrupt : in  std_logic_vector(MASTERS-1 downto 0);
    mst_d_valid   : out std_logic_vector(MASTERS-1 downto 0);
    mst_d_ready   : in  std_logic_vector(MASTERS-1 downto 0);
    mst_d_opcode  : out std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
    mst_d_param   : out std_logic_matrix(MASTERS-1 downto 0)(1 downto 0);
    mst_d_size    : out std_logic_matrix(MASTERS-1 downto 0)(TL_SZW-1 downto 0);
    mst_d_source  : out std_logic_matrix(MASTERS-1 downto 0)(TL_SRCW-1 downto 0);
    mst_d_sink    : out std_logic_matrix(MASTERS-1 downto 0)(TL_SINKW-1 downto 0);
    mst_d_denied  : out std_logic_vector(MASTERS-1 downto 0);
    mst_d_data    : out std_logic_matrix(MASTERS-1 downto 0)(XLEN-1 downto 0);
    mst_d_corrupt : out std_logic_vector(MASTERS-1 downto 0);

    -- Slave Ports; TileLink targets connect to these
    slv_addr_mask : in  std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
    slv_addr_base : in  std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
    slv_a_valid   : out std_logic_vector(SLAVES-1 downto 0);
    slv_a_ready   : in  std_logic_vector(SLAVES-1 downto 0);
    slv_a_opcode  : out std_logic_matrix(SLAVES-1 downto 0)(2 downto 0);
    slv_a_param   : out std_logic_matrix(SLAVES-1 downto 0)(2 downto 0);
    slv_a_size    : out std_logic_matrix(SLAVES-1 downto 0)(TL_SZW-1 downto 0);
    slv_a_source  : out std_logic_matrix(SLAVES-1 downto 0)(TL_SRCW-1 downto 0);
    slv_a_address : out std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
    slv_a_mask    : out std_logic_matrix(SLAVES-1 downto 0)(XLEN/8-1 downto 0);
    slv_a_data    : out std_logic_matrix(SLAVES-1 downto 0)(XLEN-1 downto 0);
    slv_a_corrupt : out std_logic_vector(SLAVES-1 downto 0);
    slv_d_valid   : in  std_logic_vector(SLAVES-1 downto 0);
    slv_d_ready   : out std_logic_vector(SLAVES-1 downto 0);
    slv_d_opcode  : in  std_logic_matrix(SLAVES-1 downto 0)(2 downto 0);
    slv_d_param   : in  std_logic_matrix(SLAVES-1 downto 0)(1 downto 0);
    slv_d_size    : in  std_logic_matrix(SLAVES-1 downto 0)(TL_SZW-1 downto 0);
    slv_d_source  : in  std_logic_matrix(SLAVES-1 downto 0)(TL_SRCW-1 downto 0);
    slv_d_sink    : in  std_logic_matrix(SLAVES-1 downto 0)(TL_SINKW-1 downto 0);
    slv_d_denied  : in  std_logic_vector(SLAVES-1 downto 0);
    slv_d_data    : in  std_logic_matrix(SLAVES-1 downto 0)(XLEN-1 downto 0);
    slv_d_corrupt : in  std_logic_vector(SLAVES-1 downto 0)
    );
end peripheral_msi_interface_tl;

architecture rtl of peripheral_msi_interface_tl is

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  component peripheral_msi_master_port_tl
    generic (
      PLEN     : integer := 32;
      XLEN     : integer := 32;
      TL_SRCW  : integer := 8;
      TL_SINKW : integer := 1;
      TL_SZW   : integer := 3;
      MASTERS  : integer := 5;
      SLAVES   : integer := 5
      );
    port (
      rst            : in  std_logic;
      clk            : in  std_logic;
      mst_priority   : in  std_logic_vector(2 downto 0);
      mst_a_valid    : in  std_logic;
      mst_a_ready    : out std_logic;
      mst_a_opcode   : in  std_logic_vector(2 downto 0);
      mst_a_param    : in  std_logic_vector(2 downto 0);
      mst_a_size     : in  std_logic_vector(TL_SZW-1 downto 0);
      mst_a_source   : in  std_logic_vector(TL_SRCW-1 downto 0);
      mst_a_address  : in  std_logic_vector(PLEN-1 downto 0);
      mst_a_mask     : in  std_logic_vector(XLEN/8-1 downto 0);
      mst_a_data     : in  std_logic_vector(XLEN-1 downto 0);
      mst_a_corrupt  : in  std_logic;
      mst_d_valid    : out std_logic;
      mst_d_ready    : in  std_logic;
      mst_d_opcode   : out std_logic_vector(2 downto 0);
      mst_d_param    : out std_logic_vector(1 downto 0);
      mst_d_size     : out std_logic_vector(TL_SZW-1 downto 0);
      mst_d_source   : out std_logic_vector(TL_SRCW-1 downto 0);
      mst_d_sink     : out std_logic_vector(TL_SINKW-1 downto 0);
      mst_d_denied   : out std_logic;
      mst_d_data     : out std_logic_vector(XLEN-1 downto 0);
      mst_d_corrupt  : out std_logic;
      slvADDRmask    : in  std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
      slvADDRbase    : in  std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
      slvpriority    : out std_logic_vector(2 downto 0);
      slv_a_req      : out std_logic_vector(SLAVES-1 downto 0);
      slv_a_valid    : out std_logic;
      slv_a_ready    : in  std_logic_vector(SLAVES-1 downto 0);
      slv_a_opcode   : out std_logic_vector(2 downto 0);
      slv_a_param    : out std_logic_vector(2 downto 0);
      slv_a_size     : out std_logic_vector(TL_SZW-1 downto 0);
      slv_a_source   : out std_logic_vector(TL_SRCW-1 downto 0);
      slv_a_address  : out std_logic_vector(PLEN-1 downto 0);
      slv_a_mask     : out std_logic_vector(XLEN/8-1 downto 0);
      slv_a_data     : out std_logic_vector(XLEN-1 downto 0);
      slv_a_corrupt  : out std_logic;
      slv_d_valid    : in  std_logic_vector(SLAVES-1 downto 0);
      slv_d_ready    : out std_logic;
      slv_d_opcode   : in  std_logic_matrix(SLAVES-1 downto 0)(2 downto 0);
      slv_d_param    : in  std_logic_matrix(SLAVES-1 downto 0)(1 downto 0);
      slv_d_size     : in  std_logic_matrix(SLAVES-1 downto 0)(TL_SZW-1 downto 0);
      slv_d_source   : in  std_logic_matrix(SLAVES-1 downto 0)(TL_SRCW-1 downto 0);
      slv_d_sink     : in  std_logic_matrix(SLAVES-1 downto 0)(TL_SINKW-1 downto 0);
      slv_d_denied   : in  std_logic_vector(SLAVES-1 downto 0);
      slv_d_data     : in  std_logic_matrix(SLAVES-1 downto 0)(XLEN-1 downto 0);
      slv_d_corrupt  : in  std_logic_vector(SLAVES-1 downto 0);
      can_switch     : out std_logic;
      master_granted : in  std_logic_vector(SLAVES-1 downto 0)
      );
  end component;

  component peripheral_msi_slave_port_tl
    generic (
      PLEN     : integer := 32;
      XLEN     : integer := 32;
      TL_SRCW  : integer := 8;
      TL_SINKW : integer := 1;
      TL_SZW   : integer := 3;
      MASTERS  : integer := 5;
      SLAVES   : integer := 5
      );
    port (
      rst            : in  std_logic;
      clk            : in  std_logic;
      mstpriority    : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
      mst_a_req      : in  std_logic_vector(MASTERS-1 downto 0);
      mst_a_valid    : in  std_logic_vector(MASTERS-1 downto 0);
      mst_a_ready    : out std_logic;
      mst_a_opcode   : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
      mst_a_param    : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
      mst_a_size     : in  std_logic_matrix(MASTERS-1 downto 0)(TL_SZW-1 downto 0);
      mst_a_source   : in  std_logic_matrix(MASTERS-1 downto 0)(TL_SRCW-1 downto 0);
      mst_a_address  : in  std_logic_matrix(MASTERS-1 downto 0)(PLEN-1 downto 0);
      mst_a_mask     : in  std_logic_matrix(MASTERS-1 downto 0)(XLEN/8-1 downto 0);
      mst_a_data     : in  std_logic_matrix(MASTERS-1 downto 0)(XLEN-1 downto 0);
      mst_a_corrupt  : in  std_logic_vector(MASTERS-1 downto 0);
      mst_d_valid    : out std_logic;
      mst_d_ready    : in  std_logic_vector(MASTERS-1 downto 0);
      mst_d_opcode   : out std_logic_vector(2 downto 0);
      mst_d_param    : out std_logic_vector(1 downto 0);
      mst_d_size     : out std_logic_vector(TL_SZW-1 downto 0);
      mst_d_source   : out std_logic_vector(TL_SRCW-1 downto 0);
      mst_d_sink     : out std_logic_vector(TL_SINKW-1 downto 0);
      mst_d_denied   : out std_logic;
      mst_d_data     : out std_logic_vector(XLEN-1 downto 0);
      mst_d_corrupt  : out std_logic;
      slv_a_valid    : out std_logic;
      slv_a_ready    : in  std_logic;
      slv_a_opcode   : out std_logic_vector(2 downto 0);
      slv_a_param    : out std_logic_vector(2 downto 0);
      slv_a_size     : out std_logic_vector(TL_SZW-1 downto 0);
      slv_a_source   : out std_logic_vector(TL_SRCW-1 downto 0);
      slv_a_address  : out std_logic_vector(PLEN-1 downto 0);
      slv_a_mask     : out std_logic_vector(XLEN/8-1 downto 0);
      slv_a_data     : out std_logic_vector(XLEN-1 downto 0);
      slv_a_corrupt  : out std_logic;
      slv_d_valid    : in  std_logic;
      slv_d_ready    : out std_logic;
      slv_d_opcode   : in  std_logic_vector(2 downto 0);
      slv_d_param    : in  std_logic_vector(1 downto 0);
      slv_d_size     : in  std_logic_vector(TL_SZW-1 downto 0);
      slv_d_source   : in  std_logic_vector(TL_SRCW-1 downto 0);
      slv_d_sink     : in  std_logic_vector(TL_SINKW-1 downto 0);
      slv_d_denied   : in  std_logic;
      slv_d_data     : in  std_logic_vector(XLEN-1 downto 0);
      slv_d_corrupt  : in  std_logic;
      can_switch     : in  std_logic_vector(MASTERS-1 downto 0);
      granted_master : out std_logic_vector(MASTERS-1 downto 0)
      );
  end component;

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------

  signal frommstpriority   : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
  signal frommst_areq      : std_logic_matrix(MASTERS-1 downto 0)(SLAVES-1 downto 0);
  signal frommst_avalid    : std_logic_vector(MASTERS-1 downto 0);
  signal tomst_aready      : std_logic_matrix(MASTERS-1 downto 0)(SLAVES-1 downto 0);
  signal frommst_aopcode   : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
  signal frommst_aparam    : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
  signal frommst_asize     : std_logic_matrix(MASTERS-1 downto 0)(TL_SZW-1 downto 0);
  signal frommst_asource   : std_logic_matrix(MASTERS-1 downto 0)(TL_SRCW-1 downto 0);
  signal frommst_aaddress  : std_logic_matrix(MASTERS-1 downto 0)(PLEN-1 downto 0);
  signal frommst_amask     : std_logic_matrix(MASTERS-1 downto 0)(XLEN/8-1 downto 0);
  signal frommst_adata     : std_logic_matrix(MASTERS-1 downto 0)(XLEN-1 downto 0);
  signal frommst_acorrupt  : std_logic_vector(MASTERS-1 downto 0);
  signal tomst_dvalid      : std_logic_matrix(MASTERS-1 downto 0)(SLAVES-1 downto 0);
  signal frommst_dready    : std_logic_vector(MASTERS-1 downto 0);
  signal tomst_dopcode     : std_logic_3array(MASTERS-1 downto 0)(SLAVES-1 downto 0)(2 downto 0);
  signal tomst_dparam      : std_logic_3array(MASTERS-1 downto 0)(SLAVES-1 downto 0)(1 downto 0);
  signal tomst_dsize       : std_logic_3array(MASTERS-1 downto 0)(SLAVES-1 downto 0)(TL_SZW-1 downto 0);
  signal tomst_dsource     : std_logic_3array(MASTERS-1 downto 0)(SLAVES-1 downto 0)(TL_SRCW-1 downto 0);
  signal tomst_dsink       : std_logic_3array(MASTERS-1 downto 0)(SLAVES-1 downto 0)(TL_SINKW-1 downto 0);
  signal tomst_ddenied     : std_logic_matrix(MASTERS-1 downto 0)(SLAVES-1 downto 0);
  signal tomst_ddata       : std_logic_3array(MASTERS-1 downto 0)(SLAVES-1 downto 0)(XLEN-1 downto 0);
  signal tomst_dcorrupt    : std_logic_matrix(MASTERS-1 downto 0)(SLAVES-1 downto 0);
  signal frommst_canswitch : std_logic_vector(MASTERS-1 downto 0);
  signal tomstgrant        : std_logic_matrix(MASTERS-1 downto 0)(SLAVES-1 downto 0);

  signal toslvpriority    : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(2 downto 0);
  signal toslv_areq       : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);
  signal toslv_avalid     : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);
  signal fromslv_aready   : std_logic_vector(SLAVES-1 downto 0);
  signal toslv_aopcode    : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(2 downto 0);
  signal toslv_aparam     : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(2 downto 0);
  signal toslv_asize      : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(TL_SZW-1 downto 0);
  signal toslv_asource    : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(TL_SRCW-1 downto 0);
  signal toslv_aaddress   : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(PLEN-1 downto 0);
  signal toslv_amask      : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(XLEN/8-1 downto 0);
  signal toslv_adata      : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(XLEN-1 downto 0);
  signal toslv_acorrupt   : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);
  signal fromslv_dvalid   : std_logic_vector(SLAVES-1 downto 0);
  signal toslv_dready     : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);
  signal fromslv_dopcode  : std_logic_matrix(SLAVES-1 downto 0)(2 downto 0);
  signal fromslv_dparam   : std_logic_matrix(SLAVES-1 downto 0)(1 downto 0);
  signal fromslv_dsize    : std_logic_matrix(SLAVES-1 downto 0)(TL_SZW-1 downto 0);
  signal fromslv_dsource  : std_logic_matrix(SLAVES-1 downto 0)(TL_SRCW-1 downto 0);
  signal fromslv_dsink    : std_logic_matrix(SLAVES-1 downto 0)(TL_SINKW-1 downto 0);
  signal fromslv_ddenied  : std_logic_vector(SLAVES-1 downto 0);
  signal fromslv_ddata    : std_logic_matrix(SLAVES-1 downto 0)(XLEN-1 downto 0);
  signal fromslv_dcorrupt : std_logic_vector(SLAVES-1 downto 0);
  signal toslv_canswitch  : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);
  signal fromslvgrant     : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);

begin
  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  generating_0 : for m in 0 to MASTERS - 1 generate
    master_port : peripheral_msi_master_port_tl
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
        mst_priority   => mst_priority(m),
        mst_a_valid    => mst_a_valid(m),
        mst_a_ready    => mst_a_ready(m),
        mst_a_opcode   => mst_a_opcode(m),
        mst_a_param    => mst_a_param(m),
        mst_a_size     => mst_a_size(m),
        mst_a_source   => mst_a_source(m),
        mst_a_address  => mst_a_address(m),
        mst_a_mask     => mst_a_mask(m),
        mst_a_data     => mst_a_data(m),
        mst_a_corrupt  => mst_a_corrupt(m),
        mst_d_valid    => mst_d_valid(m),
        mst_d_ready    => mst_d_ready(m),
        mst_d_opcode   => mst_d_opcode(m),
        mst_d_param    => mst_d_param(m),
        mst_d_size     => mst_d_size(m),
        mst_d_source   => mst_d_source(m),
        mst_d_sink     => mst_d_sink(m),
        mst_d_denied   => mst_d_denied(m),
        mst_d_data     => mst_d_data(m),
        mst_d_corrupt  => mst_d_corrupt(m),
        slvADDRmask    => slv_addr_mask,
        slvADDRbase    => slv_addr_base,
        slvpriority    => frommstpriority(m),
        slv_a_req      => frommst_areq(m),
        slv_a_valid    => frommst_avalid(m),
        slv_a_ready    => tomst_aready(m),
        slv_a_opcode   => frommst_aopcode(m),
        slv_a_param    => frommst_aparam(m),
        slv_a_size     => frommst_asize(m),
        slv_a_source   => frommst_asource(m),
        slv_a_address  => frommst_aaddress(m),
        slv_a_mask     => frommst_amask(m),
        slv_a_data     => frommst_adata(m),
        slv_a_corrupt  => frommst_acorrupt(m),
        slv_d_valid    => tomst_dvalid(m),
        slv_d_ready    => frommst_dready(m),
        slv_d_opcode   => tomst_dopcode(m),
        slv_d_param    => tomst_dparam(m),
        slv_d_size     => tomst_dsize(m),
        slv_d_source   => tomst_dsource(m),
        slv_d_sink     => tomst_dsink(m),
        slv_d_denied   => tomst_ddenied(m),
        slv_d_data     => tomst_ddata(m),
        slv_d_corrupt  => tomst_dcorrupt(m),
        can_switch     => frommst_canswitch(m),
        master_granted => tomstgrant(m)
        );
  end generate;

  -- Crossbar wire mangling: Master --> Slave
  generating_1 : for s in 0 to SLAVES - 1 generate
    generating_2 : for m in 0 to MASTERS - 1 generate
      toslvpriority(s)(m)   <= frommstpriority(m);
      toslv_areq(s)(m)      <= frommst_areq(m)(s);
      toslv_avalid(s)(m)    <= frommst_avalid(m) and frommst_areq(m)(s);
      toslv_aopcode(s)(m)   <= frommst_aopcode(m);
      toslv_aparam(s)(m)    <= frommst_aparam(m);
      toslv_asize(s)(m)     <= frommst_asize(m);
      toslv_asource(s)(m)   <= frommst_asource(m);
      toslv_aaddress(s)(m)  <= frommst_aaddress(m);
      toslv_amask(s)(m)     <= frommst_amask(m);
      toslv_adata(s)(m)     <= frommst_adata(m);
      toslv_acorrupt(s)(m)  <= frommst_acorrupt(m);
      toslv_dready(s)(m)    <= frommst_dready(m);
      toslv_canswitch(s)(m) <= frommst_canswitch(m);
    end generate;
  end generate;

  -- Crossbar wire mangling: Slave --> Master
  generating_3 : for m in 0 to MASTERS - 1 generate
    generating_4 : for s in 0 to SLAVES - 1 generate
      tomstgrant(m)(s)     <= fromslvgrant(s)(m);
      tomst_aready(m)(s)   <= fromslv_aready(s);
      tomst_dvalid(m)(s)   <= fromslv_dvalid(s);
      tomst_dopcode(m)(s)  <= fromslv_dopcode(s);
      tomst_dparam(m)(s)   <= fromslv_dparam(s);
      tomst_dsize(m)(s)    <= fromslv_dsize(s);
      tomst_dsource(m)(s)  <= fromslv_dsource(s);
      tomst_dsink(m)(s)    <= fromslv_dsink(s);
      tomst_ddenied(m)(s)  <= fromslv_ddenied(s);
      tomst_ddata(m)(s)    <= fromslv_ddata(s);
      tomst_dcorrupt(m)(s) <= fromslv_dcorrupt(s);
    end generate;
  end generate;

  generating_5 : for s in 0 to SLAVES - 1 generate
    slave_port : peripheral_msi_slave_port_tl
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
        mstpriority    => toslvpriority(s),
        mst_a_req      => toslv_areq(s),
        mst_a_valid    => toslv_avalid(s),
        mst_a_ready    => fromslv_aready(s),
        mst_a_opcode   => toslv_aopcode(s),
        mst_a_param    => toslv_aparam(s),
        mst_a_size     => toslv_asize(s),
        mst_a_source   => toslv_asource(s),
        mst_a_address  => toslv_aaddress(s),
        mst_a_mask     => toslv_amask(s),
        mst_a_data     => toslv_adata(s),
        mst_a_corrupt  => toslv_acorrupt(s),
        mst_d_valid    => fromslv_dvalid(s),
        mst_d_ready    => toslv_dready(s),
        mst_d_opcode   => fromslv_dopcode(s),
        mst_d_param    => fromslv_dparam(s),
        mst_d_size     => fromslv_dsize(s),
        mst_d_source   => fromslv_dsource(s),
        mst_d_sink     => fromslv_dsink(s),
        mst_d_denied   => fromslv_ddenied(s),
        mst_d_data     => fromslv_ddata(s),
        mst_d_corrupt  => fromslv_dcorrupt(s),
        slv_a_valid    => slv_a_valid(s),
        slv_a_ready    => slv_a_ready(s),
        slv_a_opcode   => slv_a_opcode(s),
        slv_a_param    => slv_a_param(s),
        slv_a_size     => slv_a_size(s),
        slv_a_source   => slv_a_source(s),
        slv_a_address  => slv_a_address(s),
        slv_a_mask     => slv_a_mask(s),
        slv_a_data     => slv_a_data(s),
        slv_a_corrupt  => slv_a_corrupt(s),
        slv_d_valid    => slv_d_valid(s),
        slv_d_ready    => slv_d_ready(s),
        slv_d_opcode   => slv_d_opcode(s),
        slv_d_param    => slv_d_param(s),
        slv_d_size     => slv_d_size(s),
        slv_d_source   => slv_d_source(s),
        slv_d_sink     => slv_d_sink(s),
        slv_d_denied   => slv_d_denied(s),
        slv_d_data     => slv_d_data(s),
        slv_d_corrupt  => slv_d_corrupt(s),
        can_switch     => toslv_canswitch(s),
        granted_master => fromslvgrant(s)
        );
  end generate;

end rtl;
