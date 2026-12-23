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

-- Arbitrate the TileLink requests that share one slave.

entity peripheral_msi_slave_port_tl is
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
    rst : in    std_logic;
    clk : in    std_logic;

    -- Crossbar Master-facing Ports
    mst_priority  : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_a_req     : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_a_valid   : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_a_ready   : out   std_logic;
    mst_a_opcode  : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_a_param   : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_a_size    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(TL_SZW - 1 downto 0);
    mst_a_source  : in    std_logic_matrix_t(MASTERS - 1 downto 0)(TL_SRCW - 1 downto 0);
    mst_a_address : in    std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
    mst_a_mask    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN / 8 - 1 downto 0);
    mst_a_data    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
    mst_a_corrupt : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_d_valid   : out   std_logic;
    mst_d_ready   : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_d_opcode  : out   std_logic_vector(2 downto 0);
    mst_d_param   : out   std_logic_vector(1 downto 0);
    mst_d_size    : out   std_logic_vector(TL_SZW - 1 downto 0);
    mst_d_source  : out   std_logic_vector(TL_SRCW - 1 downto 0);
    mst_d_sink    : out   std_logic_vector(TL_SINKW - 1 downto 0);
    mst_d_denied  : out   std_logic;
    mst_d_data    : out   std_logic_vector(XLEN - 1 downto 0);
    mst_d_corrupt : out   std_logic;

    -- TileLink Target-facing Port
    slv_a_valid   : out   std_logic;
    slv_a_ready   : in    std_logic;
    slv_a_opcode  : out   std_logic_vector(2 downto 0);
    slv_a_param   : out   std_logic_vector(2 downto 0);
    slv_a_size    : out   std_logic_vector(TL_SZW - 1 downto 0);
    slv_a_source  : out   std_logic_vector(TL_SRCW - 1 downto 0);
    slv_a_address : out   std_logic_vector(PLEN - 1 downto 0);
    slv_a_mask    : out   std_logic_vector(XLEN / 8 - 1 downto 0);
    slv_a_data    : out   std_logic_vector(XLEN - 1 downto 0);
    slv_a_corrupt : out   std_logic;
    slv_d_valid   : in    std_logic;
    slv_d_ready   : out   std_logic;
    slv_d_opcode  : in    std_logic_vector(2 downto 0);
    slv_d_param   : in    std_logic_vector(1 downto 0);
    slv_d_size    : in    std_logic_vector(TL_SZW - 1 downto 0);
    slv_d_source  : in    std_logic_vector(TL_SRCW - 1 downto 0);
    slv_d_sink    : in    std_logic_vector(TL_SINKW - 1 downto 0);
    slv_d_denied  : in    std_logic;
    slv_d_data    : in    std_logic_vector(XLEN - 1 downto 0);
    slv_d_corrupt : in    std_logic;

    -- Indicate when arbitration can change the selected master.
    can_switch     : in    std_logic_vector(MASTERS - 1 downto 0);
    granted_master : out   std_logic_vector(MASTERS - 1 downto 0)
  );
end entity peripheral_msi_slave_port_tl;

-- Select the granted master and multiplex the shared target signals.

architecture rtl of peripheral_msi_slave_port_tl is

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
  signal last_granted_masters   : std_logic_matrix_t(7 downto 0)(MASTERS - 1 downto 0);
  signal granted_master_idx     : std_logic_vector(MASTER_BITS - 1 downto 0);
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
    req        : std_logic_vector(MASTERS - 1 downto 0);
    priorities : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0)
  ) return std_logic_vector is

    -- Hold intermediate transaction results.
    variable res : std_logic_vector(2 downto 0) := (others => '0');

  begin

    for n in 0 to MASTERS - 1 loop

      if (req(n) = '1' and unsigned(priorities(n)) > unsigned(res)) then
        res := priorities(n);
      end if;

    end loop;

    return res;

  end function highest_requested_priority;

  -- Identify masters requesting the selected priority.

  function requesters (
    -- Active requests, priorities and eligibility threshold.
    req             : std_logic_vector(MASTERS - 1 downto 0);
    priorities      : std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    priority_select : std_logic_vector(2 downto 0)
  ) return std_logic_vector is

    -- Hold intermediate transaction results.
    variable res : std_logic_vector(MASTERS - 1 downto 0);

  begin

    for n in 0 to MASTERS - 1 loop

      res(n) := to_stdlogic(priorities(n) = priority_select) and req(n);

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

  requested_priority_lvl <= highest_requested_priority(mst_a_req, mst_priority);
  priority_masters       <= requesters(mst_a_req, mst_priority, requested_priority_lvl);
  pending_master         <= nxt_master(priority_masters, last_granted_masters(to_integer(unsigned(requested_priority_lvl))), granted_master_sgn);

  -- Update the grant for the next transfer on rising clk edges with asynchronous reset.
  p_arbitrate : process (clk, rst)
  begin

    if (rst = '1') then
      granted_master_sgn   <= std_logic_vector(to_unsigned(1, MASTERS));
      granted_master_idx   <= (others => '0');
      last_granted_masters <= (others => std_logic_vector(to_unsigned(1, MASTERS)));
    elsif (rising_edge(clk)) then
      if (can_switch(to_integer(unsigned(granted_master_idx))) = '1') then
        granted_master_sgn                                                 <= pending_master;
        granted_master_idx                                                 <= std_logic_vector(to_unsigned(onehot2int(pending_master), MASTER_BITS));
        last_granted_masters(to_integer(unsigned(requested_priority_lvl))) <= pending_master;
      end if;
    end if;

  end process p_arbitrate;

  granted_master <= granted_master_sgn;

  slv_a_valid   <= mst_a_valid(to_integer(unsigned(granted_master_idx)));
  mst_a_ready   <= slv_a_ready;
  slv_a_opcode  <= mst_a_opcode(to_integer(unsigned(granted_master_idx)));
  slv_a_param   <= mst_a_param(to_integer(unsigned(granted_master_idx)));
  slv_a_size    <= mst_a_size(to_integer(unsigned(granted_master_idx)));
  slv_a_source  <= mst_a_source(to_integer(unsigned(granted_master_idx)));
  slv_a_address <= mst_a_address(to_integer(unsigned(granted_master_idx)));
  slv_a_mask    <= mst_a_mask(to_integer(unsigned(granted_master_idx)));
  slv_a_data    <= mst_a_data(to_integer(unsigned(granted_master_idx)));
  slv_a_corrupt <= mst_a_corrupt(to_integer(unsigned(granted_master_idx)));

  mst_d_valid   <= slv_d_valid;
  slv_d_ready   <= mst_d_ready(to_integer(unsigned(granted_master_idx)));
  mst_d_opcode  <= slv_d_opcode;
  mst_d_param   <= slv_d_param;
  mst_d_size    <= slv_d_size;
  mst_d_source  <= slv_d_source;
  mst_d_sink    <= slv_d_sink;
  mst_d_denied  <= slv_d_denied;
  mst_d_data    <= slv_d_data;
  mst_d_corrupt <= slv_d_corrupt;

end architecture rtl;
