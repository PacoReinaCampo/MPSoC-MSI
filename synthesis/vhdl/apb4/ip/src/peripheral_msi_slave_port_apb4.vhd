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
--              Master Slave Interface Slave Port                             --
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

entity peripheral_msi_slave_port_apb4 is
  generic (
    PLEN    : integer := 32;
    XLEN    : integer := 32;
    MASTERS : integer := 5;
    SLAVES  : integer := 5
    );
  port (
    PRESETn : in std_logic;
    PCLK    : in std_logic;

    -- APB Slave Interfaces (receive from APB Master Ports)
    mstpriority : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
    mstPSEL     : in  std_logic_vector(MASTERS-1 downto 0);
    mstPENABLE  : in  std_logic_vector(MASTERS-1 downto 0);
    mstPADDR    : in  std_logic_matrix(MASTERS-1 downto 0)(PLEN-1 downto 0);
    mstPWDATA   : in  std_logic_matrix(MASTERS-1 downto 0)(XLEN-1 downto 0);
    mstPRDATA   : out std_logic_vector(XLEN-1 downto 0);
    mstPWRITE   : in  std_logic_vector(MASTERS-1 downto 0);
    mstPSTRB    : in  std_logic_matrix(MASTERS-1 downto 0)(XLEN/8-1 downto 0);
    mstPPROT    : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
    mstPREADY   : out std_logic;
    mstPSLVERR  : out std_logic;

    -- APB Master Interface (connects to APB Slave)
    slv_PSEL    : out std_logic;
    slv_PENABLE : out std_logic;
    slv_PADDR   : out std_logic_vector(PLEN-1 downto 0);
    slv_PWDATA  : out std_logic_vector(XLEN-1 downto 0);
    slv_PRDATA  : in  std_logic_vector(XLEN-1 downto 0);
    slv_PWRITE  : out std_logic;
    slv_PSTRB   : out std_logic_vector(XLEN/8-1 downto 0);
    slv_PPROT   : out std_logic_vector(2 downto 0);
    slv_PREADY  : in  std_logic;
    slv_PSLVERR : in  std_logic;

    can_switch     : in  std_logic_vector(MASTERS-1 downto 0);
    granted_master : out std_logic_vector(MASTERS-1 downto 0)
    );
end peripheral_msi_slave_port_apb4;

architecture rtl of peripheral_msi_slave_port_apb4 is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  constant MASTER_BITS : integer := sel_bits(MASTERS);

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------

  signal requested_priority_lvl : std_logic_vector(2 downto 0);
  signal priority_masters       : std_logic_vector(MASTERS-1 downto 0);
  signal pending_master         : std_logic_vector(MASTERS-1 downto 0);
  signal last_granted_master    : std_logic_vector(MASTERS-1 downto 0);
  signal last_granted_masters   : std_logic_matrix(7 downto 0)(MASTERS-1 downto 0);
  signal granted_master_idx     : std_logic_vector(MASTER_BITS-1 downto 0);
  signal can_switch_master      : std_logic;
  signal granted_master_sgn     : std_logic_vector(MASTERS-1 downto 0);

  ------------------------------------------------------------------------------
  -- Functions
  ------------------------------------------------------------------------------

  function onehot2int (
    onehot : std_logic_vector(MASTERS-1 downto 0)
    ) return integer is
    variable res : integer := 0;
  begin
    for i in 0 to MASTERS - 1 loop
      if (onehot(i) = '1') then
        res := i;
      end if;
    end loop;
    return res;
  end onehot2int;

  function highest_requested_priority (
    sel        : std_logic_vector(MASTERS-1 downto 0);
    priorities : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0)
    ) return std_logic_vector is
    variable res : std_logic_vector(2 downto 0) := (others => '0');
  begin
    for n in 0 to MASTERS - 1 loop
      if (sel(n) = '1' and unsigned(priorities(n)) > unsigned(res)) then
        res := priorities(n);
      end if;
    end loop;
    return res;
  end highest_requested_priority;

  function requesters (
    sel             : std_logic_vector(MASTERS-1 downto 0);
    priorities      : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
    priority_select : std_logic_vector(2 downto 0)
    ) return std_logic_vector is
    variable res : std_logic_vector(MASTERS-1 downto 0);
  begin
    for n in 0 to MASTERS - 1 loop
      res(n) := to_stdlogic(priorities(n) = priority_select) and sel(n);
    end loop;
    return res;
  end requesters;

  function nxt_master (
    pending_masters : std_logic_vector(MASTERS-1 downto 0);
    last_master     : std_logic_vector(MASTERS-1 downto 0);
    current_master  : std_logic_vector(MASTERS-1 downto 0)
    ) return std_logic_vector is
    variable offset : integer;
    variable sr     : std_logic_vector(MASTERS*2-1 downto 0);
  begin
    offset := onehot2int(last_master) + 1;
    sr     := pending_masters & pending_masters;
    for n in 0 to MASTERS - 1 loop
      if (sr(n + offset) = '1') then
        return std_logic_vector(shift_left(to_unsigned(1, MASTERS), ((n + offset) mod MASTERS)));
      end if;
    end loop;
    return current_master;
  end nxt_master;

begin
  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  requested_priority_lvl <= highest_requested_priority(mstPSEL, mstpriority);
  priority_masters       <= requesters(mstPSEL, mstpriority, requested_priority_lvl);
  last_granted_master    <= last_granted_masters(to_integer(unsigned(requested_priority_lvl)));
  pending_master         <= nxt_master(priority_masters, last_granted_master, granted_master_sgn);
  can_switch_master      <= can_switch(to_integer(unsigned(granted_master_idx)));

  processing_0 : process (PCLK, PRESETn)
  begin
    if (PRESETn = '0') then
      granted_master_sgn   <= std_logic_vector(to_unsigned(1, MASTERS));
      granted_master_idx   <= (others => '0');
      last_granted_masters <= (others => std_logic_vector(to_unsigned(1, MASTERS)));
    elsif (rising_edge(PCLK)) then
      if (can_switch_master = '1') then
        granted_master_sgn                                                 <= pending_master;
        granted_master_idx                                                 <= std_logic_vector(to_unsigned(onehot2int(pending_master), MASTER_BITS));
        last_granted_masters(to_integer(unsigned(requested_priority_lvl))) <= pending_master;
      end if;
    end if;
  end process;

  granted_master <= granted_master_sgn;

  slv_PSEL    <= mstPSEL(to_integer(unsigned(granted_master_idx)));
  slv_PENABLE <= mstPENABLE(to_integer(unsigned(granted_master_idx)));
  slv_PADDR   <= mstPADDR(to_integer(unsigned(granted_master_idx)));
  slv_PWDATA  <= mstPWDATA(to_integer(unsigned(granted_master_idx)));
  slv_PWRITE  <= mstPWRITE(to_integer(unsigned(granted_master_idx)));
  slv_PSTRB   <= mstPSTRB(to_integer(unsigned(granted_master_idx)));
  slv_PPROT   <= mstPPROT(to_integer(unsigned(granted_master_idx)));

  mstPRDATA   <= slv_PRDATA;
  mstPREADY   <= slv_PREADY;
  mstPSLVERR  <= slv_PSLVERR;

end rtl;
