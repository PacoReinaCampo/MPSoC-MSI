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
--              AMBA4 APB4 Bus Interface                                      --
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
  use work.peripheral_apb4_pkg.all;

-- Declare the APB4 test configuration for component instantiation.
package peripheral_types_design_pkg is

  component peripheral_types_design is
    port (
      -- APB4 clock, active-low reset and transfer signals.
      pclk      : in    std_logic;
      preset_n  : in    std_logic;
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
  use work.peripheral_apb4_pkg.all;

-- Connect the APB4 design to the testbench stimulus and response checks.

entity peripheral_types_design is
  port (
    -- APB4 clock, active-low reset and transfer signals.
    pclk      : in    std_logic;
    preset_n  : in    std_logic;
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

-- Wire the APB4 test configuration and return the design responses.

architecture rtl of peripheral_types_design is

  -- APB select and transfer control.
  signal psel        : std_logic;
  signal penable     : std_logic;
  signal paddr       : std_logic_vector(31 downto 0);
  signal pwdata      : std_logic_vector(31 downto 0);
  signal prdata_slv  : std_logic_vector(31 downto 0);
  signal prdata      : std_logic_vector(31 downto 0);
  signal pwrite      : std_logic;
  signal pstrb       : std_logic_vector(3 downto 0);
  signal pprot       : std_logic_vector(2 downto 0);
  signal pready_slv  : std_logic;
  signal pready      : std_logic;
  signal pslverr_slv : std_logic;
  signal pslverr     : std_logic;
  signal addr_oob    : std_logic;
  signal psel_slv    : std_logic;

begin

  addr_oob <= '1' when (paddr(31 downto 10) /= (21 downto 0 => '0')) else '0';
  psel_slv <= psel and (not addr_oob);
  pready   <= '1' when (addr_oob = '1') else pready_slv;
  pslverr  <= PRESP_SLVERR when (addr_oob = '1') else pslverr_slv;
  prdata   <= (others => '0') when (addr_oob = '1') else prdata_slv;

  -- Convert host requests to bus transfers.
  u_bfm_master : entity work.peripheral_bfm_master_apb4
    generic map (PLEN => 32,
      XLEN            => 32)
    port map (
      preset_n  => preset_n,
      pclk      => pclk,
      req_valid => req_valid,
      req_write => req_write,
      req_addr  => req_addr,
      req_wdata => req_wdata,
      req_strb  => req_strb,
      req_ready => req_ready,
      rsp_valid => rsp_valid,
      rsp_rdata => rsp_rdata,
      rsp_err   => rsp_err,
      psel      => psel,
      penable   => penable,
      paddr     => paddr,
      pwdata    => pwdata,
      prdata    => prdata,
      pwrite    => pwrite,
      pstrb     => pstrb,
      pprot     => pprot,
      pready    => pready,
      pslverr   => pslverr
    );

  -- Terminate the bus with the memory model.
  u_bfm_slave : entity work.peripheral_bfm_slave_apb4
    generic map (PLEN => 32,
      XLEN            => 32,
      MEM_DEPTH       => 256)
    port map (
      preset_n => preset_n,
      pclk     => pclk,
      psel     => psel_slv,
      penable  => penable,
      paddr    => paddr,
      pwdata   => pwdata,
      prdata   => prdata_slv,
      pwrite   => pwrite,
      pstrb    => pstrb,
      pprot    => pprot,
      pready   => pready_slv,
      pslverr  => pslverr_slv
    );

end architecture rtl;
