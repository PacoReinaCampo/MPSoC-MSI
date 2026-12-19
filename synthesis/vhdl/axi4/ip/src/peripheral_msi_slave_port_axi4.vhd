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

entity peripheral_msi_slave_port_axi4 is
  generic (
    PLEN     : integer := 64;
    XLEN     : integer := 64;
    ID_WIDTH : integer := 4;
    MASTERS  : integer := 5;
    SLAVES   : integer := 5
    );
  port (
    ARESETn : in std_logic;
    ACLK    : in std_logic;

    -- AXI4 Slave Interfaces (from Master Ports)
    mstpriority : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
    mstAWREQ    : in  std_logic_vector(MASTERS-1 downto 0);
    mstAWID     : in  std_logic_matrix(MASTERS-1 downto 0)(ID_WIDTH-1 downto 0);
    mstAWADDR   : in  std_logic_matrix(MASTERS-1 downto 0)(PLEN-1 downto 0);
    mstAWLEN    : in  std_logic_matrix(MASTERS-1 downto 0)(7 downto 0);
    mstAWSIZE   : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
    mstAWBURST  : in  std_logic_matrix(MASTERS-1 downto 0)(1 downto 0);
    mstAWLOCK   : in  std_logic_vector(MASTERS-1 downto 0);
    mstAWCACHE  : in  std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
    mstAWPROT   : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
    mstAWQOS    : in  std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
    mstAWREGION : in  std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
    mstAWVALID  : in  std_logic_vector(MASTERS-1 downto 0);
    mstAWREADY  : out std_logic;
    mstWDATA    : in  std_logic_matrix(MASTERS-1 downto 0)(XLEN-1 downto 0);
    mstWSTRB    : in  std_logic_matrix(MASTERS-1 downto 0)(XLEN/8-1 downto 0);
    mstWLAST    : in  std_logic_vector(MASTERS-1 downto 0);
    mstWVALID   : in  std_logic_vector(MASTERS-1 downto 0);
    mstWREADY   : out std_logic;
    mstBID      : out std_logic_vector(ID_WIDTH-1 downto 0);
    mstBRESP    : out std_logic_vector(1 downto 0);
    mstBVALID   : out std_logic;
    mstBREADY   : in  std_logic_vector(MASTERS-1 downto 0);
    mstARREQ    : in  std_logic_vector(MASTERS-1 downto 0);
    mstARID     : in  std_logic_matrix(MASTERS-1 downto 0)(ID_WIDTH-1 downto 0);
    mstARADDR   : in  std_logic_matrix(MASTERS-1 downto 0)(PLEN-1 downto 0);
    mstARLEN    : in  std_logic_matrix(MASTERS-1 downto 0)(7 downto 0);
    mstARSIZE   : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
    mstARBURST  : in  std_logic_matrix(MASTERS-1 downto 0)(1 downto 0);
    mstARLOCK   : in  std_logic_vector(MASTERS-1 downto 0);
    mstARCACHE  : in  std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
    mstARPROT   : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
    mstARQOS    : in  std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
    mstARREGION : in  std_logic_matrix(MASTERS-1 downto 0)(3 downto 0);
    mstARVALID  : in  std_logic_vector(MASTERS-1 downto 0);
    mstARREADY  : out std_logic;
    mstRID      : out std_logic_vector(ID_WIDTH-1 downto 0);
    mstRDATA    : out std_logic_vector(XLEN-1 downto 0);
    mstRRESP    : out std_logic_vector(1 downto 0);
    mstRLAST    : out std_logic;
    mstRVALID   : out std_logic;
    mstRREADY   : in  std_logic_vector(MASTERS-1 downto 0);

    -- AXI4 Master Interface (connects to AXI4 Slave)
    slv_AWID     : out std_logic_vector(ID_WIDTH-1 downto 0);
    slv_AWADDR   : out std_logic_vector(PLEN-1 downto 0);
    slv_AWLEN    : out std_logic_vector(7 downto 0);
    slv_AWSIZE   : out std_logic_vector(2 downto 0);
    slv_AWBURST  : out std_logic_vector(1 downto 0);
    slv_AWLOCK   : out std_logic;
    slv_AWCACHE  : out std_logic_vector(3 downto 0);
    slv_AWPROT   : out std_logic_vector(2 downto 0);
    slv_AWQOS    : out std_logic_vector(3 downto 0);
    slv_AWREGION : out std_logic_vector(3 downto 0);
    slv_AWVALID  : out std_logic;
    slv_AWREADY  : in  std_logic;
    slv_WDATA    : out std_logic_vector(XLEN-1 downto 0);
    slv_WSTRB    : out std_logic_vector(XLEN/8-1 downto 0);
    slv_WLAST    : out std_logic;
    slv_WVALID   : out std_logic;
    slv_WREADY   : in  std_logic;
    slv_BID      : in  std_logic_vector(ID_WIDTH-1 downto 0);
    slv_BRESP    : in  std_logic_vector(1 downto 0);
    slv_BVALID   : in  std_logic;
    slv_BREADY   : out std_logic;
    slv_ARID     : out std_logic_vector(ID_WIDTH-1 downto 0);
    slv_ARADDR   : out std_logic_vector(PLEN-1 downto 0);
    slv_ARLEN    : out std_logic_vector(7 downto 0);
    slv_ARSIZE   : out std_logic_vector(2 downto 0);
    slv_ARBURST  : out std_logic_vector(1 downto 0);
    slv_ARLOCK   : out std_logic;
    slv_ARCACHE  : out std_logic_vector(3 downto 0);
    slv_ARPROT   : out std_logic_vector(2 downto 0);
    slv_ARQOS    : out std_logic_vector(3 downto 0);
    slv_ARREGION : out std_logic_vector(3 downto 0);
    slv_ARVALID  : out std_logic;
    slv_ARREADY  : in  std_logic;
    slv_RID      : in  std_logic_vector(ID_WIDTH-1 downto 0);
    slv_RDATA    : in  std_logic_vector(XLEN-1 downto 0);
    slv_RRESP    : in  std_logic_vector(1 downto 0);
    slv_RLAST    : in  std_logic;
    slv_RVALID   : in  std_logic;
    slv_RREADY   : out std_logic;

    can_switch_wr     : in  std_logic_vector(MASTERS-1 downto 0);
    can_switch_rd     : in  std_logic_vector(MASTERS-1 downto 0);
    granted_master_wr : out std_logic_vector(MASTERS-1 downto 0);
    granted_master_rd : out std_logic_vector(MASTERS-1 downto 0)
    );
