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
--              AMBA4 AHB-Lite Bus Interface                                  --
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
  use ieee.math_real.all;
  use work.vhdl_pkg.all;
  use work.peripheral_ahb4_pkg.all;

-- Decode AHB4 addresses and select the target for one master.

entity peripheral_msi_master_port_ahb4 is
  generic (
    -- Address and data widths for the attached bus interfaces.
    PLEN    : integer := 64;
    XLEN    : integer := 64;
    MASTERS : integer := 5;
    SLAVES  : integer := 5
  );
  port (
    -- Common signals
    hclk     : in    std_logic;
    hreset_n : in    std_logic;

    -- AHB Slave Interfaces (receive data from AHB Masters)
    -- AHB Masters connect to these ports
    mst_priority : in    std_logic_vector(2 downto 0);

    -- AHB4 transfer control and response signals.
    mst_hsel      : in    std_logic;
    mst_haddr     : in    std_logic_vector(PLEN - 1 downto 0);
    mst_hwdata    : in    std_logic_vector(XLEN - 1 downto 0);
    mst_hrdata    : out   std_logic_vector(XLEN - 1 downto 0);
    mst_hwrite    : in    std_logic;
    mst_hsize     : in    std_logic_vector(2 downto 0);
    mst_hburst    : in    std_logic_vector(2 downto 0);
    mst_hprot     : in    std_logic_vector(3 downto 0);
    mst_htrans    : in    std_logic_vector(1 downto 0);
    mst_hmastlock : in    std_logic;
    mst_hreadyout : out   std_logic;
    mst_hready    : in    std_logic;
    mst_hresp     : out   std_logic;

    -- AHB Master Interfaces; send data to AHB slaves
    slv_haddr_mask : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_haddr_base : in    std_logic_matrix_t(SLAVES - 1 downto 0)(PLEN - 1 downto 0);
    slv_hsel       : out   std_logic_vector(SLAVES - 1 downto 0);
    slv_haddr      : out   std_logic_vector(PLEN - 1 downto 0);
    slv_hwdata     : out   std_logic_vector(XLEN - 1 downto 0);
    slv_hrdata     : in    std_logic_matrix_t(SLAVES - 1 downto 0)(XLEN - 1 downto 0);
    slv_hwrite     : out   std_logic;
    slv_hsize      : out   std_logic_vector(2 downto 0);
    slv_hburst     : out   std_logic_vector(2 downto 0);
    slv_hprot      : out   std_logic_vector(3 downto 0);
    slv_htrans     : out   std_logic_vector(1 downto 0);
    slv_hmastlock  : out   std_logic;
    slv_hready     : in    std_logic_vector(SLAVES - 1 downto 0);
    slv_hreadyout  : out   std_logic;
    slv_hresp      : in    std_logic_vector(SLAVES - 1 downto 0);

    -- Internal signals
    can_switch     : out   std_logic;
    slv_priority   : out   std_logic_vector(2 downto 0);
    master_granted : in    std_logic_vector(SLAVES - 1 downto 0)
  );
end entity peripheral_msi_master_port_ahb4;

-- Compare addresses with the target windows and route the selected response.

