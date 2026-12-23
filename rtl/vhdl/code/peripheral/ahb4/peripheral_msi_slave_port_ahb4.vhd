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
--              AMBA4 AHB-Lite Bus Interface                                  --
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
  use ieee.math_real.all;
  use work.vhdl_pkg.all;
  use work.peripheral_ahb4_pkg.all;

-- Arbitrate the AHB4 requests that share one slave.

entity peripheral_msi_slave_port_ahb4 is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN    : integer := 64;
    XLEN    : integer := 64;
    MASTERS : integer := 5;
    SLAVES  : integer := 5
  );
  port (
    -- AHB4 clock, active-low reset and transfer signals.
    hclk     : in    std_logic;
    hreset_n : in    std_logic;

    -- AHB Slave Interfaces (receive data from AHB Masters)
    -- AHB Masters conect to these ports
    mst_priority  : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_hsel      : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_haddr     : in    std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
    mst_hwdata    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
    mst_hrdata    : out   std_logic_vector(XLEN - 1 downto 0);
    mst_hwrite    : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_hsize     : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_hburst    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_hprot     : in    std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
    mst_htrans    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
    mst_hmastlock : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_hready    : in    std_logic_vector(MASTERS - 1 downto 0); -- HREADY input from master-bus
    mst_hreadyout : out   std_logic;                              -- HREADYOUT output to master-bus
    mst_hresp     : out   std_logic;

    -- AHB Master Interfaces (send data to AHB slaves)
    -- AHB Slaves connect to these ports
    slv_hsel      : out   std_logic;
    slv_haddr     : out   std_logic_vector(PLEN - 1 downto 0);
    slv_hwdata    : out   std_logic_vector(XLEN - 1 downto 0);
    slv_hrdata    : in    std_logic_vector(XLEN - 1 downto 0);
    slv_hwrite    : out   std_logic;
    slv_hsize     : out   std_logic_vector(2 downto 0);
    slv_hburst    : out   std_logic_vector(2 downto 0);
    slv_hprot     : out   std_logic_vector(3 downto 0);
    slv_htrans    : out   std_logic_vector(1 downto 0);
    slv_hmastlock : out   std_logic;
    slv_hreadyout : out   std_logic;
    slv_hready    : in    std_logic;
    slv_hresp     : in    std_logic;

    -- Indicate when arbitration can change the selected master.
    can_switch     : in    std_logic_vector(MASTERS - 1 downto 0);
    granted_master : out   std_logic_vector(MASTERS - 1 downto 0)
  );
end entity peripheral_msi_slave_port_ahb4;

-- Select the granted master and multiplex the shared target signals.

