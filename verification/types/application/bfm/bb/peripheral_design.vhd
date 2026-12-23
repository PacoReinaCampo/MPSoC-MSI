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

-- Declare the BB test configuration for component instantiation.
package peripheral_types_design_pkg is

  component peripheral_types_design is
    generic (
      -- Address and data widths for the attached bus interfaces.
      PLEN      : integer := BB_ADDR_WIDTH;
      XLEN      : integer := BB_DATA_WIDTH;
      MEM_DEPTH : integer := 4;
      BASE_ADDR : std_logic_vector(14 downto 0) := BB_BASE_ADDR
    );
    port (
      -- BB clock, reset and transfer signals.
      mclk      : in    std_logic;
      puc_rst   : in    std_logic;
      req_valid : in    std_logic;
      req_write : in    std_logic;
      req_addr  : in    std_logic_vector(PLEN - 1 downto 0);
      req_wdata : in    std_logic_vector(XLEN - 1 downto 0);
      req_strb  : in    std_logic_vector(XLEN / 8 - 1 downto 0);
      req_ready : out   std_logic;
      rsp_valid : out   std_logic;
      rsp_rdata : out   std_logic_vector(XLEN - 1 downto 0)
    );
  end component peripheral_types_design;

end package peripheral_types_design_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.peripheral_bb_pkg.all;

-- Connect the BB design to the testbench stimulus and response checks.

entity peripheral_types_design is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN      : integer                       := BB_ADDR_WIDTH;
    XLEN      : integer                       := BB_DATA_WIDTH;
    MEM_DEPTH : integer                       := 4;
    BASE_ADDR : std_logic_vector(14 downto 0) := BB_BASE_ADDR
  );
  port (
    -- BB clock, reset and transfer signals.
    mclk      : in    std_logic;
    puc_rst   : in    std_logic;
    req_valid : in    std_logic;
    req_write : in    std_logic;
    req_addr  : in    std_logic_vector(PLEN - 1 downto 0);
    req_wdata : in    std_logic_vector(XLEN - 1 downto 0);
    req_strb  : in    std_logic_vector(XLEN / 8 - 1 downto 0);
    req_ready : out   std_logic;
    rsp_valid : out   std_logic;
    rsp_rdata : out   std_logic_vector(XLEN - 1 downto 0)
  );
end entity peripheral_types_design;

-- Wire the BB test configuration and return the design responses.

architecture rtl of peripheral_types_design is

  -- Peripheral address, data and enable signals.
  signal per_addr : std_logic_vector(PLEN - 1 downto 0);
  signal per_en   : std_logic;
  signal per_we   : std_logic_vector(XLEN / 8 - 1 downto 0);
  signal per_din  : std_logic_vector(XLEN - 1 downto 0);
  signal per_dout : std_logic_vector(XLEN - 1 downto 0);
  signal reg_sel  : std_logic;

begin

  -- BackBone Bus address decode: 4 x 16-bit registers at BASE_ADDR..BASE_ADDR+6
  reg_sel <= per_en when (per_addr(PLEN - 1 downto 2) = BASE_ADDR(14 downto 3)) else '0';

  -- Convert host requests to bus transfers.
  u_bfm_master : entity work.peripheral_bfm_master_bb
    generic map (PLEN => PLEN,
      XLEN            => XLEN)
    port map (
      puc_rst   => puc_rst,
      mclk      => mclk,
      req_valid => req_valid,
      req_write => req_write,
      req_addr  => req_addr,
      req_wdata => req_wdata,
      req_strb  => req_strb,
      req_ready => req_ready,
      rsp_valid => rsp_valid,
      rsp_rdata => rsp_rdata,
      per_addr  => per_addr,
      per_en    => per_en,
      per_we    => per_we,
      per_din   => per_din,
      per_dout  => per_dout
    );

  -- Terminate the bus with the memory model.
  u_bfm_slave : entity work.peripheral_bfm_slave_bb
    generic map (PLEN => PLEN,
      XLEN            => XLEN,
      MEM_DEPTH       => MEM_DEPTH)
    port map (
      puc_rst  => puc_rst,
      mclk     => mclk,
      per_addr => per_addr,
      per_en   => reg_sel,
      per_we   => per_we,
      per_din  => per_din,
      per_dout => per_dout
    );

end architecture rtl;
