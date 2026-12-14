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
--              AMBA4 AXI4 Bus Interface                                      --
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
use work.peripheral_axi4_pkg.all;

package peripheral_types_design_pkg is
  component peripheral_types_design is
    port (
    ACLK     : in  std_logic;
    ARESETn     : in  std_logic;
    req_valid : in  std_logic;
    req_write : in  std_logic;
    req_addr  : in  std_logic_vector(31 downto 0);
    req_wdata : in  std_logic_vector(31 downto 0);
    req_strb  : in  std_logic_vector(3 downto 0);
    req_ready : out std_logic;
    rsp_valid : out std_logic;
    rsp_rdata : out std_logic_vector(31 downto 0);
    rsp_err   : out std_logic
    );
  end component peripheral_types_design;
end package peripheral_types_design_pkg;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.vhdl_pkg.all;
use work.peripheral_axi4_pkg.all;

entity peripheral_types_design is
  port (
    ACLK     : in  std_logic;
    ARESETn     : in  std_logic;
    req_valid : in  std_logic;
    req_write : in  std_logic;
    req_addr  : in  std_logic_vector(31 downto 0);
    req_wdata : in  std_logic_vector(31 downto 0);
    req_strb  : in  std_logic_vector(3 downto 0);
    req_ready : out std_logic;
    rsp_valid : out std_logic;
    rsp_rdata : out std_logic_vector(31 downto 0);
    rsp_err   : out std_logic
  );
end entity peripheral_types_design;

architecture rtl of peripheral_types_design is
  signal AWID        : std_logic_vector(3 downto 0);
  signal AWADDR      : std_logic_vector(31 downto 0);
  signal AWLEN       : std_logic_vector(7 downto 0);
  signal AWSIZE      : std_logic_vector(2 downto 0);
  signal AWBURST     : std_logic_vector(1 downto 0);
  signal AWLOCK      : std_logic;
  signal AWCACHE     : std_logic_vector(3 downto 0);
  signal AWPROT      : std_logic_vector(2 downto 0);
  signal AWQOS       : std_logic_vector(3 downto 0);
  signal AWREGION    : std_logic_vector(3 downto 0);
  signal AWVALID     : std_logic;
  signal AWREADY_slv : std_logic;
  signal AWREADY     : std_logic;
  signal WDATA       : std_logic_vector(31 downto 0);
  signal WSTRB       : std_logic_vector(3 downto 0);
  signal WLAST       : std_logic;
  signal WVALID      : std_logic;
  signal WREADY_slv  : std_logic;
  signal WREADY      : std_logic;
  signal BID_slv     : std_logic_vector(3 downto 0);
  signal BRESP_slv   : std_logic_vector(1 downto 0);
  signal BVALID_slv  : std_logic;
  signal BID         : std_logic_vector(3 downto 0);
  signal BRESP       : std_logic_vector(1 downto 0);
  signal BVALID      : std_logic;
  signal BREADY      : std_logic;
  signal ARID        : std_logic_vector(3 downto 0);
  signal ARADDR      : std_logic_vector(31 downto 0);
  signal ARLEN       : std_logic_vector(7 downto 0);
  signal ARSIZE      : std_logic_vector(2 downto 0);
  signal ARBURST     : std_logic_vector(1 downto 0);
  signal ARLOCK      : std_logic;
  signal ARCACHE     : std_logic_vector(3 downto 0);
  signal ARPROT      : std_logic_vector(2 downto 0);
  signal ARQOS       : std_logic_vector(3 downto 0);
  signal ARREGION    : std_logic_vector(3 downto 0);
  signal ARVALID     : std_logic;
  signal ARREADY_slv : std_logic;
  signal ARREADY     : std_logic;
  signal RID_slv     : std_logic_vector(3 downto 0);
  signal RDATA_slv   : std_logic_vector(31 downto 0);
  signal RRESP_slv   : std_logic_vector(1 downto 0);
  signal RLAST_slv   : std_logic;
  signal RVALID_slv  : std_logic;
  signal RID         : std_logic_vector(3 downto 0);
  signal RDATA       : std_logic_vector(31 downto 0);
  signal RRESP       : std_logic_vector(1 downto 0);
  signal RLAST       : std_logic;
  signal RVALID      : std_logic;
  signal RREADY      : std_logic;

  signal rsp_resp    : std_logic_vector(1 downto 0);
  signal aw_oob      : std_logic;
  signal ar_oob      : std_logic;
  signal w_oob_state : std_logic_vector(1 downto 0) := "00";
  signal w_oob_id    : std_logic_vector(3 downto 0) := (others => '0');
  signal r_oob_valid : std_logic := '0';
  signal r_oob_id    : std_logic_vector(3 downto 0) := (others => '0');
  signal awvalid_slv : std_logic;
  signal wvalid_slv  : std_logic;
  signal bready_slv  : std_logic;
  signal arvalid_slv : std_logic;
  signal rready_slv  : std_logic;
