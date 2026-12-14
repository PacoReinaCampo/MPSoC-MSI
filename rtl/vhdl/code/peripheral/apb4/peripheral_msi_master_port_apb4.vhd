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

entity peripheral_msi_master_port_apb4 is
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

    -- APB Slave Interface (connects to APB Master)
    mst_priority : in  std_logic_vector(2 downto 0);
    mst_PSEL     : in  std_logic;
    mst_PENABLE  : in  std_logic;
    mst_PADDR    : in  std_logic_vector(PLEN-1 downto 0);
    mst_PWDATA   : in  std_logic_vector(XLEN-1 downto 0);
    mst_PRDATA   : out std_logic_vector(XLEN-1 downto 0);
    mst_PWRITE   : in  std_logic;
    mst_PSTRB    : in  std_logic_vector(XLEN/8-1 downto 0);
    mst_PPROT    : in  std_logic_vector(2 downto 0);
    mst_PREADY   : out std_logic;
    mst_PSLVERR  : out std_logic;

    -- APB Master Interfaces (connect to APB Slave Ports)
    slvPADDRmask : in  std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
    slvPADDRbase : in  std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
    slvPSEL      : out std_logic_vector(SLAVES-1 downto 0);
    slvPENABLE   : out std_logic;
    slvPADDR     : out std_logic_vector(PLEN-1 downto 0);
    slvPWDATA    : out std_logic_vector(XLEN-1 downto 0);
    slvPRDATA    : in  std_logic_matrix(SLAVES-1 downto 0)(XLEN-1 downto 0);
    slvPWRITE    : out std_logic;
    slvPSTRB     : out std_logic_vector(XLEN/8-1 downto 0);
    slvPPROT     : out std_logic_vector(2 downto 0);
    slvPREADY    : in  std_logic_vector(SLAVES-1 downto 0);
    slvPSLVERR   : in  std_logic_vector(SLAVES-1 downto 0);

    -- Internal signals
    can_switch     : out std_logic;
    slvpriority    : out std_logic_vector(2 downto 0);
    master_granted : in  std_logic_vector(SLAVES-1 downto 0)
    );
end peripheral_msi_master_port_apb4;

architecture rtl of peripheral_msi_master_port_apb4 is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  constant SLAVES_BITS : integer := sel_bits(SLAVES);

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------

  signal addr_match   : std_logic_vector(SLAVES-1 downto 0);
  signal slvPSEL_s    : std_logic_vector(SLAVES-1 downto 0);
  signal any_match    : std_logic;
  signal is_granted   : std_logic;
  signal access_phase : std_logic;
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
    addr_match(s) <= to_stdlogic((mst_PADDR and slvPADDRmask(s)) = (slvPADDRbase(s) and slvPADDRmask(s)));
    slvPSEL_s(s)  <= mst_PSEL and addr_match(s);
  end generate;

  slvPSEL    <= slvPSEL_s;
  any_match  <= reduce_or(addr_match);
  is_granted <= reduce_or(slvPSEL_s and master_granted);
  slave_sel  <= onehot2int(slvPSEL_s);

  -- Track downstream SETUP -> ACCESS phase once granted
  processing_0 : process (PCLK, PRESETn)
  begin
    if (PRESETn = '0') then
      access_phase <= '0';
    elsif (rising_edge(PCLK)) then
      if (mst_PSEL = '0' or is_granted = '0') then
        access_phase <= '0';
      elsif (access_phase = '0') then
        access_phase <= '1';
      elsif (mst_PENABLE = '1' and slvPREADY(to_integer(unsigned(slave_sel))) = '1') then
        access_phase <= '0';
      end if;
    end if;
  end process;

  can_switch <= (not is_granted) or (access_phase and mst_PENABLE and slvPREADY(to_integer(unsigned(slave_sel))));

  -- Outgoing signals to slave ports
  slvPENABLE  <= access_phase and mst_PENABLE;
  slvPADDR    <= mst_PADDR;
  slvPWDATA   <= mst_PWDATA;
  slvPWRITE   <= mst_PWRITE;
  slvPSTRB    <= mst_PSTRB;
  slvPPROT    <= mst_PPROT;
  slvpriority <= mst_priority;

  -- Incoming response to master (decode error if no slave matches)
  mst_PRDATA <= slvPRDATA(to_integer(unsigned(slave_sel))) when any_match = '1' else (others => '0');
  mst_PREADY <= '1'                                                                            when mst_PSEL = '0' else
                mst_PENABLE                                                                    when any_match = '0' else
                (access_phase and mst_PENABLE and is_granted and slvPREADY(to_integer(unsigned(slave_sel))));
  mst_PSLVERR <= PRESP_OKAY                              when mst_PSEL = '0' else
                 PRESP_SLVERR                            when any_match = '0' else
                 slvPSLVERR(to_integer(unsigned(slave_sel)));

end rtl;
