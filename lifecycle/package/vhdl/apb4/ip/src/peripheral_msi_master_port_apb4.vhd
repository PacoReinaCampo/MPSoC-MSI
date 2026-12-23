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

-- Decode APB4 addresses and select the target for one master.

entity peripheral_msi_master_port_apb4 is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN    : integer := 32;
    XLEN    : integer := 32;
    MASTERS : integer := 5;
    SLAVES  : integer := 5
  );
  port (
    -- Common signals
    preset_n : in    std_logic;
    pclk     : in    std_logic;

    -- APB Slave Interface (connects to APB Master)
    mst_priority : in    std_logic_vector(2 downto 0);
    mst_psel     : in    std_logic;
    mst_penable  : in    std_logic;
    mst_paddr    : in    std_logic_vector(PLEN - 1 downto 0);
    mst_pwdata   : in    std_logic_vector(XLEN - 1 downto 0);
    mst_prdata   : out   std_logic_vector(XLEN - 1 downto 0);
    mst_pwrite   : in    std_logic;
    mst_pstrb    : in    std_logic_vector(XLEN / 8 - 1 downto 0);
    mst_pprot    : in    std_logic_vector(2 downto 0);
    mst_pready   : out   std_logic;
    mst_pslverr  : out   std_logic;

    -- APB Master Interfaces (connect to APB Slave Ports)
    slv_paddr_mask : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_paddr_base : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_psel       : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_penable    : out   std_logic;
    slv_paddr      : out   std_logic_vector(PLEN - 1 downto 0);
    slv_pwdata     : out   std_logic_vector(XLEN - 1 downto 0);
    slv_prdata     : in    std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
    slv_pwrite     : out   std_logic;
    slv_pstrb      : out   std_logic_vector(XLEN / 8 - 1 downto 0);
    slv_pprot      : out   std_logic_vector(2 downto 0);
    slv_pready     : in    std_logic_vector(SLAVES - 1 downto 0);
    slv_pslverr    : in    std_logic_vector(SLAVES - 1 downto 0);

    -- Internal signals
    can_switch     : out   std_logic;
    slv_priority   : out   std_logic_vector(2 downto 0);
    master_granted : in    std_logic_vector(SLAVES - 1 downto 0)
  );
end entity peripheral_msi_master_port_apb4;

-- Compare addresses with the target windows and route the selected response.

architecture rtl of peripheral_msi_master_port_apb4 is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  -- Width of the encoded slave selection.
  constant SLAVES_BITS : integer := sel_bits(SLAVES);

  ------------------------------------------------------------------------------
  -- Internal signals
  ------------------------------------------------------------------------------

  -- Identify matching address windows.
  signal addr_match   : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_psel_s   : std_logic_vector(SLAVES - 1 downto 0);
  signal any_match    : std_logic;
  signal is_granted   : std_logic;
  signal access_phase : std_logic;
  signal slave_sel    : std_logic_vector(SLAVES_BITS - 1 downto 0);

  ------------------------------------------------------------------------------
  -- Functions
  ------------------------------------------------------------------------------

  -- Encode the asserted bit position as an integer.

  function onehot2int (
    -- One-hot selection vector.
    onehot : std_logic_vector(SLAVES - 1 downto 0)
  ) return std_logic_vector is

    -- Hold intermediate transaction results.
    variable res : std_logic_vector(SLAVES_BITS - 1 downto 0) := (others => '0');

  begin

    for i in 0 to SLAVES - 1 loop

      if (onehot(i) = '1') then
        res := std_logic_vector(to_unsigned(i, SLAVES_BITS));
      end if;

    end loop;

    return res;

  end function onehot2int;

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  -- Decode each target window independently.

  gen_address_decode : for slave_index in 0 to SLAVES - 1 generate
    addr_match(slave_index) <= to_stdlogic((mst_paddr and slv_paddr_mask(slave_index)) = (slv_paddr_base(slave_index) and slv_paddr_mask(slave_index)));
    slv_psel_s(slave_index) <= mst_psel and addr_match(slave_index);
  end generate gen_address_decode;

  slv_psel   <= slv_psel_s;
  any_match  <= reduce_or(addr_match);
  is_granted <= reduce_or(slv_psel_s and master_granted);
  slave_sel  <= onehot2int(slv_psel_s);

  -- Track downstream SETUP -> ACCESS phase once granted
  p_access_phase : process (pclk, preset_n)
  begin

    if (preset_n = '0') then
      access_phase <= '0';
    elsif (rising_edge(pclk)) then
      if (mst_psel = '0' or is_granted = '0') then
        access_phase <= '0';
      elsif (access_phase = '0') then
        access_phase <= '1';
      elsif (mst_penable = '1' and slv_pready(to_integer(unsigned(slave_sel))) = '1') then
        access_phase <= '0';
      end if;
    end if;

  end process p_access_phase;

  can_switch <= (not is_granted) or (access_phase and mst_penable and slv_pready(to_integer(unsigned(slave_sel))));

  -- Outgoing signals to slave ports
  slv_penable  <= access_phase and mst_penable;
  slv_paddr    <= mst_paddr;
  slv_pwdata   <= mst_pwdata;
  slv_pwrite   <= mst_pwrite;
  slv_pstrb    <= mst_pstrb;
  slv_pprot    <= mst_pprot;
  slv_priority <= mst_priority;

  -- Incoming response to master (decode error if no slave matches)
  mst_prdata  <= slv_prdata(to_integer(unsigned(slave_sel))) when any_match = '1' else (others => '0');
  mst_pready  <= '1' when mst_psel = '0' else
                 mst_penable when any_match = '0' else
                 (access_phase and mst_penable and is_granted and slv_pready(to_integer(unsigned(slave_sel))));
  mst_pslverr <= PRESP_OKAY when mst_psel = '0' else
                 PRESP_SLVERR when any_match = '0' else
                 slv_pslverr(to_integer(unsigned(slave_sel)));

end architecture rtl;
