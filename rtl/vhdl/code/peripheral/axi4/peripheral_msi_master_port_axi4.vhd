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
--              MPSoC-RISCV CPU                                               --
--              Master Slave Interface Master Port                            --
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

-- Decode AXI4 addresses and select the target for one master.

entity peripheral_msi_master_port_axi4 is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN     : integer := 64;
    XLEN     : integer := 64;
    ID_WIDTH : integer := 4;
    MASTERS  : integer := 5;
    SLAVES   : integer := 5
  );
  port (
    -- AXI4 clock, active-low reset and transfer signals.
    areset_n : in    std_logic;
    aclk     : in    std_logic;

    -- AXI4 Slave Interface (connects to AXI4 Master)
    mst_priority : in    std_logic_vector(2 downto 0);
    mst_awid     : in    std_logic_vector(ID_WIDTH - 1 downto 0);
    mst_awaddr   : in    std_logic_vector(PLEN - 1 downto 0);
    mst_awlen    : in    std_logic_vector(7 downto 0);
    mst_awsize   : in    std_logic_vector(2 downto 0);
    mst_awburst  : in    std_logic_vector(1 downto 0);
    mst_awlock   : in    std_logic;
    mst_awcache  : in    std_logic_vector(3 downto 0);
    mst_awprot   : in    std_logic_vector(2 downto 0);
    mst_awqos    : in    std_logic_vector(3 downto 0);
    mst_awregion : in    std_logic_vector(3 downto 0);
    mst_awvalid  : in    std_logic;
    mst_awready  : out   std_logic;
    mst_wdata    : in    std_logic_vector(XLEN - 1 downto 0);
    mst_wstrb    : in    std_logic_vector(XLEN / 8 - 1 downto 0);
    mst_wlast    : in    std_logic;
    mst_wvalid   : in    std_logic;
    mst_wready   : out   std_logic;
    mst_bid      : out   std_logic_vector(ID_WIDTH - 1 downto 0);
    mst_bresp    : out   std_logic_vector(1 downto 0);
    mst_bvalid   : out   std_logic;
    mst_bready   : in    std_logic;
    mst_arid     : in    std_logic_vector(ID_WIDTH - 1 downto 0);
    mst_araddr   : in    std_logic_vector(PLEN - 1 downto 0);
    mst_arlen    : in    std_logic_vector(7 downto 0);
    mst_arsize   : in    std_logic_vector(2 downto 0);
    mst_arburst  : in    std_logic_vector(1 downto 0);
    mst_arlock   : in    std_logic;
    mst_arcache  : in    std_logic_vector(3 downto 0);
    mst_arprot   : in    std_logic_vector(2 downto 0);
    mst_arqos    : in    std_logic_vector(3 downto 0);
    mst_arregion : in    std_logic_vector(3 downto 0);
    mst_arvalid  : in    std_logic;
    mst_arready  : out   std_logic;
    mst_rid      : out   std_logic_vector(ID_WIDTH - 1 downto 0);
    mst_rdata    : out   std_logic_vector(XLEN - 1 downto 0);
    mst_rresp    : out   std_logic_vector(1 downto 0);
    mst_rlast    : out   std_logic;
    mst_rvalid   : out   std_logic;
    mst_rready   : in    std_logic;

    -- AXI4 Master Interfaces (connect to AXI4 Slave Ports)
    slv_addr_mask : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_addr_base : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_priority  : out   std_logic_vector(2 downto 0);
    slv_awreq     : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_awid      : out   std_logic_vector(ID_WIDTH - 1 downto 0);
    slv_awaddr    : out   std_logic_vector(PLEN - 1 downto 0);
    slv_awlen     : out   std_logic_vector(7 downto 0);
    slv_awsize    : out   std_logic_vector(2 downto 0);
    slv_awburst   : out   std_logic_vector(1 downto 0);
    slv_awlock    : out   std_logic;
    slv_awcache   : out   std_logic_vector(3 downto 0);
    slv_awprot    : out   std_logic_vector(2 downto 0);
    slv_awqos     : out   std_logic_vector(3 downto 0);
    slv_awregion  : out   std_logic_vector(3 downto 0);
    slv_awvalid   : out   std_logic;
    slv_awready   : in    std_logic_vector(SLAVES - 1 downto 0);
    slv_wdata     : out   std_logic_vector(XLEN - 1 downto 0);
    slv_wstrb     : out   std_logic_vector(XLEN / 8 - 1 downto 0);
    slv_wlast     : out   std_logic;
    slv_wvalid    : out   std_logic;
    slv_wready    : in    std_logic_vector(SLAVES - 1 downto 0);
    slv_bid       : in    std_logic_matrix_t(SLAVES - 1 downto 0)(ID_WIDTH - 1 downto 0);
    slv_bresp     : in    std_logic_matrix_t(SLAVES - 1 downto 0)(1 downto 0);
    slv_bvalid    : in    std_logic_vector(SLAVES - 1 downto 0);
    slv_bready    : out   std_logic;
    slv_arreq     : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_arid      : out   std_logic_vector(ID_WIDTH - 1 downto 0);
    slv_araddr    : out   std_logic_vector(PLEN - 1 downto 0);
    slv_arlen     : out   std_logic_vector(7 downto 0);
    slv_arsize    : out   std_logic_vector(2 downto 0);
    slv_arburst   : out   std_logic_vector(1 downto 0);
    slv_arlock    : out   std_logic;
    slv_arcache   : out   std_logic_vector(3 downto 0);
    slv_arprot    : out   std_logic_vector(2 downto 0);
    slv_arqos     : out   std_logic_vector(3 downto 0);
    slv_arregion  : out   std_logic_vector(3 downto 0);
    slv_arvalid   : out   std_logic;
    slv_arready   : in    std_logic_vector(SLAVES - 1 downto 0);
    slv_rid       : in    std_logic_matrix_t(SLAVES - 1 downto 0)(ID_WIDTH - 1 downto 0);
    slv_rdata     : in    std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
    slv_rresp     : in    std_logic_matrix_t(SLAVES - 1 downto 0)(1 downto 0);
    slv_rlast     : in    std_logic_vector(SLAVES - 1 downto 0);
    slv_rvalid    : in    std_logic_vector(SLAVES - 1 downto 0);
    slv_rready    : out   std_logic;

    -- Internal arbitration signals
    can_switch_wr     : out   std_logic;
    can_switch_rd     : out   std_logic;
    master_granted_wr : in    std_logic_vector(SLAVES - 1 downto 0);
    master_granted_rd : in    std_logic_vector(SLAVES - 1 downto 0)
  );
