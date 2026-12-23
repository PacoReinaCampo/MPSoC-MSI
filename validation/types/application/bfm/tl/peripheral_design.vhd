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
--              Types BFM Design Wrapper                                      --
--              TileLink TL-UL Bus Interface                                  --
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
  use work.vhdl_pkg.all;
  use work.peripheral_tl_pkg.all;

-- Declare the TileLink test configuration for component instantiation.
package peripheral_types_design_pkg is

  component peripheral_types_design is
    port (
      -- TileLink clock, reset and transfer signals.
      clk       : in    std_logic;
      rst       : in    std_logic;
      req_valid : in    std_logic;
      req_write : in    std_logic;
      req_addr  : in    std_logic_vector(31 downto 0);
      req_wdata : in    std_logic_vector(31 downto 0);
      req_strb  : in    std_logic_vector(3 downto 0);
      req_ready : out   std_logic;
      rsp_valid : out   std_logic;
      rsp_rdata : out   std_logic_vector(31 downto 0);
      rsp_err   : out   std_logic
    );
  end component peripheral_types_design;

end package peripheral_types_design_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.vhdl_pkg.all;
  use work.peripheral_tl_pkg.all;

-- Connect the TileLink design to the testbench stimulus and response checks.

entity peripheral_types_design is
  port (
    -- TileLink clock, reset and transfer signals.
    clk       : in    std_logic;
    rst       : in    std_logic;
    req_valid : in    std_logic;
    req_write : in    std_logic;
    req_addr  : in    std_logic_vector(31 downto 0);
    req_wdata : in    std_logic_vector(31 downto 0);
    req_strb  : in    std_logic_vector(3 downto 0);
    req_ready : out   std_logic;
    rsp_valid : out   std_logic;
    rsp_rdata : out   std_logic_vector(31 downto 0);
    rsp_err   : out   std_logic
  );
end entity peripheral_types_design;

-- Wire the TileLink test configuration and return the design responses.

architecture rtl of peripheral_types_design is

  -- TileLink request and response channels.
  signal a_valid       : std_logic;
  signal a_ready_slv   : std_logic;
  signal a_ready       : std_logic;
  signal a_opcode      : std_logic_vector(2 downto 0);
  signal a_param       : std_logic_vector(2 downto 0);
  signal a_size        : std_logic_vector(2 downto 0);
  signal a_source      : std_logic_vector(7 downto 0);
  signal a_address     : std_logic_vector(31 downto 0);
  signal a_mask        : std_logic_vector(3 downto 0);
  signal a_data        : std_logic_vector(31 downto 0);
  signal a_corrupt     : std_logic;
  signal d_valid_slv   : std_logic;
  signal d_valid       : std_logic;
  signal d_ready       : std_logic;
  signal d_opcode_slv  : std_logic_vector(2 downto 0);
  signal d_opcode      : std_logic_vector(2 downto 0);
  signal d_param_slv   : std_logic_vector(1 downto 0);
  signal d_param       : std_logic_vector(1 downto 0);
  signal d_size_slv    : std_logic_vector(2 downto 0);
  signal d_size        : std_logic_vector(2 downto 0);
  signal d_source_slv  : std_logic_vector(7 downto 0);
  signal d_source      : std_logic_vector(7 downto 0);
  signal d_sink_slv    : std_logic_vector(0 downto 0);
  signal d_sink        : std_logic_vector(0 downto 0);
  signal d_denied_slv  : std_logic;
  signal d_denied      : std_logic;
  signal d_data_slv    : std_logic_vector(31 downto 0);
  signal d_data        : std_logic_vector(31 downto 0);
  signal d_corrupt_slv : std_logic;
  signal d_corrupt     : std_logic;

  -- Detect accesses outside the implemented address window.
  signal addr_oob     : std_logic;
  signal a_valid_slv  : std_logic;
  signal d_ready_slv  : std_logic;
  signal oob_valid_q  : std_logic                    := '0';
  signal oob_opcode_q : std_logic_vector(2 downto 0) := OPCODE_TL_D_ACCESSACK;
  signal oob_size_q   : std_logic_vector(2 downto 0) := (others => '0');
  signal oob_source_q : std_logic_vector(7 downto 0) := (others => '0');

