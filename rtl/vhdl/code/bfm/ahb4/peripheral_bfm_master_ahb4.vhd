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
--              AMBA4 AHB-Lite Bus Interface                                  --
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

use work.peripheral_ahb4_pkg.all;

entity peripheral_bfm_master_ahb4 is
  generic (
    PLEN : integer := 64;
    XLEN : integer := 64
    );
  port (
    -- Global Signals
    HRESETn : in std_logic;
    HCLK    : in std_logic;

    -- Host Command Interface
    req_valid : in  std_logic;
    req_write : in  std_logic;
    req_addr  : in  std_logic_vector(PLEN-1 downto 0);
    req_wdata : in  std_logic_vector(XLEN-1 downto 0);
    req_size  : in  std_logic_vector(2 downto 0);
    req_ready : out std_logic;
    rsp_valid : out std_logic;
    rsp_rdata : out std_logic_vector(XLEN-1 downto 0);
    rsp_err   : out std_logic;

    -- AHB4 Master Interface
    HSEL      : out std_logic;
    HADDR     : out std_logic_vector(PLEN-1 downto 0);
    HWDATA    : out std_logic_vector(XLEN-1 downto 0);
    HRDATA    : in  std_logic_vector(XLEN-1 downto 0);
    HWRITE    : out std_logic;
    HSIZE     : out std_logic_vector(2 downto 0);
    HBURST    : out std_logic_vector(2 downto 0);
    HPROT     : out std_logic_vector(3 downto 0);
    HTRANS    : out std_logic_vector(1 downto 0);
    HMASTLOCK : out std_logic;
    HREADY    : in  std_logic;
    HRESP     : in  std_logic
    );
end peripheral_bfm_master_ahb4;

architecture rtl of peripheral_bfm_master_ahb4 is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  constant ST_IDLE : std_logic_vector(1 downto 0) := "00";
  constant ST_ADDR : std_logic_vector(1 downto 0) := "01";
  constant ST_DATA : std_logic_vector(1 downto 0) := "10";

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------

  signal state   : std_logic_vector(1 downto 0);
  signal wdata_q : std_logic_vector(XLEN-1 downto 0);

begin
  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  req_ready <= '1' when state = ST_IDLE else '0';

  processing_0 : process (HCLK, HRESETn)
  begin
    if (HRESETn = '0') then
      state     <= ST_IDLE;
      HSEL      <= '0';
      HADDR     <= (others => '0');
      HWDATA    <= (others => '0');
      HWRITE    <= '0';
      HSIZE     <= HSIZE_WORD;
      HBURST    <= HBURST_SINGLE;
      HPROT     <= HPROT_DATA or HPROT_PRIVILEGED;
      HTRANS    <= HTRANS_IDLE;
      HMASTLOCK <= '0';
      wdata_q   <= (others => '0');
      rsp_valid <= '0';
      rsp_rdata <= (others => '0');
      rsp_err   <= '0';
    elsif (rising_edge(HCLK)) then
      rsp_valid <= '0';

      case (state) is
        when ST_IDLE =>
          HSEL   <= '0';
          HTRANS <= HTRANS_IDLE;
          if (req_valid = '1') then
            HSEL    <= '1';
            HADDR   <= req_addr;
            HWRITE  <= req_write;
            HSIZE   <= req_size;
            HBURST  <= HBURST_SINGLE;
            HPROT   <= HPROT_DATA or HPROT_PRIVILEGED;
            HTRANS  <= HTRANS_NONSEQ;
            wdata_q <= req_wdata;
            state   <= ST_ADDR;
          end if;

        when ST_ADDR =>
          if (HREADY = '1') then
            HSEL   <= '0';
            HTRANS <= HTRANS_IDLE;
            HWDATA <= wdata_q;
            state  <= ST_DATA;
          end if;

        when ST_DATA =>
          if (HREADY = '1') then
            rsp_valid <= '1';
            rsp_rdata <= HRDATA;
            rsp_err   <= HRESP;
            state     <= ST_IDLE;
          end if;

        when others =>
          state <= ST_IDLE;
      end case;
    end if;
  end process;

end rtl;
