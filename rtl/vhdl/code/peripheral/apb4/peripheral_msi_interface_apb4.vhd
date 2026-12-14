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
--              AMBA4 APB Bus Interface                                       --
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
use work.peripheral_apb4_pkg.all;

entity peripheral_msi_interface_apb4 is
  generic (
    PLEN    : integer := 32;
    XLEN    : integer := 32;
    MASTERS : integer := 5;
    SLAVES  : integer := 5
    );
  port (
    -- Common signals
    PRESETn : in std_logic;
    PCLK    : in std_logic;

    -- Master Ports; APB masters connect to these
    mst_priority : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
    mst_PSEL     : in  std_logic_vector(MASTERS-1 downto 0);
    mst_PENABLE  : in  std_logic_vector(MASTERS-1 downto 0);
    mst_PADDR    : in  std_logic_matrix(MASTERS-1 downto 0)(PLEN-1 downto 0);
    mst_PWDATA   : in  std_logic_matrix(MASTERS-1 downto 0)(XLEN-1 downto 0);
    mst_PRDATA   : out std_logic_matrix(MASTERS-1 downto 0)(XLEN-1 downto 0);
    mst_PWRITE   : in  std_logic_vector(MASTERS-1 downto 0);
    mst_PSTRB    : in  std_logic_matrix(MASTERS-1 downto 0)(XLEN/8-1 downto 0);
    mst_PPROT    : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
    mst_PREADY   : out std_logic_vector(MASTERS-1 downto 0);
    mst_PSLVERR  : out std_logic_vector(MASTERS-1 downto 0);

    -- Slave Ports; APB Slaves connect to these
    slv_addr_mask : in  std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
    slv_addr_base : in  std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
    slv_PSEL      : out std_logic_vector(SLAVES-1 downto 0);
    slv_PENABLE   : out std_logic_vector(SLAVES-1 downto 0);
    slv_PADDR     : out std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
    slv_PWDATA    : out std_logic_matrix(SLAVES-1 downto 0)(XLEN-1 downto 0);
    slv_PRDATA    : in  std_logic_matrix(SLAVES-1 downto 0)(XLEN-1 downto 0);
    slv_PWRITE    : out std_logic_vector(SLAVES-1 downto 0);
    slv_PSTRB     : out std_logic_matrix(SLAVES-1 downto 0)(XLEN/8-1 downto 0);
    slv_PPROT     : out std_logic_matrix(SLAVES-1 downto 0)(2 downto 0);
    slv_PREADY    : in  std_logic_vector(SLAVES-1 downto 0);
    slv_PSLVERR   : in  std_logic_vector(SLAVES-1 downto 0)
    );
end peripheral_msi_interface_apb4;

