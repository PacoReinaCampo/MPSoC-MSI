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
--              BackBone Bus Interface                                        --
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
use work.peripheral_bb_pkg.all;

entity peripheral_msi_interface_bb is
  generic (
    PLEN    : integer := 32;
    XLEN    : integer := 32;
    MASTERS : integer := 5;
    SLAVES  : integer := 5
    );
  port (
    -- Common signals
    puc_rst : in std_logic;
    mclk    : in std_logic;

    -- Master Ports; BackBone initiators connect to these
    mst_priority  : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
    mst_per_addr  : in  std_logic_matrix(MASTERS-1 downto 0)(PLEN-1 downto 0);
    mst_per_en    : in  std_logic_vector(MASTERS-1 downto 0);
    mst_per_we    : in  std_logic_matrix(MASTERS-1 downto 0)(XLEN/8-1 downto 0);
    mst_per_din   : in  std_logic_matrix(MASTERS-1 downto 0)(XLEN-1 downto 0);
    mst_per_dout  : out std_logic_matrix(MASTERS-1 downto 0)(XLEN-1 downto 0);
    mst_per_ready : out std_logic_vector(MASTERS-1 downto 0);
    mst_per_error : out std_logic_vector(MASTERS-1 downto 0);

    -- Slave Ports; BackBone targets connect to these
    slv_addr_mask : in  std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
    slv_addr_base : in  std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
    slv_per_addr  : out std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
    slv_per_en    : out std_logic_vector(SLAVES-1 downto 0);
    slv_per_we    : out std_logic_matrix(SLAVES-1 downto 0)(XLEN/8-1 downto 0);
    slv_per_din   : out std_logic_matrix(SLAVES-1 downto 0)(XLEN-1 downto 0);
    slv_per_dout  : in  std_logic_matrix(SLAVES-1 downto 0)(XLEN-1 downto 0)
    );
end peripheral_msi_interface_bb;

architecture rtl of peripheral_msi_interface_bb is

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  component peripheral_msi_master_port_bb
    generic (
      PLEN    : integer := 32;
      XLEN    : integer := 32;
      MASTERS : integer := 5;
      SLAVES  : integer := 5
      );
    port (
      puc_rst        : in  std_logic;
      mclk           : in  std_logic;
      mst_priority   : in  std_logic_vector(2 downto 0);
      mst_per_addr   : in  std_logic_vector(PLEN-1 downto 0);
      mst_per_en     : in  std_logic;
      mst_per_we     : in  std_logic_vector(XLEN/8-1 downto 0);
      mst_per_din    : in  std_logic_vector(XLEN-1 downto 0);
      mst_per_dout   : out std_logic_vector(XLEN-1 downto 0);
      mst_per_ready  : out std_logic;
      mst_per_error  : out std_logic;
      slvADDRmask    : in  std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
      slvADDRbase    : in  std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
      slvpriority    : out std_logic_vector(2 downto 0);
      slv_per_en     : out std_logic_vector(SLAVES-1 downto 0);
      slv_per_addr   : out std_logic_vector(PLEN-1 downto 0);
      slv_per_we     : out std_logic_vector(XLEN/8-1 downto 0);
      slv_per_din    : out std_logic_vector(XLEN-1 downto 0);
      slv_per_dout   : in  std_logic_matrix(SLAVES-1 downto 0)(XLEN-1 downto 0);
      can_switch     : out std_logic;
      master_granted : in  std_logic_vector(SLAVES-1 downto 0)
      );
  end component;

  component peripheral_msi_slave_port_bb
    generic (
      PLEN    : integer := 32;
      XLEN    : integer := 32;
      MASTERS : integer := 5;
      SLAVES  : integer := 5
      );
    port (
      puc_rst        : in  std_logic;
      mclk           : in  std_logic;
      mstpriority    : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
      mst_per_en     : in  std_logic_vector(MASTERS-1 downto 0);
      mst_per_addr   : in  std_logic_matrix(MASTERS-1 downto 0)(PLEN-1 downto 0);
      mst_per_we     : in  std_logic_matrix(MASTERS-1 downto 0)(XLEN/8-1 downto 0);
      mst_per_din    : in  std_logic_matrix(MASTERS-1 downto 0)(XLEN-1 downto 0);
      mst_per_dout   : out std_logic_vector(XLEN-1 downto 0);
      slv_per_en     : out std_logic;
      slv_per_addr   : out std_logic_vector(PLEN-1 downto 0);
      slv_per_we     : out std_logic_vector(XLEN/8-1 downto 0);
      slv_per_din    : out std_logic_vector(XLEN-1 downto 0);
      slv_per_dout   : in  std_logic_vector(XLEN-1 downto 0);
      can_switch     : in  std_logic_vector(MASTERS-1 downto 0);
      granted_master : out std_logic_vector(MASTERS-1 downto 0)
      );
  end component;

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------

  signal frommstpriority   : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
  signal frommst_en        : std_logic_matrix(MASTERS-1 downto 0)(SLAVES-1 downto 0);
  signal frommst_addr      : std_logic_matrix(MASTERS-1 downto 0)(PLEN-1 downto 0);
  signal frommst_we        : std_logic_matrix(MASTERS-1 downto 0)(XLEN/8-1 downto 0);
  signal frommst_din       : std_logic_matrix(MASTERS-1 downto 0)(XLEN-1 downto 0);
  signal tomst_dout        : std_logic_3array(MASTERS-1 downto 0)(SLAVES-1 downto 0)(XLEN-1 downto 0);
  signal frommst_canswitch : std_logic_vector(MASTERS-1 downto 0);
  signal tomstgrant        : std_logic_matrix(MASTERS-1 downto 0)(SLAVES-1 downto 0);

  signal toslvpriority   : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(2 downto 0);
  signal toslv_en        : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);
  signal toslv_addr      : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(PLEN-1 downto 0);
  signal toslv_we        : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(XLEN/8-1 downto 0);
  signal toslv_din       : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(XLEN-1 downto 0);
  signal fromslv_dout    : std_logic_matrix(SLAVES-1 downto 0)(XLEN-1 downto 0);
  signal toslv_canswitch : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);
  signal fromslvgrant    : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);

