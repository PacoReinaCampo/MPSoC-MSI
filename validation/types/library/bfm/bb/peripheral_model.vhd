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
--              MPSoC-MSI Verification                                        --
--              Types BFM Model Package & Reference                           --
--              BackBone Bus Interface                                        --
--                                                                            --
--------------------------------------------------------------------------------
-- Copyright (c) 2022-2025 by the author(s)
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

-- Define the BB reference interface and transaction vectors.
package peripheral_types_model_pkg is

  component peripheral_types_model is
    generic (
      -- Address window and storage configuration for the reference target.
      BASE_ADDR : std_logic_vector(14 downto 0) := BB_BASE_ADDR
    );
    port (
      -- BB clock, reset and transfer signals.
      mclk      : in    std_logic;
      puc_rst   : in    std_logic;
      req_valid : in    std_logic;
      req_write : in    std_logic;
      req_addr  : in    std_logic_vector(BB_ADDR_WIDTH - 1 downto 0);
      req_wdata : in    std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
      req_strb  : in    std_logic_vector(BB_WE_WIDTH - 1 downto 0);
      req_ready : out   std_logic;
      rsp_valid : out   std_logic;
      rsp_rdata : out   std_logic_vector(BB_DATA_WIDTH - 1 downto 0)
    );
  end component peripheral_types_model;

  -- Bundle one test transfer with its expected result.

  type bus_tx_t is record
    -- Direction, address, payload and expected response.
    is_write : boolean;
    addr     : std_logic_vector(BB_ADDR_WIDTH - 1 downto 0);
    strb     : std_logic_vector(BB_WE_WIDTH - 1 downto 0);
    wdata    : std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
    exp_data : std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
  end record;

  -- Keep the transactions in stimulus order.

  type bus_cases_t is array (natural range <>) of bus_tx_t;

  -- Apply the writes and readbacks in the specified order.
  constant BUS_TEST_VECTOR : bus_cases_t(0 to 9) := ((false, "00000011001000", "00", x"0000", x"0000"), (true,  "00000011001000", "11", x"1234", x"0000"), (true,  "00000011001001", "11", x"96A5", x"0000"), (false, "00000011001000", "00", x"0000", x"1234"), (false, "00000011001001", "00", x"0000", x"96A5"), (true,  "00000011001000", "01", x"00EF", x"0000"), (false, "00000011001000", "00", x"0000", x"12EF"), (true,  "00000011001001", "10", x"BE00", x"0000"), (false, "00000011001001", "00", x"0000", x"BEA5"), (false, "00000000010000", "00", x"0000", x"0000"));

end package peripheral_types_model_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.peripheral_bb_pkg.all;

-- Model the expected BB data and responses for the testbench.

entity peripheral_types_model is
  generic (
    -- Address window and storage configuration for the reference target.
    BASE_ADDR : std_logic_vector(14 downto 0) := BB_BASE_ADDR
  );
  port (
    -- BB clock, reset and transfer signals.
    mclk      : in    std_logic;
    puc_rst   : in    std_logic;
    req_valid : in    std_logic;
    req_write : in    std_logic;
    req_addr  : in    std_logic_vector(BB_ADDR_WIDTH - 1 downto 0);
    req_wdata : in    std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
    req_strb  : in    std_logic_vector(BB_WE_WIDTH - 1 downto 0);
    req_ready : out   std_logic;
    rsp_valid : out   std_logic;
    rsp_rdata : out   std_logic_vector(BB_DATA_WIDTH - 1 downto 0)
  );
end entity peripheral_types_model;

-- Track memory contents and derive the expected response to each access.

architecture behavioral of peripheral_types_model is

  -- Store the addressable words in the memory model.

  type mem_t is array (0 to 3) of std_logic_vector(BB_DATA_WIDTH - 1 downto 0);

  -- Reference storage and registered response signals.
  signal memory  : mem_t                                        := (others => (others => '0'));
  signal busy_q  : std_logic                                    := '0';
  signal wr_q    : std_logic                                    := '0';
  signal addr_q  : std_logic_vector(BB_ADDR_WIDTH - 1 downto 0) := (others => '0');
  signal wdata_q : std_logic_vector(BB_DATA_WIDTH - 1 downto 0) := (others => '0');
  signal strb_q  : std_logic_vector(BB_WE_WIDTH - 1 downto 0)   := (others => '0');
  signal valid_q : std_logic                                    := '0';
  signal rdata_q : std_logic_vector(BB_DATA_WIDTH - 1 downto 0) := (others => '0');

begin

  req_ready <= not busy_q;
  rsp_valid <= valid_q;
  rsp_rdata <= rdata_q;

  -- Model the memory access and response on rising mclk edges with asynchronous reset.
  p_reference_memory : process (mclk, puc_rst)

    -- Decoded word index and local memory access values.
    variable idx    : integer range 0 to 3;
    variable sel    : boolean;
    variable word_v : std_logic_vector(BB_DATA_WIDTH - 1 downto 0);

  begin

    if (puc_rst = '1') then
      memory  <= (others => (others => '0'));
      busy_q  <= '0';
      wr_q    <= '0';
      addr_q  <= (others => '0');
      wdata_q <= (others => '0');
      strb_q  <= (others => '0');
      valid_q <= '0';
      rdata_q <= (others => '0');
    elsif rising_edge(mclk) then
      valid_q <= '0';
      if busy_q = '0' then
        if req_valid = '1' then
          busy_q  <= '1';
          wr_q    <= req_write;
          addr_q  <= req_addr;
          wdata_q <= req_wdata;
          strb_q  <= req_strb;
        end if;
      else
        busy_q  <= '0';
        valid_q <= '1';
        sel     := (addr_q(BB_ADDR_WIDTH - 1 downto 2) = BASE_ADDR(14 downto 3));
        idx     := to_integer(unsigned(addr_q(1 downto 0)));
        if not sel then
          rdata_q <= (others => '0');
        elsif wr_q = '1' then
          word_v := memory(idx);
          if strb_q(0) = '1' then word_v( 7 downto 0) := wdata_q( 7 downto 0); end if;
          if strb_q(1) = '1' then word_v(15 downto 8) := wdata_q(15 downto 8); end if;
          memory(idx)                                 <= word_v;
          rdata_q                                     <= (others => '0');
        else
          rdata_q <= memory(idx);
        end if;
      end if;
    end if;

  end process p_reference_memory;

end architecture behavioral;
