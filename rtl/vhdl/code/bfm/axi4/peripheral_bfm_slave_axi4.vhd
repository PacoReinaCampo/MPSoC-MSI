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

-- Service AXI4 transactions against a local memory.

entity peripheral_bfm_slave_axi4 is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN      : integer := 64;
    XLEN      : integer := 64;
    ID_WIDTH  : integer := 4;
    MEM_DEPTH : integer := 256
  );
  port (
    -- Global Signals
    areset_n : in    std_logic;
    aclk     : in    std_logic;

    -- Write Address Channel
    awid     : in    std_logic_vector(ID_WIDTH - 1 downto 0);
    awaddr   : in    std_logic_vector(PLEN - 1 downto 0);
    awlen    : in    std_logic_vector(7 downto 0);
    awsize   : in    std_logic_vector(2 downto 0);
    awburst  : in    std_logic_vector(1 downto 0);
    awlock   : in    std_logic;
    awcache  : in    std_logic_vector(3 downto 0);
    awprot   : in    std_logic_vector(2 downto 0);
    awqos    : in    std_logic_vector(3 downto 0);
    awregion : in    std_logic_vector(3 downto 0);
    awvalid  : in    std_logic;
    awready  : out   std_logic;

    -- Write Data Channel
    wdata  : in    std_logic_vector(XLEN - 1 downto 0);
    wstrb  : in    std_logic_vector(XLEN / 8 - 1 downto 0);
    wlast  : in    std_logic;
    wvalid : in    std_logic;
    wready : out   std_logic;

    -- Write Response Channel
    bid    : out   std_logic_vector(ID_WIDTH - 1 downto 0);
    bresp  : out   std_logic_vector(1 downto 0);
    bvalid : out   std_logic;
    bready : in    std_logic;

    -- Read Address Channel
    arid     : in    std_logic_vector(ID_WIDTH - 1 downto 0);
    araddr   : in    std_logic_vector(PLEN - 1 downto 0);
    arlen    : in    std_logic_vector(7 downto 0);
    arsize   : in    std_logic_vector(2 downto 0);
    arburst  : in    std_logic_vector(1 downto 0);
    arlock   : in    std_logic;
    arcache  : in    std_logic_vector(3 downto 0);
    arprot   : in    std_logic_vector(2 downto 0);
    arqos    : in    std_logic_vector(3 downto 0);
    arregion : in    std_logic_vector(3 downto 0);
    arvalid  : in    std_logic;
    arready  : out   std_logic;

    -- Read Data Channel
    rid    : out   std_logic_vector(ID_WIDTH - 1 downto 0);
    rdata  : out   std_logic_vector(XLEN - 1 downto 0);
    rresp  : out   std_logic_vector(1 downto 0);
    rlast  : out   std_logic;
    rvalid : out   std_logic;
    rready : in    std_logic
  );
end entity peripheral_bfm_slave_axi4;

-- Implement the target address decode, memory access and bus response.

architecture rtl of peripheral_bfm_slave_axi4 is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  -- Derive the memory geometry from the bus width.
  constant BYTES_PER_WORD : integer := XLEN / 8;
  constant WORD_SHIFT     : integer := sel_bits(BYTES_PER_WORD);
  constant IDX_BITS       : integer := sel_bits(MEM_DEPTH);

  -- Transfer state encodings for the controller.
  constant STATE_W_IDLE : std_logic_vector(1 downto 0) := "00";
  constant STATE_W_DATA : std_logic_vector(1 downto 0) := "01";
  constant STATE_W_RESP : std_logic_vector(1 downto 0) := "10";

  -- Transfer state encodings for the controller.
  constant STATE_R_IDLE : std_logic := '0';
  constant STATE_R_DATA : std_logic := '1';

  ------------------------------------------------------------------------------
  -- Internal signals
  ------------------------------------------------------------------------------

  -- Local memory and bus response state.
  signal mem     : std_logic_matrix_t(0 to MEM_DEPTH - 1)(XLEN - 1 downto 0) := (others => (others => '0'));
  signal w_state : std_logic_vector(1 downto 0);
  signal w_idx_q : std_logic_vector(IDX_BITS - 1 downto 0);
  signal w_id_q  : std_logic_vector(ID_WIDTH - 1 downto 0);

  -- Read channel state and saved request fields.
  signal r_state : std_logic;
  signal r_idx_q : std_logic_vector(IDX_BITS - 1 downto 0);
  signal r_id_q  : std_logic_vector(ID_WIDTH - 1 downto 0);
  signal r_len_q : std_logic_vector(7 downto 0);

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  awready <= '1' when w_state = STATE_W_IDLE else '0';
  wready  <= '1' when w_state = STATE_W_DATA else '0';
  bvalid  <= '1' when w_state = STATE_W_RESP else '0';
  bid     <= w_id_q;
  bresp   <= AXI_RESPONSE_OKAY;

  arready <= '1' when r_state = STATE_R_IDLE else '0';
  rvalid  <= '1' when r_state = STATE_R_DATA else '0';
  rid     <= r_id_q;
  rdata   <= mem(to_integer(unsigned(r_idx_q)));
  rresp   <= AXI_RESPONSE_OKAY;
  rlast   <= '1' when unsigned(r_len_q) = 0 else '0';

  -- Service transfers to the local memory on rising aclk edges with asynchronous reset.
  p_service_request : process (aclk, areset_n)
  begin

    if (areset_n = '0') then
      w_state <= STATE_W_IDLE;
      w_idx_q <= (others => '0');
      w_id_q  <= (others => '0');
      r_state <= STATE_R_IDLE;
      r_idx_q <= (others => '0');
      r_id_q  <= (others => '0');
      r_len_q <= (others => '0');
    elsif (rising_edge(aclk)) then

      case (w_state) is

        when STATE_W_IDLE =>

          if (awvalid = '1') then
            w_idx_q <= awaddr(WORD_SHIFT + IDX_BITS - 1 downto WORD_SHIFT);
            w_id_q  <= awid;
            w_state <= STATE_W_DATA;
          end if;

        when STATE_W_DATA =>

          if (wvalid = '1') then

            for b in 0 to BYTES_PER_WORD - 1 loop

              if (wstrb(b) = '1') then
                mem(to_integer(unsigned(w_idx_q)))((b + 1) * 8 - 1 downto b * 8) <= wdata((b + 1) * 8 - 1 downto b * 8);
              end if;

            end loop;

            w_idx_q <= std_logic_vector(unsigned(w_idx_q) + 1);
            if (wlast = '1') then
              w_state <= STATE_W_RESP;
            end if;
          end if;

        when STATE_W_RESP =>

          if (bready = '1') then
            w_state <= STATE_W_IDLE;
          end if;

        when others =>

          w_state <= STATE_W_IDLE;

      end case;

      case (r_state) is

        when STATE_R_IDLE =>

          if (arvalid = '1') then
            r_idx_q <= araddr(WORD_SHIFT + IDX_BITS - 1 downto WORD_SHIFT);
            r_id_q  <= arid;
            r_len_q <= arlen;
            r_state <= STATE_R_DATA;
          end if;

        when STATE_R_DATA =>

          if (rready = '1') then
            if (unsigned(r_len_q) = 0) then
              r_state <= STATE_R_IDLE;
            else
              r_idx_q <= std_logic_vector(unsigned(r_idx_q) + 1);
              r_len_q <= std_logic_vector(unsigned(r_len_q) - 1);
            end if;
          end if;

        when others =>

          r_state <= STATE_R_IDLE;

      end case;

    end if;

  end process p_service_request;

end architecture rtl;
