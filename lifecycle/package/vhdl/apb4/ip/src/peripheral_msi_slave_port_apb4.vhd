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

-- Arbitrate the APB4 requests that share one slave.

entity peripheral_msi_slave_port_apb4 is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN    : integer := 32;
    XLEN    : integer := 32;
    MASTERS : integer := 5;
    SLAVES  : integer := 5
  );
  port (
    -- APB4 clock, active-low reset and transfer signals.
    preset_n : in    std_logic;
    pclk     : in    std_logic;

    -- APB Slave Interfaces (receive from APB Master Ports)
    mst_priority : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_psel     : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_penable  : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_paddr    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
    mst_pwdata   : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
    mst_prdata   : out   std_logic_vector(XLEN - 1 downto 0);
    mst_pwrite   : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_pstrb    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN / 8 - 1 downto 0);
    mst_pprot    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_pready   : out   std_logic;
    mst_pslverr  : out   std_logic;

    -- APB Master Interface (connects to APB Slave)
    slv_psel    : out   std_logic;
    slv_penable : out   std_logic;
    slv_paddr   : out   std_logic_vector(PLEN - 1 downto 0);
    slv_pwdata  : out   std_logic_vector(XLEN - 1 downto 0);
    slv_prdata  : in    std_logic_vector(XLEN - 1 downto 0);
    slv_pwrite  : out   std_logic;
    slv_pstrb   : out   std_logic_vector(XLEN / 8 - 1 downto 0);
    slv_pprot   : out   std_logic_vector(2 downto 0);
    slv_pready  : in    std_logic;
    slv_pslverr : in    std_logic;

    -- Indicate when arbitration can change the selected master.
    can_switch     : in    std_logic_vector(MASTERS - 1 downto 0);
    granted_master : out   std_logic_vector(MASTERS - 1 downto 0)
  );
end entity peripheral_msi_slave_port_apb4;

-- Select the granted master and multiplex the shared target signals.

architecture rtl of peripheral_msi_slave_port_apb4 is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  -- Width of the encoded master selection.
  constant MASTER_BITS : integer := sel_bits(MASTERS);

  ------------------------------------------------------------------------------
  -- Internal signals
  ------------------------------------------------------------------------------

  -- Arbitration priority and request masks.
  signal requested_priority_lvl : std_logic_vector(2 downto 0);
  signal priority_masters       : std_logic_vector(MASTERS - 1 downto 0);
  signal pending_master         : std_logic_vector(MASTERS - 1 downto 0);
  signal last_granted_master    : std_logic_vector(MASTERS - 1 downto 0);
  signal last_granted_masters   : std_logic_matrix_t(7 downto 0)(MASTERS - 1 downto 0);
  signal granted_master_idx     : std_logic_vector(MASTER_BITS - 1 downto 0);
  signal can_switch_master      : std_logic;
  signal granted_master_sgn     : std_logic_vector(MASTERS - 1 downto 0);

  ------------------------------------------------------------------------------
  -- Functions
  ------------------------------------------------------------------------------

  -- Encode the asserted bit position as an integer.

  function onehot2int (
    -- One-hot selection vector.
    onehot : std_logic_vector(MASTERS - 1 downto 0)
  ) return integer is

    -- Hold intermediate transaction results.
    variable res : integer := 0;

  begin

    for i in 0 to MASTERS - 1 loop

      if (onehot(i) = '1') then
        res := i;
      end if;

    end loop;

    return res;

  end function onehot2int;

  -- Find the highest priority among current requests.

  function highest_requested_priority (
    -- Active requests and their configured priorities.
    sel        : std_logic_vector(MASTERS - 1 downto 0);
    priorities : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0)
  ) return std_logic_vector is

    -- Hold intermediate transaction results.
    variable res : std_logic_vector(2 downto 0) := (others => '0');

  begin

    for n in 0 to MASTERS - 1 loop

      if (sel(n) = '1' and unsigned(priorities(n)) > unsigned(res)) then
        res := priorities(n);
      end if;

    end loop;

    return res;

  end function highest_requested_priority;

  -- Identify masters requesting the selected priority.

  function requesters (
    -- Active requests, priorities and eligibility threshold.
    sel             : std_logic_vector(MASTERS - 1 downto 0);
    priorities      : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    priority_select : std_logic_vector(2 downto 0)
  ) return std_logic_vector is

    -- Hold intermediate transaction results.
    variable res : std_logic_vector(MASTERS - 1 downto 0);

  begin

    for n in 0 to MASTERS - 1 loop

      res(n) := to_stdlogic(priorities(n) = priority_select) and sel(n);

    end loop;

    return res;

  end function requesters;

  -- Choose the next eligible master for arbitration.

  function nxt_master (
    -- Master requests awaiting arbitration.
    pending_masters : std_logic_vector(MASTERS - 1 downto 0);
    last_master     : std_logic_vector(MASTERS - 1 downto 0);
    current_master  : std_logic_vector(MASTERS - 1 downto 0)
  ) return std_logic_vector is

    -- Locate the addressed byte within the transfer.
    variable offset : integer;
    variable sr     : std_logic_vector(MASTERS * 2 - 1 downto 0);

  begin

    offset := onehot2int(last_master) + 1;
    sr     := pending_masters & pending_masters;

    for n in 0 to MASTERS - 1 loop

      if (sr(n + offset) = '1') then
        return std_logic_vector(shift_left(to_unsigned(1, MASTERS), ((n + offset) mod MASTERS)));
      end if;

    end loop;

    return current_master;

  end function nxt_master;

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  requested_priority_lvl <= highest_requested_priority(mst_psel, mst_priority);
  priority_masters       <= requesters(mst_psel, mst_priority, requested_priority_lvl);
  last_granted_master    <= last_granted_masters(to_integer(unsigned(requested_priority_lvl)));
  pending_master         <= nxt_master(priority_masters, last_granted_master, granted_master_sgn);
  can_switch_master      <= can_switch(to_integer(unsigned(granted_master_idx)));

  -- Update the grant for the next transfer on rising pclk edges with asynchronous reset.
  p_arbitrate : process (pclk, preset_n)
  begin

    if (preset_n = '0') then
      granted_master_sgn   <= std_logic_vector(to_unsigned(1, MASTERS));
      granted_master_idx   <= (others => '0');
      last_granted_masters <= (others => std_logic_vector(to_unsigned(1, MASTERS)));
    elsif (rising_edge(pclk)) then
      if (can_switch_master = '1') then
        granted_master_sgn                                                 <= pending_master;
        granted_master_idx                                                 <= std_logic_vector(to_unsigned(onehot2int(pending_master), MASTER_BITS));
        last_granted_masters(to_integer(unsigned(requested_priority_lvl))) <= pending_master;
      end if;
    end if;

  end process p_arbitrate;

  granted_master <= granted_master_sgn;

  slv_psel    <= mst_psel(to_integer(unsigned(granted_master_idx)));
  slv_penable <= mst_penable(to_integer(unsigned(granted_master_idx)));
  slv_paddr   <= mst_paddr(to_integer(unsigned(granted_master_idx)));
  slv_pwdata  <= mst_pwdata(to_integer(unsigned(granted_master_idx)));
  slv_pwrite  <= mst_pwrite(to_integer(unsigned(granted_master_idx)));
  slv_pstrb   <= mst_pstrb(to_integer(unsigned(granted_master_idx)));
  slv_pprot   <= mst_pprot(to_integer(unsigned(granted_master_idx)));

  mst_prdata  <= slv_prdata;
  mst_pready  <= slv_pready;
  mst_pslverr <= slv_pslverr;

end architecture rtl;
