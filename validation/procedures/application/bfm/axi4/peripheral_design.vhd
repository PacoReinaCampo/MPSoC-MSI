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
--              Procedures BFM Design Wrapper                                 --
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

-- Declare the AXI4 test configuration for component instantiation.
package peripheral_types_design_pkg is

  component peripheral_types_design is
    port (
      -- AXI4 clock, active-low reset and transfer signals.
      aclk      : in    std_logic;
      areset_n  : in    std_logic;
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
  use work.peripheral_axi4_pkg.all;

-- Connect the AXI4 design to the testbench stimulus and response checks.

entity peripheral_types_design is
  port (
    -- AXI4 clock, active-low reset and transfer signals.
    aclk      : in    std_logic;
    areset_n  : in    std_logic;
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

-- Wire the AXI4 test configuration and return the design responses.

architecture rtl of peripheral_types_design is

  -- AXI channel identifiers, payloads and handshake signals.
  signal awid        : std_logic_vector(3 downto 0);
  signal awaddr      : std_logic_vector(31 downto 0);
  signal awlen       : std_logic_vector(7 downto 0);
  signal awsize      : std_logic_vector(2 downto 0);
  signal awburst     : std_logic_vector(1 downto 0);
  signal awlock      : std_logic;
  signal awcache     : std_logic_vector(3 downto 0);
  signal awprot      : std_logic_vector(2 downto 0);
  signal awqos       : std_logic_vector(3 downto 0);
  signal awregion    : std_logic_vector(3 downto 0);
  signal awvalid     : std_logic;
  signal awready_slv : std_logic;
  signal awready     : std_logic;
  signal wdata       : std_logic_vector(31 downto 0);
  signal wstrb       : std_logic_vector(3 downto 0);
  signal wlast       : std_logic;
  signal wvalid      : std_logic;
  signal wready_slv  : std_logic;
  signal wready      : std_logic;
  signal bid_slv     : std_logic_vector(3 downto 0);
  signal bresp_slv   : std_logic_vector(1 downto 0);
  signal bvalid_slv  : std_logic;
  signal bid         : std_logic_vector(3 downto 0);
  signal bresp       : std_logic_vector(1 downto 0);
  signal bvalid      : std_logic;
  signal bready      : std_logic;
  signal arid        : std_logic_vector(3 downto 0);
  signal araddr      : std_logic_vector(31 downto 0);
  signal arlen       : std_logic_vector(7 downto 0);
  signal arsize      : std_logic_vector(2 downto 0);
  signal arburst     : std_logic_vector(1 downto 0);
  signal arlock      : std_logic;
  signal arcache     : std_logic_vector(3 downto 0);
  signal arprot      : std_logic_vector(2 downto 0);
  signal arqos       : std_logic_vector(3 downto 0);
  signal arregion    : std_logic_vector(3 downto 0);
  signal arvalid     : std_logic;
  signal arready_slv : std_logic;
  signal arready     : std_logic;
  signal rid_slv     : std_logic_vector(3 downto 0);
  signal rdata_slv   : std_logic_vector(31 downto 0);
  signal rresp_slv   : std_logic_vector(1 downto 0);
  signal rlast_slv   : std_logic;
  signal rvalid_slv  : std_logic;
  signal rid         : std_logic_vector(3 downto 0);
  signal rdata       : std_logic_vector(31 downto 0);
  signal rresp       : std_logic_vector(1 downto 0);
  signal rlast       : std_logic;
  signal rvalid      : std_logic;
  signal rready      : std_logic;

  -- Response status returned to the requester.
  signal rsp_resp    : std_logic_vector(1 downto 0);
  signal aw_oob      : std_logic;
  signal ar_oob      : std_logic;
  signal w_oob_state : std_logic_vector(1 downto 0) := "00";
  signal w_oob_id    : std_logic_vector(3 downto 0) := (others => '0');
  signal r_oob_valid : std_logic                    := '0';
  signal r_oob_id    : std_logic_vector(3 downto 0) := (others => '0');
  signal awvalid_slv : std_logic;
  signal wvalid_slv  : std_logic;
  signal bready_slv  : std_logic;
  signal arvalid_slv : std_logic;
  signal rready_slv  : std_logic;

begin

  rsp_err     <= '0' when (rsp_resp = AXI_RESPONSE_OKAY) else '1';
  aw_oob      <= '1' when (awaddr(31 downto 10) /= (21 downto 0 => '0')) else '0';
  ar_oob      <= '1' when (araddr(31 downto 10) /= (21 downto 0 => '0')) else '0';
  awvalid_slv <= awvalid and (not aw_oob);
  wvalid_slv  <= wvalid when (w_oob_state = "00") else '0';
  bready_slv  <= bready when (w_oob_state = "00") else '0';
  arvalid_slv <= arvalid and (not ar_oob);
  rready_slv  <= rready and (not r_oob_valid);

  awready <= '1' when (aw_oob = '1' and w_oob_state = "00") else
             '0' when (aw_oob = '1') else awready_slv;
  wready  <= '1' when (w_oob_state = "01") else wready_slv;
  bvalid  <= '1' when (w_oob_state = "10") else bvalid_slv;
  bid     <= w_oob_id when (w_oob_state = "10") else bid_slv;
  bresp   <= AXI_RESPONSE_DECODE_ERROR when (w_oob_state = "10") else bresp_slv;

  arready <= (not r_oob_valid) when (ar_oob = '1') else arready_slv;
  rvalid  <= '1' when (r_oob_valid = '1') else rvalid_slv;
  rid     <= r_oob_id when (r_oob_valid = '1') else rid_slv;
  rdata   <= (others => '0') when (r_oob_valid = '1') else rdata_slv;
  rresp   <= AXI_RESPONSE_DECODE_ERROR when (r_oob_valid = '1') else rresp_slv;
  rlast   <= '1' when (r_oob_valid = '1') else rlast_slv;

  -- Track error responses for unmapped accesses on rising aclk edges with asynchronous reset.
  p_decode_error : process (aclk, areset_n)
  begin

    if (areset_n = '0') then
      w_oob_state <= "00";
      w_oob_id    <= (others => '0');
      r_oob_valid <= '0';
      r_oob_id    <= (others => '0');
    elsif rising_edge(aclk) then

      case w_oob_state is

        when "00" =>

          if (awvalid = '1' and aw_oob = '1') then
            w_oob_id    <= awid;
            w_oob_state <= "01";
          end if;

        when "01" =>

          if (wvalid = '1' and wlast = '1') then
            w_oob_state <= "10";
          end if;

        when "10" =>

          if (bready = '1') then
            w_oob_state <= "00";
          end if;

        when others =>

          w_oob_state <= "00";

      end case;

      if (r_oob_valid = '0') then
        if (arvalid = '1' and ar_oob = '1') then
          r_oob_valid <= '1';
          r_oob_id    <= arid;
        end if;
      elsif (rready = '1') then
        r_oob_valid <= '0';
      end if;
    end if;

  end process p_decode_error;

  -- Convert host requests to bus transfers.
  u_bfm_master : entity work.peripheral_bfm_master_axi4
    generic map (PLEN => 32,
      XLEN            => 32,
      ID_WIDTH        => 4)
    port map (
      areset_n  => areset_n,
      aclk      => aclk,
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
      awid      => awid,
      awaddr    => awaddr,
      awlen     => awlen,
      awsize    => awsize,
      awburst   => awburst,
      awlock    => awlock,
      awcache   => awcache,
      awprot    => awprot,
      awqos     => awqos,
      awregion  => awregion,
      awvalid   => awvalid,
      awready   => awready,
      wdata     => wdata,
      wstrb     => wstrb,
      wlast     => wlast,
      wvalid    => wvalid,
      wready    => wready,
      bid       => bid,
      bresp     => bresp,
      bvalid    => bvalid,
      bready    => bready,
      arid      => arid,
      araddr    => araddr,
      arlen     => arlen,
      arsize    => arsize,
      arburst   => arburst,
      arlock    => arlock,
      arcache   => arcache,
      arprot    => arprot,
      arqos     => arqos,
      arregion  => arregion,
      arvalid   => arvalid,
      arready   => arready,
      rid       => rid,
      rdata     => rdata,
      rresp     => rresp,
      rlast     => rlast,
      rvalid    => rvalid,
      rready    => rready
    );

  -- Terminate the bus with the memory model.
  u_bfm_slave : entity work.peripheral_bfm_slave_axi4
    generic map (PLEN => 32,
      XLEN            => 32,
      ID_WIDTH        => 4,
      MEM_DEPTH       => 256)
    port map (
      areset_n => areset_n,
      aclk     => aclk,
      awid     => awid,
      awaddr   => awaddr,
      awlen    => awlen,
      awsize   => awsize,
      awburst  => awburst,
      awlock   => awlock,
      awcache  => awcache,
      awprot   => awprot,
      awqos    => awqos,
      awregion => awregion,
      awvalid  => awvalid_slv,
      awready  => awready_slv,
      wdata    => wdata,
      wstrb    => wstrb,
      wlast    => wlast,
      wvalid   => wvalid_slv,
      wready   => wready_slv,
      bid      => bid_slv,
      bresp    => bresp_slv,
      bvalid   => bvalid_slv,
      bready   => bready_slv,
      arid     => arid,
      araddr   => araddr,
      arlen    => arlen,
      arsize   => arsize,
      arburst  => arburst,
      arlock   => arlock,
      arcache  => arcache,
      arprot   => arprot,
      arqos    => arqos,
      arregion => arregion,
      arvalid  => arvalid_slv,
      arready  => arready_slv,
      rid      => rid_slv,
      rdata    => rdata_slv,
      rresp    => rresp_slv,
      rlast    => rlast_slv,
      rvalid   => rvalid_slv,
      rready   => rready_slv
    );

end architecture rtl;
