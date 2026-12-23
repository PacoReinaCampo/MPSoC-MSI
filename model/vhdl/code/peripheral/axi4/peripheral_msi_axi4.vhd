-- AXI4 master/slave interconnect.
-- All ports share the bus clock and a synchronous reset.
-- s_* connects initiators. m_* connects targets. Port zero occupies the low bits.
-- Configure one nonoverlapping base/mask window per enabled target.
-- Set TARGET_ENABLE only for populated ports. Keep the map stable during transfers.
-- Addresses and bus attributes retain the UART bus conventions.
-- One burst is outstanding across all initiators. Read and write grants alternate
-- when both channels are pending at the same initiator.
-- Exclusive accesses and bursts outside one address window return DECERR.
-- W can arrive early and is backpressured until the AW route is known.

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;

-- Route AXI4 transfers between the configured masters and slaves.

entity peripheral_msi_axi4 is
  generic (
    -- Port counts and interface dimensions.
    MASTERS  : positive := 2;
    TARGETS  : positive := 2;
    ID_WIDTH : positive := 4
  );
  port (
    -- Shared clock and reset.
    aclk     : in    std_logic;
    areset_n : in    std_logic;

    -- Initiator-facing bus ports.
    s_awid     : in    std_logic_vector(MASTERS * ID_WIDTH - 1 downto 0);
    s_awaddr   : in    std_logic_vector(MASTERS * 32 - 1 downto 0);
    s_awlen    : in    std_logic_vector(MASTERS * 8 - 1 downto 0);
    s_awsize   : in    std_logic_vector(MASTERS * 3 - 1 downto 0);
    s_awburst  : in    std_logic_vector(MASTERS * 2 - 1 downto 0);
    s_awlock   : in    std_logic_vector(MASTERS - 1 downto 0);
    s_awcache  : in    std_logic_vector(MASTERS * 4 - 1 downto 0);
    s_awprot   : in    std_logic_vector(MASTERS * 3 - 1 downto 0);
    s_awqos    : in    std_logic_vector(MASTERS * 4 - 1 downto 0);
    s_awregion : in    std_logic_vector(MASTERS * 4 - 1 downto 0);
    s_awvalid  : in    std_logic_vector(MASTERS - 1 downto 0);
    s_awready  : out   std_logic_vector(MASTERS - 1 downto 0);
    s_wdata    : in    std_logic_vector(MASTERS * 32 - 1 downto 0);
    s_wstrb    : in    std_logic_vector(MASTERS * 4 - 1 downto 0);
    s_wlast    : in    std_logic_vector(MASTERS - 1 downto 0);
    s_wvalid   : in    std_logic_vector(MASTERS - 1 downto 0);
    s_wready   : out   std_logic_vector(MASTERS - 1 downto 0);
    s_bid      : out   std_logic_vector(MASTERS * ID_WIDTH - 1 downto 0);
    s_bresp    : out   std_logic_vector(MASTERS * 2 - 1 downto 0);
    s_bvalid   : out   std_logic_vector(MASTERS - 1 downto 0);
    s_bready   : in    std_logic_vector(MASTERS - 1 downto 0);
    s_arid     : in    std_logic_vector(MASTERS * ID_WIDTH - 1 downto 0);
    s_araddr   : in    std_logic_vector(MASTERS * 32 - 1 downto 0);
    s_arlen    : in    std_logic_vector(MASTERS * 8 - 1 downto 0);
    s_arsize   : in    std_logic_vector(MASTERS * 3 - 1 downto 0);
    s_arburst  : in    std_logic_vector(MASTERS * 2 - 1 downto 0);
    s_arlock   : in    std_logic_vector(MASTERS - 1 downto 0);
    s_arcache  : in    std_logic_vector(MASTERS * 4 - 1 downto 0);
    s_arprot   : in    std_logic_vector(MASTERS * 3 - 1 downto 0);
    s_arqos    : in    std_logic_vector(MASTERS * 4 - 1 downto 0);
    s_arregion : in    std_logic_vector(MASTERS * 4 - 1 downto 0);
    s_arvalid  : in    std_logic_vector(MASTERS - 1 downto 0);
    s_arready  : out   std_logic_vector(MASTERS - 1 downto 0);
    s_rid      : out   std_logic_vector(MASTERS * ID_WIDTH - 1 downto 0);
    s_rdata    : out   std_logic_vector(MASTERS * 32 - 1 downto 0);
    s_rresp    : out   std_logic_vector(MASTERS * 2 - 1 downto 0);
    s_rlast    : out   std_logic_vector(MASTERS - 1 downto 0);
    s_rvalid   : out   std_logic_vector(MASTERS - 1 downto 0);
    s_rready   : in    std_logic_vector(MASTERS - 1 downto 0);

    -- Target-facing bus ports.
    m_awid     : out   std_logic_vector(TARGETS * ID_WIDTH - 1 downto 0);
    m_awaddr   : out   std_logic_vector(TARGETS * 32 - 1 downto 0);
    m_awlen    : out   std_logic_vector(TARGETS * 8 - 1 downto 0);
    m_awsize   : out   std_logic_vector(TARGETS * 3 - 1 downto 0);
    m_awburst  : out   std_logic_vector(TARGETS * 2 - 1 downto 0);
    m_awlock   : out   std_logic_vector(TARGETS - 1 downto 0);
    m_awcache  : out   std_logic_vector(TARGETS * 4 - 1 downto 0);
    m_awprot   : out   std_logic_vector(TARGETS * 3 - 1 downto 0);
    m_awqos    : out   std_logic_vector(TARGETS * 4 - 1 downto 0);
    m_awregion : out   std_logic_vector(TARGETS * 4 - 1 downto 0);
    m_awvalid  : out   std_logic_vector(TARGETS - 1 downto 0);
    m_awready  : in    std_logic_vector(TARGETS - 1 downto 0);
    m_wdata    : out   std_logic_vector(TARGETS * 32 - 1 downto 0);
    m_wstrb    : out   std_logic_vector(TARGETS * 4 - 1 downto 0);
    m_wlast    : out   std_logic_vector(TARGETS - 1 downto 0);
    m_wvalid   : out   std_logic_vector(TARGETS - 1 downto 0);
    m_wready   : in    std_logic_vector(TARGETS - 1 downto 0);
    m_bid      : in    std_logic_vector(TARGETS * ID_WIDTH - 1 downto 0);
    m_bresp    : in    std_logic_vector(TARGETS * 2 - 1 downto 0);
    m_bvalid   : in    std_logic_vector(TARGETS - 1 downto 0);
    m_bready   : out   std_logic_vector(TARGETS - 1 downto 0);
    m_arid     : out   std_logic_vector(TARGETS * ID_WIDTH - 1 downto 0);
    m_araddr   : out   std_logic_vector(TARGETS * 32 - 1 downto 0);
    m_arlen    : out   std_logic_vector(TARGETS * 8 - 1 downto 0);
    m_arsize   : out   std_logic_vector(TARGETS * 3 - 1 downto 0);
    m_arburst  : out   std_logic_vector(TARGETS * 2 - 1 downto 0);
    m_arlock   : out   std_logic_vector(TARGETS - 1 downto 0);
    m_arcache  : out   std_logic_vector(TARGETS * 4 - 1 downto 0);
    m_arprot   : out   std_logic_vector(TARGETS * 3 - 1 downto 0);
    m_arqos    : out   std_logic_vector(TARGETS * 4 - 1 downto 0);
    m_arregion : out   std_logic_vector(TARGETS * 4 - 1 downto 0);
    m_arvalid  : out   std_logic_vector(TARGETS - 1 downto 0);
    m_arready  : in    std_logic_vector(TARGETS - 1 downto 0);
    m_rid      : in    std_logic_vector(TARGETS * ID_WIDTH - 1 downto 0);
    m_rdata    : in    std_logic_vector(TARGETS * 32 - 1 downto 0);
    m_rresp    : in    std_logic_vector(TARGETS * 2 - 1 downto 0);
    m_rlast    : in    std_logic_vector(TARGETS - 1 downto 0);
    m_rvalid   : in    std_logic_vector(TARGETS - 1 downto 0);
    m_rready   : out   std_logic_vector(TARGETS - 1 downto 0);

    -- Target address windows.
    target_base   : in    std_logic_vector(TARGETS * 32 - 1 downto 0);
    target_mask   : in    std_logic_vector(TARGETS * 32 - 1 downto 0);
    target_enable : in    std_logic_vector(TARGETS - 1 downto 0)
  );
