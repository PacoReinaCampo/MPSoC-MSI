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

-- Decode BB addresses and select the target for one master.

entity peripheral_msi_master_port_bb is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN    : integer := 14;
    XLEN    : integer := 16;
    MASTERS : integer := 5;
    SLAVES  : integer := 5
  );
  port (
    -- BB clock, reset and transfer signals.
    puc_rst : in    std_logic;
    mclk    : in    std_logic;

    -- BackBone Bus Initiator Port
    mst_priority : in    std_logic_vector(2 downto 0);
    mst_per_addr : in    std_logic_vector(PLEN - 1 downto 0);
    mst_per_en   : in    std_logic;
    mst_per_we   : in    std_logic_vector(XLEN / 8 - 1 downto 0);
    mst_per_din  : in    std_logic_vector(XLEN - 1 downto 0);
    mst_per_dout : out   std_logic_vector(XLEN - 1 downto 0);

    -- Crossbar Slave-facing Ports
    slv_addr_mask : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_addr_base : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_priority  : out   std_logic_vector(2 downto 0);
    slv_per_en    : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_per_addr  : out   std_logic_vector(PLEN - 1 downto 0);
    slv_per_we    : out   std_logic_vector(XLEN / 8 - 1 downto 0);
    slv_per_din   : out   std_logic_vector(XLEN - 1 downto 0);
    slv_per_dout  : in    std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);

    -- Indicate when arbitration can change the selected master.
    can_switch     : out   std_logic;
    master_granted : in    std_logic_vector(SLAVES - 1 downto 0)
  );
end entity peripheral_msi_master_port_bb;

-- Compare addresses with the target windows and route the selected response.

architecture rtl of peripheral_msi_master_port_bb is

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
  signal slv_per_en_s : std_logic_vector(SLAVES - 1 downto 0);
  signal is_granted   : std_logic;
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
    addr_match(slave_index)   <= to_stdlogic((mst_per_addr and slv_addr_mask(slave_index)) = (slv_addr_base(slave_index) and slv_addr_mask(slave_index)));
    slv_per_en_s(slave_index) <= mst_per_en and addr_match(slave_index);
  end generate gen_address_decode;

  slv_per_en <= slv_per_en_s;
  is_granted <= reduce_or(slv_per_en_s and master_granted);
  slave_sel  <= onehot2int(slv_per_en_s);
  can_switch <= '1';

  slv_priority <= mst_priority;
  slv_per_addr <= mst_per_addr;
  slv_per_we   <= mst_per_we;
  slv_per_din  <= mst_per_din;

  -- BackBone Bus OR-bus read mux: drives 0 when unselected, unmapped, not granted, or during write
  mst_per_dout <= slv_per_dout(to_integer(unsigned(slave_sel)))
                  when (mst_per_en = '1' and is_granted = '1' and reduce_or(mst_per_we) = '0')
                    else (others => '0');

end architecture rtl;
