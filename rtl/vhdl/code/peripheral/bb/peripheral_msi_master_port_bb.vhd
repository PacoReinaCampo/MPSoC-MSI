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
--              Master Slave Interface Master Port                            --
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

entity peripheral_msi_master_port_bb is
  generic (
    PLEN    : integer := 32;
    XLEN    : integer := 32;
    MASTERS : integer := 5;
    SLAVES  : integer := 5
    );
  port (
    puc_rst : in std_logic;
    mclk    : in std_logic;

    -- BackBone Initiator Port
    mst_priority  : in  std_logic_vector(2 downto 0);
    mst_per_addr  : in  std_logic_vector(PLEN-1 downto 0);
    mst_per_en    : in  std_logic;
    mst_per_we    : in  std_logic_vector(XLEN/8-1 downto 0);
    mst_per_din   : in  std_logic_vector(XLEN-1 downto 0);
    mst_per_dout  : out std_logic_vector(XLEN-1 downto 0);
    mst_per_ready : out std_logic;
    mst_per_error : out std_logic;

    -- Crossbar Slave-facing Ports
    slvADDRmask  : in  std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
    slvADDRbase  : in  std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
    slvpriority  : out std_logic_vector(2 downto 0);
    slv_per_en   : out std_logic_vector(SLAVES-1 downto 0);
    slv_per_addr : out std_logic_vector(PLEN-1 downto 0);
    slv_per_we   : out std_logic_vector(XLEN/8-1 downto 0);
    slv_per_din  : out std_logic_vector(XLEN-1 downto 0);
    slv_per_dout : in  std_logic_matrix(SLAVES-1 downto 0)(XLEN-1 downto 0);

    can_switch     : out std_logic;
    master_granted : in  std_logic_vector(SLAVES-1 downto 0)
    );
end peripheral_msi_master_port_bb;

architecture rtl of peripheral_msi_master_port_bb is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  constant SLAVES_BITS : integer := sel_bits(SLAVES);

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------

  signal addr_match   : std_logic_vector(SLAVES-1 downto 0);
  signal slv_per_en_s : std_logic_vector(SLAVES-1 downto 0);
  signal any_match    : std_logic;
  signal is_granted   : std_logic;
  signal slave_sel    : std_logic_vector(SLAVES_BITS-1 downto 0);

  ------------------------------------------------------------------------------
  -- Functions
  ------------------------------------------------------------------------------

  function onehot2int (
    onehot : std_logic_vector(SLAVES-1 downto 0)
    ) return std_logic_vector is
    variable res : std_logic_vector(SLAVES_BITS-1 downto 0) := (others => '0');
  begin
    for i in 0 to SLAVES - 1 loop
      if (onehot(i) = '1') then
        res := std_logic_vector(to_unsigned(i, SLAVES_BITS));
      end if;
    end loop;
    return res;
  end onehot2int;

begin
  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  generating_0 : for s in 0 to SLAVES - 1 generate
    addr_match(s)   <= to_stdlogic((mst_per_addr and slvADDRmask(s)) = (slvADDRbase(s) and slvADDRmask(s)));
    slv_per_en_s(s) <= mst_per_en and addr_match(s);
  end generate;

  slv_per_en <= slv_per_en_s;
  any_match  <= reduce_or(addr_match);
  is_granted <= reduce_or(slv_per_en_s and master_granted);
  slave_sel  <= onehot2int(slv_per_en_s);
  can_switch <= '1';

  slvpriority  <= mst_priority;
  slv_per_addr <= mst_per_addr;
  slv_per_we   <= mst_per_we;
  slv_per_din  <= mst_per_din;

  mst_per_dout  <= slv_per_dout(to_integer(unsigned(slave_sel))) when (mst_per_en = '1' and is_granted = '1') else (others => '0');
  mst_per_ready <= (not any_match or is_granted)                 when mst_per_en = '1' else '0';
  mst_per_error <= BB_RESP_ERROR                                 when (mst_per_en = '1' and any_match = '0') else BB_RESP_OKAY;

end rtl;
