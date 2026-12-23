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
--              Peripheral-BFM for MPSoC                                      --
--              Bus Functional Model Master                                   --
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

-- Translate host commands into TileLink transfers and return responses.

entity peripheral_bfm_master_tl is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN     : integer := 32;
    XLEN     : integer := 32;
    TL_SRCW  : integer := 8;
    TL_SINKW : integer := 1;
    TL_SZW   : integer := 3
  );
  port (
    -- Global Signals
    rst : in    std_logic;
    clk : in    std_logic;

    -- Host Command Interface
    req_valid  : in    std_logic;
    req_write  : in    std_logic;
    req_source : in    std_logic_vector(TL_SRCW - 1 downto 0);
    req_addr   : in    std_logic_vector(PLEN - 1 downto 0);
    req_wdata  : in    std_logic_vector(XLEN - 1 downto 0);
    req_mask   : in    std_logic_vector(XLEN / 8 - 1 downto 0);
    req_ready  : out   std_logic;
    rsp_valid  : out   std_logic;
    rsp_rdata  : out   std_logic_vector(XLEN - 1 downto 0);
    rsp_err    : out   std_logic;

    -- Channel A Signals
    a_valid   : out   std_logic;
    a_ready   : in    std_logic;
    a_opcode  : out   std_logic_vector(2 downto 0);
    a_param   : out   std_logic_vector(2 downto 0);
    a_size    : out   std_logic_vector(TL_SZW - 1 downto 0);
    a_source  : out   std_logic_vector(TL_SRCW - 1 downto 0);
    a_address : out   std_logic_vector(PLEN - 1 downto 0);
    a_mask    : out   std_logic_vector(XLEN / 8 - 1 downto 0);
    a_data    : out   std_logic_vector(XLEN - 1 downto 0);
    a_corrupt : out   std_logic;

    -- Channel D Signals
    d_valid   : in    std_logic;
    d_ready   : out   std_logic;
    d_opcode  : in    std_logic_vector(2 downto 0);
    d_param   : in    std_logic_vector(1 downto 0);
    d_size    : in    std_logic_vector(TL_SZW - 1 downto 0);
    d_source  : in    std_logic_vector(TL_SRCW - 1 downto 0);
    d_sink    : in    std_logic_vector(TL_SINKW - 1 downto 0);
    d_denied  : in    std_logic;
    d_data    : in    std_logic_vector(XLEN - 1 downto 0);
    d_corrupt : in    std_logic
  );
end entity peripheral_bfm_master_tl;

-- Sequence the bus handshake and capture each completed transfer.

architecture rtl of peripheral_bfm_master_tl is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  -- TileLink interface widths and configuration values.
  constant WORD_SIZE : std_logic_vector(TL_SZW - 1 downto 0) := std_logic_vector(to_unsigned(sel_bits(XLEN / 8), TL_SZW));

  -- Transfer state encodings for the controller.
  constant STATE_IDLE   : std_logic_vector(1 downto 0) := "00";
  constant STATE_SEND_A : std_logic_vector(1 downto 0) := "01";
  constant STATE_WAIT_D : std_logic_vector(1 downto 0) := "10";

  ------------------------------------------------------------------------------
  -- Internal signals
  ------------------------------------------------------------------------------

  -- Track the current transfer and its saved control and data.
  signal state : std_logic_vector(1 downto 0);

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  req_ready <= '1' when state = STATE_IDLE else '0';

  -- Sequence host requests and bus responses on rising clk edges with asynchronous reset.
  p_issue_request : process (clk, rst)
  begin

    if (rst = '1') then
      state     <= STATE_IDLE;
      a_valid   <= '0';
      a_opcode  <= OPCODE_TL_A_GET;
      a_param   <= (others => '0');
      a_size    <= WORD_SIZE;
      a_source  <= (others => '0');
      a_address <= (others => '0');
      a_mask    <= (others => '0');
      a_data    <= (others => '0');
      a_corrupt <= '0';
      d_ready   <= '0';
      rsp_valid <= '0';
      rsp_rdata <= (others => '0');
      rsp_err   <= '0';
    elsif (rising_edge(clk)) then
      rsp_valid <= '0';

      case (state) is

        when STATE_IDLE =>

          if (req_valid = '1') then
            a_valid <= '1';
            if (req_write = '1') then
              if (reduce_and(req_mask) = '1') then
                a_opcode <= OPCODE_TL_A_PUTFULLDATA;
              else
                a_opcode <= OPCODE_TL_A_PUTPARTIALDATA;
              end if;
            else
              a_opcode <= OPCODE_TL_A_GET;
            end if;
            a_param   <= (others => '0');
            a_size    <= WORD_SIZE;
            a_source  <= req_source;
            a_address <= req_addr;
            a_mask    <= req_mask;
            a_data    <= req_wdata;
            a_corrupt <= '0';
            state     <= STATE_SEND_A;
          end if;

        when STATE_SEND_A =>

          if (a_ready = '1') then
            a_valid <= '0';
            d_ready <= '1';
            state   <= STATE_WAIT_D;
          end if;

        when STATE_WAIT_D =>

          if (d_valid = '1') then
            d_ready   <= '0';
            rsp_valid <= '1';
            rsp_rdata <= d_data;
            rsp_err   <= d_denied or d_corrupt;
            state     <= STATE_IDLE;
          end if;

        when others =>

          state <= STATE_IDLE;

      end case;

    end if;

  end process p_issue_request;

end architecture rtl;
