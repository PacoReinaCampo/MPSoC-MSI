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
--              Procedures BFM Model Package & Reference                      --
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

-- Define the BB reference interface and test support routines.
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

  -- Compare both BB readbacks with the expected word.

  procedure check_bb_word (
    -- Identify the transfer and supply the values used for checking.
    constant LABEL_S : in string;
    constant DUT_VAL : in std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
    constant REF_VAL : in std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
    constant EXP_VAL : in std_logic_vector(BB_DATA_WIDTH - 1 downto 0)
  );

end package peripheral_types_model_pkg;

-- Check the observed responses against the expected values.

package body peripheral_types_model_pkg is

  -- Compare both BB readbacks with the expected word.

  procedure check_bb_word (
    -- Identify the transfer and supply the values used for checking.
    constant LABEL_S : in string;
    constant DUT_VAL : in std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
    constant REF_VAL : in std_logic_vector(BB_DATA_WIDTH - 1 downto 0);
    constant EXP_VAL : in std_logic_vector(BB_DATA_WIDTH - 1 downto 0)
  ) is
  begin

    -- Verify the returned data against the expected value.
    a_dut_val_match : assert DUT_VAL = EXP_VAL
      report "BFM BB " & LABEL_S & " DUT mismatch"
      severity failure;
    -- Verify the returned data against the expected value.
    a_ref_val_match : assert REF_VAL = EXP_VAL
      report "BFM BB " & LABEL_S & " REF mismatch"
      severity failure;

  end procedure check_bb_word;

end package body peripheral_types_model_pkg;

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