begin

  addr_oob    <= '1' when (a_address(31 downto 10) /= (21 downto 0 => '0')) else '0';
  a_valid_slv <= a_valid and (not addr_oob);
  d_ready_slv <= d_ready and (not oob_valid_q);
  a_ready     <= (not oob_valid_q) when (addr_oob = '1') else a_ready_slv;
  d_valid     <= '1' when (oob_valid_q = '1') else d_valid_slv;
  d_opcode    <= oob_opcode_q when (oob_valid_q = '1') else d_opcode_slv;
  d_param     <= (others => '0') when (oob_valid_q = '1') else d_param_slv;
  d_size      <= oob_size_q when (oob_valid_q = '1') else d_size_slv;
  d_source    <= oob_source_q when (oob_valid_q = '1') else d_source_slv;
  d_sink      <= (others => '0') when (oob_valid_q = '1') else d_sink_slv;
  d_denied    <= '1' when (oob_valid_q = '1') else d_denied_slv;
  d_data      <= (others => '0') when (oob_valid_q = '1') else d_data_slv;
  d_corrupt   <= '0' when (oob_valid_q = '1') else d_corrupt_slv;

  -- Track error responses for unmapped accesses on rising clk edges with asynchronous reset.
  p_decode_error : process (clk, rst)
  begin

    if (rst = '1') then
      oob_valid_q  <= '0';
      oob_opcode_q <= OPCODE_TL_D_ACCESSACK;
      oob_size_q   <= (others => '0');
      oob_source_q <= (others => '0');
    elsif rising_edge(clk) then
      if (oob_valid_q = '1' and d_ready = '1') then
        oob_valid_q <= '0';
      end if;
      if (a_valid = '1' and addr_oob = '1' and oob_valid_q = '0') then
        oob_valid_q <= '1';
        if (a_opcode = OPCODE_TL_A_GET) then
          oob_opcode_q <= OPCODE_TL_D_ACCESSACKDATA;
        else
          oob_opcode_q <= OPCODE_TL_D_ACCESSACK;
        end if;
        oob_size_q   <= a_size;
        oob_source_q <= a_source;
      end if;
    end if;

  end process p_decode_error;

  -- Convert host requests to bus transfers.
  u_bfm_master : entity work.peripheral_bfm_master_tl
    generic map (PLEN => 32,
      XLEN            => 32,
      TL_SRCW         => 8,
      TL_SINKW        => 1,
      TL_SZW          => 3)
    port map (
      rst        => rst,
      clk        => clk,
      req_valid  => req_valid,
      req_write  => req_write,
      req_source => (others => '0'),
      req_addr   => req_addr,
      req_wdata  => req_wdata,
      req_mask   => req_strb,
      req_ready  => req_ready,
      rsp_valid  => rsp_valid,
      rsp_rdata  => rsp_rdata,
      rsp_err    => rsp_err,
      a_valid    => a_valid,
      a_ready    => a_ready,
      a_opcode   => a_opcode,
      a_param    => a_param,
      a_size     => a_size,
      a_source   => a_source,
      a_address  => a_address,
      a_mask     => a_mask,
      a_data     => a_data,
      a_corrupt  => a_corrupt,
      d_valid    => d_valid,
      d_ready    => d_ready,
      d_opcode   => d_opcode,
      d_param    => d_param,
      d_size     => d_size,
      d_source   => d_source,
      d_sink     => d_sink,
      d_denied   => d_denied,
      d_data     => d_data,
      d_corrupt  => d_corrupt
    );

  -- Terminate the bus with the memory model.
  u_bfm_slave : entity work.peripheral_bfm_slave_tl
    generic map (PLEN => 32,
      XLEN            => 32,
      TL_SRCW         => 8,
      TL_SINKW        => 1,
      TL_SZW          => 3,
      MEM_DEPTH       => 256)
    port map (
      rst       => rst,
      clk       => clk,
      a_valid   => a_valid_slv,
      a_ready   => a_ready_slv,
      a_opcode  => a_opcode,
      a_param   => a_param,
      a_size    => a_size,
      a_source  => a_source,
      a_address => a_address,
      a_mask    => a_mask,
      a_data    => a_data,
      a_corrupt => a_corrupt,
      d_valid   => d_valid_slv,
      d_ready   => d_ready_slv,
      d_opcode  => d_opcode_slv,
      d_param   => d_param_slv,
      d_size    => d_size_slv,
      d_source  => d_source_slv,
      d_sink    => d_sink_slv,
      d_denied  => d_denied_slv,
      d_data    => d_data_slv,
      d_corrupt => d_corrupt_slv
    );

end architecture rtl;