end entity peripheral_msi_axi4;

-- Model transfer selection and response routing across the configured ports.

architecture model of peripheral_msi_axi4 is

  -- Enumerate the transfer and response phases.

  type state_t is (STATE_IDLE, STATE_SEND_AW, STATE_SEND_W, STATE_WAIT_B, STATE_SEND_AR, STATE_WAIT_R, STATE_DROP_W, STATE_ERROR_B, STATE_ERROR_R);

  -- Track the current transfer and its saved control and data.
  signal state            : state_t;
  signal d_state          : state_t;
  signal rr               : integer;
  signal d_rr             : integer;
  signal owner            : integer;
  signal d_owner          : integer;
  signal target           : integer;
  signal d_target         : integer;
  signal prefer_read      : std_logic_vector(MASTERS - 1 downto 0);
  signal d_prefer_read    : std_logic_vector(MASTERS - 1 downto 0);
  signal beats_left       : integer;
  signal d_beats_left     : integer;
  signal saved_awid       : std_logic_vector(ID_WIDTH - 1 downto 0);
  signal d_saved_awid     : std_logic_vector(ID_WIDTH - 1 downto 0);
  signal saved_awaddr     : std_logic_vector(32 - 1 downto 0);
  signal d_saved_awaddr   : std_logic_vector(32 - 1 downto 0);
  signal saved_awlen      : std_logic_vector(8 - 1 downto 0);
  signal d_saved_awlen    : std_logic_vector(8 - 1 downto 0);
  signal saved_awsize     : std_logic_vector(3 - 1 downto 0);
  signal d_saved_awsize   : std_logic_vector(3 - 1 downto 0);
  signal saved_awburst    : std_logic_vector(2 - 1 downto 0);
  signal d_saved_awburst  : std_logic_vector(2 - 1 downto 0);
  signal saved_awlock     : std_logic;
  signal d_saved_awlock   : std_logic;
  signal saved_awcache    : std_logic_vector(4 - 1 downto 0);
  signal d_saved_awcache  : std_logic_vector(4 - 1 downto 0);
  signal saved_awprot     : std_logic_vector(3 - 1 downto 0);
  signal d_saved_awprot   : std_logic_vector(3 - 1 downto 0);
  signal saved_awqos      : std_logic_vector(4 - 1 downto 0);
  signal d_saved_awqos    : std_logic_vector(4 - 1 downto 0);
  signal saved_awregion   : std_logic_vector(4 - 1 downto 0);
  signal d_saved_awregion : std_logic_vector(4 - 1 downto 0);
  signal saved_arid       : std_logic_vector(ID_WIDTH - 1 downto 0);
  signal d_saved_arid     : std_logic_vector(ID_WIDTH - 1 downto 0);
  signal saved_araddr     : std_logic_vector(32 - 1 downto 0);
  signal d_saved_araddr   : std_logic_vector(32 - 1 downto 0);
  signal saved_arlen      : std_logic_vector(8 - 1 downto 0);
  signal d_saved_arlen    : std_logic_vector(8 - 1 downto 0);
  signal saved_arsize     : std_logic_vector(3 - 1 downto 0);
  signal d_saved_arsize   : std_logic_vector(3 - 1 downto 0);
  signal saved_arburst    : std_logic_vector(2 - 1 downto 0);
  signal d_saved_arburst  : std_logic_vector(2 - 1 downto 0);
  signal saved_arlock     : std_logic;
  signal d_saved_arlock   : std_logic;
  signal saved_arcache    : std_logic_vector(4 - 1 downto 0);
  signal d_saved_arcache  : std_logic_vector(4 - 1 downto 0);
  signal saved_arprot     : std_logic_vector(3 - 1 downto 0);
  signal d_saved_arprot   : std_logic_vector(3 - 1 downto 0);
  signal saved_arqos      : std_logic_vector(4 - 1 downto 0);
  signal d_saved_arqos    : std_logic_vector(4 - 1 downto 0);
  signal saved_arregion   : std_logic_vector(4 - 1 downto 0);
  signal d_saved_arregion : std_logic_vector(4 - 1 downto 0);

  -- Match a whole inclusive interval to one enabled power-of-two address window.
  -- A mask contains high-order ones, followed by low-order zeros. Reject overlaps.

  function decode_range (
    -- Transfer bounds and target window configuration.
    first_addr : std_logic_vector(32 - 1 downto 0);
    last_addr : std_logic_vector(32 - 1 downto 0);
    bases : std_logic_vector;
    masks : std_logic_vector;
    enables : std_logic_vector
  ) return integer is

    -- Track address masks and window bounds.
    variable mask      : unsigned(32 - 1 downto 0);
    variable span      : unsigned(32 - 1 downto 0);
    variable low_addr  : unsigned(32 - 1 downto 0);
    variable high_addr : unsigned(32 - 1 downto 0);
    variable match     : integer := -1;

  begin

    for t in 0 to TARGETS - 1 loop

      mask      := unsigned(masks((t + 1) * 32 - 1 downto t * 32));
      span      := not mask;
      low_addr  := unsigned(bases((t + 1) * 32 - 1 downto t * 32)) and mask;
      high_addr := low_addr or span;

      if enables(t) = '1' and unsigned(first_addr) <= high_addr and
         unsigned(last_addr) >= low_addr then
        if match /= -1 or (span and (span + 1)) /= 0 or
           unsigned(first_addr) < low_addr or unsigned(last_addr) > high_addr then
          return -1;
        end if;
        match := t;
      end if;

    end loop;

    return match;

  end function decode_range;

  -- Compute all bytes covered by FIXED, INCR, or WRAP, without 32-bit overflow.

  function burst_target (
    -- Address, transfer length and target windows.
    addr : std_logic_vector(31 downto 0);
    len : std_logic_vector(7 downto 0);
    size : std_logic_vector(2 downto 0);
    burst : std_logic_vector(1 downto 0);
    lock : std_logic;
    bases : std_logic_vector;
    masks : std_logic_vector;
    enables : std_logic_vector
  ) return integer is

    -- Track the first and last byte of the transfer range.
    variable first_addr     : unsigned(32 downto 0);
    variable last_addr      : unsigned(32 downto 0);
    variable aligned        : unsigned(32 downto 0);
    variable bytes_per_beat : unsigned(32 downto 0);
    variable span           : unsigned(32 downto 0);
    variable beats          : positive;

  begin

    if lock = '1' or unsigned(size) > 2 or burst = "11" then
      return -1;
    end if;

    beats          := to_integer(unsigned(len)) + 1;
    bytes_per_beat := shift_left(to_unsigned(1, 33), to_integer(unsigned(size)));
    first_addr     := unsigned('0' & addr);
    aligned        := first_addr and not (bytes_per_beat - 1);
    span           := shift_left(to_unsigned(beats, 33), to_integer(unsigned(size)));

    case burst is

      when "00" =>

        if beats > 16 then
          return -1;
        end if;

        last_addr := aligned + bytes_per_beat - 1;

      when "01" =>

        last_addr := aligned + span - 1;

      when others =>

        if first_addr /= aligned or (beats /= 2 and beats /= 4 and beats /= 8 and beats /= 16) then
          return -1;
        end if;

        first_addr := aligned and not (span - 1);
        last_addr  := first_addr + span - 1;

    end case;

    if last_addr(32) = '1' or first_addr(31 downto 12) /= last_addr(31 downto 12) then
      return -1;
    end if;

    return decode_range(std_logic_vector(first_addr(31 downto 0)),
                            std_logic_vector(last_addr(31 downto 0)), bases, masks, enables);

  end function burst_target;

