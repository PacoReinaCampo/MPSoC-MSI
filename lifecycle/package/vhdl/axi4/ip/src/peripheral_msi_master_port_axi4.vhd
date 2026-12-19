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

entity peripheral_msi_master_port_axi4 is
  generic (
    PLEN     : integer := 64;
    XLEN     : integer := 64;
    ID_WIDTH : integer := 4;
    MASTERS  : integer := 5;
    SLAVES   : integer := 5
    );
  port (
    ARESETn : in std_logic;
    ACLK    : in std_logic;

    -- AXI4 Slave Interface (connects to AXI4 Master)
    mst_priority : in  std_logic_vector(2 downto 0);
    mst_AWID     : in  std_logic_vector(ID_WIDTH-1 downto 0);
    mst_AWADDR   : in  std_logic_vector(PLEN-1 downto 0);
    mst_AWLEN    : in  std_logic_vector(7 downto 0);
    mst_AWSIZE   : in  std_logic_vector(2 downto 0);
    mst_AWBURST  : in  std_logic_vector(1 downto 0);
    mst_AWLOCK   : in  std_logic;
    mst_AWCACHE  : in  std_logic_vector(3 downto 0);
    mst_AWPROT   : in  std_logic_vector(2 downto 0);
    mst_AWQOS    : in  std_logic_vector(3 downto 0);
    mst_AWREGION : in  std_logic_vector(3 downto 0);
    mst_AWVALID  : in  std_logic;
    mst_AWREADY  : out std_logic;
    mst_WDATA    : in  std_logic_vector(XLEN-1 downto 0);
    mst_WSTRB    : in  std_logic_vector(XLEN/8-1 downto 0);
    mst_WLAST    : in  std_logic;
    mst_WVALID   : in  std_logic;
    mst_WREADY   : out std_logic;
    mst_BID      : out std_logic_vector(ID_WIDTH-1 downto 0);
    mst_BRESP    : out std_logic_vector(1 downto 0);
    mst_BVALID   : out std_logic;
    mst_BREADY   : in  std_logic;
    mst_ARID     : in  std_logic_vector(ID_WIDTH-1 downto 0);
    mst_ARADDR   : in  std_logic_vector(PLEN-1 downto 0);
    mst_ARLEN    : in  std_logic_vector(7 downto 0);
    mst_ARSIZE   : in  std_logic_vector(2 downto 0);
    mst_ARBURST  : in  std_logic_vector(1 downto 0);
    mst_ARLOCK   : in  std_logic;
    mst_ARCACHE  : in  std_logic_vector(3 downto 0);
    mst_ARPROT   : in  std_logic_vector(2 downto 0);
    mst_ARQOS    : in  std_logic_vector(3 downto 0);
    mst_ARREGION : in  std_logic_vector(3 downto 0);
    mst_ARVALID  : in  std_logic;
    mst_ARREADY  : out std_logic;
    mst_RID      : out std_logic_vector(ID_WIDTH-1 downto 0);
    mst_RDATA    : out std_logic_vector(XLEN-1 downto 0);
    mst_RRESP    : out std_logic_vector(1 downto 0);
    mst_RLAST    : out std_logic;
    mst_RVALID   : out std_logic;
    mst_RREADY   : in  std_logic;

    -- AXI4 Master Interfaces (connect to AXI4 Slave Ports)
    slvADDRmask : in  std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
    slvADDRbase : in  std_logic_matrix(SLAVES-1 downto 0)(PLEN-1 downto 0);
    slvpriority : out std_logic_vector(2 downto 0);
    slvAWREQ    : out std_logic_vector(SLAVES-1 downto 0);
    slvAWID     : out std_logic_vector(ID_WIDTH-1 downto 0);
    slvAWADDR   : out std_logic_vector(PLEN-1 downto 0);
    slvAWLEN    : out std_logic_vector(7 downto 0);
    slvAWSIZE   : out std_logic_vector(2 downto 0);
    slvAWBURST  : out std_logic_vector(1 downto 0);
    slvAWLOCK   : out std_logic;
    slvAWCACHE  : out std_logic_vector(3 downto 0);
    slvAWPROT   : out std_logic_vector(2 downto 0);
    slvAWQOS    : out std_logic_vector(3 downto 0);
    slvAWREGION : out std_logic_vector(3 downto 0);
    slvAWVALID  : out std_logic;
    slvAWREADY  : in  std_logic_vector(SLAVES-1 downto 0);
    slvWDATA    : out std_logic_vector(XLEN-1 downto 0);
    slvWSTRB    : out std_logic_vector(XLEN/8-1 downto 0);
    slvWLAST    : out std_logic;
    slvWVALID   : out std_logic;
    slvWREADY   : in  std_logic_vector(SLAVES-1 downto 0);
    slvBID      : in  std_logic_matrix(SLAVES-1 downto 0)(ID_WIDTH-1 downto 0);
    slvBRESP    : in  std_logic_matrix(SLAVES-1 downto 0)(1 downto 0);
    slvBVALID   : in  std_logic_vector(SLAVES-1 downto 0);
    slvBREADY   : out std_logic;
    slvARREQ    : out std_logic_vector(SLAVES-1 downto 0);
    slvARID     : out std_logic_vector(ID_WIDTH-1 downto 0);
    slvARADDR   : out std_logic_vector(PLEN-1 downto 0);
    slvARLEN    : out std_logic_vector(7 downto 0);
    slvARSIZE   : out std_logic_vector(2 downto 0);
    slvARBURST  : out std_logic_vector(1 downto 0);
    slvARLOCK   : out std_logic;
    slvARCACHE  : out std_logic_vector(3 downto 0);
    slvARPROT   : out std_logic_vector(2 downto 0);
    slvARQOS    : out std_logic_vector(3 downto 0);
    slvARREGION : out std_logic_vector(3 downto 0);
    slvARVALID  : out std_logic;
    slvARREADY  : in  std_logic_vector(SLAVES-1 downto 0);
    slvRID      : in  std_logic_matrix(SLAVES-1 downto 0)(ID_WIDTH-1 downto 0);
    slvRDATA    : in  std_logic_matrix(SLAVES-1 downto 0)(XLEN-1 downto 0);
    slvRRESP    : in  std_logic_matrix(SLAVES-1 downto 0)(1 downto 0);
    slvRLAST    : in  std_logic_vector(SLAVES-1 downto 0);
    slvRVALID   : in  std_logic_vector(SLAVES-1 downto 0);
    slvRREADY   : out std_logic;

    -- Internal arbitration signals
    can_switch_wr     : out std_logic;
    can_switch_rd     : out std_logic;
    master_granted_wr : in  std_logic_vector(SLAVES-1 downto 0);
    master_granted_rd : in  std_logic_vector(SLAVES-1 downto 0)
    );
