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
--              AMBA4 AXI4 Bus Interface                                      --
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
  use work.peripheral_axi4_pkg.all;

-- Arbitrate the AXI4 requests that share one slave.

entity peripheral_msi_slave_port_axi4 is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN     : integer := 64;
    XLEN     : integer := 64;
    ID_WIDTH : integer := 4;
    MASTERS  : integer := 5;
    SLAVES   : integer := 5
  );
  port (
    -- AXI4 clock, active-low reset and transfer signals.
    areset_n : in    std_logic;
    aclk     : in    std_logic;

    -- AXI4 Slave Interfaces (from Master Ports)
    mst_priority : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_awreq    : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_awid     : in    std_logic_matrix_t(MASTERS - 1 downto 0)(ID_WIDTH - 1 downto 0);
    mst_awaddr   : in    std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
    mst_awlen    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(7 downto 0);
    mst_awsize   : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_awburst  : in    std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
    mst_awlock   : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_awcache  : in    std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
    mst_awprot   : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_awqos    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
    mst_awregion : in    std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
    mst_awvalid  : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_awready  : out   std_logic;
    mst_wdata    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN - 1 downto 0);
    mst_wstrb    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(XLEN / 8 - 1 downto 0);
    mst_wlast    : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_wvalid   : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_wready   : out   std_logic;
    mst_bid      : out   std_logic_vector(ID_WIDTH - 1 downto 0);
    mst_bresp    : out   std_logic_vector(1 downto 0);
    mst_bvalid   : out   std_logic;
    mst_bready   : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_arreq    : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_arid     : in    std_logic_matrix_t(MASTERS - 1 downto 0)(ID_WIDTH - 1 downto 0);
    mst_araddr   : in    std_logic_matrix_t(MASTERS - 1 downto 0)(PLEN - 1 downto 0);
    mst_arlen    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(7 downto 0);
    mst_arsize   : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_arburst  : in    std_logic_matrix_t(MASTERS - 1 downto 0)(1 downto 0);
    mst_arlock   : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_arcache  : in    std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
    mst_arprot   : in    std_logic_matrix_t(MASTERS - 1 downto 0)(2 downto 0);
    mst_arqos    : in    std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
    mst_arregion : in    std_logic_matrix_t(MASTERS - 1 downto 0)(3 downto 0);
    mst_arvalid  : in    std_logic_vector(MASTERS - 1 downto 0);
    mst_arready  : out   std_logic;
    mst_rid      : out   std_logic_vector(ID_WIDTH - 1 downto 0);
    mst_rdata    : out   std_logic_vector(XLEN - 1 downto 0);
    mst_rresp    : out   std_logic_vector(1 downto 0);
    mst_rlast    : out   std_logic;
    mst_rvalid   : out   std_logic;
    mst_rready   : in    std_logic_vector(MASTERS - 1 downto 0);

    -- AXI4 Master Interface (connects to AXI4 Slave)
    slv_awid     : out   std_logic_vector(ID_WIDTH - 1 downto 0);
    slv_awaddr   : out   std_logic_vector(PLEN - 1 downto 0);
    slv_awlen    : out   std_logic_vector(7 downto 0);
    slv_awsize   : out   std_logic_vector(2 downto 0);
    slv_awburst  : out   std_logic_vector(1 downto 0);
    slv_awlock   : out   std_logic;
    slv_awcache  : out   std_logic_vector(3 downto 0);
    slv_awprot   : out   std_logic_vector(2 downto 0);
    slv_awqos    : out   std_logic_vector(3 downto 0);
    slv_awregion : out   std_logic_vector(3 downto 0);
    slv_awvalid  : out   std_logic;
    slv_awready  : in    std_logic;
    slv_wdata    : out   std_logic_vector(XLEN - 1 downto 0);
    slv_wstrb    : out   std_logic_vector(XLEN / 8 - 1 downto 0);
    slv_wlast    : out   std_logic;
    slv_wvalid   : out   std_logic;
    slv_wready   : in    std_logic;
    slv_bid      : in    std_logic_vector(ID_WIDTH - 1 downto 0);
    slv_bresp    : in    std_logic_vector(1 downto 0);
    slv_bvalid   : in    std_logic;
    slv_bready   : out   std_logic;
    slv_arid     : out   std_logic_vector(ID_WIDTH - 1 downto 0);
    slv_araddr   : out   std_logic_vector(PLEN - 1 downto 0);
    slv_arlen    : out   std_logic_vector(7 downto 0);
    slv_arsize   : out   std_logic_vector(2 downto 0);
    slv_arburst  : out   std_logic_vector(1 downto 0);
    slv_arlock   : out   std_logic;
    slv_arcache  : out   std_logic_vector(3 downto 0);
    slv_arprot   : out   std_logic_vector(2 downto 0);
    slv_arqos    : out   std_logic_vector(3 downto 0);
    slv_arregion : out   std_logic_vector(3 downto 0);
    slv_arvalid  : out   std_logic;
    slv_arready  : in    std_logic;
    slv_rid      : in    std_logic_vector(ID_WIDTH - 1 downto 0);
    slv_rdata    : in    std_logic_vector(XLEN - 1 downto 0);
    slv_rresp    : in    std_logic_vector(1 downto 0);
    slv_rlast    : in    std_logic;
    slv_rvalid   : in    std_logic;
    slv_rready   : out   std_logic;

    -- Indicate when arbitration can change the selected master.
    can_switch_wr     : in    std_logic_vector(MASTERS - 1 downto 0);
    can_switch_rd     : in    std_logic_vector(MASTERS - 1 downto 0);
    granted_master_wr : out   std_logic_vector(MASTERS - 1 downto 0);
    granted_master_rd : out   std_logic_vector(MASTERS - 1 downto 0)
  );
