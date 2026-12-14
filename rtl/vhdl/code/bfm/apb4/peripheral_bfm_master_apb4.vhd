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

entity peripheral_bfm_master_apb4 is
  generic (
    PLEN : integer := 32;
    XLEN : integer := 32
    );
  port (
    -- Global Signals
    PRESETn : in std_logic;
    PCLK    : in std_logic;

    -- Host Command Interface
    req_valid : in  std_logic;
    req_write : in  std_logic;
    req_addr  : in  std_logic_vector(PLEN-1 downto 0);
    req_wdata : in  std_logic_vector(XLEN-1 downto 0);
    req_strb  : in  std_logic_vector(XLEN/8-1 downto 0);
    req_ready : out std_logic;
    rsp_valid : out std_logic;
    rsp_rdata : out std_logic_vector(XLEN-1 downto 0);
    rsp_err   : out std_logic;

    -- APB4 Master Interface
    PSEL    : out std_logic;
    PENABLE : out std_logic;
    PADDR   : out std_logic_vector(PLEN-1 downto 0);
    PWDATA  : out std_logic_vector(XLEN-1 downto 0);
    PRDATA  : in  std_logic_vector(XLEN-1 downto 0);
    PWRITE  : out std_logic;
    PSTRB   : out std_logic_vector(XLEN/8-1 downto 0);
    PPROT   : out std_logic_vector(2 downto 0);
    PREADY  : in  std_logic;
    PSLVERR : in  std_logic
    );
end peripheral_bfm_master_apb4;

architecture rtl of peripheral_bfm_master_apb4 is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  constant ST_IDLE   : std_logic_vector(1 downto 0) := "00";
  constant ST_SETUP  : std_logic_vector(1 downto 0) := "01";
  constant ST_ACCESS : std_logic_vector(1 downto 0) := "10";

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------

  signal state : std_logic_vector(1 downto 0);

begin
  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  req_ready <= '1' when state = ST_IDLE else '0';

  processing_0 : process (PCLK, PRESETn)
  begin
    if (PRESETn = '0') then
      state     <= ST_IDLE;
      PSEL      <= '0';
      PENABLE   <= '0';
      PADDR     <= (others => '0');
      PWDATA    <= (others => '0');
      PWRITE    <= '0';
      PSTRB     <= (others => '0');
      PPROT     <= PPROT_NORMAL;
      rsp_valid <= '0';
      rsp_rdata <= (others => '0');
      rsp_err   <= '0';
    elsif (rising_edge(PCLK)) then
      rsp_valid <= '0';

      case (state) is
        when ST_IDLE =>
          PSEL    <= '0';
          PENABLE <= '0';
          if (req_valid = '1') then
            PSEL    <= '1';
            PENABLE <= '0';
            PADDR   <= req_addr;
            PWDATA  <= req_wdata;
            PWRITE  <= req_write;
            if (req_write = '1') then
              PSTRB <= req_strb;
            else
              PSTRB <= (others => '0');
            end if;
            PPROT   <= PPROT_NORMAL;
            state   <= ST_SETUP;
          end if;

        when ST_SETUP =>
          PENABLE <= '1';
          state   <= ST_ACCESS;

        when ST_ACCESS =>
          if (PREADY = '1') then
            PSEL      <= '0';
            PENABLE   <= '0';
            rsp_valid <= '1';
            rsp_rdata <= PRDATA;
            rsp_err   <= PSLVERR;
            state     <= ST_IDLE;
          end if;

        when others =>
          state <= ST_IDLE;
      end case;
    end if;
  end process;

end rtl;
