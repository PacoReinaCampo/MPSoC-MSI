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
  use work.peripheral_wb_pkg.all;

-- Translate host commands into Wishbone transfers and return responses.

entity peripheral_bfm_master_wb is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN : integer := 32;
    XLEN : integer := 32
  );
  port (
    -- Global Signals
    wb_rst_i : in    std_logic;
    wb_clk_i : in    std_logic;

    -- Host Command Interface
    req_valid : in    std_logic;
    req_write : in    std_logic;
    req_addr  : in    std_logic_vector(PLEN - 1 downto 0);
    req_wdata : in    std_logic_vector(XLEN - 1 downto 0);
    req_sel   : in    std_logic_vector(XLEN / 8 - 1 downto 0);
    req_ready : out   std_logic;
    rsp_valid : out   std_logic;
    rsp_rdata : out   std_logic_vector(XLEN - 1 downto 0);
    rsp_err   : out   std_logic;

    -- Wishbone Master Interface
    wb_adr_o : out   std_logic_vector(PLEN - 1 downto 0);
    wb_dat_o : out   std_logic_vector(XLEN - 1 downto 0);
    wb_dat_i : in    std_logic_vector(XLEN - 1 downto 0);
    wb_sel_o : out   std_logic_vector(XLEN / 8 - 1 downto 0);
    wb_we_o  : out   std_logic;
    wb_cyc_o : out   std_logic;
    wb_stb_o : out   std_logic;
    wb_cti_o : out   std_logic_vector(2 downto 0);
    wb_bte_o : out   std_logic_vector(1 downto 0);
    wb_ack_i : in    std_logic;
    wb_err_i : in    std_logic;
    wb_rty_i : in    std_logic
  );
end entity peripheral_bfm_master_wb;

-- Sequence the bus handshake and capture each completed transfer.

architecture rtl of peripheral_bfm_master_wb is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  -- Transfer state encodings for the controller.
  constant STATE_IDLE   : std_logic_vector(1 downto 0) := "00";
  constant STATE_ACTIVE : std_logic_vector(1 downto 0) := "01";
  constant STATE_RETRY  : std_logic_vector(1 downto 0) := "10";

  ------------------------------------------------------------------------------
  -- Internal signals
  ------------------------------------------------------------------------------

  -- Track the current transfer and its saved control and data.
  signal state : std_logic_vector(1 downto 0);

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  req_ready <= '1' when (state = STATE_IDLE) else '0';

  -- Sequence host requests and bus responses on rising wb_clk_i edges with asynchronous reset.
  p_issue_request : process (wb_clk_i, wb_rst_i)
  begin

    if (wb_rst_i = '1') then
      state     <= STATE_IDLE;
      wb_adr_o  <= (others => '0');
      wb_dat_o  <= (others => '0');
      wb_sel_o  <= (others => '0');
      wb_we_o   <= '0';
      wb_cyc_o  <= '0';
      wb_stb_o  <= '0';
      wb_cti_o  <= CTI_CLASSIC;
      wb_bte_o  <= BTE_LINEAR;
      rsp_valid <= '0';
      rsp_rdata <= (others => '0');
      rsp_err   <= '0';
    elsif (rising_edge(wb_clk_i)) then
      rsp_valid <= '0';

      case state is

        when STATE_IDLE =>

          if (req_valid = '1') then
            wb_adr_o <= req_addr;
            wb_dat_o <= req_wdata;
            wb_sel_o <= req_sel;
            wb_we_o  <= req_write;
            wb_cyc_o <= '1';
            wb_stb_o <= '1';
            wb_cti_o <= CTI_CLASSIC;
            wb_bte_o <= BTE_LINEAR;
            state    <= STATE_ACTIVE;
          end if;

        when STATE_ACTIVE =>

          if (wb_ack_i = '1' or wb_err_i = '1') then
            wb_cyc_o  <= '0';
            wb_stb_o  <= '0';
            rsp_valid <= '1';
            rsp_rdata <= wb_dat_i;
            rsp_err   <= wb_err_i;
            state     <= STATE_IDLE;
          elsif (wb_rty_i = '1') then
            wb_stb_o <= '0';
            state    <= STATE_RETRY;
          end if;

        when STATE_RETRY =>

          wb_stb_o <= '1';
          state    <= STATE_ACTIVE;

        when others =>

          wb_cyc_o <= '0';
          wb_stb_o <= '0';
          state    <= STATE_IDLE;

      end case;

    end if;

  end process p_issue_request;

end architecture rtl;