begin
  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  generating_0 : for m in 0 to MASTERS - 1 generate
    master_port : peripheral_msi_master_port_bb
      generic map (
        PLEN    => PLEN,
        XLEN    => XLEN,
        MASTERS => MASTERS,
        SLAVES  => SLAVES
        )
      port map (
        puc_rst        => puc_rst,
        mclk           => mclk,
        mst_priority   => mst_priority(m),
        mst_per_addr   => mst_per_addr(m),
        mst_per_en     => mst_per_en(m),
        mst_per_we     => mst_per_we(m),
        mst_per_din    => mst_per_din(m),
        mst_per_dout   => mst_per_dout(m),
        mst_per_ready  => mst_per_ready(m),
        mst_per_error  => mst_per_error(m),
        slvADDRmask    => slv_addr_mask,
        slvADDRbase    => slv_addr_base,
        slvpriority    => frommstpriority(m),
        slv_per_en     => frommst_en(m),
        slv_per_addr   => frommst_addr(m),
        slv_per_we     => frommst_we(m),
        slv_per_din    => frommst_din(m),
        slv_per_dout   => tomst_dout(m),
        can_switch     => frommst_canswitch(m),
        master_granted => tomstgrant(m)
        );
  end generate;

  -- Crossbar wire mangling: Master --> Slave
  generating_1 : for s in 0 to SLAVES - 1 generate
    generating_2 : for m in 0 to MASTERS - 1 generate
      toslvpriority(s)(m)   <= frommstpriority(m);
      toslv_en(s)(m)        <= frommst_en(m)(s);
      toslv_addr(s)(m)      <= frommst_addr(m);
      toslv_we(s)(m)        <= frommst_we(m);
      toslv_din(s)(m)       <= frommst_din(m);
      toslv_canswitch(s)(m) <= frommst_canswitch(m);
    end generate;
  end generate;

  -- Crossbar wire mangling: Slave --> Master
  generating_3 : for m in 0 to MASTERS - 1 generate
    generating_4 : for s in 0 to SLAVES - 1 generate
      tomstgrant(m)(s) <= fromslvgrant(s)(m);
      tomst_dout(m)(s) <= fromslv_dout(s);
    end generate;
  end generate;

  generating_5 : for s in 0 to SLAVES - 1 generate
    slave_port : peripheral_msi_slave_port_bb
      generic map (
        PLEN    => PLEN,
        XLEN    => XLEN,
        MASTERS => MASTERS,
        SLAVES  => SLAVES
        )
      port map (
        puc_rst        => puc_rst,
        mclk           => mclk,
        mstpriority    => toslvpriority(s),
        mst_per_en     => toslv_en(s),
        mst_per_addr   => toslv_addr(s),
        mst_per_we     => toslv_we(s),
        mst_per_din    => toslv_din(s),
        mst_per_dout   => fromslv_dout(s),
        slv_per_en     => slv_per_en(s),
        slv_per_addr   => slv_per_addr(s),
        slv_per_we     => slv_per_we(s),
        slv_per_din    => slv_per_din(s),
        slv_per_dout   => slv_per_dout(s),
        can_switch     => toslv_canswitch(s),
        granted_master => fromslvgrant(s)
        );
  end generate;

end rtl;
