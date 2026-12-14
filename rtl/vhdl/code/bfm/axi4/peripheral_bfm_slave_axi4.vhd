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
--              Bus Functional Model Slave                                    --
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

entity peripheral_bfm_slave_axi4 is
  generic (
    PLEN      : integer := 64;
    XLEN      : integer := 64;
    ID_WIDTH  : integer := 4;
    MEM_DEPTH : integer := 256
    );
  port (
    -- Global Signals
    ARESETn : in std_logic;
    ACLK    : in std_logic;

    -- Write Address Channel
    AWID     : in  std_logic_vector(ID_WIDTH-1 downto 0);
    AWADDR   : in  std_logic_vector(PLEN-1 downto 0);
    AWLEN    : in  std_logic_vector(7 downto 0);
    AWSIZE   : in  std_logic_vector(2 downto 0);
    AWBURST  : in  std_logic_vector(1 downto 0);
    AWLOCK   : in  std_logic;
    AWCACHE  : in  std_logic_vector(3 downto 0);
    AWPROT   : in  std_logic_vector(2 downto 0);
    AWQOS    : in  std_logic_vector(3 downto 0);
    AWREGION : in  std_logic_vector(3 downto 0);
    AWVALID  : in  std_logic;
    AWREADY  : out std_logic;

    -- Write Data Channel
    WDATA  : in  std_logic_vector(XLEN-1 downto 0);
    WSTRB  : in  std_logic_vector(XLEN/8-1 downto 0);
    WLAST  : in  std_logic;
    WVALID : in  std_logic;
    WREADY : out std_logic;

    -- Write Response Channel
    BID    : out std_logic_vector(ID_WIDTH-1 downto 0);
    BRESP  : out std_logic_vector(1 downto 0);
    BVALID : out std_logic;
    BREADY : in  std_logic;

    -- Read Address Channel
    ARID     : in  std_logic_vector(ID_WIDTH-1 downto 0);
    ARADDR   : in  std_logic_vector(PLEN-1 downto 0);
    ARLEN    : in  std_logic_vector(7 downto 0);
    ARSIZE   : in  std_logic_vector(2 downto 0);
    ARBURST  : in  std_logic_vector(1 downto 0);
    ARLOCK   : in  std_logic;
    ARCACHE  : in  std_logic_vector(3 downto 0);
    ARPROT   : in  std_logic_vector(2 downto 0);
    ARQOS    : in  std_logic_vector(3 downto 0);
    ARREGION : in  std_logic_vector(3 downto 0);
    ARVALID  : in  std_logic;
    ARREADY  : out std_logic;

    -- Read Data Channel
    RID    : out std_logic_vector(ID_WIDTH-1 downto 0);
    RDATA  : out std_logic_vector(XLEN-1 downto 0);
    RRESP  : out std_logic_vector(1 downto 0);
    RLAST  : out std_logic;
    RVALID : out std_logic;
    RREADY : in  std_logic
    );
end peripheral_bfm_slave_axi4;

architecture rtl of peripheral_bfm_slave_axi4 is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  constant BYTES_PER_WORD : integer := XLEN / 8;
  constant WORD_SHIFT     : integer := sel_bits(BYTES_PER_WORD);
  constant IDX_BITS       : integer := sel_bits(MEM_DEPTH);

  constant W_IDLE : std_logic_vector(1 downto 0) := "00";
  constant W_DATA : std_logic_vector(1 downto 0) := "01";
  constant W_RESP : std_logic_vector(1 downto 0) := "10";

  constant R_IDLE : std_logic := '0';
  constant R_DATA : std_logic := '1';

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------

  signal mem     : std_logic_matrix(0 to MEM_DEPTH-1)(XLEN-1 downto 0) := (others => (others => '0'));
  signal w_state : std_logic_vector(1 downto 0);
  signal w_idx_q : std_logic_vector(IDX_BITS-1 downto 0);
  signal w_id_q  : std_logic_vector(ID_WIDTH-1 downto 0);

  signal r_state : std_logic;
  signal r_idx_q : std_logic_vector(IDX_BITS-1 downto 0);
  signal r_id_q  : std_logic_vector(ID_WIDTH-1 downto 0);
  signal r_len_q : std_logic_vector(7 downto 0);

begin
  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  AWREADY <= '1' when w_state = W_IDLE else '0';
  WREADY  <= '1' when w_state = W_DATA else '0';
  BVALID  <= '1' when w_state = W_RESP else '0';
  BID     <= w_id_q;
  BRESP   <= AXI_RESPONSE_OKAY;

  ARREADY <= '1' when r_state = R_IDLE else '0';
  RVALID  <= '1' when r_state = R_DATA else '0';
  RID     <= r_id_q;
  RDATA   <= mem(to_integer(unsigned(r_idx_q)));
  RRESP   <= AXI_RESPONSE_OKAY;
  RLAST   <= '1' when unsigned(r_len_q) = 0 else '0';

  processing_0 : process (ACLK, ARESETn)
  begin
    if (ARESETn = '0') then
      w_state <= W_IDLE;
      w_idx_q <= (others => '0');
      w_id_q  <= (others => '0');
      r_state <= R_IDLE;
      r_idx_q <= (others => '0');
      r_id_q  <= (others => '0');
      r_len_q <= (others => '0');
    elsif (rising_edge(ACLK)) then
      case (w_state) is
        when W_IDLE =>
          if (AWVALID = '1') then
            w_idx_q <= AWADDR(WORD_SHIFT+IDX_BITS-1 downto WORD_SHIFT);
            w_id_q  <= AWID;
            w_state <= W_DATA;
          end if;

        when W_DATA =>
          if (WVALID = '1') then
            for b in 0 to BYTES_PER_WORD - 1 loop
              if (WSTRB(b) = '1') then
                mem(to_integer(unsigned(w_idx_q)))((b+1)*8-1 downto b*8) <= WDATA((b+1)*8-1 downto b*8);
              end if;
            end loop;
            w_idx_q <= std_logic_vector(unsigned(w_idx_q) + 1);
            if (WLAST = '1') then
              w_state <= W_RESP;
            end if;
          end if;

        when W_RESP =>
          if (BREADY = '1') then
            w_state <= W_IDLE;
          end if;

        when others =>
          w_state <= W_IDLE;
      end case;

      case (r_state) is
        when R_IDLE =>
          if (ARVALID = '1') then
            r_idx_q <= ARADDR(WORD_SHIFT+IDX_BITS-1 downto WORD_SHIFT);
            r_id_q  <= ARID;
            r_len_q <= ARLEN;
            r_state <= R_DATA;
          end if;

        when R_DATA =>
          if (RREADY = '1') then
            if (unsigned(r_len_q) = 0) then
              r_state <= R_IDLE;
            else
              r_idx_q <= std_logic_vector(unsigned(r_idx_q) + 1);
              r_len_q <= std_logic_vector(unsigned(r_len_q) - 1);
            end if;
          end if;

        when others =>
          r_state <= R_IDLE;
      end case;
    end if;
  end process;

end rtl;