end entity peripheral_msi_master_port_axi4;

-- Compare addresses with the target windows and route the selected response.

architecture rtl of peripheral_msi_master_port_axi4 is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  -- Width of the encoded slave selection.
  constant SLAVES_BITS : integer := sel_bits(SLAVES);

  -- Transfer state encodings for the controller.
  constant STATE_WR_IDLE  : std_logic_vector(2 downto 0) := "000";
  constant STATE_WR_DATA  : std_logic_vector(2 downto 0) := "001";
  constant STATE_WR_RESP  : std_logic_vector(2 downto 0) := "010";
  constant STATE_WR_ERR_W : std_logic_vector(2 downto 0) := "011";
  constant STATE_WR_ERR_B : std_logic_vector(2 downto 0) := "100";

  -- Transfer state encodings for the controller.
  constant STATE_RD_IDLE  : std_logic_vector(1 downto 0) := "00";
  constant STATE_RD_DATA  : std_logic_vector(1 downto 0) := "01";
  constant STATE_RD_ERR_R : std_logic_vector(1 downto 0) := "10";

  ------------------------------------------------------------------------------
  -- Internal signals
  ------------------------------------------------------------------------------

  -- Write channel state and saved request fields.
  signal wr_state     : std_logic_vector(2 downto 0);
  signal wr_match     : std_logic_vector(SLAVES - 1 downto 0);
  signal wr_any_match : std_logic;
  signal wr_slv_dec   : std_logic_vector(SLAVES_BITS - 1 downto 0);
  signal wr_slv_q     : std_logic_vector(SLAVES_BITS - 1 downto 0);
  signal wr_req_q     : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_awreq_s  : std_logic_vector(SLAVES - 1 downto 0);
  signal wr_granted   : std_logic;
  signal err_awid_q   : std_logic_vector(ID_WIDTH - 1 downto 0);

  -- Read channel state and saved request fields.
  signal rd_state     : std_logic_vector(1 downto 0);
  signal rd_match     : std_logic_vector(SLAVES - 1 downto 0);
  signal rd_any_match : std_logic;
  signal rd_slv_dec   : std_logic_vector(SLAVES_BITS - 1 downto 0);
  signal rd_slv_q     : std_logic_vector(SLAVES_BITS - 1 downto 0);
  signal rd_req_q     : std_logic_vector(SLAVES - 1 downto 0);
  signal slv_arreq_s  : std_logic_vector(SLAVES - 1 downto 0);
  signal rd_granted   : std_logic;
  signal err_arid_q   : std_logic_vector(ID_WIDTH - 1 downto 0);
  signal err_arlen_q  : std_logic_vector(7 downto 0);

  ------------------------------------------------------------------------------
  -- Functions
  ------------------------------------------------------------------------------

  -- Encode the asserted bit position as an integer.

  function onehot2int (
    -- One-hot selection vector.
    onehot : std_logic_vector(SLAVES - 1 downto 0)
  ) return std_logic_vector is

    -- Hold intermediate transaction results.
    variable res : std_logic_vector(SLAVES_BITS - 1 downto 0) := (others => '0');

  begin

    for i in 0 to SLAVES - 1 loop

      if (onehot(i) = '1') then
        res := std_logic_vector(to_unsigned(i, SLAVES_BITS));
      end if;

    end loop;

    return res;

  end function onehot2int;

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  -- Decode each target window independently.

  gen_address_decode : for slave_index in 0 to SLAVES - 1 generate
    wr_match(slave_index) <= to_stdlogic((mst_awaddr and slv_addr_mask(slave_index)) = (slv_addr_base(slave_index) and slv_addr_mask(slave_index)));
    rd_match(slave_index) <= to_stdlogic((mst_araddr and slv_addr_mask(slave_index)) = (slv_addr_base(slave_index) and slv_addr_mask(slave_index)));
  end generate gen_address_decode;

  wr_any_match <= reduce_or(wr_match);
  rd_any_match <= reduce_or(rd_match);
  wr_slv_dec   <= onehot2int(wr_match);
  rd_slv_dec   <= onehot2int(rd_match);

  -- Write channel request & state machine
  slv_awreq_s <= wr_match when (wr_state = STATE_WR_IDLE and mst_awvalid = '1') else
                 wr_req_q when (wr_state = STATE_WR_DATA or wr_state = STATE_WR_RESP) else
                 (others => '0');
  slv_awreq   <= slv_awreq_s;
  wr_granted  <= reduce_or(slv_awreq_s and master_granted_wr);

  -- Track the write transaction on rising aclk edges with asynchronous reset.
  p_write_channel : process (aclk, areset_n)
  begin

    if (areset_n = '0') then
      wr_state   <= STATE_WR_IDLE;
      wr_slv_q   <= (others => '0');
      wr_req_q   <= (others => '0');
      err_awid_q <= (others => '0');
    elsif (rising_edge(aclk)) then

      case (wr_state) is

        when STATE_WR_IDLE =>

          if (mst_awvalid = '1') then
            if (wr_any_match = '0') then
              err_awid_q <= mst_awid;
              wr_state   <= STATE_WR_ERR_W;
            elsif (wr_granted = '1' and slv_awready(to_integer(unsigned(wr_slv_dec))) = '1') then
              wr_slv_q <= wr_slv_dec;
              wr_req_q <= wr_match;
              wr_state <= STATE_WR_DATA;
            end if;
          end if;

        when STATE_WR_DATA =>

          if (mst_wvalid = '1' and slv_wready(to_integer(unsigned(wr_slv_q))) = '1' and mst_wlast = '1') then
            wr_state <= STATE_WR_RESP;
          end if;

        when STATE_WR_RESP =>

          if (slv_bvalid(to_integer(unsigned(wr_slv_q))) = '1' and mst_bready = '1') then
            wr_req_q <= (others => '0');
            wr_state <= STATE_WR_IDLE;
          end if;

        when STATE_WR_ERR_W =>

          if (mst_wvalid = '1' and mst_wlast = '1') then
            wr_state <= STATE_WR_ERR_B;
          end if;

        when STATE_WR_ERR_B =>

          if (mst_bready = '1') then
            wr_state <= STATE_WR_IDLE;
          end if;

        when others =>

          wr_state <= STATE_WR_IDLE;

      end case;

    end if;

  end process p_write_channel;

  can_switch_wr <= '1' when ((wr_state = STATE_WR_IDLE and wr_granted = '0') or
                              (wr_state = STATE_WR_RESP and slv_bvalid(to_integer(unsigned(wr_slv_q))) = '1' and mst_bready = '1') or
                              (wr_state = STATE_WR_ERR_W or wr_state = STATE_WR_ERR_B)) else '0';

  -- Read channel request & state machine
  slv_arreq_s <= rd_match when (rd_state = STATE_RD_IDLE and mst_arvalid = '1') else
                 rd_req_q when (rd_state = STATE_RD_DATA) else
                 (others => '0');
  slv_arreq   <= slv_arreq_s;
  rd_granted  <= reduce_or(slv_arreq_s and master_granted_rd);

  -- Track the read transaction on rising aclk edges with asynchronous reset.
  p_read_channel : process (aclk, areset_n)
  begin

    if (areset_n = '0') then
      rd_state    <= STATE_RD_IDLE;
      rd_slv_q    <= (others => '0');
      rd_req_q    <= (others => '0');
      err_arid_q  <= (others => '0');
      err_arlen_q <= (others => '0');
    elsif (rising_edge(aclk)) then

      case (rd_state) is

        when STATE_RD_IDLE =>

          if (mst_arvalid = '1') then
            if (rd_any_match = '0') then
              err_arid_q  <= mst_arid;
              err_arlen_q <= mst_arlen;
              rd_state    <= STATE_RD_ERR_R;
            elsif (rd_granted = '1' and slv_arready(to_integer(unsigned(rd_slv_dec))) = '1') then
              rd_slv_q <= rd_slv_dec;
              rd_req_q <= rd_match;
              rd_state <= STATE_RD_DATA;
            end if;
          end if;

        when STATE_RD_DATA =>

          if (slv_rvalid(to_integer(unsigned(rd_slv_q))) = '1' and mst_rready = '1' and slv_rlast(to_integer(unsigned(rd_slv_q))) = '1') then
            rd_req_q <= (others => '0');
            rd_state <= STATE_RD_IDLE;
          end if;

        when STATE_RD_ERR_R =>

          if (mst_rready = '1') then
            if (unsigned(err_arlen_q) = 0) then
              rd_state <= STATE_RD_IDLE;
            else
              err_arlen_q <= std_logic_vector(unsigned(err_arlen_q) - 1);
            end if;
          end if;

        when others =>

          rd_state <= STATE_RD_IDLE;

      end case;

    end if;

  end process p_read_channel;

  can_switch_rd <= '1' when ((rd_state = STATE_RD_IDLE and rd_granted = '0') or
                              (rd_state = STATE_RD_DATA and slv_rvalid(to_integer(unsigned(rd_slv_q))) = '1' and mst_rready = '1' and slv_rlast(to_integer(unsigned(rd_slv_q))) = '1') or
                              (rd_state = STATE_RD_ERR_R)) else '0';

  -- Outgoing signals to slave ports
  slv_priority <= mst_priority;
  slv_awid     <= mst_awid;
  slv_awaddr   <= mst_awaddr;
  slv_awlen    <= mst_awlen;
  slv_awsize   <= mst_awsize;
  slv_awburst  <= mst_awburst;
  slv_awlock   <= mst_awlock;
  slv_awcache  <= mst_awcache;
  slv_awprot   <= mst_awprot;
  slv_awqos    <= mst_awqos;
  slv_awregion <= mst_awregion;
  slv_awvalid  <= (mst_awvalid and wr_any_match) when wr_state = STATE_WR_IDLE else '0';

  slv_wdata  <= mst_wdata;
  slv_wstrb  <= mst_wstrb;
  slv_wlast  <= mst_wlast;
  slv_wvalid <= mst_wvalid when wr_state = STATE_WR_DATA else '0';
  slv_bready <= mst_bready when wr_state = STATE_WR_RESP else '0';

  slv_arid     <= mst_arid;
  slv_araddr   <= mst_araddr;
  slv_arlen    <= mst_arlen;
  slv_arsize   <= mst_arsize;
  slv_arburst  <= mst_arburst;
  slv_arlock   <= mst_arlock;
  slv_arcache  <= mst_arcache;
  slv_arprot   <= mst_arprot;
  slv_arqos    <= mst_arqos;
  slv_arregion <= mst_arregion;
  slv_arvalid  <= (mst_arvalid and rd_any_match) when rd_state = STATE_RD_IDLE else '0';
  slv_rready   <= mst_rready when rd_state = STATE_RD_DATA else '0';

  -- Incoming responses to master
  mst_awready <= '1' when (wr_state = STATE_WR_IDLE and wr_any_match = '0') else
                 (wr_granted and slv_awready(to_integer(unsigned(wr_slv_dec)))) when wr_state = STATE_WR_IDLE else '0';
  mst_wready  <= slv_wready(to_integer(unsigned(wr_slv_q))) when wr_state = STATE_WR_DATA else
                 '1' when wr_state = STATE_WR_ERR_W else '0';
  mst_bid     <= err_awid_q when wr_state = STATE_WR_ERR_B else slv_bid(to_integer(unsigned(wr_slv_q)));
  mst_bresp   <= AXI_RESPONSE_DECODE_ERROR when wr_state = STATE_WR_ERR_B else slv_bresp(to_integer(unsigned(wr_slv_q)));
  mst_bvalid  <= slv_bvalid(to_integer(unsigned(wr_slv_q))) when wr_state = STATE_WR_RESP else
                 '1' when wr_state = STATE_WR_ERR_B else '0';

  mst_arready <= '1' when (rd_state = STATE_RD_IDLE and rd_any_match = '0') else
                 (rd_granted and slv_arready(to_integer(unsigned(rd_slv_dec)))) when rd_state = STATE_RD_IDLE else '0';
  mst_rid     <= err_arid_q when rd_state = STATE_RD_ERR_R else slv_rid(to_integer(unsigned(rd_slv_q)));
  mst_rdata   <= (others => '0') when rd_state = STATE_RD_ERR_R else slv_rdata(to_integer(unsigned(rd_slv_q)));
  mst_rresp   <= AXI_RESPONSE_DECODE_ERROR when rd_state = STATE_RD_ERR_R else slv_rresp(to_integer(unsigned(rd_slv_q)));
  mst_rlast   <= to_stdlogic(unsigned(err_arlen_q) = 0) when rd_state = STATE_RD_ERR_R else slv_rlast(to_integer(unsigned(rd_slv_q)));
  mst_rvalid  <= slv_rvalid(to_integer(unsigned(rd_slv_q))) when rd_state = STATE_RD_DATA else
                 '1' when rd_state = STATE_RD_ERR_R else '0';

end architecture rtl;
