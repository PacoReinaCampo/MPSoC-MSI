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
--              Osvvm BFM Design Wrapper                                      --
--              WishBone B4 Bus Interface                                     --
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
  use work.peripheral_wb_pkg.all;

-- Declare the Wishbone test configuration for component instantiation.
package peripheral_osvvm_design_pkg is

  component peripheral_osvvm_design is
    port (
      -- Wishbone clock, reset and transfer signals.
      wb_clk_i  : in    std_logic;
      wb_rst_i  : in    std_logic;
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
  end component peripheral_osvvm_design;

end package peripheral_osvvm_design_pkg;

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;
  use work.vhdl_pkg.all;
  use work.peripheral_wb_pkg.all;

-- Connect the Wishbone design to the testbench stimulus and response checks.

entity peripheral_osvvm_design is
  port (
    -- Wishbone clock, reset and transfer signals.
    wb_clk_i  : in    std_logic;
    wb_rst_i  : in    std_logic;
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
end entity peripheral_osvvm_design;

-- Wire the Wishbone test configuration and return the design responses.

architecture rtl of peripheral_osvvm_design is

  -- Wishbone address, payload and transfer control.
  signal wb_adr     : std_logic_vector(31 downto 0);
  signal wb_dat_m2s : std_logic_vector(31 downto 0);
  signal wb_dat_s2m : std_logic_vector(31 downto 0);
  signal wb_dat_mst : std_logic_vector(31 downto 0);
  signal wb_sel     : std_logic_vector(3 downto 0);
  signal wb_we      : std_logic;
  signal wb_cyc     : std_logic;
  signal wb_stb     : std_logic;
  signal wb_cti     : std_logic_vector(2 downto 0);
  signal wb_bte     : std_logic_vector(1 downto 0);
  signal wb_ack_slv : std_logic;
  signal wb_err_slv : std_logic;
  signal wb_rty_slv : std_logic;
  signal wb_ack_mst : std_logic;
  signal wb_err_mst : std_logic;
  signal wb_cyc_slv : std_logic;
  signal wb_stb_slv : std_logic;
  signal addr_oob   : std_logic;
  signal oob_err_q  : std_logic := '0';

begin

  addr_oob   <= '1' when (wb_adr(31 downto 10) /= (21 downto 0 => '0')) else '0';
  wb_cyc_slv <= wb_cyc and (not addr_oob);
  wb_stb_slv <= wb_stb and (not addr_oob);
  wb_dat_mst <= (others => '0') when (addr_oob = '1') else wb_dat_s2m;
  wb_ack_mst <= wb_ack_slv and (not addr_oob);
  wb_err_mst <= oob_err_q or wb_err_slv;

  -- Track error responses for unmapped accesses on rising wb_clk_i edges with asynchronous reset.
  p_decode_error : process (wb_clk_i, wb_rst_i)
  begin

    if (wb_rst_i = '1') then
      oob_err_q <= '0';
    elsif rising_edge(wb_clk_i) then
      if (wb_cyc = '1' and wb_stb = '1' and addr_oob = '1' and oob_err_q = '0') then
        oob_err_q <= '1';
      else
        oob_err_q <= '0';
      end if;
    end if;

  end process p_decode_error;

  -- Convert host requests to bus transfers.
  u_bfm_master : entity work.peripheral_bfm_master_wb
    generic map (PLEN => 32,
      XLEN            => 32)
    port map (
      wb_rst_i  => wb_rst_i,
      wb_clk_i  => wb_clk_i,
      req_valid => req_valid,
      req_write => req_write,
      req_addr  => req_addr,
      req_wdata => req_wdata,
      req_sel   => req_strb,
      req_ready => req_ready,
      rsp_valid => rsp_valid,
      rsp_rdata => rsp_rdata,
      rsp_err   => rsp_err,
      wb_adr_o  => wb_adr,
      wb_dat_o  => wb_dat_m2s,
      wb_dat_i  => wb_dat_mst,
      wb_sel_o  => wb_sel,
      wb_we_o   => wb_we,
      wb_cyc_o  => wb_cyc,
      wb_stb_o  => wb_stb,
      wb_cti_o  => wb_cti,
      wb_bte_o  => wb_bte,
      wb_ack_i  => wb_ack_mst,
      wb_err_i  => wb_err_mst,
      wb_rty_i  => wb_rty_slv
    );

  -- Terminate the bus with the memory model.
  u_bfm_slave : entity work.peripheral_bfm_slave_wb
    generic map (PLEN => 32,
      XLEN            => 32,
      MEM_DEPTH       => 256)
    port map (
      wb_rst_i => wb_rst_i,
      wb_clk_i => wb_clk_i,
      wb_adr_i => wb_adr,
      wb_dat_i => wb_dat_m2s,
      wb_dat_o => wb_dat_s2m,
      wb_sel_i => wb_sel,
      wb_we_i  => wb_we,
      wb_cyc_i => wb_cyc_slv,
      wb_stb_i => wb_stb_slv,
      wb_cti_i => wb_cti,
      wb_bte_i => wb_bte,
      wb_ack_o => wb_ack_slv,
      wb_err_o => wb_err_slv,
      wb_rty_o => wb_rty_slv
    );

end architecture rtl;