architecture rtl of peripheral_msi_interface_apb4 is

  ------------------------------------------------------------------------------
  -- Components
  ------------------------------------------------------------------------------

  component peripheral_msi_master_port_apb4
    generic (
      PLEN    : integer := 32;
      XLEN    : integer := 32;
      MASTERS : integer := 5;
      SLAVES  : integer := 5
      );
    port (
      PRESETn        : in  std_logic;
      PCLK           : in  std_logic;
      mst_priority   : in  std_logic_vector(2 downto 0);
      mst_PSEL       : in  std_logic;
      mst_PENABLE    : in  std_logic;
      mst_PADDR      : in  std_logic_vector(PLEN-1 downto 0);
      mst_PWDATA     : in  std_logic_vector(XLEN-1 downto 0);
      mst_PRDATA     : out std_logic_vector(XLEN-1 downto 0);
      mst_PWRITE     : in  std_logic;
      mst_PSTRB      : in  std_logic_vector(XLEN/8-1 downto 0);
      mst_PPROT      : in  std_logic_vector(2 downto 0);
      mst_PREADY     : out std_logic;
      mst_PSLVERR    : out std_logic;
      slvPADDRmask   : in  std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
      slvPADDRbase   : in  std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
      slvPSEL        : out std_logic_vector(SLAVES-1 downto 0);
      slvPENABLE     : out std_logic;
      slvPADDR       : out std_logic_vector(PLEN-1 downto 0);
      slvPWDATA      : out std_logic_vector(XLEN-1 downto 0);
      slvPRDATA      : in  std_logic_matrix(SLAVES-1 downto 0)(XLEN-1 downto 0);
      slvPWRITE      : out std_logic;
      slvPSTRB       : out std_logic_vector(XLEN/8-1 downto 0);
      slvPPROT       : out std_logic_vector(2 downto 0);
      slvPREADY      : in  std_logic_vector(SLAVES-1 downto 0);
      slvPSLVERR     : in  std_logic_vector(SLAVES-1 downto 0);
      can_switch     : out std_logic;
      slvpriority    : out std_logic_vector(2 downto 0);
      master_granted : in  std_logic_vector(SLAVES-1 downto 0)
      );
  end component;

  component peripheral_msi_slave_port_apb4
    generic (
      PLEN    : integer := 32;
      XLEN    : integer := 32;
      MASTERS : integer := 5;
      SLAVES  : integer := 5
      );
    port (
      PRESETn        : in  std_logic;
      PCLK           : in  std_logic;
      mstpriority    : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
      mstPSEL        : in  std_logic_vector(MASTERS-1 downto 0);
      mstPENABLE     : in  std_logic_vector(MASTERS-1 downto 0);
      mstPADDR       : in  std_logic_matrix(MASTERS-1 downto 0)(PLEN-1 downto 0);
      mstPWDATA      : in  std_logic_matrix(MASTERS-1 downto 0)(XLEN-1 downto 0);
      mstPRDATA      : out std_logic_vector(XLEN-1 downto 0);
      mstPWRITE      : in  std_logic_vector(MASTERS-1 downto 0);
      mstPSTRB       : in  std_logic_matrix(MASTERS-1 downto 0)(XLEN/8-1 downto 0);
      mstPPROT       : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
      mstPREADY      : out std_logic;
      mstPSLVERR     : out std_logic;
      slv_PSEL       : out std_logic;
      slv_PENABLE    : out std_logic;
      slv_PADDR      : out std_logic_vector(PLEN-1 downto 0);
      slv_PWDATA     : out std_logic_vector(XLEN-1 downto 0);
      slv_PRDATA     : in  std_logic_vector(XLEN-1 downto 0);
      slv_PWRITE     : out std_logic;
      slv_PSTRB      : out std_logic_vector(XLEN/8-1 downto 0);
      slv_PPROT      : out std_logic_vector(2 downto 0);
      slv_PREADY     : in  std_logic;
      slv_PSLVERR    : in  std_logic;
      can_switch     : in  std_logic_vector(MASTERS-1 downto 0);
      granted_master : out std_logic_vector(MASTERS-1 downto 0)
      );
  end component;

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------

  signal frommstpriority   : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
  signal frommstPSEL       : std_logic_matrix(MASTERS-1 downto 0)(SLAVES-1 downto 0);
  signal frommstPENABLE    : std_logic_vector(MASTERS-1 downto 0);
  signal frommstPADDR      : std_logic_matrix(MASTERS-1 downto 0)(PLEN-1 downto 0);
  signal frommstPWDATA     : std_logic_matrix(MASTERS-1 downto 0)(XLEN-1 downto 0);
  signal tomstPRDATA       : std_logic_3array(MASTERS-1 downto 0)(SLAVES-1 downto 0)(XLEN-1 downto 0);
  signal frommstPWRITE     : std_logic_vector(MASTERS-1 downto 0);
  signal frommstPSTRB      : std_logic_matrix(MASTERS-1 downto 0)(XLEN/8-1 downto 0);
  signal frommstPPROT      : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
  signal frommst_canswitch : std_logic_vector(MASTERS-1 downto 0);
  signal tomstPREADY       : std_logic_matrix(MASTERS-1 downto 0)(SLAVES-1 downto 0);
  signal tomstPSLVERR      : std_logic_matrix(MASTERS-1 downto 0)(SLAVES-1 downto 0);
  signal tomstgrant        : std_logic_matrix(MASTERS-1 downto 0)(SLAVES-1 downto 0);

  signal toslvpriority   : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(2 downto 0);
  signal toslvPSEL       : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);
  signal toslvPENABLE    : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);
  signal toslvPADDR      : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(PLEN-1 downto 0);
  signal toslvPWDATA     : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(XLEN-1 downto 0);
  signal fromslvPRDATA   : std_logic_matrix(SLAVES-1 downto 0)(XLEN-1 downto 0);
  signal toslvPWRITE     : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);
  signal toslvPSTRB      : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(XLEN/8-1 downto 0);
  signal toslvPPROT      : std_logic_3array(SLAVES-1 downto 0)(MASTERS-1 downto 0)(2 downto 0);
  signal toslv_canswitch : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);
  signal fromslvPREADY   : std_logic_vector(SLAVES-1 downto 0);
  signal fromslvPSLVERR  : std_logic_vector(SLAVES-1 downto 0);
  signal fromslvgrant    : std_logic_matrix(SLAVES-1 downto 0)(MASTERS-1 downto 0);

