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

entity peripheral_bfm_master_axi4 is
  generic (
    PLEN     : integer := 64;
    XLEN     : integer := 64;
    ID_WIDTH : integer := 4
    );
  port (
    -- Global Signals
    ARESETn : in std_logic;
    ACLK    : in std_logic;

    -- Host Command Interface
    req_valid : in  std_logic;
    req_write : in  std_logic;
    req_id    : in  std_logic_vector(ID_WIDTH-1 downto 0);
    req_addr  : in  std_logic_vector(PLEN-1 downto 0);
    req_wdata : in  std_logic_vector(XLEN-1 downto 0);
    req_strb  : in  std_logic_vector(XLEN/8-1 downto 0);
    req_ready : out std_logic;
    rsp_valid : out std_logic;
    rsp_rdata : out std_logic_vector(XLEN-1 downto 0);
    rsp_resp  : out std_logic_vector(1 downto 0);

    -- Write Address Channel
    AWID     : out std_logic_vector(ID_WIDTH-1 downto 0);
    AWADDR   : out std_logic_vector(PLEN-1 downto 0);
    AWLEN    : out std_logic_vector(7 downto 0);
    AWSIZE   : out std_logic_vector(2 downto 0);
    AWBURST  : out std_logic_vector(1 downto 0);
    AWLOCK   : out std_logic;
    AWCACHE  : out std_logic_vector(3 downto 0);
    AWPROT   : out std_logic_vector(2 downto 0);
    AWQOS    : out std_logic_vector(3 downto 0);
    AWREGION : out std_logic_vector(3 downto 0);
    AWVALID  : out std_logic;
    AWREADY  : in  std_logic;

    -- Write Data Channel
    WDATA  : out std_logic_vector(XLEN-1 downto 0);
    WSTRB  : out std_logic_vector(XLEN/8-1 downto 0);
    WLAST  : out std_logic;
    WVALID : out std_logic;
    WREADY : in  std_logic;

    -- Write Response Channel
    BID    : in  std_logic_vector(ID_WIDTH-1 downto 0);
    BRESP  : in  std_logic_vector(1 downto 0);
    BVALID : in  std_logic;
    BREADY : out std_logic;

    -- Read Address Channel
    ARID     : out std_logic_vector(ID_WIDTH-1 downto 0);
    ARADDR   : out std_logic_vector(PLEN-1 downto 0);
    ARLEN    : out std_logic_vector(7 downto 0);
    ARSIZE   : out std_logic_vector(2 downto 0);
    ARBURST  : out std_logic_vector(1 downto 0);
    ARLOCK   : out std_logic;
    ARCACHE  : out std_logic_vector(3 downto 0);
    ARPROT   : out std_logic_vector(2 downto 0);
    ARQOS    : out std_logic_vector(3 downto 0);
    ARREGION : out std_logic_vector(3 downto 0);
    ARVALID  : out std_logic;
    ARREADY  : in  std_logic;

    -- Read Data Channel
    RID    : in  std_logic_vector(ID_WIDTH-1 downto 0);
    RDATA  : in  std_logic_vector(XLEN-1 downto 0);
    RRESP  : in  std_logic_vector(1 downto 0);
    RLAST  : in  std_logic;
    RVALID : in  std_logic;
    RREADY : out std_logic
    );
end peripheral_bfm_master_axi4;

architecture rtl of peripheral_bfm_master_axi4 is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  constant BEAT_SIZE : std_logic_vector(2 downto 0) := std_logic_vector(to_unsigned(sel_bits(XLEN / 8), 3));

  constant ST_IDLE : std_logic_vector(2 downto 0) := "000";
  constant ST_AW   : std_logic_vector(2 downto 0) := "001";
  constant ST_W    : std_logic_vector(2 downto 0) := "010";
  constant ST_B    : std_logic_vector(2 downto 0) := "011";
  constant ST_AR   : std_logic_vector(2 downto 0) := "100";
  constant ST_R    : std_logic_vector(2 downto 0) := "101";

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------

  signal state : std_logic_vector(2 downto 0);

begin
  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  req_ready <= '1' when state = ST_IDLE else '0';

  processing_0 : process (ACLK, ARESETn)
  begin
    if (ARESETn = '0') then
      state     <= ST_IDLE;
      AWID      <= (others => '0');
      AWADDR    <= (others => '0');
      AWLEN     <= (others => '0');
      AWSIZE    <= BEAT_SIZE;
      AWBURST   <= AXI_BURST_TYPE_INCR;
      AWLOCK    <= '0';
      AWCACHE   <= (others => '0');
      AWPROT    <= AXI_PROTECTION_NORMAL;
      AWQOS     <= (others => '0');
      AWREGION  <= (others => '0');
      AWVALID   <= '0';
      WDATA     <= (others => '0');
      WSTRB     <= (others => '0');
      WLAST     <= '0';
      WVALID    <= '0';
      BREADY    <= '0';
      ARID      <= (others => '0');
      ARADDR    <= (others => '0');
      ARLEN     <= (others => '0');
      ARSIZE    <= BEAT_SIZE;
      ARBURST   <= AXI_BURST_TYPE_INCR;
      ARLOCK    <= '0';
      ARCACHE   <= (others => '0');
      ARPROT    <= AXI_PROTECTION_NORMAL;
      ARQOS     <= (others => '0');
      ARREGION  <= (others => '0');
      ARVALID   <= '0';
      RREADY    <= '0';
      rsp_valid <= '0';
      rsp_rdata <= (others => '0');
      rsp_resp  <= AXI_RESPONSE_OKAY;
    elsif (rising_edge(ACLK)) then
      rsp_valid <= '0';

      case (state) is
        when ST_IDLE =>
          if (req_valid = '1') then
            if (req_write = '1') then
              AWID    <= req_id;
              AWADDR  <= req_addr;
              AWLEN   <= (others => '0');
              AWSIZE  <= BEAT_SIZE;
              AWBURST <= AXI_BURST_TYPE_INCR;
              AWVALID <= '1';
              WDATA   <= req_wdata;
              WSTRB   <= req_strb;
              WLAST   <= '1';
              state   <= ST_AW;
            else
              ARID    <= req_id;
              ARADDR  <= req_addr;
              ARLEN   <= (others => '0');
              ARSIZE  <= BEAT_SIZE;
              ARBURST <= AXI_BURST_TYPE_INCR;
              ARVALID <= '1';
              state   <= ST_AR;
            end if;
          end if;

        when ST_AW =>
          if (AWREADY = '1') then
            AWVALID <= '0';
            WVALID  <= '1';
            state   <= ST_W;
          end if;

        when ST_W =>
          if (WREADY = '1') then
            WVALID <= '0';
            WLAST  <= '0';
            BREADY <= '1';
            state  <= ST_B;
          end if;

        when ST_B =>
          if (BVALID = '1') then
            BREADY    <= '0';
            rsp_valid <= '1';
            rsp_resp  <= BRESP;
            state     <= ST_IDLE;
          end if;

        when ST_AR =>
          if (ARREADY = '1') then
            ARVALID <= '0';
            RREADY  <= '1';
            state   <= ST_R;
          end if;

        when ST_R =>
          if (RVALID = '1') then
            RREADY    <= '0';
            rsp_valid <= '1';
            rsp_rdata <= RDATA;
            rsp_resp  <= RRESP;
            state     <= ST_IDLE;
          end if;

        when others =>
          state <= ST_IDLE;
      end case;
    end if;
  end process;

end rtl;
