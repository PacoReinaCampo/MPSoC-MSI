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
  use work.peripheral_apb4_pkg.all;

-- Translate host commands into APB4 transfers and return responses.

entity peripheral_bfm_master_apb4 is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN : integer := 32;
    XLEN : integer := 32
  );
  port (
    -- Global Signals
    preset_n : in    std_logic;
    pclk     : in    std_logic;

    -- Host Command Interface
    req_valid : in    std_logic;
    req_write : in    std_logic;
    req_addr  : in    std_logic_vector(PLEN - 1 downto 0);
    req_wdata : in    std_logic_vector(XLEN - 1 downto 0);
    req_strb  : in    std_logic_vector(XLEN / 8 - 1 downto 0);
    req_ready : out   std_logic;
    rsp_valid : out   std_logic;
    rsp_rdata : out   std_logic_vector(XLEN - 1 downto 0);
    rsp_err   : out   std_logic;

    -- APB4 Master Interface
    psel    : out   std_logic;
    penable : out   std_logic;
    paddr   : out   std_logic_vector(PLEN - 1 downto 0);
    pwdata  : out   std_logic_vector(XLEN - 1 downto 0);
    prdata  : in    std_logic_vector(XLEN - 1 downto 0);
    pwrite  : out   std_logic;
    pstrb   : out   std_logic_vector(XLEN / 8 - 1 downto 0);
    pprot   : out   std_logic_vector(2 downto 0);
    pready  : in    std_logic;
    pslverr : in    std_logic
  );
end entity peripheral_bfm_master_apb4;

-- Sequence the bus handshake and capture each completed transfer.

architecture rtl of peripheral_bfm_master_apb4 is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  -- Transfer state encodings for the controller.
  constant STATE_IDLE   : std_logic_vector(1 downto 0) := "00";
  constant STATE_SETUP  : std_logic_vector(1 downto 0) := "01";
  constant STATE_ACCESS : std_logic_vector(1 downto 0) := "10";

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

  -- Sequence host requests and bus responses on rising pclk edges with asynchronous reset.
  p_issue_request : process (pclk, preset_n)
  begin

    if (preset_n = '0') then
      state     <= STATE_IDLE;
      psel      <= '0';
      penable   <= '0';
      paddr     <= (others => '0');
      pwdata    <= (others => '0');
      pwrite    <= '0';
      pstrb     <= (others => '0');
      pprot     <= PPROT_NORMAL;
      rsp_valid <= '0';
      rsp_rdata <= (others => '0');
      rsp_err   <= '0';
    elsif (rising_edge(pclk)) then
      rsp_valid <= '0';

      case (state) is

        when STATE_IDLE =>

          psel    <= '0';
          penable <= '0';
          if (req_valid = '1') then
            psel    <= '1';
            penable <= '0';
            paddr   <= req_addr;
            pwdata  <= req_wdata;
            pwrite  <= req_write;
            if (req_write = '1') then
              pstrb <= req_strb;
            else
              pstrb <= (others => '0');
            end if;
            pprot <= PPROT_NORMAL;
            state <= STATE_SETUP;
          end if;

        when STATE_SETUP =>

          penable <= '1';
          state   <= STATE_ACCESS;

        when STATE_ACCESS =>

          if (pready = '1') then
            psel      <= '0';
            penable   <= '0';
            rsp_valid <= '1';
            rsp_rdata <= prdata;
            rsp_err   <= pslverr;
            state     <= STATE_IDLE;
          end if;

        when others =>

          state <= STATE_IDLE;

      end case;

    end if;

  end process p_issue_request;

end architecture rtl;