begin

  -- Route the selected request and response combinationally.
  p_route_bus : process (all)

    -- Compute the state for the next clock edge.
    variable next_state          : state_t;
    variable next_rr             : integer;
    variable next_owner          : integer;
    variable next_target         : integer;
    variable next_prefer_read    : std_logic_vector(MASTERS - 1 downto 0);
    variable next_beats_left     : integer;
    variable next_saved_awid     : std_logic_vector(ID_WIDTH - 1 downto 0);
    variable next_saved_awaddr   : std_logic_vector(32 - 1 downto 0);
    variable next_saved_awlen    : std_logic_vector(8 - 1 downto 0);
    variable next_saved_awsize   : std_logic_vector(3 - 1 downto 0);
    variable next_saved_awburst  : std_logic_vector(2 - 1 downto 0);
    variable next_saved_awlock   : std_logic;
    variable next_saved_awcache  : std_logic_vector(4 - 1 downto 0);
    variable next_saved_awprot   : std_logic_vector(3 - 1 downto 0);
    variable next_saved_awqos    : std_logic_vector(4 - 1 downto 0);
    variable next_saved_awregion : std_logic_vector(4 - 1 downto 0);
    variable next_saved_arid     : std_logic_vector(ID_WIDTH - 1 downto 0);
    variable next_saved_araddr   : std_logic_vector(32 - 1 downto 0);
    variable next_saved_arlen    : std_logic_vector(8 - 1 downto 0);
    variable next_saved_arsize   : std_logic_vector(3 - 1 downto 0);
    variable next_saved_arburst  : std_logic_vector(2 - 1 downto 0);
    variable next_saved_arlock   : std_logic;
    variable next_saved_arcache  : std_logic_vector(4 - 1 downto 0);
    variable next_saved_arprot   : std_logic_vector(3 - 1 downto 0);
    variable next_saved_arqos    : std_logic_vector(4 - 1 downto 0);
    variable next_saved_arregion : std_logic_vector(4 - 1 downto 0);
    variable winner              : integer;
    variable index               : integer;
    variable route               : integer;

  begin

    -- Idle outputs are inactive. State and buffered payload persist until updated.
    s_awready           <= (others => '0');
    s_wready            <= (others => '0');
    s_bid               <= (others => '0');
    s_bresp             <= (others => '0');
    s_bvalid            <= (others => '0');
    s_arready           <= (others => '0');
    s_rid               <= (others => '0');
    s_rdata             <= (others => '0');
    s_rresp             <= (others => '0');
    s_rlast             <= (others => '0');
    s_rvalid            <= (others => '0');
    m_awid              <= (others => '0');
    m_awaddr            <= (others => '0');
    m_awlen             <= (others => '0');
    m_awsize            <= (others => '0');
    m_awburst           <= (others => '0');
    m_awlock            <= (others => '0');
    m_awcache           <= (others => '0');
    m_awprot            <= (others => '0');
    m_awqos             <= (others => '0');
    m_awregion          <= (others => '0');
    m_awvalid           <= (others => '0');
    m_wdata             <= (others => '0');
    m_wstrb             <= (others => '0');
    m_wlast             <= (others => '0');
    m_wvalid            <= (others => '0');
    m_bready            <= (others => '0');
    m_arid              <= (others => '0');
    m_araddr            <= (others => '0');
    m_arlen             <= (others => '0');
    m_arsize            <= (others => '0');
    m_arburst           <= (others => '0');
    m_arlock            <= (others => '0');
    m_arcache           <= (others => '0');
    m_arprot            <= (others => '0');
    m_arqos             <= (others => '0');
    m_arregion          <= (others => '0');
    m_arvalid           <= (others => '0');
    m_rready            <= (others => '0');
    next_state          := state;
    next_rr             := rr;
    next_owner          := owner;
    next_target         := target;
    next_prefer_read    := prefer_read;
    next_beats_left     := beats_left;
    next_saved_awid     := saved_awid;
    next_saved_awaddr   := saved_awaddr;
    next_saved_awlen    := saved_awlen;
    next_saved_awsize   := saved_awsize;
    next_saved_awburst  := saved_awburst;
    next_saved_awlock   := saved_awlock;
    next_saved_awcache  := saved_awcache;
    next_saved_awprot   := saved_awprot;
    next_saved_awqos    := saved_awqos;
    next_saved_awregion := saved_awregion;
    next_saved_arid     := saved_arid;
    next_saved_araddr   := saved_araddr;
    next_saved_arlen    := saved_arlen;
    next_saved_arsize   := saved_arsize;
    next_saved_arburst  := saved_arburst;
    next_saved_arlock   := saved_arlock;
    next_saved_arcache  := saved_arcache;
    next_saved_arprot   := saved_arprot;
    next_saved_arqos    := saved_arqos;
    next_saved_arregion := saved_arregion;
    winner              := -1;
    index               := 0;
    route               := -1;

    if (areset_n /= '0') then

      case state is

        when STATE_IDLE =>

          -- Search from the round-robin pointer and select the first pending initiator.
          for offset in 0 to MASTERS - 1 loop

            index := (rr + offset) mod MASTERS;
            if ((winner = -1) and ((s_awvalid(index) = '1') or (s_arvalid(index) = '1'))) then
              winner := index;
            end if;

          end loop;

          if winner >= 0 then
            next_owner := winner;
            next_rr    := (winner + 1) mod MASTERS;
            if ((s_arvalid(winner) = '1') and ((prefer_read(winner) = '1')
                                               or (s_awvalid(winner) = '0'))) then
              s_arready(winner)        <= '1';
              next_saved_arid          := s_arid(winner * ID_WIDTH + ID_WIDTH - 1 downto winner * ID_WIDTH);
              next_saved_araddr        := s_araddr(winner * 32 + 32 - 1 downto winner * 32);
              next_saved_arlen         := s_arlen(winner * 8 + 8 - 1 downto winner * 8);
              next_saved_arsize        := s_arsize(winner * 3 + 3 - 1 downto winner * 3);
              next_saved_arburst       := s_arburst(winner * 2 + 2 - 1 downto winner * 2);
              next_saved_arlock        := s_arlock(winner);
              next_saved_arcache       := s_arcache(winner * 4 + 4 - 1 downto winner * 4);
              next_saved_arprot        := s_arprot(winner * 3 + 3 - 1 downto winner * 3);
              next_saved_arqos         := s_arqos(winner * 4 + 4 - 1 downto winner * 4);
              next_saved_arregion      := s_arregion(winner * 4 + 4 - 1 downto winner * 4);
              next_prefer_read(winner) := '0';
              route                    := burst_target(s_araddr(winner * 32 + 32 - 1 downto winner * 32),
                                                       s_arlen(winner * 8 + 8 - 1 downto winner * 8),
                                                       s_arsize(winner * 3 + 3 - 1 downto winner * 3),
                                                       s_arburst(winner * 2 + 2 - 1 downto winner * 2), s_arlock(winner), target_base,
                                                       target_mask, target_enable);
              next_beats_left          := to_integer(unsigned(s_arlen(winner * 8 + 8 - 1 downto winner * 8))) + 1;
              if route < 0 then
                next_state := STATE_ERROR_R;
              else
                next_target := route;
                next_state  := STATE_SEND_AR;
              end if;
            else
              s_awready(winner)        <= '1';
              next_saved_awid          := s_awid(winner * ID_WIDTH + ID_WIDTH - 1 downto winner * ID_WIDTH);
              next_saved_awaddr        := s_awaddr(winner * 32 + 32 - 1 downto winner * 32);
              next_saved_awlen         := s_awlen(winner * 8 + 8 - 1 downto winner * 8);
              next_saved_awsize        := s_awsize(winner * 3 + 3 - 1 downto winner * 3);
              next_saved_awburst       := s_awburst(winner * 2 + 2 - 1 downto winner * 2);
              next_saved_awlock        := s_awlock(winner);
              next_saved_awcache       := s_awcache(winner * 4 + 4 - 1 downto winner * 4);
              next_saved_awprot        := s_awprot(winner * 3 + 3 - 1 downto winner * 3);
              next_saved_awqos         := s_awqos(winner * 4 + 4 - 1 downto winner * 4);
              next_saved_awregion      := s_awregion(winner * 4 + 4 - 1 downto winner * 4);
              next_prefer_read(winner) := '1';
              route                    := burst_target(s_awaddr(winner * 32 + 32 - 1 downto winner * 32),
                                                       s_awlen(winner * 8 + 8 - 1 downto winner * 8),
                                                       s_awsize(winner * 3 + 3 - 1 downto winner * 3),
                                                       s_awburst(winner * 2 + 2 - 1 downto winner * 2), s_awlock(winner), target_base,
                                                       target_mask, target_enable);
              next_beats_left          := to_integer(unsigned(s_awlen(winner * 8 + 8 - 1 downto winner * 8))) + 1;
              if route < 0 then
                next_state := STATE_DROP_W;
              else
                next_target := route;
                next_state  := STATE_SEND_AW;
              end if;
            end if;
          end if;

        when STATE_SEND_AW =>

          m_awvalid(target)                                                 <= '1';
          m_awid(target * ID_WIDTH + ID_WIDTH - 1 downto target * ID_WIDTH) <= saved_awid;
          m_awaddr(target * 32 + 32 - 1 downto target * 32)                 <= saved_awaddr;
          m_awlen(target * 8 + 8 - 1 downto target * 8)                     <= saved_awlen;
          m_awsize(target * 3 + 3 - 1 downto target * 3)                    <= saved_awsize;
          m_awburst(target * 2 + 2 - 1 downto target * 2)                   <= saved_awburst;
          m_awlock(target)                                                  <= saved_awlock;
          m_awcache(target * 4 + 4 - 1 downto target * 4)                   <= saved_awcache;
          m_awprot(target * 3 + 3 - 1 downto target * 3)                    <= saved_awprot;
          m_awqos(target * 4 + 4 - 1 downto target * 4)                     <= saved_awqos;
          m_awregion(target * 4 + 4 - 1 downto target * 4)                  <= saved_awregion;
          if (m_awready(target) = '1') then
            next_state := STATE_SEND_W;
          end if;

        when STATE_SEND_AR =>

          m_arvalid(target)                                                 <= '1';
          m_arid(target * ID_WIDTH + ID_WIDTH - 1 downto target * ID_WIDTH) <= saved_arid;
          m_araddr(target * 32 + 32 - 1 downto target * 32)                 <= saved_araddr;
          m_arlen(target * 8 + 8 - 1 downto target * 8)                     <= saved_arlen;
          m_arsize(target * 3 + 3 - 1 downto target * 3)                    <= saved_arsize;
          m_arburst(target * 2 + 2 - 1 downto target * 2)                   <= saved_arburst;
          m_arlock(target)                                                  <= saved_arlock;
          m_arcache(target * 4 + 4 - 1 downto target * 4)                   <= saved_arcache;
          m_arprot(target * 3 + 3 - 1 downto target * 3)                    <= saved_arprot;
          m_arqos(target * 4 + 4 - 1 downto target * 4)                     <= saved_arqos;
          m_arregion(target * 4 + 4 - 1 downto target * 4)                  <= saved_arregion;
          if (m_arready(target) = '1') then
            next_state := STATE_WAIT_R;
          end if;

        when STATE_SEND_W =>

          m_wvalid(target)                                 <= s_wvalid(owner);
          m_wdata(target * 32 + 32 - 1 downto target * 32) <= s_wdata(owner * 32 + 32 - 1 downto owner * 32);
          m_wstrb(target * 4 + 4 - 1 downto target * 4)    <= s_wstrb(owner * 4 + 4 - 1 downto owner * 4);
          m_wlast(target)                                  <= s_wlast(owner);
          s_wready(owner)                                  <= m_wready(target);
          if ((s_wvalid(owner) = '1') and (m_wready(target) = '1') and (s_wlast(owner) = '1')) then
            next_state := STATE_WAIT_B;
          end if;

        when STATE_WAIT_B =>

          s_bvalid(owner)                                                <= m_bvalid(target);
          s_bid(owner * ID_WIDTH + ID_WIDTH - 1 downto owner * ID_WIDTH) <= m_bid(target * ID_WIDTH + ID_WIDTH - 1 downto target * ID_WIDTH);
          s_bresp(owner * 2 + 2 - 1 downto owner * 2)                    <= m_bresp(target * 2 + 2 - 1 downto target * 2);
          m_bready(target)                                               <= s_bready(owner);
          if ((m_bvalid(target) = '1') and (s_bready(owner) = '1')) then
            next_state := STATE_IDLE;
          end if;

        when STATE_WAIT_R =>

          s_rvalid(owner)                                                <= m_rvalid(target);
          s_rid(owner * ID_WIDTH + ID_WIDTH - 1 downto owner * ID_WIDTH) <= m_rid(target * ID_WIDTH + ID_WIDTH - 1 downto target * ID_WIDTH);
          s_rdata(owner * 32 + 32 - 1 downto owner * 32)                 <= m_rdata(target * 32 + 32 - 1 downto target * 32);
          s_rresp(owner * 2 + 2 - 1 downto owner * 2)                    <= m_rresp(target * 2 + 2 - 1 downto target * 2);
          s_rlast(owner)                                                 <= m_rlast(target);
          m_rready(target)                                               <= s_rready(owner);
          if ((m_rvalid(target) = '1') and (s_rready(owner) = '1') and (m_rlast(target) = '1')) then
            next_state := STATE_IDLE;
          end if;

        when STATE_DROP_W =>

          -- Consume every W beat for the rejected AW before issuing a single B response.
          s_wready(owner) <= '1';
          if (s_wvalid(owner) = '1') then
            next_beats_left := beats_left - 1;
            if (beats_left = 1) then
              next_state := STATE_ERROR_B;
            end if;
          end if;

        when STATE_ERROR_B =>

          s_bvalid(owner)                                                <= '1';
          s_bresp(owner * 2 + 2 - 1 downto owner * 2)                    <= "11";
          s_bid(owner * ID_WIDTH + ID_WIDTH - 1 downto owner * ID_WIDTH) <= saved_awid;
          if (s_bready(owner) = '1') then
            next_state := STATE_IDLE;
          end if;

        when STATE_ERROR_R =>

          -- Return the requested number of error beats under normal R backpressure.
          s_rvalid(owner)                                                <= '1';
          s_rresp(owner * 2 + 2 - 1 downto owner * 2)                    <= "11";
          s_rid(owner * ID_WIDTH + ID_WIDTH - 1 downto owner * ID_WIDTH) <= saved_arid;
          if (beats_left = 1) then
            s_rlast(owner) <= '1';
          end if;
          if (s_rready(owner) = '1') then
            next_beats_left := beats_left - 1;
            if (beats_left = 1) then
              next_state := STATE_IDLE;
            end if;
          end if;

      end case;

    end if;

    d_state          <= next_state;
    d_rr             <= next_rr;
    d_owner          <= next_owner;
    d_target         <= next_target;
    d_prefer_read    <= next_prefer_read;
    d_beats_left     <= next_beats_left;
    d_saved_awid     <= next_saved_awid;
    d_saved_awaddr   <= next_saved_awaddr;
    d_saved_awlen    <= next_saved_awlen;
    d_saved_awsize   <= next_saved_awsize;
    d_saved_awburst  <= next_saved_awburst;
    d_saved_awlock   <= next_saved_awlock;
    d_saved_awcache  <= next_saved_awcache;
    d_saved_awprot   <= next_saved_awprot;
    d_saved_awqos    <= next_saved_awqos;
    d_saved_awregion <= next_saved_awregion;
    d_saved_arid     <= next_saved_arid;
    d_saved_araddr   <= next_saved_araddr;
    d_saved_arlen    <= next_saved_arlen;
    d_saved_arsize   <= next_saved_arsize;
    d_saved_arburst  <= next_saved_arburst;
    d_saved_arlock   <= next_saved_arlock;
    d_saved_arcache  <= next_saved_arcache;
    d_saved_arprot   <= next_saved_arprot;
    d_saved_arqos    <= next_saved_arqos;
    d_saved_arregion <= next_saved_arregion;

  end process p_route_bus;

  -- Commit the route and transaction state together on the bus clock edge.
  p_registers : process (aclk)
  begin

    if rising_edge(aclk) then
      if (areset_n = '0') then
        state          <= STATE_IDLE;
        rr             <= 0;
        owner          <= 0;
        target         <= 0;
        prefer_read    <= (others => '0');
        beats_left     <= 0;
        saved_awid     <= (others => '0');
        saved_awaddr   <= (others => '0');
        saved_awlen    <= (others => '0');
        saved_awsize   <= (others => '0');
        saved_awburst  <= (others => '0');
        saved_awlock   <= '0';
        saved_awcache  <= (others => '0');
        saved_awprot   <= (others => '0');
        saved_awqos    <= (others => '0');
        saved_awregion <= (others => '0');
        saved_arid     <= (others => '0');
        saved_araddr   <= (others => '0');
        saved_arlen    <= (others => '0');
        saved_arsize   <= (others => '0');
        saved_arburst  <= (others => '0');
        saved_arlock   <= '0';
        saved_arcache  <= (others => '0');
        saved_arprot   <= (others => '0');
        saved_arqos    <= (others => '0');
        saved_arregion <= (others => '0');
      else
        state          <= d_state;
        rr             <= d_rr;
        owner          <= d_owner;
        target         <= d_target;
        prefer_read    <= d_prefer_read;
        beats_left     <= d_beats_left;
        saved_awid     <= d_saved_awid;
        saved_awaddr   <= d_saved_awaddr;
        saved_awlen    <= d_saved_awlen;
        saved_awsize   <= d_saved_awsize;
        saved_awburst  <= d_saved_awburst;
        saved_awlock   <= d_saved_awlock;
        saved_awcache  <= d_saved_awcache;
        saved_awprot   <= d_saved_awprot;
        saved_awqos    <= d_saved_awqos;
        saved_awregion <= d_saved_awregion;
        saved_arid     <= d_saved_arid;
        saved_araddr   <= d_saved_araddr;
        saved_arlen    <= d_saved_arlen;
        saved_arsize   <= d_saved_arsize;
        saved_arburst  <= d_saved_arburst;
        saved_arlock   <= d_saved_arlock;
        saved_arcache  <= d_saved_arcache;
        saved_arprot   <= d_saved_arprot;
        saved_arqos    <= d_saved_arqos;
        saved_arregion <= d_saved_arregion;
      end if;
    end if;

  end process p_registers;

end architecture model;
