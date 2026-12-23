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
--              AMBA4 AXI4 Bus Interface                                      --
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
  use work.peripheral_axi4_pkg.all;

-- Translate host commands into AXI4 transfers and return responses.

entity peripheral_bfm_master_axi4 is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN     : integer := 64;
    XLEN     : integer := 64;
    ID_WIDTH : integer := 4
  );
  port (
    -- Global Signals
    areset_n : in    std_logic;
    aclk     : in    std_logic;

    -- Host Command Interface
    req_valid : in    std_logic;
    req_write : in    std_logic;
    req_id    : in    std_logic_vector(ID_WIDTH - 1 downto 0);
    req_addr  : in    std_logic_vector(PLEN - 1 downto 0);
    req_wdata : in    std_logic_vector(XLEN - 1 downto 0);
    req_strb  : in    std_logic_vector(XLEN / 8 - 1 downto 0);
    req_ready : out   std_logic;
    rsp_valid : out   std_logic;
    rsp_rdata : out   std_logic_vector(XLEN - 1 downto 0);
    rsp_resp  : out   std_logic_vector(1 downto 0);

    -- Write Address Channel
    awid     : out   std_logic_vector(ID_WIDTH - 1 downto 0);
    awaddr   : out   std_logic_vector(PLEN - 1 downto 0);
    awlen    : out   std_logic_vector(7 downto 0);
    awsize   : out   std_logic_vector(2 downto 0);
    awburst  : out   std_logic_vector(1 downto 0);
    awlock   : out   std_logic;
    awcache  : out   std_logic_vector(3 downto 0);
    awprot   : out   std_logic_vector(2 downto 0);
    awqos    : out   std_logic_vector(3 downto 0);
    awregion : out   std_logic_vector(3 downto 0);
    awvalid  : out   std_logic;
    awready  : in    std_logic;

    -- Write Data Channel
    wdata  : out   std_logic_vector(XLEN - 1 downto 0);
    wstrb  : out   std_logic_vector(XLEN / 8 - 1 downto 0);
    wlast  : out   std_logic;
    wvalid : out   std_logic;
    wready : in    std_logic;

    -- Write Response Channel
    bid    : in    std_logic_vector(ID_WIDTH - 1 downto 0);
    bresp  : in    std_logic_vector(1 downto 0);
    bvalid : in    std_logic;
    bready : out   std_logic;

    -- Read Address Channel
    arid     : out   std_logic_vector(ID_WIDTH - 1 downto 0);
    araddr   : out   std_logic_vector(PLEN - 1 downto 0);
    arlen    : out   std_logic_vector(7 downto 0);
    arsize   : out   std_logic_vector(2 downto 0);
    arburst  : out   std_logic_vector(1 downto 0);
    arlock   : out   std_logic;
    arcache  : out   std_logic_vector(3 downto 0);
    arprot   : out   std_logic_vector(2 downto 0);
    arqos    : out   std_logic_vector(3 downto 0);
    arregion : out   std_logic_vector(3 downto 0);
    arvalid  : out   std_logic;
    arready  : in    std_logic;

    -- Read Data Channel
    rid    : in    std_logic_vector(ID_WIDTH - 1 downto 0);
    rdata  : in    std_logic_vector(XLEN - 1 downto 0);
    rresp  : in    std_logic_vector(1 downto 0);
    rlast  : in    std_logic;
    rvalid : in    std_logic;
    rready : out   std_logic
  );
end entity peripheral_bfm_master_axi4;

-- Sequence the bus handshake and capture each completed transfer.