end entity peripheral_msi_slave_port_axi4;

-- Select the granted master and multiplex the shared target signals.

architecture rtl of peripheral_msi_slave_port_axi4 is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  -- Width of the encoded master selection.
  constant MASTER_BITS : integer := sel_bits(MASTERS);

  ------------------------------------------------------------------------------
  -- Internal signals
  ------------------------------------------------------------------------------

  -- Write arbitration priority and grant information.
  signal wr_prio_lvl         : std_logic_vector(2 downto 0);
  signal wr_prio_msts        : std_logic_vector(MASTERS - 1 downto 0);
  signal wr_pending_mst      : std_logic_vector(MASTERS - 1 downto 0);
  signal wr_last_granted     : std_logic_matrix_t(7 downto 0)(MASTERS - 1 downto 0);
  signal wr_idx              : std_logic_vector(MASTER_BITS - 1 downto 0);
  signal granted_master_wr_s : std_logic_vector(MASTERS - 1 downto 0);

  -- Read arbitration priority and grant information.
  signal rd_prio_lvl         : std_logic_vector(2 downto 0);
  signal rd_prio_msts        : std_logic_vector(MASTERS - 1 downto 0);
  signal rd_pending_mst      : std_logic_vector(MASTERS - 1 downto 0);
  signal rd_last_granted     : std_logic_matrix_t(7 downto 0)(MASTERS - 1 downto 0);
  signal rd_idx              : std_logic_vector(MASTER_BITS - 1 downto 0);
  signal granted_master_rd_s : std_logic_vector(MASTERS - 1 downto 0);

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

  -- Write channel arbiter
  wr_prio_lvl    <= highest_requested_priority(mst_awreq, mst_priority);
  wr_prio_msts   <= requesters(mst_awreq, mst_priority, wr_prio_lvl);
  wr_pending_mst <= nxt_master(wr_prio_msts, wr_last_granted(to_integer(unsigned(wr_prio_lvl))), granted_master_wr_s);

  -- Select the master for the write channel on rising aclk edges with asynchronous reset.
  p_write_grant : process (aclk, areset_n)
  begin

    if (areset_n = '0') then
      granted_master_wr_s <= std_logic_vector(to_unsigned(1, MASTERS));
      wr_idx              <= (others => '0');
      wr_last_granted     <= (others => std_logic_vector(to_unsigned(1, MASTERS)));
    elsif (rising_edge(aclk)) then
      if (can_switch_wr(to_integer(unsigned(wr_idx))) = '1') then
        granted_master_wr_s                                <= wr_pending_mst;
        wr_idx                                             <= std_logic_vector(to_unsigned(onehot2int(wr_pending_mst), MASTER_BITS));
        wr_last_granted(to_integer(unsigned(wr_prio_lvl))) <= wr_pending_mst;
      end if;
    end if;

  end process p_write_grant;

  granted_master_wr <= granted_master_wr_s;

  -- Read channel arbiter
  rd_prio_lvl    <= highest_requested_priority(mst_arreq, mst_priority);
  rd_prio_msts   <= requesters(mst_arreq, mst_priority, rd_prio_lvl);
  rd_pending_mst <= nxt_master(rd_prio_msts, rd_last_granted(to_integer(unsigned(rd_prio_lvl))), granted_master_rd_s);

  -- Select the master for the read channel on rising aclk edges with asynchronous reset.
  p_read_grant : process (aclk, areset_n)
  begin

    if (areset_n = '0') then
      granted_master_rd_s <= std_logic_vector(to_unsigned(1, MASTERS));
      rd_idx              <= (others => '0');
      rd_last_granted     <= (others => std_logic_vector(to_unsigned(1, MASTERS)));
    elsif (rising_edge(aclk)) then
      if (can_switch_rd(to_integer(unsigned(rd_idx))) = '1') then
        granted_master_rd_s                                <= rd_pending_mst;
        rd_idx                                             <= std_logic_vector(to_unsigned(onehot2int(rd_pending_mst), MASTER_BITS));
        rd_last_granted(to_integer(unsigned(rd_prio_lvl))) <= rd_pending_mst;
      end if;
    end if;

  end process p_read_grant;

  granted_master_rd <= granted_master_rd_s;

  -- Write mux
  slv_awid     <= mst_awid(to_integer(unsigned(wr_idx)));
  slv_awaddr   <= mst_awaddr(to_integer(unsigned(wr_idx)));
  slv_awlen    <= mst_awlen(to_integer(unsigned(wr_idx)));
  slv_awsize   <= mst_awsize(to_integer(unsigned(wr_idx)));
  slv_awburst  <= mst_awburst(to_integer(unsigned(wr_idx)));
  slv_awlock   <= mst_awlock(to_integer(unsigned(wr_idx)));
  slv_awcache  <= mst_awcache(to_integer(unsigned(wr_idx)));
  slv_awprot   <= mst_awprot(to_integer(unsigned(wr_idx)));
  slv_awqos    <= mst_awqos(to_integer(unsigned(wr_idx)));
  slv_awregion <= mst_awregion(to_integer(unsigned(wr_idx)));
  slv_awvalid  <= mst_awvalid(to_integer(unsigned(wr_idx)));
  mst_awready  <= slv_awready;

  slv_wdata  <= mst_wdata(to_integer(unsigned(wr_idx)));
  slv_wstrb  <= mst_wstrb(to_integer(unsigned(wr_idx)));
  slv_wlast  <= mst_wlast(to_integer(unsigned(wr_idx)));
  slv_wvalid <= mst_wvalid(to_integer(unsigned(wr_idx)));
  mst_wready <= slv_wready;

  mst_bid    <= slv_bid;
  mst_bresp  <= slv_bresp;
  mst_bvalid <= slv_bvalid;
  slv_bready <= mst_bready(to_integer(unsigned(wr_idx)));

  -- Read mux
  slv_arid     <= mst_arid(to_integer(unsigned(rd_idx)));
  slv_araddr   <= mst_araddr(to_integer(unsigned(rd_idx)));
  slv_arlen    <= mst_arlen(to_integer(unsigned(rd_idx)));
  slv_arsize   <= mst_arsize(to_integer(unsigned(rd_idx)));
  slv_arburst  <= mst_arburst(to_integer(unsigned(rd_idx)));
  slv_arlock   <= mst_arlock(to_integer(unsigned(rd_idx)));
  slv_arcache  <= mst_arcache(to_integer(unsigned(rd_idx)));
  slv_arprot   <= mst_arprot(to_integer(unsigned(rd_idx)));
  slv_arqos    <= mst_arqos(to_integer(unsigned(rd_idx)));
  slv_arregion <= mst_arregion(to_integer(unsigned(rd_idx)));
  slv_arvalid  <= mst_arvalid(to_integer(unsigned(rd_idx)));
  mst_arready  <= slv_arready;

  mst_rid    <= slv_rid;
  mst_rdata  <= slv_rdata;
  mst_rresp  <= slv_rresp;
  mst_rlast  <= slv_rlast;
  mst_rvalid <= slv_rvalid;
  slv_rready <= mst_rready(to_integer(unsigned(rd_idx)));

end architecture rtl;