begin
  rsp_err     <= '0' when (rsp_resp = AXI_RESPONSE_OKAY) else '1';
  aw_oob      <= '1' when (AWADDR(31 downto 10) /= (21 downto 0 => '0')) else '0';
  ar_oob      <= '1' when (ARADDR(31 downto 10) /= (21 downto 0 => '0')) else '0';
  awvalid_slv <= AWVALID and (not aw_oob);
  wvalid_slv  <= WVALID when (w_oob_state = "00") else '0';
  bready_slv  <= BREADY when (w_oob_state = "00") else '0';
  arvalid_slv <= ARVALID and (not ar_oob);
  rready_slv  <= RREADY and (not r_oob_valid);

  AWREADY <= '1' when (aw_oob = '1' and w_oob_state = "00") else
             '0' when (aw_oob = '1') else AWREADY_slv;
  WREADY  <= '1' when (w_oob_state = "01") else WREADY_slv;
  BVALID  <= '1' when (w_oob_state = "10") else BVALID_slv;
  BID     <= w_oob_id when (w_oob_state = "10") else BID_slv;
  BRESP   <= AXI_RESPONSE_DECODE_ERROR when (w_oob_state = "10") else BRESP_slv;

  ARREADY <= (not r_oob_valid) when (ar_oob = '1') else ARREADY_slv;
  RVALID  <= '1' when (r_oob_valid = '1') else RVALID_slv;
  RID     <= r_oob_id when (r_oob_valid = '1') else RID_slv;
  RDATA   <= (others => '0') when (r_oob_valid = '1') else RDATA_slv;
  RRESP   <= AXI_RESPONSE_DECODE_ERROR when (r_oob_valid = '1') else RRESP_slv;
  RLAST   <= '1' when (r_oob_valid = '1') else RLAST_slv;

  process (ACLK, ARESETn)
  begin
    if (ARESETn = '0') then
      w_oob_state <= "00";
      w_oob_id    <= (others => '0');
      r_oob_valid <= '0';
      r_oob_id    <= (others => '0');
    elsif rising_edge(ACLK) then
      case w_oob_state is
        when "00" =>
          if (AWVALID = '1' and aw_oob = '1') then
            w_oob_id    <= AWID;
            w_oob_state <= "01";
          end if;
        when "01" =>
          if (WVALID = '1' and WLAST = '1') then
            w_oob_state <= "10";
          end if;
        when "10" =>
          if (BREADY = '1') then
            w_oob_state <= "00";
          end if;
        when others =>
          w_oob_state <= "00";
      end case;

      if (r_oob_valid = '0') then
        if (ARVALID = '1' and ar_oob = '1') then
          r_oob_valid <= '1';
          r_oob_id    <= ARID;
        end if;
      elsif (RREADY = '1') then
        r_oob_valid <= '0';
      end if;
    end if;
  end process;

  u_bfm_master : entity work.peripheral_bfm_master_axi4
    generic map (PLEN => 32, XLEN => 32, ID_WIDTH => 4)
    port map (
      ARESETn   => ARESETn,
      ACLK      => ACLK,
      req_valid => req_valid,
      req_write => req_write,
      req_id    => (others => '0'),
      req_addr  => req_addr,
      req_wdata => req_wdata,
      req_strb  => req_strb,
      req_ready => req_ready,
      rsp_valid => rsp_valid,
      rsp_rdata => rsp_rdata,
      rsp_resp  => rsp_resp,
      AWID      => AWID,
      AWADDR    => AWADDR,
      AWLEN     => AWLEN,
      AWSIZE    => AWSIZE,
      AWBURST   => AWBURST,
      AWLOCK    => AWLOCK,
      AWCACHE   => AWCACHE,
      AWPROT    => AWPROT,
      AWQOS     => AWQOS,
      AWREGION  => AWREGION,
      AWVALID   => AWVALID,
      AWREADY   => AWREADY,
      WDATA     => WDATA,
      WSTRB     => WSTRB,
      WLAST     => WLAST,
      WVALID    => WVALID,
      WREADY    => WREADY,
      BID       => BID,
      BRESP     => BRESP,
      BVALID    => BVALID,
      BREADY    => BREADY,
      ARID      => ARID,
      ARADDR    => ARADDR,
      ARLEN     => ARLEN,
      ARSIZE    => ARSIZE,
      ARBURST   => ARBURST,
      ARLOCK    => ARLOCK,
      ARCACHE   => ARCACHE,
      ARPROT    => ARPROT,
      ARQOS     => ARQOS,
      ARREGION  => ARREGION,
      ARVALID   => ARVALID,
      ARREADY   => ARREADY,
      RID       => RID,
      RDATA     => RDATA,
      RRESP     => RRESP,
      RLAST     => RLAST,
      RVALID    => RVALID,
      RREADY    => RREADY
    );

  u_bfm_slave : entity work.peripheral_bfm_slave_axi4
    generic map (PLEN => 32, XLEN => 32, ID_WIDTH => 4, MEM_DEPTH => 256)
    port map (
      ARESETn  => ARESETn,
      ACLK     => ACLK,
      AWID     => AWID,
      AWADDR   => AWADDR,
      AWLEN    => AWLEN,
      AWSIZE   => AWSIZE,
      AWBURST  => AWBURST,
      AWLOCK   => AWLOCK,
      AWCACHE  => AWCACHE,
      AWPROT   => AWPROT,
      AWQOS    => AWQOS,
      AWREGION => AWREGION,
      AWVALID  => awvalid_slv,
      AWREADY  => AWREADY_slv,
      WDATA    => WDATA,
      WSTRB    => WSTRB,
      WLAST    => WLAST,
      WVALID   => wvalid_slv,
      WREADY   => WREADY_slv,
      BID      => BID_slv,
      BRESP    => BRESP_slv,
      BVALID   => BVALID_slv,
      BREADY   => bready_slv,
      ARID     => ARID,
      ARADDR   => ARADDR,
      ARLEN    => ARLEN,
      ARSIZE   => ARSIZE,
      ARBURST  => ARBURST,
      ARLOCK   => ARLOCK,
      ARCACHE  => ARCACHE,
      ARPROT   => ARPROT,
      ARQOS    => ARQOS,
      ARREGION => ARREGION,
      ARVALID  => arvalid_slv,
      ARREADY  => ARREADY_slv,
      RID      => RID_slv,
      RDATA    => RDATA_slv,
      RRESP    => RRESP_slv,
      RLAST    => RLAST_slv,
      RVALID   => RVALID_slv,
      RREADY   => rready_slv
    );
end architecture rtl;
