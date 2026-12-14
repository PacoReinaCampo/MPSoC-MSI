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

entity peripheral_msi_master_port_tl is
  generic (
    PLEN     : integer := 32;
    XLEN     : integer := 32;
    TL_SRCW  : integer := 8;
    TL_SINKW : integer := 1;
    TL_SZW   : integer := 3;
    MASTERS  : integer := 5;
    SLAVES   : integer := 5
    );
  port (
    rst : in std_logic;
    clk : in std_logic;

    -- TileLink Initiator-facing Port
    mst_priority  : in  std_logic_vector(2 downto 0);
    mst_a_valid   : in  std_logic;
    mst_a_ready   : out std_logic;
    mst_a_opcode  : in  std_logic_vector(2 downto 0);
    mst_a_param   : in  std_logic_vector(2 downto 0);
    mst_a_size    : in  std_logic_vector(TL_SZW-1 downto 0);
    mst_a_source  : in  std_logic_vector(TL_SRCW-1 downto 0);
    mst_a_address : in  std_logic_vector(PLEN-1 downto 0);
    mst_a_mask    : in  std_logic_vector(XLEN/8-1 downto 0);
    mst_a_data    : in  std_logic_vector(XLEN-1 downto 0);
    mst_a_corrupt : in  std_logic;
    mst_d_valid   : out std_logic;
    mst_d_ready   : in  std_logic;
    mst_d_opcode  : out std_logic_vector(2 downto 0);
    mst_d_param   : out std_logic_vector(1 downto 0);
    mst_d_size    : out std_logic_vector(TL_SZW-1 downto 0);
    mst_d_source  : out std_logic_vector(TL_SRCW-1 downto 0);
    mst_d_sink    : out std_logic_vector(TL_SINKW-1 downto 0);
    mst_d_denied  : out std_logic;
    mst_d_data    : out std_logic_vector(XLEN-1 downto 0);
    mst_d_corrupt : out std_logic;

    -- Crossbar Slave-facing Ports
    slvADDRmask   : in  std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
    slvADDRbase   : in  std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
    slvpriority   : out std_logic_vector(2 downto 0);
    slv_a_req     : out std_logic_vector(SLAVES-1 downto 0);
    slv_a_valid   : out std_logic;
    slv_a_ready   : in  std_logic_vector(SLAVES-1 downto 0);
    slv_a_opcode  : out std_logic_vector(2 downto 0);
    slv_a_param   : out std_logic_vector(2 downto 0);
    slv_a_size    : out std_logic_vector(TL_SZW-1 downto 0);
    slv_a_source  : out std_logic_vector(TL_SRCW-1 downto 0);
    slv_a_address : out std_logic_vector(PLEN-1 downto 0);
    slv_a_mask    : out std_logic_vector(XLEN/8-1 downto 0);
    slv_a_data    : out std_logic_vector(XLEN-1 downto 0);
    slv_a_corrupt : out std_logic;
    slv_d_valid   : in  std_logic_vector(SLAVES-1 downto 0);
    slv_d_ready   : out std_logic;
    slv_d_opcode  : in  std_logic_matrix(SLAVES-1 downto 0)(2 downto 0);
    slv_d_param   : in  std_logic_matrix(SLAVES-1 downto 0)(1 downto 0);
    slv_d_size    : in  std_logic_matrix(SLAVES-1 downto 0)(TL_SZW-1 downto 0);
    slv_d_source  : in  std_logic_matrix(SLAVES-1 downto 0)(TL_SRCW-1 downto 0);
    slv_d_sink    : in  std_logic_matrix(SLAVES-1 downto 0)(TL_SINKW-1 downto 0);
    slv_d_denied  : in  std_logic_vector(SLAVES-1 downto 0);
    slv_d_data    : in  std_logic_matrix(SLAVES-1 downto 0)(XLEN-1 downto 0);
    slv_d_corrupt : in  std_logic_vector(SLAVES-1 downto 0);

    can_switch     : out std_logic;
    master_granted : in  std_logic_vector(SLAVES-1 downto 0)
    );
end peripheral_msi_master_port_tl;

