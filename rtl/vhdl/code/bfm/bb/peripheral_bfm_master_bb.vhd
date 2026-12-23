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
--              BackBone Bus Interface                                        --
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
  use work.peripheral_bb_pkg.all;

-- Translate host commands into BB transfers and return responses.

entity peripheral_bfm_master_bb is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN : integer := 14;
    XLEN : integer := 16
  );
  port (
    -- Global Signals
    puc_rst : in    std_logic;
    mclk    : in    std_logic;

    -- Host Command Interface
    req_valid : in    std_logic;
    req_write : in    std_logic;
    req_addr  : in    std_logic_vector(PLEN - 1 downto 0);
    req_wdata : in    std_logic_vector(XLEN - 1 downto 0);
    req_strb  : in    std_logic_vector(XLEN / 8 - 1 downto 0);
    req_ready : out   std_logic;
    rsp_valid : out   std_logic;
    rsp_rdata : out   std_logic_vector(XLEN - 1 downto 0);

    -- BackBone Bus Initiator Interface
    per_addr : out   std_logic_vector(PLEN - 1 downto 0);
    per_en   : out   std_logic;
    per_we   : out   std_logic_vector(XLEN / 8 - 1 downto 0);
    per_din  : out   std_logic_vector(XLEN - 1 downto 0);
    per_dout : in    std_logic_vector(XLEN - 1 downto 0)
  );
end entity peripheral_bfm_master_bb;

-- Sequence the bus handshake and capture each completed transfer.

architecture rtl of peripheral_bfm_master_bb is

  ------------------------------------------------------------------------------
  -- Internal signals
  ------------------------------------------------------------------------------

  -- Remember the outstanding access until completion.
  signal busy_q : std_logic;

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  req_ready <= not busy_q;

  -- Sequence host requests and bus responses on rising mclk edges with asynchronous reset.
  p_issue_request : process (mclk, puc_rst)
  begin

    if (puc_rst = '1') then
      busy_q    <= '0';
      per_en    <= '0';
      per_addr  <= (others => '0');
      per_we    <= (others => '0');
      per_din   <= (others => '0');
      rsp_valid <= '0';
      rsp_rdata <= (others => '0');
    elsif (rising_edge(mclk)) then
      rsp_valid <= '0';

      if (busy_q = '0') then
        if (req_valid = '1') then
          busy_q   <= '1';
          per_en   <= '1';
          per_addr <= req_addr;
          if (req_write = '1') then
            per_we <= req_strb;
          else
            per_we <= (others => '0');
          end if;
          per_din <= req_wdata;
        end if;
      else
        busy_q    <= '0';
        per_en    <= '0';
        per_we    <= (others => '0');
        rsp_valid <= '1';
        rsp_rdata <= per_dout;
      end if;
    end if;

  end process p_issue_request;

end architecture rtl;
