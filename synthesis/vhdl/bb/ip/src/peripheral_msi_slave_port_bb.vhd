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

entity peripheral_msi_slave_port_bb is
  generic (
    PLEN    : integer := 14;
    XLEN    : integer := 16;
    MASTERS : integer := 5;
    SLAVES  : integer := 5
    );
  port (
    puc_rst : in std_logic;
    mclk    : in std_logic;

    -- Crossbar Master-facing Ports
    mstpriority  : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
    mst_per_en   : in  std_logic_vector(MASTERS-1 downto 0);
    mst_per_addr : in  std_logic_matrix(MASTERS-1 downto 0)(PLEN-1 downto 0);
    mst_per_we   : in  std_logic_matrix(MASTERS-1 downto 0)(XLEN/8-1 downto 0);
    mst_per_din  : in  std_logic_matrix(MASTERS-1 downto 0)(XLEN-1 downto 0);
    mst_per_dout : out std_logic_vector(XLEN-1 downto 0);

    -- BackBone Bus Target Port
    slv_per_en   : out std_logic;
    slv_per_addr : out std_logic_vector(PLEN-1 downto 0);
    slv_per_we   : out std_logic_vector(XLEN/8-1 downto 0);
    slv_per_din  : out std_logic_vector(XLEN-1 downto 0);
    slv_per_dout : in  std_logic_vector(XLEN-1 downto 0);

    can_switch     : in  std_logic_vector(MASTERS-1 downto 0);
    granted_master : out std_logic_vector(MASTERS-1 downto 0)
    );
end peripheral_msi_slave_port_bb;

architecture rtl of peripheral_msi_slave_port_bb is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  constant MASTER_BITS : integer := sel_bits(MASTERS);

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------

  signal requested_priority_lvl : std_logic_vector(2 downto 0);
  signal priority_masters       : std_logic_vector(MASTERS-1 downto 0);
  signal winner_onehot          : std_logic_vector(MASTERS-1 downto 0);
  signal last_granted_masters   : std_logic_matrix(7 downto 0)(MASTERS-1 downto 0);
  signal winner_idx             : std_logic_vector(MASTER_BITS-1 downto 0);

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
    req        : std_logic_vector(MASTERS-1 downto 0);
    priorities : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0)
    ) return std_logic_vector is
    variable res : std_logic_vector(2 downto 0) := (others => '0');
  begin
    for n in 0 to MASTERS - 1 loop
      if (req(n) = '1' and unsigned(priorities(n)) > unsigned(res)) then
        res := priorities(n);
      end if;
    end loop;
    return res;
  end highest_requested_priority;

  function requesters (
    req             : std_logic_vector(MASTERS-1 downto 0);
    priorities      : std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
    priority_select : std_logic_vector(2 downto 0)
    ) return std_logic_vector is
    variable res : std_logic_vector(MASTERS-1 downto 0);
  begin
    for n in 0 to MASTERS - 1 loop
      res(n) := to_stdlogic(priorities(n) = priority_select) and req(n);
    end loop;
    return res;
  end requesters;

  function nxt_master (
    pending_masters : std_logic_vector(MASTERS-1 downto 0);
    last_master     : std_logic_vector(MASTERS-1 downto 0)
    ) return std_logic_vector is
    variable offset : integer;
    variable sr     : std_logic_vector(MASTERS*2-1 downto 0);
    variable zero_v : std_logic_vector(MASTERS-1 downto 0) := (others => '0');
  begin
    offset := onehot2int(last_master) + 1;
    sr     := pending_masters & pending_masters;
    for n in 0 to MASTERS - 1 loop
      if (sr(n + offset) = '1') then
        return std_logic_vector(shift_left(to_unsigned(1, MASTERS), ((n + offset) mod MASTERS)));
      end if;
    end loop;
    return zero_v;
  end nxt_master;

begin
  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  requested_priority_lvl <= highest_requested_priority(mst_per_en, mstpriority);
  priority_masters       <= requesters(mst_per_en, mstpriority, requested_priority_lvl);
  winner_onehot          <= nxt_master(priority_masters, last_granted_masters(to_integer(unsigned(requested_priority_lvl))));
  winner_idx             <= std_logic_vector(to_unsigned(onehot2int(winner_onehot), MASTER_BITS));

  processing_0 : process (mclk, puc_rst)
  begin
    if (puc_rst = '1') then
      last_granted_masters <= (others => std_logic_vector(to_unsigned(1, MASTERS)));
    elsif (rising_edge(mclk)) then
      if (reduce_or(winner_onehot) = '1') then
        last_granted_masters(to_integer(unsigned(requested_priority_lvl))) <= winner_onehot;
      end if;
    end if;
  end process;

  granted_master <= winner_onehot;
  slv_per_en     <= reduce_or(winner_onehot);
  slv_per_addr   <= mst_per_addr(to_integer(unsigned(winner_idx)));
  slv_per_we     <= mst_per_we(to_integer(unsigned(winner_idx)));
  slv_per_din    <= mst_per_din(to_integer(unsigned(winner_idx)));
  mst_per_dout   <= slv_per_dout;

end rtl;
