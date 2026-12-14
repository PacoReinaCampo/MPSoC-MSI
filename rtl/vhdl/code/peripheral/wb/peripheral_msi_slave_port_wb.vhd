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
--              WishBone Bus Interface                                        --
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
use work.peripheral_wb_pkg.all;

entity peripheral_msi_slave_port_wb is
  generic (
    PLEN    : integer := 32;
    XLEN    : integer := 32;
    MASTERS : integer := 5;
    SLAVES  : integer := 5
    );
  port (
    -- Common signals
    wb_rst_i : in std_logic;
    wb_clk_i : in std_logic;

    -- WB Slave Interfaces (receive from WB Master Ports)
    mst_priority : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
    mst_cyc      : in  std_logic_vector(MASTERS-1 downto 0);
    mst_stb      : in  std_logic_vector(MASTERS-1 downto 0);
    mst_adr      : in  std_logic_matrix(MASTERS-1 downto 0)(PLEN-1 downto 0);
    mst_dat_i    : in  std_logic_matrix(MASTERS-1 downto 0)(XLEN-1 downto 0);
    mst_dat_o    : out std_logic_vector(XLEN-1 downto 0);
    mst_sel      : in  std_logic_matrix(MASTERS-1 downto 0)(XLEN/8-1 downto 0);
    mst_we       : in  std_logic_vector(MASTERS-1 downto 0);
    mst_cti      : in  std_logic_matrix(MASTERS-1 downto 0)(2 downto 0);
    mst_bte      : in  std_logic_matrix(MASTERS-1 downto 0)(1 downto 0);
    mst_ack      : out std_logic;
    mst_err      : out std_logic;
    mst_rty      : out std_logic;

    -- WB Master Interface (connects to WB Slave)
    slv_adr_o : out std_logic_vector(PLEN-1 downto 0);
    slv_dat_o : out std_logic_vector(XLEN-1 downto 0);
    slv_dat_i : in  std_logic_vector(XLEN-1 downto 0);
    slv_sel_o : out std_logic_vector(XLEN/8-1 downto 0);
    slv_we_o  : out std_logic;
    slv_cyc_o : out std_logic;
    slv_stb_o : out std_logic;
    slv_cti_o : out std_logic_vector(2 downto 0);
    slv_bte_o : out std_logic_vector(1 downto 0);
    slv_ack_i : in  std_logic;
    slv_err_i : in  std_logic;
    slv_rty_i : in  std_logic;

    -- Internal signals
    can_switch     : in  std_logic_vector(MASTERS-1 downto 0);
    granted_master : out std_logic_vector(MASTERS-1 downto 0)
    );
end peripheral_msi_slave_port_wb;

architecture rtl of peripheral_msi_slave_port_wb is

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
  signal granted_master_idx     : std_logic_vector(MASTER_BITS-1 downto 0) := (others => '0');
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
        return std_logic_vector(shift_left(to_unsigned(1, MASTERS), (n + offset) mod MASTERS));
      end if;
    end loop;
    return current_master;
  end nxt_master;

begin
  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  requested_priority_lvl <= highest_requested_priority(mst_cyc, mst_priority);
  priority_masters       <= requesters(mst_cyc, mst_priority, requested_priority_lvl);
  last_granted_master    <= last_granted_masters(to_integer(unsigned(requested_priority_lvl)));
  pending_master         <= nxt_master(priority_masters, last_granted_master, granted_master_sgn);
  can_switch_master      <= can_switch(to_integer(unsigned(granted_master_idx)));

  processing_0 : process (wb_clk_i, wb_rst_i)
  begin
    if (wb_rst_i = '1') then
      granted_master_sgn   <= std_logic_vector(to_unsigned(1, MASTERS));
      granted_master_idx   <= (others => '0');
      last_granted_masters <= (others => std_logic_vector(to_unsigned(1, MASTERS)));
    elsif (rising_edge(wb_clk_i)) then
      if (can_switch_master = '1') then
        granted_master_sgn                                                 <= pending_master;
        granted_master_idx                                                 <= std_logic_vector(to_unsigned(onehot2int(pending_master), MASTER_BITS));
        last_granted_masters(to_integer(unsigned(requested_priority_lvl))) <= pending_master;
      end if;
    end if;
  end process;

  granted_master <= granted_master_sgn;

  slv_adr_o <= mst_adr(to_integer(unsigned(granted_master_idx)));
  slv_dat_o <= mst_dat_i(to_integer(unsigned(granted_master_idx)));
  slv_sel_o <= mst_sel(to_integer(unsigned(granted_master_idx)));
  slv_we_o  <= mst_we(to_integer(unsigned(granted_master_idx)));
  slv_cyc_o <= mst_cyc(to_integer(unsigned(granted_master_idx)));
  slv_stb_o <= mst_stb(to_integer(unsigned(granted_master_idx))) and mst_cyc(to_integer(unsigned(granted_master_idx)));
  slv_cti_o <= mst_cti(to_integer(unsigned(granted_master_idx)));
  slv_bte_o <= mst_bte(to_integer(unsigned(granted_master_idx)));

  mst_dat_o <= slv_dat_i;
  mst_ack   <= slv_ack_i;
  mst_err   <= slv_err_i;
  mst_rty   <= slv_rty_i;

end rtl;