architecture rtl of peripheral_msi_slave_port_ahb4 is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------
  -- Width of the encoded master selection.
  constant MASTER_BITS : integer := sel_bits(MASTERS);

  ------------------------------------------------------------------------------
  -- Internal signals
  ------------------------------------------------------------------------------
  signal requested_priority_lvl : std_logic_vector(2 downto 0);           -- requested priority level
  signal priority_masters       : std_logic_vector(MASTERS - 1 downto 0); -- all masters at this priority level

  signal pending_master       : std_logic_vector(MASTERS - 1 downto 0);               -- next master waiting to be served
  signal last_granted_master  : std_logic_vector(MASTERS - 1 downto 0);               -- for requested priority level
  signal last_granted_masters : std_logic_matrix_t(7 downto 0)(MASTERS - 1 downto 0); -- per priority level, for round-robin

  signal granted_master_idx     : std_logic_vector(MASTER_BITS - 1 downto 0); -- granted master as index
  signal granted_master_idx_dly : std_logic_vector(MASTER_BITS - 1 downto 0); -- deleayed granted master index (for HWDATA)

  signal can_switch_master : std_logic; -- Slave may switch to a new master

  signal granted_master_sgn : std_logic_vector(MASTERS - 1 downto 0);

  ------------------------------------------------------------------------------
  -- Tasks
  --

  ------------------------------------------------------------------------------
  -- Functions
  ------------------------------------------------------------------------------

  function onehot2int (
    -- One-hot selection vector.
    onehot : std_logic_vector(MASTERS - 1 downto 0)
  ) return integer is

    -- Accumulate the encoded selection.
    variable onehot2int_return : integer := -1;

  begin

    for n in onehot'reverse_range loop

      if (onehot(n) = '1') then
        onehot2int_return := n;
      end if;

    end loop;

    return onehot2int_return;

  end function onehot2int; -- onehot2int

  function highest_requested_priority (
    -- Active requests and their configured priorities.
    hsel       : std_logic_vector(MASTERS - 1 downto 0);
    priorities : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0)
  ) return std_logic_vector is

    -- Track the greatest requested priority.
    variable highest_requested_priority_return : std_logic_vector(2 downto 0);

  begin

    highest_requested_priority_return := (others => '0');

    for n in 0 to MASTERS - 1 loop

      if (hsel(n) = '1' and unsigned(priorities(n)) > unsigned(highest_requested_priority_return)) then
        highest_requested_priority_return := priorities(n);
      end if;

    end loop;

    return highest_requested_priority_return;

  end function highest_requested_priority; -- highest_requested_priority

  function requesters (
    -- Active requests, priorities and eligibility threshold.
    hsel            : std_logic_vector(MASTERS - 1 downto 0);
    priorities      : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    priority_select : std_logic_vector(2 downto 0)

  ) return std_logic_vector is

    -- Build a mask of eligible requesters.
    variable requesters_return : std_logic_vector(MASTERS - 1 downto 0);

  begin

    for n in 0 to MASTERS - 1 loop

      requesters_return(n) := to_stdlogic(priorities(n) = priority_select) and hsel(n);

    end loop;

    return requesters_return;

  end function requesters; -- requesters

  -- Choose the next eligible master for arbitration.

  function nxt_master (
    pending_masters : std_logic_vector(MASTERS - 1 downto 0); -- pending masters for the requesed priority level
    last_master     : std_logic_vector(MASTERS - 1 downto 0); -- last granted master for the priority level
    current_master  : std_logic_vector(MASTERS - 1 downto 0)  -- current granted master (indpendent of priority level)
  ) return std_logic_vector is

    -- Locate the addressed byte within the transfer.
    variable offset            : integer;
    variable sr                : std_logic_vector(MASTERS * 2 - 1 downto 0);
    variable nxt_master_return : std_logic_vector(MASTERS - 1 downto 0);

  begin

    -- default value, don't switch if not needed
    nxt_master_return := current_master;

    -- implement round-robin
    offset := onehot2int(last_master) + 1;

    sr := (pending_masters & pending_masters);

    for n in 0 to MASTERS - 1 loop

      if (sr(n + offset) = '1') then
        return std_logic_vector(shift_left(to_unsigned(1, MASTERS), ((n + offset) mod MASTERS)));
      end if;

    end loop;

    return nxt_master_return;

  end function nxt_master;

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  --  * Select which master to service
  --  * 1. Priority
  --  * 2. Round-Robin

  -- get highest priority from selected masters
  requested_priority_lvl <= highest_requested_priority(mst_hsel, mst_priority);

  -- get pending masters for the highest priority requested
  priority_masters <= requesters(mst_hsel, mst_priority, requested_priority_lvl);

  -- get last granted master for the priority requested
  last_granted_master <= last_granted_masters(to_integer(unsigned(requested_priority_lvl)));

  -- get next master to serve
  pending_master <= nxt_master(priority_masters, last_granted_master, granted_master_sgn);

  -- Master port signals when it can be switched
  can_switch_master <= can_switch(to_integer(unsigned(granted_master_idx)));

  -- select new master
  p_master_grant : process (hclk, hreset_n)
  begin

    if (hreset_n = '0') then
      granted_master_sgn <= std_logic_vector(to_unsigned(1, MASTERS));
    elsif (rising_edge(hclk)) then
      -- else if (!slv_HSEL    ) granted_master <= pending_master;
      if (slv_hready = '1') then
        if (can_switch_master = '1') then
          granted_master_sgn <= pending_master;
        end if;
      end if;
    end if;

  end process p_master_grant;

  granted_master <= granted_master_sgn;

  -- store current master (for this priority level)
  p_grant_history : process (hclk, hreset_n)
  begin

    if (hreset_n = '0') then
      last_granted_masters <= (others => std_logic_vector(to_unsigned(1, MASTERS)));
    elsif (rising_edge(hclk)) then
      -- else if (!slv_HSEL    ) last_granted_masters[requested_priority_lvl] <= pending_master;
      if (slv_hready = '1') then
        if (can_switch_master = '1') then
          last_granted_masters(to_integer(unsigned(requested_priority_lvl))) <= pending_master;
        end if;
      end if;
    end if;

  end process p_grant_history;

  -- Get signals from current requester
  p_select_master : process (hclk, hreset_n)

    -- Track the active requester and its encoded index.
    variable current_requester : std_logic_vector(MASTERS - 1 downto 0);
    variable mst_idx           : integer;

  begin

    if (hreset_n = '0') then
      granted_master_idx <= (others => '0');
    elsif (rising_edge(hclk)) then
      -- else if (!slv_HSEL) granted_master_idx <= onehot2int( pending_master );
      if (slv_hready = '1') then
        if (can_switch_master = '1') then
          current_requester := pending_master;
        else
          current_requester := granted_master_sgn;
        end if;
        mst_idx := onehot2int(current_requester);
        if (mst_idx >= 0) then
          granted_master_idx <= std_logic_vector(to_unsigned(mst_idx, MASTER_BITS));
        else
          granted_master_idx <= (others => '0');
        end if;
      end if;
    end if;

  end process p_select_master;

  -- Align the master selection with the write data phase on rising hclk edges.
  p_write_data_owner : process (hclk)
  begin

    if (rising_edge(hclk)) then
      if (slv_hready = '1') then
        granted_master_idx_dly <= granted_master_idx;
      end if;
    end if;

  end process p_write_data_owner;

  --  * If first granted access from slave-port and HTRANS = SEQ, then change to NONSEQ
  --  * as this is most likely a burst going over a slave boundary
  --  * If it's not, then this was a bad access to start with and we're in a mess anyways
  --  *
  --  * Do NOT switch when HMASTLOCK is asserted
  --  * It is allowed to switch in the middle of a burst ... but that will get ugly pretty quick

  slv_hsel      <= mst_hsel(to_integer(unsigned(granted_master_idx)));
  slv_haddr     <= mst_haddr(to_integer(unsigned(granted_master_idx)));
  slv_hwdata    <= mst_hwdata(to_integer(unsigned(granted_master_idx_dly)));
  slv_hwrite    <= mst_hwrite(to_integer(unsigned(granted_master_idx)));
  slv_hsize     <= mst_hsize(to_integer(unsigned(granted_master_idx)));
  slv_hburst    <= mst_hburst(to_integer(unsigned(granted_master_idx)));
  slv_hprot     <= mst_hprot(to_integer(unsigned(granted_master_idx)));
  slv_htrans    <= mst_htrans(to_integer(unsigned(granted_master_idx)));
  slv_hreadyout <= mst_hready(to_integer(unsigned(granted_master_idx))); -- Slave Ports HREADYOUT connects to Master Port's HREADY
  slv_hmastlock <= mst_hmastlock(to_integer(unsigned(granted_master_idx)));

  mst_hrdata    <= slv_hrdata;
  mst_hreadyout <= slv_hready; -- Master Port's HREADYOUT is driven by Slave Port's (local) HREADY signal
  mst_hresp     <= slv_hresp;

end architecture rtl;
