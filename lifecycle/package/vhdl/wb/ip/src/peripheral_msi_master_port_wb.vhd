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

-- Decode Wishbone addresses and select the target for one master.

entity peripheral_msi_master_port_wb is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN    : integer := 32;
    XLEN    : integer := 32;
    MASTERS : integer := 5;
    SLAVES  : integer := 5
  );
  port (
    -- Common signals
    wb_rst_i : in    std_logic;
    wb_clk_i : in    std_logic;

    -- WB Slave Interface (connects to WB Master)
    mst_priority : in    std_logic_vector(2 downto 0);
    mst_adr_i    : in    std_logic_vector(PLEN - 1 downto 0);
    mst_dat_i    : in    std_logic_vector(XLEN - 1 downto 0);
    mst_dat_o    : out   std_logic_vector(XLEN - 1 downto 0);
    mst_sel_i    : in    std_logic_vector(XLEN / 8 - 1 downto 0);
    mst_we_i     : in    std_logic;
    mst_cyc_i    : in    std_logic;
    mst_stb_i    : in    std_logic;
    mst_cti_i    : in    std_logic_vector(2 downto 0);
    mst_bte_i    : in    std_logic_vector(1 downto 0);
    mst_ack_o    : out   std_logic;
    mst_err_o    : out   std_logic;
    mst_rty_o    : out   std_logic;

    -- WB Master Interfaces (connect to WB Slave Ports)
    slv_addr_mask : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_addr_base : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_cyc       : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_stb       : out   std_logic;
    slv_adr       : out   std_logic_vector(PLEN - 1 downto 0);
    slv_dat_o     : out   std_logic_vector(XLEN - 1 downto 0);
    slv_dat_i     : in    std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
    slv_sel       : out   std_logic_vector(XLEN / 8 - 1 downto 0);
    slv_we        : out   std_logic;
    slv_cti       : out   std_logic_vector(2 downto 0);
    slv_bte       : out   std_logic_vector(1 downto 0);
    slv_ack       : in    std_logic_vector(SLAVES - 1 downto 0);
    slv_err       : in    std_logic_vector(SLAVES - 1 downto 0);
    slv_rty       : in    std_logic_vector(SLAVES - 1 downto 0);

    -- Internal signals
    can_switch     : out   std_logic;
    slv_priority   : out   std_logic_vector(2 downto 0);
    master_granted : in    std_logic_vector(SLAVES - 1 downto 0)
  );
end entity peripheral_msi_master_port_wb;

-- Compare addresses with the target windows and route the selected response.

architecture rtl of peripheral_msi_master_port_wb is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  -- Width of the encoded slave selection.
  constant SLAVES_BITS : integer := sel_bits(SLAVES);

  ------------------------------------------------------------------------------
  -- Internal signals
  ------------------------------------------------------------------------------

  -- Identify matching address windows.
  signal addr_match  : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_cyc_sgn : std_logic_vector(SLAVES - 1 downto 0);
  signal any_match   : std_logic;
  signal is_granted  : std_logic;
  signal err_rsp     : std_logic;
  signal slave_sel   : std_logic_vector(SLAVES_BITS - 1 downto 0);

  ------------------------------------------------------------------------------
  -- Functions
  ------------------------------------------------------------------------------

  -- Encode the asserted bit position as an integer.

  function onehot2int (
    -- One-hot selection vector.
    onehot : std_logic_vector(SLAVES - 1 downto 0)
  ) return std_logic_vector is

    -- Hold intermediate transaction results.
    variable res : integer := 0;

  begin

    for i in 0 to SLAVES - 1 loop

      if (onehot(i) = '1') then
        res := i;
      end if;

    end loop;

    return std_logic_vector(to_unsigned(res, SLAVES_BITS));

  end function onehot2int;

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  -- Route the cycle control to each slave.

  gen_slv_cyc : for slave_index in 0 to SLAVES - 1 generate
    addr_match(slave_index)  <= to_stdlogic((mst_adr_i and slv_addr_mask(slave_index)) = (slv_addr_base(slave_index) and slv_addr_mask(slave_index)));
    slv_cyc_sgn(slave_index) <= mst_cyc_i and addr_match(slave_index);
  end generate gen_slv_cyc;

  slv_cyc    <= slv_cyc_sgn;
  any_match  <= reduce_or(addr_match);
  is_granted <= reduce_or(slv_cyc_sgn and master_granted);
  slave_sel  <= onehot2int(slv_cyc_sgn);

  -- Synchronous decode-error response when no slave matches the address
  p_error_response : process (wb_clk_i, wb_rst_i)
  begin

    if (wb_rst_i = '1') then
      err_rsp <= '0';
    elsif (rising_edge(wb_clk_i)) then
      if (mst_cyc_i = '1' and mst_stb_i = '1' and any_match = '0' and err_rsp = '0') then
        err_rsp <= '1';
      else
        err_rsp <= '0';
      end if;
    end if;

  end process p_error_response;

  can_switch <= (not is_granted) or (not mst_cyc_i) or
                (mst_stb_i and wb_is_last(mst_cti_i) and
                 (slv_ack(to_integer(unsigned(slave_sel))) or
                   slv_err(to_integer(unsigned(slave_sel))) or
                   slv_rty(to_integer(unsigned(slave_sel)))));

  -- Outgoing signals to slave ports
  slv_stb      <= mst_stb_i and is_granted;
  slv_adr      <= mst_adr_i;
  slv_dat_o    <= mst_dat_i;
  slv_sel      <= mst_sel_i;
  slv_we       <= mst_we_i;
  slv_cti      <= mst_cti_i;
  slv_bte      <= mst_bte_i;
  slv_priority <= mst_priority;

  -- Incoming response to master
  mst_dat_o <= slv_dat_i(to_integer(unsigned(slave_sel))) when (is_granted = '1' and any_match = '1') else (others => '0');
  mst_ack_o <= is_granted and any_match and slv_ack(to_integer(unsigned(slave_sel)));
  mst_err_o <= err_rsp when (any_match = '0') else (is_granted and slv_err(to_integer(unsigned(slave_sel))));
  mst_rty_o <= is_granted and any_match and slv_rty(to_integer(unsigned(slave_sel)));

end architecture rtl;