architecture rtl of peripheral_msi_master_port_ahb4 is

  ------------------------------------------------------------------------------
  -- Constants
  ------------------------------------------------------------------------------
  -- Width of the encoded slave selection.
  constant SLAVES_BITS : integer := sel_bits(SLAVES);

  -- Transfer state encodings for the controller.
  constant STATE_NO_ACCESS      : std_logic_vector(1 downto 0) := "00";
  constant STATE_ACCESS_PENDING : std_logic_vector(1 downto 0) := "01";
  constant STATE_ACCESS_GRANTED : std_logic_vector(1 downto 0) := "10";

  ------------------------------------------------------------------------------
  -- Internal signals
  ------------------------------------------------------------------------------
  -- State of the outstanding master transfer.
  signal access_state : std_logic_vector(1 downto 0);

  -- Decode the current access phase.
  signal no_access_s      : std_logic;
  signal access_pending_s : std_logic;
  signal access_granted_s : std_logic;

  -- Target selections for current and pending transfers.
  signal current_hsel : std_logic_vector(SLAVES - 1 downto 0);
  signal pending_hsel : std_logic_vector(SLAVES - 1 downto 0);

  -- Locally generated master readiness.
  signal local_hreadyout : std_logic;

  -- Select the source of the forwarded request.
  signal mux_sel : std_logic;

  -- Encode the target selected for this transfer.
  signal slave_sel  : std_logic_vector(SLAVES_BITS - 1 downto 0);
  signal slaves2int : std_logic_vector(SLAVES_BITS - 1 downto 0);

  -- Track the beats of the current burst.
  signal burst_cnt : std_logic_vector(3 downto 0);

  -- Hold the request metadata while a transfer is pending.
  signal priority_q  : std_logic_vector(2 downto 0);
  signal haddr_q     : std_logic_vector(PLEN - 1 downto 0);
  signal hwdata_q    : std_logic_vector(XLEN - 1 downto 0);
  signal htrans_q    : std_logic_vector(1 downto 0);
  signal hwrite_q    : std_logic;
  signal hsize_q     : std_logic_vector(2 downto 0);
  signal hburst_q    : std_logic_vector(2 downto 0);
  signal hprot_q     : std_logic_vector(3 downto 0);
  signal hmastlock_q : std_logic;

  -- Internal slave select vector.
  signal slv_hsel_sgn : std_logic_vector(SLAVES - 1 downto 0);

  ------------------------------------------------------------------------------
  -- Tasks
  --

  ------------------------------------------------------------------------------
  -- functions
  --

  function onehot2int (
    -- One-hot selection vector.
    onehot : std_logic_vector(SLAVES - 1 downto 0)
  ) return integer is

    -- Accumulate the encoded selection.
    variable onehot2int_return : integer := -1;

  begin

    for n in onehot'reverse_range loop

      if (onehot(n) = '1') then
        onehot2int_return := n;
      end if;

    end loop;

    return onehot2int_return;

  end function onehot2int;  -- onehot2int