end peripheral_msi_master_port_axi4;

architecture rtl of peripheral_msi_master_port_axi4 is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------

  constant SLAVES_BITS : integer := sel_bits(SLAVES);

  constant WR_IDLE  : std_logic_vector(2 downto 0) := "000";
  constant WR_DATA  : std_logic_vector(2 downto 0) := "001";
  constant WR_RESP  : std_logic_vector(2 downto 0) := "010";
  constant WR_ERR_W : std_logic_vector(2 downto 0) := "011";
  constant WR_ERR_B : std_logic_vector(2 downto 0) := "100";

  constant RD_IDLE  : std_logic_vector(1 downto 0) := "00";
  constant RD_DATA  : std_logic_vector(1 downto 0) := "01";
  constant RD_ERR_R : std_logic_vector(1 downto 0) := "10";

  ------------------------------------------------------------------------------
  -- Variables
  ------------------------------------------------------------------------------

  signal wr_state     : std_logic_vector(2 downto 0);
  signal wr_match     : std_logic_vector(SLAVES-1 downto 0);
  signal wr_any_match : std_logic;
  signal wr_slv_dec   : std_logic_vector(SLAVES_BITS-1 downto 0);
  signal wr_slv_q     : std_logic_vector(SLAVES_BITS-1 downto 0);
  signal wr_req_q     : std_logic_vector(SLAVES-1 downto 0);
  signal slvAWREQ_s   : std_logic_vector(SLAVES-1 downto 0);
  signal wr_granted   : std_logic;
  signal err_awid_q   : std_logic_vector(ID_WIDTH-1 downto 0);

  signal rd_state     : std_logic_vector(1 downto 0);
  signal rd_match     : std_logic_vector(SLAVES-1 downto 0);
  signal rd_any_match : std_logic;
  signal rd_slv_dec   : std_logic_vector(SLAVES_BITS-1 downto 0);
  signal rd_slv_q     : std_logic_vector(SLAVES_BITS-1 downto 0);
  signal rd_req_q     : std_logic_vector(SLAVES-1 downto 0);
  signal slvARREQ_s   : std_logic_vector(SLAVES-1 downto 0);
  signal rd_granted   : std_logic;
  signal err_arid_q   : std_logic_vector(ID_WIDTH-1 downto 0);
  signal err_arlen_q  : std_logic_vector(7 downto 0);

  ------------------------------------------------------------------------------
  -- Functions
  ------------------------------------------------------------------------------

  function onehot2int (
    onehot : std_logic_vector(SLAVES-1 downto 0)
    ) return std_logic_vector is
    variable res : std_logic_vector(SLAVES_BITS-1 downto 0) := (others => '0');
  begin
    for i in 0 to SLAVES - 1 loop
      if (onehot(i) = '1') then
        res := std_logic_vector(to_unsigned(i, SLAVES_BITS));
      end if;
    end loop;
    return res;
  end onehot2int;

