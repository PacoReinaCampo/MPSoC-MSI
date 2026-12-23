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

-- Translate host commands into AHB4 transfers and return responses.

entity peripheral_bfm_master_ahb4 is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN : integer := 64;
    XLEN : integer := 64
  );
  port (
    -- Global Signals
    hreset_n : in    std_logic;
    hclk     : in    std_logic;

    -- Host Command Interface
    req_valid : in    std_logic;
    req_write : in    std_logic;
    req_addr  : in    std_logic_vector(PLEN - 1 downto 0);
    req_wdata : in    std_logic_vector(XLEN - 1 downto 0);
    req_size  : in    std_logic_vector(2 downto 0);
    req_ready : out   std_logic;
    rsp_valid : out   std_logic;
    rsp_rdata : out   std_logic_vector(XLEN - 1 downto 0);
    rsp_err   : out   std_logic;

    -- AHB4 Master Interface
    hsel      : out   std_logic;
    haddr     : out   std_logic_vector(PLEN - 1 downto 0);
    hwdata    : out   std_logic_vector(XLEN - 1 downto 0);
    hrdata    : in    std_logic_vector(XLEN - 1 downto 0);
    hwrite    : out   std_logic;
    hsize     : out   std_logic_vector(2 downto 0);
    hburst    : out   std_logic_vector(2 downto 0);
    hprot     : out   std_logic_vector(3 downto 0);
    htrans    : out   std_logic_vector(1 downto 0);
    hmastlock : out   std_logic;
    hready    : in    std_logic;
    hresp     : in    std_logic
  );
end entity peripheral_bfm_master_ahb4;

-- Sequence the bus handshake and capture each completed transfer.

architecture rtl of peripheral_bfm_master_ahb4 is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  -- Transfer state encodings for the controller.
  constant STATE_IDLE : std_logic_vector(1 downto 0) := "00";
  constant STATE_ADDR : std_logic_vector(1 downto 0) := "01";
  constant STATE_DATA : std_logic_vector(1 downto 0) := "10";

  ------------------------------------------------------------------------------
  -- Internal signals
  ------------------------------------------------------------------------------

  -- Track the current transfer and its saved control and data.
  signal state   : std_logic_vector(1 downto 0);
  signal wdata_q : std_logic_vector(XLEN - 1 downto 0);

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  req_ready <= '1' when state = STATE_IDLE else '0';

  -- Sequence host requests and bus responses on rising hclk edges with asynchronous reset.
  p_issue_request : process (hclk, hreset_n)
  begin

    if (hreset_n = '0') then
      state     <= STATE_IDLE;
      hsel      <= '0';
      haddr     <= (others => '0');
      hwdata    <= (others => '0');
      hwrite    <= '0';
      hsize     <= HSIZE_WORD;
      hburst    <= HBURST_SINGLE;
      hprot     <= HPROT_DATA or HPROT_PRIVILEGED;
      htrans    <= HTRANS_IDLE;
      hmastlock <= '0';
      wdata_q   <= (others => '0');
      rsp_valid <= '0';
      rsp_rdata <= (others => '0');
      rsp_err   <= '0';
    elsif (rising_edge(hclk)) then
      rsp_valid <= '0';

      case (state) is

        when STATE_IDLE =>

          hsel   <= '0';
          htrans <= HTRANS_IDLE;
          if (req_valid = '1') then
            hsel    <= '1';
            haddr   <= req_addr;
            hwrite  <= req_write;
            hsize   <= req_size;
            hburst  <= HBURST_SINGLE;
            hprot   <= HPROT_DATA or HPROT_PRIVILEGED;
            htrans  <= HTRANS_NONSEQ;
            wdata_q <= req_wdata;
            state   <= STATE_ADDR;
          end if;

        when STATE_ADDR =>

          if (hready = '1') then
            hsel   <= '0';
            htrans <= HTRANS_IDLE;
            hwdata <= wdata_q;
            state  <= STATE_DATA;
          end if;

        when STATE_DATA =>

          if (hready = '1') then
            rsp_valid <= '1';
            rsp_rdata <= hrdata;
            rsp_err   <= hresp;
            state     <= STATE_IDLE;
          end if;

        when others =>

          state <= STATE_IDLE;

      end case;

    end if;

  end process p_issue_request;

end architecture rtl;