end peripheral_msi_slave_port_axi4;

architecture rtl of peripheral_msi_slave_port_axi4 is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  constant MASTER_BITS : integer := sel_bits(MASTERS);

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------

  signal wr_prio_lvl       : std_logic_vector(2 downto 0);
  signal wr_prio_msts      : std_logic_vector(MASTERS-1 downto 0);
  signal wr_pending_mst    : std_logic_vector(MASTERS-1 downto 0);
  signal wr_last_granted   : std_logic_matrix(7 downto 0)(MASTERS-1 downto 0);
  signal wr_idx            : std_logic_vector(MASTER_BITS-1 downto 0);
  signal granted_master_wr_s : std_logic_vector(MASTERS-1 downto 0);

  signal rd_prio_lvl       : std_logic_vector(2 downto 0);
  signal rd_prio_msts      : std_logic_vector(MASTERS-1 downto 0);
  signal rd_pending_mst    : std_logic_vector(MASTERS-1 downto 0);
  signal rd_last_granted   : std_logic_matrix(7 downto 0)(MASTERS-1 downto 0);
  signal rd_idx            : std_logic_vector(MASTER_BITS-1 downto 0);
  signal granted_master_rd_s : std_logic_vector(MASTERS-1 downto 0);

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

  -- Write channel arbiter
  wr_prio_lvl    <= highest_requested_priority(mstAWREQ, mstpriority);
  wr_prio_msts   <= requesters(mstAWREQ, mstpriority, wr_prio_lvl);
  wr_pending_mst <= nxt_master(wr_prio_msts, wr_last_granted(to_integer(unsigned(wr_prio_lvl))), granted_master_wr_s);

  processing_0 : process (ACLK, ARESETn)
  begin
    if (ARESETn = '0') then
      granted_master_wr_s <= std_logic_vector(to_unsigned(1, MASTERS));
      wr_idx              <= (others => '0');
      wr_last_granted     <= (others => std_logic_vector(to_unsigned(1, MASTERS)));
    elsif (rising_edge(ACLK)) then
      if (can_switch_wr(to_integer(unsigned(wr_idx))) = '1') then
        granted_master_wr_s                              <= wr_pending_mst;
        wr_idx                                           <= std_logic_vector(to_unsigned(onehot2int(wr_pending_mst), MASTER_BITS));
        wr_last_granted(to_integer(unsigned(wr_prio_lvl))) <= wr_pending_mst;
      end if;
    end if;
  end process;

  granted_master_wr <= granted_master_wr_s;

  -- Read channel arbiter
  rd_prio_lvl    <= highest_requested_priority(mstARREQ, mstpriority);
  rd_prio_msts   <= requesters(mstARREQ, mstpriority, rd_prio_lvl);
  rd_pending_mst <= nxt_master(rd_prio_msts, rd_last_granted(to_integer(unsigned(rd_prio_lvl))), granted_master_rd_s);

  processing_1 : process (ACLK, ARESETn)
  begin
    if (ARESETn = '0') then
      granted_master_rd_s <= std_logic_vector(to_unsigned(1, MASTERS));
      rd_idx              <= (others => '0');
      rd_last_granted     <= (others => std_logic_vector(to_unsigned(1, MASTERS)));
    elsif (rising_edge(ACLK)) then
      if (can_switch_rd(to_integer(unsigned(rd_idx))) = '1') then
        granted_master_rd_s                              <= rd_pending_mst;
        rd_idx                                           <= std_logic_vector(to_unsigned(onehot2int(rd_pending_mst), MASTER_BITS));
        rd_last_granted(to_integer(unsigned(rd_prio_lvl))) <= rd_pending_mst;
      end if;
    end if;
  end process;

  granted_master_rd <= granted_master_rd_s;

  -- Write mux
  slv_AWID     <= mstAWID(to_integer(unsigned(wr_idx)));
  slv_AWADDR   <= mstAWADDR(to_integer(unsigned(wr_idx)));
  slv_AWLEN    <= mstAWLEN(to_integer(unsigned(wr_idx)));
  slv_AWSIZE   <= mstAWSIZE(to_integer(unsigned(wr_idx)));
  slv_AWBURST  <= mstAWBURST(to_integer(unsigned(wr_idx)));
  slv_AWLOCK   <= mstAWLOCK(to_integer(unsigned(wr_idx)));
  slv_AWCACHE  <= mstAWCACHE(to_integer(unsigned(wr_idx)));
  slv_AWPROT   <= mstAWPROT(to_integer(unsigned(wr_idx)));
  slv_AWQOS    <= mstAWQOS(to_integer(unsigned(wr_idx)));
  slv_AWREGION <= mstAWREGION(to_integer(unsigned(wr_idx)));
  slv_AWVALID  <= mstAWVALID(to_integer(unsigned(wr_idx)));
  mstAWREADY   <= slv_AWREADY;

  slv_WDATA    <= mstWDATA(to_integer(unsigned(wr_idx)));
  slv_WSTRB    <= mstWSTRB(to_integer(unsigned(wr_idx)));
  slv_WLAST    <= mstWLAST(to_integer(unsigned(wr_idx)));
  slv_WVALID   <= mstWVALID(to_integer(unsigned(wr_idx)));
  mstWREADY    <= slv_WREADY;

  mstBID       <= slv_BID;
  mstBRESP     <= slv_BRESP;
  mstBVALID    <= slv_BVALID;
  slv_BREADY   <= mstBREADY(to_integer(unsigned(wr_idx)));

  -- Read mux
  slv_ARID     <= mstARID(to_integer(unsigned(rd_idx)));
  slv_ARADDR   <= mstARADDR(to_integer(unsigned(rd_idx)));
  slv_ARLEN    <= mstARLEN(to_integer(unsigned(rd_idx)));
  slv_ARSIZE   <= mstARSIZE(to_integer(unsigned(rd_idx)));
  slv_ARBURST  <= mstARBURST(to_integer(unsigned(rd_idx)));
  slv_ARLOCK   <= mstARLOCK(to_integer(unsigned(rd_idx)));
  slv_ARCACHE  <= mstARCACHE(to_integer(unsigned(rd_idx)));
  slv_ARPROT   <= mstARPROT(to_integer(unsigned(rd_idx)));
  slv_ARQOS    <= mstARQOS(to_integer(unsigned(rd_idx)));
  slv_ARREGION <= mstARREGION(to_integer(unsigned(rd_idx)));
  slv_ARVALID  <= mstARVALID(to_integer(unsigned(rd_idx)));
  mstARREADY   <= slv_ARREADY;

  mstRID       <= slv_RID;
  mstRDATA     <= slv_RDATA;
  mstRRESP     <= slv_RRESP;
  mstRLAST     <= slv_RLAST;
  mstRVALID    <= slv_RVALID;
  slv_RREADY   <= mstRREADY(to_integer(unsigned(rd_idx)));

end rtl;