begin
  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  generating_0 : for s in 0 to SLAVES - 1 generate
    wr_match(s) <= to_stdlogic((mst_AWADDR and slvADDRmask(s)) = (slvADDRbase(s) and slvADDRmask(s)));
    rd_match(s) <= to_stdlogic((mst_ARADDR and slvADDRmask(s)) = (slvADDRbase(s) and slvADDRmask(s)));
  end generate;

  wr_any_match <= reduce_or(wr_match);
  rd_any_match <= reduce_or(rd_match);
  wr_slv_dec   <= onehot2int(wr_match);
  rd_slv_dec   <= onehot2int(rd_match);

  -- Write channel request & state machine
  slvAWREQ_s <= wr_match when (wr_state = WR_IDLE and mst_AWVALID = '1') else
                wr_req_q when (wr_state = WR_DATA or wr_state = WR_RESP) else
                (others => '0');
  slvAWREQ   <= slvAWREQ_s;
  wr_granted <= reduce_or(slvAWREQ_s and master_granted_wr);

  processing_0 : process (ACLK, ARESETn)
  begin
    if (ARESETn = '0') then
      wr_state   <= WR_IDLE;
      wr_slv_q   <= (others => '0');
      wr_req_q   <= (others => '0');
      err_awid_q <= (others => '0');
    elsif (rising_edge(ACLK)) then
      case (wr_state) is
        when WR_IDLE =>
          if (mst_AWVALID = '1') then
            if (wr_any_match = '0') then
              err_awid_q <= mst_AWID;
              wr_state   <= WR_ERR_W;
            elsif (wr_granted = '1' and slvAWREADY(to_integer(unsigned(wr_slv_dec))) = '1') then
              wr_slv_q <= wr_slv_dec;
              wr_req_q <= wr_match;
              wr_state <= WR_DATA;
            end if;
          end if;

        when WR_DATA =>
          if (mst_WVALID = '1' and slvWREADY(to_integer(unsigned(wr_slv_q))) = '1' and mst_WLAST = '1') then
            wr_state <= WR_RESP;
          end if;

        when WR_RESP =>
          if (slvBVALID(to_integer(unsigned(wr_slv_q))) = '1' and mst_BREADY = '1') then
            wr_req_q <= (others => '0');
            wr_state <= WR_IDLE;
          end if;

        when WR_ERR_W =>
          if (mst_WVALID = '1' and mst_WLAST = '1') then
            wr_state <= WR_ERR_B;
          end if;

        when WR_ERR_B =>
          if (mst_BREADY = '1') then
            wr_state <= WR_IDLE;
          end if;

        when others =>
          wr_state <= WR_IDLE;
      end case;
    end if;
  end process;

  can_switch_wr <= '1' when ((wr_state = WR_IDLE and wr_granted = '0') or
                             (wr_state = WR_RESP and slvBVALID(to_integer(unsigned(wr_slv_q))) = '1' and mst_BREADY = '1') or
                             (wr_state = WR_ERR_W or wr_state = WR_ERR_B)) else '0';

  -- Read channel request & state machine
  slvARREQ_s <= rd_match when (rd_state = RD_IDLE and mst_ARVALID = '1') else
                rd_req_q when (rd_state = RD_DATA) else
                (others => '0');
  slvARREQ   <= slvARREQ_s;
  rd_granted <= reduce_or(slvARREQ_s and master_granted_rd);

  processing_1 : process (ACLK, ARESETn)
  begin
    if (ARESETn = '0') then
      rd_state    <= RD_IDLE;
      rd_slv_q    <= (others => '0');
      rd_req_q    <= (others => '0');
      err_arid_q  <= (others => '0');
      err_arlen_q <= (others => '0');
    elsif (rising_edge(ACLK)) then
      case (rd_state) is
        when RD_IDLE =>
          if (mst_ARVALID = '1') then
            if (rd_any_match = '0') then
              err_arid_q  <= mst_ARID;
              err_arlen_q <= mst_ARLEN;
              rd_state    <= RD_ERR_R;
            elsif (rd_granted = '1' and slvARREADY(to_integer(unsigned(rd_slv_dec))) = '1') then
              rd_slv_q <= rd_slv_dec;
              rd_req_q <= rd_match;
              rd_state <= RD_DATA;
            end if;
          end if;

        when RD_DATA =>
          if (slvRVALID(to_integer(unsigned(rd_slv_q))) = '1' and mst_RREADY = '1' and slvRLAST(to_integer(unsigned(rd_slv_q))) = '1') then
            rd_req_q <= (others => '0');
            rd_state <= RD_IDLE;
          end if;

        when RD_ERR_R =>
          if (mst_RREADY = '1') then
            if (unsigned(err_arlen_q) = 0) then
              rd_state <= RD_IDLE;
            else
              err_arlen_q <= std_logic_vector(unsigned(err_arlen_q) - 1);
            end if;
          end if;

        when others =>
          rd_state <= RD_IDLE;
      end case;
    end if;
  end process;

  can_switch_rd <= '1' when ((rd_state = RD_IDLE and rd_granted = '0') or
                             (rd_state = RD_DATA and slvRVALID(to_integer(unsigned(rd_slv_q))) = '1' and mst_RREADY = '1' and slvRLAST(to_integer(unsigned(rd_slv_q))) = '1') or
                             (rd_state = RD_ERR_R)) else '0';

  -- Outgoing signals to slave ports
  slvpriority <= mst_priority;
  slvAWID     <= mst_AWID;
  slvAWADDR   <= mst_AWADDR;
  slvAWLEN    <= mst_AWLEN;
  slvAWSIZE   <= mst_AWSIZE;
  slvAWBURST  <= mst_AWBURST;
  slvAWLOCK   <= mst_AWLOCK;
  slvAWCACHE  <= mst_AWCACHE;
  slvAWPROT   <= mst_AWPROT;
  slvAWQOS    <= mst_AWQOS;
  slvAWREGION <= mst_AWREGION;
  slvAWVALID  <= (mst_AWVALID and wr_any_match) when wr_state = WR_IDLE else '0';

  slvWDATA  <= mst_WDATA;
  slvWSTRB  <= mst_WSTRB;
  slvWLAST  <= mst_WLAST;
  slvWVALID <= mst_WVALID when wr_state = WR_DATA else '0';
  slvBREADY <= mst_BREADY when wr_state = WR_RESP else '0';

  slvARID     <= mst_ARID;
  slvARADDR   <= mst_ARADDR;
  slvARLEN    <= mst_ARLEN;
  slvARSIZE   <= mst_ARSIZE;
  slvARBURST  <= mst_ARBURST;
  slvARLOCK   <= mst_ARLOCK;
  slvARCACHE  <= mst_ARCACHE;
  slvARPROT   <= mst_ARPROT;
  slvARQOS    <= mst_ARQOS;
  slvARREGION <= mst_ARREGION;
  slvARVALID  <= (mst_ARVALID and rd_any_match) when rd_state = RD_IDLE else '0';
  slvRREADY   <= mst_RREADY when rd_state = RD_DATA else '0';

  -- Incoming responses to master
  mst_AWREADY <= '1'                                                            when (wr_state = WR_IDLE and wr_any_match = '0') else
                 (wr_granted and slvAWREADY(to_integer(unsigned(wr_slv_dec))))  when wr_state = WR_IDLE else '0';
  mst_WREADY  <= slvWREADY(to_integer(unsigned(wr_slv_q))) when wr_state = WR_DATA else
                 '1'                                       when wr_state = WR_ERR_W else '0';
  mst_BID     <= err_awid_q                                when wr_state = WR_ERR_B else slvBID(to_integer(unsigned(wr_slv_q)));
  mst_BRESP   <= AXI_RESPONSE_DECODE_ERROR                 when wr_state = WR_ERR_B else slvBRESP(to_integer(unsigned(wr_slv_q)));
  mst_BVALID  <= slvBVALID(to_integer(unsigned(wr_slv_q))) when wr_state = WR_RESP else
                 '1'                                       when wr_state = WR_ERR_B else '0';

  mst_ARREADY <= '1'                                                            when (rd_state = RD_IDLE and rd_any_match = '0') else
                 (rd_granted and slvARREADY(to_integer(unsigned(rd_slv_dec))))  when rd_state = RD_IDLE else '0';
  mst_RID     <= err_arid_q                                when rd_state = RD_ERR_R else slvRID(to_integer(unsigned(rd_slv_q)));
  mst_RDATA   <= (others => '0')                           when rd_state = RD_ERR_R else slvRDATA(to_integer(unsigned(rd_slv_q)));
  mst_RRESP   <= AXI_RESPONSE_DECODE_ERROR                 when rd_state = RD_ERR_R else slvRRESP(to_integer(unsigned(rd_slv_q)));
  mst_RLAST   <= to_stdlogic(unsigned(err_arlen_q) = 0)    when rd_state = RD_ERR_R else slvRLAST(to_integer(unsigned(rd_slv_q)));
  mst_RVALID  <= slvRVALID(to_integer(unsigned(rd_slv_q))) when rd_state = RD_DATA else
                 '1'                                       when rd_state = RD_ERR_R else '0';

end rtl;