begin
  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  -- Hookup Master Interfaces
  generating_0 : for m in 0 to MASTERS - 1 generate
    master_port : peripheral_msi_master_port_apb4
      generic map (
        PLEN    => PLEN,
        XLEN    => XLEN,
        MASTERS => MASTERS,
        SLAVES  => SLAVES
        )
      port map (
        PRESETn        => PRESETn,
        PCLK           => PCLK,
        mst_priority   => mst_priority(m),
        mst_PSEL       => mst_PSEL(m),
        mst_PENABLE    => mst_PENABLE(m),
        mst_PADDR      => mst_PADDR(m),
        mst_PWDATA     => mst_PWDATA(m),
        mst_PRDATA     => mst_PRDATA(m),
        mst_PWRITE     => mst_PWRITE(m),
        mst_PSTRB      => mst_PSTRB(m),
        mst_PPROT      => mst_PPROT(m),
        mst_PREADY     => mst_PREADY(m),
        mst_PSLVERR    => mst_PSLVERR(m),
        slvPADDRmask   => slv_addr_mask,
        slvPADDRbase   => slv_addr_base,
        slvpriority    => frommstpriority(m),
        slvPSEL        => frommstPSEL(m),
        slvPENABLE     => frommstPENABLE(m),
        slvPADDR       => frommstPADDR(m),
        slvPWDATA      => frommstPWDATA(m),
        slvPRDATA      => tomstPRDATA(m),
        slvPWRITE      => frommstPWRITE(m),
        slvPSTRB       => frommstPSTRB(m),
        slvPPROT       => frommstPPROT(m),
        slvPREADY      => tomstPREADY(m),
        slvPSLVERR     => tomstPSLVERR(m),
        can_switch     => frommst_canswitch(m),
        master_granted => tomstgrant(m)
        );
  end generate;

  -- Crossbar wire mangling: Master --> Slave
  generating_1 : for s in 0 to SLAVES - 1 generate
    generating_2 : for m in 0 to MASTERS - 1 generate
      toslvpriority(s)(m)   <= frommstpriority(m);
      toslvPSEL(s)(m)       <= frommstPSEL(m)(s);
      toslvPENABLE(s)(m)    <= frommstPENABLE(m);
      toslvPADDR(s)(m)      <= frommstPADDR(m);
      toslvPWDATA(s)(m)     <= frommstPWDATA(m);
      toslvPWRITE(s)(m)     <= frommstPWRITE(m);
      toslvPSTRB(s)(m)      <= frommstPSTRB(m);
      toslvPPROT(s)(m)      <= frommstPPROT(m);
      toslv_canswitch(s)(m) <= frommst_canswitch(m);
    end generate;
  end generate;

  -- Crossbar wire mangling: Slave --> Master
  generating_3 : for m in 0 to MASTERS - 1 generate
    generating_4 : for s in 0 to SLAVES - 1 generate
      tomstgrant(m)(s)   <= fromslvgrant(s)(m);
      tomstPRDATA(m)(s)  <= fromslvPRDATA(s);
      tomstPREADY(m)(s)  <= fromslvPREADY(s);
      tomstPSLVERR(m)(s) <= fromslvPSLVERR(s);
    end generate;
  end generate;

  -- Hookup Slave Interfaces
  generating_5 : for s in 0 to SLAVES - 1 generate
    slave_port : peripheral_msi_slave_port_apb4
      generic map (
        PLEN    => PLEN,
        XLEN    => XLEN,
        MASTERS => MASTERS,
        SLAVES  => SLAVES
        )
      port map (
        PRESETn        => PRESETn,
        PCLK           => PCLK,
        mstpriority    => toslvpriority(s),
        mstPSEL        => toslvPSEL(s),
        mstPENABLE     => toslvPENABLE(s),
        mstPADDR       => toslvPADDR(s),
        mstPWDATA      => toslvPWDATA(s),
        mstPRDATA      => fromslvPRDATA(s),
        mstPWRITE      => toslvPWRITE(s),
        mstPSTRB       => toslvPSTRB(s),
        mstPPROT       => toslvPPROT(s),
        mstPREADY      => fromslvPREADY(s),
        mstPSLVERR     => fromslvPSLVERR(s),
        slv_PSEL       => slv_PSEL(s),
        slv_PENABLE    => slv_PENABLE(s),
        slv_PADDR      => slv_PADDR(s),
        slv_PWDATA     => slv_PWDATA(s),
        slv_PRDATA     => slv_PRDATA(s),
        slv_PWRITE     => slv_PWRITE(s),
        slv_PSTRB      => slv_PSTRB(s),
        slv_PPROT      => slv_PPROT(s),
        slv_PREADY     => slv_PREADY(s),
        slv_PSLVERR    => slv_PSLVERR(s),
        can_switch     => toslv_canswitch(s),
        granted_master => fromslvgrant(s)
        );
  end generate;

end rtl;