begin

  ------------------------------------------------------------------------------
  -- Module Body
  ------------------------------------------------------------------------------

  -- Register Address Phase Signals
  p_capture_transfer : process (hclk, hreset_n)
  begin

    if (hreset_n = '0') then
      htrans_q <= HTRANS_IDLE;
    elsif (rising_edge(hclk)) then
      if (mst_hready = '1') then
        if (mst_hsel = '1') then
          htrans_q <= mst_htrans;
        else
          htrans_q <= HTRANS_IDLE;
        end if;
      end if;
    end if;

  end process p_capture_transfer;

  -- Capture the accepted address and control signals on rising hclk edges.
  p_capture_payload : process (hclk)
  begin

    if (rising_edge(hclk)) then
      if (mst_hready = '1') then
        priority_q  <= mst_priority;
        haddr_q     <= mst_haddr;
        hwdata_q    <= mst_hwdata;
        hwrite_q    <= mst_hwrite;
        hsize_q     <= mst_hsize;
        hburst_q    <= mst_hburst;
        hprot_q     <= mst_hprot;
        hmastlock_q <= mst_hmastlock;
      end if;
    end if;

  end process p_capture_payload;

  -- Generate local HREADY response
  p_ready_response : process (hclk, hreset_n)
  begin

    if (hreset_n = '0') then
      local_hreadyout <= '1';
    elsif (rising_edge(hclk)) then
      if (mst_hready = '1') then
        local_hreadyout <= to_stdlogic(mst_htrans = HTRANS_IDLE) or not mst_hsel;
      end if;
    end if;

  end process p_ready_response;

  --  * Access granted state machine
  --  *
  --  * NO_ACCESS     : reset state
  --  *                 If there's no access requested, stay in this state
  --  *                 If there's an access requested and we get an access-grant, go to ACCESS state
  --  *                 else the access is pending
  --  *
  --  * ACCESS_PENDING: Intermediate state to hold bus-command (HTRANS, ...)
  --  * ACCESS_GRANTED: while access requested and granted stay in this state
  --  *                 else go to NO_ACCESS

  p_access_state : process (hclk, hreset_n)
  begin

    if (hreset_n = '0') then
      access_state <= STATE_NO_ACCESS;
    elsif (rising_edge(hclk)) then

      case (access_state) is

        when STATE_NO_ACCESS =>

          if (reduce_nor(current_hsel) = '1' and reduce_nor(pending_hsel) = '1') then
            access_state <= STATE_NO_ACCESS;
          elsif (reduce_or(current_hsel and master_granted) = '1') then
            access_state <= STATE_ACCESS_GRANTED;
          else
            access_state <= STATE_ACCESS_PENDING;
          end if;

        when STATE_ACCESS_PENDING =>

          if (reduce_or(pending_hsel and master_granted) = '1' and slv_hready(to_integer(unsigned(slave_sel))) = '1') then
            access_state <= STATE_ACCESS_GRANTED;
          end if;

        when STATE_ACCESS_GRANTED =>

          if (mst_hready = '1' and reduce_nor(current_hsel) = '1') then
            access_state <= STATE_NO_ACCESS;
          elsif (mst_hready = '1' and reduce_nor(current_hsel and master_granted and slv_hready) = '1') then
            access_state <= STATE_ACCESS_PENDING;
          end if;

        when others =>

          null;

      end case;

    end if;

  end process p_access_state;

  no_access_s      <= to_stdlogic(access_state = STATE_NO_ACCESS);
  access_pending_s <= to_stdlogic(access_state = STATE_ACCESS_PENDING);
  access_granted_s <= to_stdlogic(access_state = STATE_ACCESS_GRANTED);

  -- Generate burst counter
  p_burst_count : process (hclk, hreset_n)
  begin

    if (hreset_n = '0') then
      burst_cnt <= (others => '0');
    elsif (rising_edge(hclk)) then
      if (mst_hready = '1') then
        if (mst_htrans = HTRANS_NONSEQ) then

          case (mst_hburst) is

            when HBURST_WRAP4 =>

              burst_cnt <= std_logic_vector(to_unsigned(2, 4));

            when HBURST_INCR4 =>

              burst_cnt <= std_logic_vector(to_unsigned(2, 4));

            when HBURST_WRAP8 =>

              burst_cnt <= std_logic_vector(to_unsigned(6, 4));

            when HBURST_INCR8 =>

              burst_cnt <= std_logic_vector(to_unsigned(6, 4));

            when HBURST_WRAP16 =>

              burst_cnt <= std_logic_vector(to_unsigned(14, 4));

            when HBURST_INCR16 =>

              burst_cnt <= std_logic_vector(to_unsigned(14, 4));

            when others =>

              burst_cnt <= std_logic_vector(to_unsigned(0, 4));

          end case;

        elsif (mst_htrans = HTRANS_SEQ and unsigned(burst_cnt) /= 0) then
          burst_cnt <= std_logic_vector(unsigned(burst_cnt) - to_unsigned(1, 4));
        end if;
      end if;
    end if;

  end process p_burst_count;

  -- Indicate that the slave may switch masters on the NEXT cycle
  p_switch_control : process (all)
  begin

    case (access_state) is

      when STATE_NO_ACCESS =>

        can_switch <= reduce_nor(current_hsel and master_granted);

      when STATE_ACCESS_PENDING =>

        can_switch <= reduce_nor(pending_hsel and master_granted);

      when STATE_ACCESS_GRANTED =>

        can_switch <= not mst_hsel or (mst_hsel and not mst_hmastlock and mst_hready and (to_stdlogic(mst_htrans = HTRANS_IDLE) or (to_stdlogic(mst_htrans = HTRANS_NONSEQ) and to_stdlogic(mst_hburst = HBURST_SINGLE)) or (to_stdlogic(mst_htrans = HTRANS_SEQ) and to_stdlogic(mst_hburst /= HBURST_INCR) and reduce_nor(burst_cnt))));

      when others =>

        can_switch <= '0';

    end case;

  end process p_switch_control;

  --  * Decode slave-request; which AHB slave (master-port) to address?
  --  *
  --  * Send out connection request to slave-port
  --  * Slave-port replies by asserting master_gnt
  --  * TODO: check for illegal combinations (multiple slave select bits asserted)

  gen_address_decode : for slave_index in 0 to SLAVES - 1 generate
    current_hsel(slave_index) <= to_stdlogic(mst_htrans /= HTRANS_IDLE) and to_stdlogic((mst_haddr and slv_haddr_mask(slave_index)) = (slv_haddr_base(slave_index) and slv_haddr_mask(slave_index)));
    pending_hsel(slave_index) <= to_stdlogic(htrans_q /= HTRANS_IDLE) and to_stdlogic((haddr_q and slv_haddr_mask(slave_index)) = (slv_haddr_base(slave_index) and slv_haddr_mask(slave_index)));
    slv_hsel_sgn(slave_index) <= (pending_hsel(slave_index))
                                 when access_pending_s = '1' else (mst_hsel and current_hsel(slave_index));
  end generate gen_address_decode;

  slv_hsel <= slv_hsel_sgn;

  -- Check if granted access
  p_select_slave : process (hclk, hreset_n)

    -- Index the selected slave.
    variable slv_idx : integer;

  begin

    if (hreset_n = '0') then
      slave_sel <= (others => '0');
    elsif (rising_edge(hclk)) then
      if (mst_hready = '1') then
        slv_idx := onehot2int(slv_hsel_sgn);
        if (slv_idx >= 0) then
          slave_sel <= std_logic_vector(to_unsigned(slv_idx, SLAVES_BITS));
        else
          slave_sel <= (others => '0');
        end if;
      end if;
    end if;

  end process p_select_slave;

  -- Outgoing data (to slaves)
  mux_sel <= not access_pending_s;

  slv_haddr     <= mst_haddr
                   when mux_sel = '1' else haddr_q;
  slv_hwdata    <= mst_hwdata
                   when mux_sel = '1' else hwdata_q;
  slv_hwrite    <= mst_hwrite
                   when mux_sel = '1' else hwrite_q;
  slv_hsize     <= mst_hsize
                   when mux_sel = '1' else hsize_q;
  slv_hburst    <= mst_hburst
                   when mux_sel = '1' else hburst_q;
  slv_hprot     <= mst_hprot
                   when mux_sel = '1' else hprot_q;
  slv_htrans    <= mst_htrans
                   when mux_sel = '1' else HTRANS_NONSEQ
                   when htrans_q = HTRANS_SEQ and hburst_q = HBURST_INCR else htrans_q;
  slv_hmastlock <= mst_hmastlock
                   when mux_sel = '1' else hmastlock_q;
  slv_hreadyout <= mst_hready and reduce_or(current_hsel and slv_hready)
                   when mux_sel = '1' else slv_hready(to_integer(unsigned(slave_sel))); -- slave's HREADYOUT is driven by master's HREADY (mst_HREADY -> slv_HREADYOUT)
  slv_priority  <= mst_priority
                   when mux_sel = '1' else priority_q;

  -- Incoming data (to masters)
  mst_hrdata    <= slv_hrdata(to_integer(unsigned(slave_sel)));
  mst_hreadyout <= slv_hready(to_integer(unsigned(slave_sel)))
                   when access_granted_s = '1' else local_hreadyout; -- master's HREADYOUT is driven by slave's HREADY (slv_HREADY -> mst_HREADYOUT)
  mst_hresp     <= slv_hresp(to_integer(unsigned(slave_sel)))
                   when access_granted_s = '1' else HRESP_OKAY;

end architecture rtl;