architecture rtl of peripheral_bfm_master_axi4 is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  -- AXI4 interface widths and configuration values.
  constant BEAT_SIZE : std_logic_vector(2 downto 0) := std_logic_vector(to_unsigned(sel_bits(XLEN / 8), 3));

  -- Transfer state encodings for the controller.
  constant STATE_IDLE : std_logic_vector(2 downto 0) := "000";
  constant STATE_AW   : std_logic_vector(2 downto 0) := "001";
  constant STATE_W    : std_logic_vector(2 downto 0) := "010";
  constant STATE_B    : std_logic_vector(2 downto 0) := "011";
  constant STATE_AR   : std_logic_vector(2 downto 0) := "100";
  constant STATE_R    : std_logic_vector(2 downto 0) := "101";

  ------------------------------------------------------------------------------
  -- Internal signals
  ------------------------------------------------------------------------------

  -- Track the current transfer and its saved control and data.
  signal state : std_logic_vector(2 downto 0);

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  req_ready <= '1' when state = STATE_IDLE else '0';

  -- Sequence host requests and bus responses on rising aclk edges with asynchronous reset.
  p_issue_request : process (aclk, areset_n)
  begin

    if (areset_n = '0') then
      state     <= STATE_IDLE;
      awid      <= (others => '0');
      awaddr    <= (others => '0');
      awlen     <= (others => '0');
      awsize    <= BEAT_SIZE;
      awburst   <= AXI_BURST_TYPE_INCR;
      awlock    <= '0';
      awcache   <= (others => '0');
      awprot    <= AXI_PROTECTION_NORMAL;
      awqos     <= (others => '0');
      awregion  <= (others => '0');
      awvalid   <= '0';
      wdata     <= (others => '0');
      wstrb     <= (others => '0');
      wlast     <= '0';
      wvalid    <= '0';
      bready    <= '0';
      arid      <= (others => '0');
      araddr    <= (others => '0');
      arlen     <= (others => '0');
      arsize    <= BEAT_SIZE;
      arburst   <= AXI_BURST_TYPE_INCR;
      arlock    <= '0';
      arcache   <= (others => '0');
      arprot    <= AXI_PROTECTION_NORMAL;
      arqos     <= (others => '0');
      arregion  <= (others => '0');
      arvalid   <= '0';
      rready    <= '0';
      rsp_valid <= '0';
      rsp_rdata <= (others => '0');
      rsp_resp  <= AXI_RESPONSE_OKAY;
    elsif (rising_edge(aclk)) then
      rsp_valid <= '0';

      case (state) is

        when STATE_IDLE =>

          if (req_valid = '1') then
            if (req_write = '1') then
              awid    <= req_id;
              awaddr  <= req_addr;
              awlen   <= (others => '0');
              awsize  <= BEAT_SIZE;
              awburst <= AXI_BURST_TYPE_INCR;
              awvalid <= '1';
              wdata   <= req_wdata;
              wstrb   <= req_strb;
              wlast   <= '1';
              state   <= STATE_AW;
            else
              arid    <= req_id;
              araddr  <= req_addr;
              arlen   <= (others => '0');
              arsize  <= BEAT_SIZE;
              arburst <= AXI_BURST_TYPE_INCR;
              arvalid <= '1';
              state   <= STATE_AR;
            end if;
          end if;

        when STATE_AW =>

          if (awready = '1') then
            awvalid <= '0';
            wvalid  <= '1';
            state   <= STATE_W;
          end if;

        when STATE_W =>

          if (wready = '1') then
            wvalid <= '0';
            wlast  <= '0';
            bready <= '1';
            state  <= STATE_B;
          end if;

        when STATE_B =>

          if (bvalid = '1') then
            bready    <= '0';
            rsp_valid <= '1';
            rsp_resp  <= bresp;
            state     <= STATE_IDLE;
          end if;

        when STATE_AR =>

          if (arready = '1') then
            arvalid <= '0';
            rready  <= '1';
            state   <= STATE_R;
          end if;

        when STATE_R =>

          if (rvalid = '1') then
            rready    <= '0';
            rsp_valid <= '1';
            rsp_rdata <= rdata;
            rsp_resp  <= rresp;
            state     <= STATE_IDLE;
          end if;

        when others =>

          state <= STATE_IDLE;

      end case;

    end if;

  end process p_issue_request;

end architecture rtl;