architecture rtl of peripheral_msi_master_port_tl is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  constant SLAVES_BITS : integer := sel_bits(SLAVES);

  constant ST_IDLE   : std_logic_vector(1 downto 0) := "00";
  constant ST_WAIT_D : std_logic_vector(1 downto 0) := "01";
  constant ST_DENIED : std_logic_vector(1 downto 0) := "10";

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------

  signal state        : std_logic_vector(1 downto 0);
  signal addr_match   : std_logic_vector(SLAVES-1 downto 0);
  signal any_match    : std_logic;
  signal slv_dec      : std_logic_vector(SLAVES_BITS-1 downto 0);
  signal slv_q        : std_logic_vector(SLAVES_BITS-1 downto 0);
  signal req_q        : std_logic_vector(SLAVES-1 downto 0);
  signal slv_a_req_s  : std_logic_vector(SLAVES-1 downto 0);
  signal is_granted   : std_logic;

  signal err_opcode_q : std_logic_vector(2 downto 0);
  signal err_size_q   : std_logic_vector(TL_SZW-1 downto 0);
  signal err_source_q : std_logic_vector(TL_SRCW-1 downto 0);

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
    addr_match(s) <= to_stdlogic((mst_a_address and slvADDRmask(s)) = (slvADDRbase(s) and slvADDRmask(s)));
  end generate;

  any_match <= reduce_or(addr_match);
  slv_dec   <= onehot2int(addr_match);

  slv_a_req_s <= addr_match when (state = ST_IDLE and mst_a_valid = '1') else
                 req_q      when state = ST_WAIT_D else
                 (others => '0');
  slv_a_req   <= slv_a_req_s;
  is_granted  <= reduce_or(slv_a_req_s and master_granted);

  processing_0 : process (clk, rst)
  begin
    if (rst = '1') then
      state        <= ST_IDLE;
      slv_q        <= (others => '0');
      req_q        <= (others => '0');
      err_opcode_q <= (others => '0');
      err_size_q   <= (others => '0');
      err_source_q <= (others => '0');
    elsif (rising_edge(clk)) then
      case (state) is
        when ST_IDLE =>
          if (mst_a_valid = '1') then
            if (any_match = '0') then
              err_opcode_q <= mst_a_opcode;
              err_size_q   <= mst_a_size;
              err_source_q <= mst_a_source;
              state        <= ST_DENIED;
            elsif (is_granted = '1' and slv_a_ready(to_integer(unsigned(slv_dec))) = '1') then
              slv_q <= slv_dec;
              req_q <= addr_match;
              state <= ST_WAIT_D;
            end if;
          end if;

        when ST_WAIT_D =>
          if (slv_d_valid(to_integer(unsigned(slv_q))) = '1' and mst_d_ready = '1') then
            req_q <= (others => '0');
            state <= ST_IDLE;
          end if;

        when ST_DENIED =>
          if (mst_d_ready = '1') then
            state <= ST_IDLE;
          end if;

        when others =>
          state <= ST_IDLE;
      end case;
    end if;
  end process;

  can_switch <= '1' when ((state = ST_IDLE and is_granted = '0') or
                          (state = ST_WAIT_D and slv_d_valid(to_integer(unsigned(slv_q))) = '1' and mst_d_ready = '1') or
                          (state = ST_DENIED)) else '0';

  -- Outgoing Channel A
  slvpriority   <= mst_priority;
  slv_a_valid   <= (mst_a_valid and any_match) when state = ST_IDLE else '0';
  slv_a_opcode  <= mst_a_opcode;
  slv_a_param   <= mst_a_param;
  slv_a_size    <= mst_a_size;
  slv_a_source  <= mst_a_source;
  slv_a_address <= mst_a_address;
  slv_a_mask    <= mst_a_mask;
  slv_a_data    <= mst_a_data;
  slv_a_corrupt <= mst_a_corrupt;
  slv_d_ready   <= mst_d_ready when state = ST_WAIT_D else '0';

  -- Incoming Channel A ready & Channel D response
  mst_a_ready <= '1'                                                       when (state = ST_IDLE and any_match = '0') else
                 (is_granted and slv_a_ready(to_integer(unsigned(slv_dec)))) when state = ST_IDLE else '0';

  mst_d_valid   <= slv_d_valid(to_integer(unsigned(slv_q))) when state = ST_WAIT_D else
                   '1'                                      when state = ST_DENIED else '0';
  mst_d_opcode  <= TL_D_ACCESSACKDATA                       when (state = ST_DENIED and err_opcode_q = TL_A_GET) else
                   TL_D_ACCESSACK                           when state = ST_DENIED else
                   slv_d_opcode(to_integer(unsigned(slv_q)));
  mst_d_param   <= (others => '0')                          when state = ST_DENIED else slv_d_param(to_integer(unsigned(slv_q)));
  mst_d_size    <= err_size_q                               when state = ST_DENIED else slv_d_size(to_integer(unsigned(slv_q)));
  mst_d_source  <= err_source_q                             when state = ST_DENIED else slv_d_source(to_integer(unsigned(slv_q)));
  mst_d_sink    <= (others => '0')                          when state = ST_DENIED else slv_d_sink(to_integer(unsigned(slv_q)));
  mst_d_denied  <= '1'                                      when state = ST_DENIED else slv_d_denied(to_integer(unsigned(slv_q)));
  mst_d_data    <= (others => '0')                          when state = ST_DENIED else slv_d_data(to_integer(unsigned(slv_q)));
  mst_d_corrupt <= to_stdlogic(err_opcode_q = TL_A_GET)     when state = ST_DENIED else slv_d_corrupt(to_integer(unsigned(slv_q)));

end rtl;
