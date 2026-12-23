-- AHB4 master/slave interconnect.
-- All ports share the bus clock and a synchronous reset.
-- s_* connects initiators. m_* connects targets. Port zero occupies the low bits.
-- Configure one nonoverlapping base/mask window per enabled target.
-- Set TARGET_ENABLE only for populated ports. Keep the map stable during transfers.
-- Addresses and bus attributes retain the UART bus conventions.
-- Windows cover at least one aligned 32-bit word.
-- Each initiator has a one-entry address buffer. Connect its HREADY to its HREADYOUT
-- through the upstream response mux. HWDATA remains with the initiator until completion.
-- Supports unlocked single NONSEQ transfers. Other transfer types receive a two-cycle ERROR.

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;

-- Route AHB4 transfers between the configured masters and slaves.

entity peripheral_msi_ahb4 is
  generic (
    -- Port counts and interface dimensions.
    MASTERS : positive := 2;
    TARGETS : positive := 2
  );
  port (
    -- Shared clock and reset.
    hclk     : in    std_logic;
    hreset_n : in    std_logic;

    -- Initiator-facing bus ports.
    s_hsel      : in    std_logic_vector(MASTERS - 1 downto 0);
    s_haddr     : in    std_logic_vector(MASTERS * 32 - 1 downto 0);
    s_htrans    : in    std_logic_vector(MASTERS * 2 - 1 downto 0);
    s_hwrite    : in    std_logic_vector(MASTERS - 1 downto 0);
    s_hsize     : in    std_logic_vector(MASTERS * 3 - 1 downto 0);
    s_hburst    : in    std_logic_vector(MASTERS * 3 - 1 downto 0);
    s_hprot     : in    std_logic_vector(MASTERS * 4 - 1 downto 0);
    s_hmastlock : in    std_logic_vector(MASTERS - 1 downto 0);
    s_hwdata    : in    std_logic_vector(MASTERS * 32 - 1 downto 0);
    s_hready    : in    std_logic_vector(MASTERS - 1 downto 0);
    s_hrdata    : out   std_logic_vector(MASTERS * 32 - 1 downto 0);
    s_hreadyout : out   std_logic_vector(MASTERS - 1 downto 0);
    s_hresp     : out   std_logic_vector(MASTERS - 1 downto 0);

    -- Target-facing bus ports.
    m_hsel      : out   std_logic_vector(TARGETS - 1 downto 0);
    m_haddr     : out   std_logic_vector(TARGETS * 32 - 1 downto 0);
    m_htrans    : out   std_logic_vector(TARGETS * 2 - 1 downto 0);
    m_hwrite    : out   std_logic_vector(TARGETS - 1 downto 0);
    m_hsize     : out   std_logic_vector(TARGETS * 3 - 1 downto 0);
    m_hburst    : out   std_logic_vector(TARGETS * 3 - 1 downto 0);
    m_hprot     : out   std_logic_vector(TARGETS * 4 - 1 downto 0);
    m_hmastlock : out   std_logic_vector(TARGETS - 1 downto 0);
    m_hwdata    : out   std_logic_vector(TARGETS * 32 - 1 downto 0);
    m_hready    : out   std_logic_vector(TARGETS - 1 downto 0);
    m_hrdata    : in    std_logic_vector(TARGETS * 32 - 1 downto 0);
    m_hreadyout : in    std_logic_vector(TARGETS - 1 downto 0);
    m_hresp     : in    std_logic_vector(TARGETS - 1 downto 0);

    -- Target address windows.
    target_base   : in    std_logic_vector(TARGETS * 32 - 1 downto 0);
    target_mask   : in    std_logic_vector(TARGETS * 32 - 1 downto 0);
    target_enable : in    std_logic_vector(TARGETS - 1 downto 0)
  );
end entity peripheral_msi_ahb4;

-- Model transfer selection and response routing across the configured ports.

architecture model of peripheral_msi_ahb4 is

  -- Enumerate the transfer and response phases.

  type state_t is (STATE_IDLE, STATE_ADDRESS_PHASE, STATE_DATA_PHASE, STATE_ERROR_FIRST, STATE_ERROR_LAST);

  -- Track the current transfer and its saved control and data.
  signal state             : state_t;
  signal d_state           : state_t;
  signal rr                : integer;
  signal d_rr              : integer;
  signal owner             : integer;
  signal d_owner           : integer;
  signal target            : integer;
  signal d_target          : integer;
  signal saved_haddr       : std_logic_vector(MASTERS * 32 - 1 downto 0);
  signal d_saved_haddr     : std_logic_vector(MASTERS * 32 - 1 downto 0);
  signal saved_htrans      : std_logic_vector(MASTERS * 2 - 1 downto 0);
  signal d_saved_htrans    : std_logic_vector(MASTERS * 2 - 1 downto 0);
  signal saved_hwrite      : std_logic_vector(MASTERS - 1 downto 0);
  signal d_saved_hwrite    : std_logic_vector(MASTERS - 1 downto 0);
  signal saved_hsize       : std_logic_vector(MASTERS * 3 - 1 downto 0);
  signal d_saved_hsize     : std_logic_vector(MASTERS * 3 - 1 downto 0);
  signal saved_hburst      : std_logic_vector(MASTERS * 3 - 1 downto 0);
  signal d_saved_hburst    : std_logic_vector(MASTERS * 3 - 1 downto 0);
  signal saved_hprot       : std_logic_vector(MASTERS * 4 - 1 downto 0);
  signal d_saved_hprot     : std_logic_vector(MASTERS * 4 - 1 downto 0);
  signal saved_hmastlock   : std_logic_vector(MASTERS - 1 downto 0);
  signal d_saved_hmastlock : std_logic_vector(MASTERS - 1 downto 0);
  signal pending           : std_logic_vector(MASTERS - 1 downto 0);
  signal d_pending         : std_logic_vector(MASTERS - 1 downto 0);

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
        if match /= -1 or (span and (span + 1)) /= 0 or span(1 downto 0) /= 3 or
           unsigned(first_addr) < low_addr or unsigned(last_addr) > high_addr then
          return -1;
        end if;
        match := t;
      end if;

    end loop;

    return match;

  end function decode_range;

begin

  -- Route the selected request and response combinationally.
  p_route_bus : process (all)

    -- Compute the state for the next clock edge.
    variable next_state           : state_t;
    variable next_rr              : integer;
    variable next_owner           : integer;
    variable next_target          : integer;
    variable next_saved_haddr     : std_logic_vector(MASTERS * 32 - 1 downto 0);
    variable next_saved_htrans    : std_logic_vector(MASTERS * 2 - 1 downto 0);
    variable next_saved_hwrite    : std_logic_vector(MASTERS - 1 downto 0);
    variable next_saved_hsize     : std_logic_vector(MASTERS * 3 - 1 downto 0);
    variable next_saved_hburst    : std_logic_vector(MASTERS * 3 - 1 downto 0);
    variable next_saved_hprot     : std_logic_vector(MASTERS * 4 - 1 downto 0);
    variable next_saved_hmastlock : std_logic_vector(MASTERS - 1 downto 0);
    variable next_pending         : std_logic_vector(MASTERS - 1 downto 0);
    variable winner               : integer;
    variable index                : integer;
    variable route                : integer;
    variable completed            : integer;

  begin

    -- Idle outputs are inactive. State and buffered payload persist until updated.
    s_hrdata             <= (others => '0');
    s_hreadyout          <= (others => '0');
    s_hresp              <= (others => '0');
    m_hsel               <= (others => '0');
    m_haddr              <= (others => '0');
    m_htrans             <= (others => '0');
    m_hwrite             <= (others => '0');
    m_hsize              <= (others => '0');
    m_hburst             <= (others => '0');
    m_hprot              <= (others => '0');
    m_hmastlock          <= (others => '0');
    m_hwdata             <= (others => '0');
    m_hready             <= (others => '0');
    next_state           := state;
    next_rr              := rr;
    next_owner           := owner;
    next_target          := target;
    next_saved_haddr     := saved_haddr;
    next_saved_htrans    := saved_htrans;
    next_saved_hwrite    := saved_hwrite;
    next_saved_hsize     := saved_hsize;
    next_saved_hburst    := saved_hburst;
    next_saved_hprot     := saved_hprot;
    next_saved_hmastlock := saved_hmastlock;
    next_pending         := pending;
    winner               := -1;
    index                := 0;
    route                := -1;
    completed            := -1;

    if (hreset_n /= '0') then

      case state is

        when STATE_IDLE =>

          -- Search from the round-robin pointer and select the first pending initiator.
          for offset in 0 to MASTERS - 1 loop

            index := (rr + offset) mod MASTERS;
            if ((winner = -1) and (pending(index) = '1')) then
              winner := index;
            end if;

          end loop;

          if winner >= 0 then
            route      := decode_range(saved_haddr(winner * 32 + 32 - 1 downto winner * 32),
                                       saved_haddr(winner * 32 + 32 - 1 downto winner * 32), target_base, target_mask,
                                       target_enable);
            next_owner := winner;
            next_rr    := (winner + 1) mod MASTERS;
            if (route < 0 or to_integer(unsigned(saved_hsize(winner * 3 + 3 - 1 downto winner * 3))) > 2
                or (saved_hburst(winner * 3 + 3 - 1 downto winner * 3) /= "000")
                or (saved_htrans(winner * 2 + 2 - 1 downto winner * 2) /= "10")
                or (saved_hmastlock(winner) = '1')) then
              next_state := STATE_ERROR_FIRST;
            else
              next_target := route;
              next_state  := STATE_ADDRESS_PHASE;
            end if;
          end if;

        when STATE_ADDRESS_PHASE =>

          -- Launch the selected address. The downstream port has no older transfer.
          m_hready(target)                                 <= '1';
          m_hsel(target)                                   <= '1';
          m_haddr(target * 32 + 32 - 1 downto target * 32) <= saved_haddr(owner * 32 + 32 - 1 downto owner * 32);
          m_htrans(target * 2 + 2 - 1 downto target * 2)   <= saved_htrans(owner * 2 + 2 - 1 downto owner * 2);
          m_hwrite(target)                                 <= saved_hwrite(owner);
          m_hsize(target * 3 + 3 - 1 downto target * 3)    <= saved_hsize(owner * 3 + 3 - 1 downto owner * 3);
          m_hburst(target * 3 + 3 - 1 downto target * 3)   <= saved_hburst(owner * 3 + 3 - 1 downto owner * 3);
          m_hprot(target * 4 + 4 - 1 downto target * 4)    <= saved_hprot(owner * 4 + 4 - 1 downto owner * 4);
          m_hmastlock(target)                              <= saved_hmastlock(owner);
          next_state                                       := STATE_DATA_PHASE;

        when STATE_DATA_PHASE =>

          m_hwdata(target * 32 + 32 - 1 downto target * 32) <= s_hwdata(owner * 32 + 32 - 1 downto owner * 32);
          s_hrdata(owner * 32 + 32 - 1 downto owner * 32)   <= m_hrdata(target * 32 + 32 - 1 downto target * 32);
          s_hresp(owner)                                    <= m_hresp(target);
          if (m_hreadyout(target) = '1') then
            completed := owner;
            if (s_hready(owner) = '1') then
              m_hready(target) <= '1';
              next_state       := STATE_IDLE;
            end if;
          end if;

        when STATE_ERROR_FIRST =>

          s_hresp(owner) <= '1';
          next_state     := STATE_ERROR_LAST;

        when STATE_ERROR_LAST =>

          s_hresp(owner) <= '1';
          completed      := owner;
          if (s_hready(owner) = '1') then
            next_state := STATE_IDLE;
          end if;

      end case;

      -- Accept a new address when the buffer is free or the preceding data phase completes.
      for i in 0 to MASTERS - 1 loop

        if ((pending(i) = '0') or (completed = i)) then
          s_hreadyout(i) <= '1';
          if (s_hready(i) = '1') then
            next_pending(i) := '0';
            if ((s_hsel(i) = '1') and (s_htrans((i * 2) + 1) = '1')) then
              next_saved_haddr(i * 32 + 32 - 1 downto i * 32) := s_haddr(i * 32 + 32 - 1 downto i * 32);
              next_saved_htrans(i * 2 + 2 - 1 downto i * 2)   := s_htrans(i * 2 + 2 - 1 downto i * 2);
              next_saved_hwrite(i)                            := s_hwrite(i);
              next_saved_hsize(i * 3 + 3 - 1 downto i * 3)    := s_hsize(i * 3 + 3 - 1 downto i * 3);
              next_saved_hburst(i * 3 + 3 - 1 downto i * 3)   := s_hburst(i * 3 + 3 - 1 downto i * 3);
              next_saved_hprot(i * 4 + 4 - 1 downto i * 4)    := s_hprot(i * 4 + 4 - 1 downto i * 4);
              next_saved_hmastlock(i)                         := s_hmastlock(i);
              next_pending(i)                                 := '1';
            end if;
          end if;
        end if;

      end loop;

    end if;

    d_state           <= next_state;
    d_rr              <= next_rr;
    d_owner           <= next_owner;
    d_target          <= next_target;
    d_saved_haddr     <= next_saved_haddr;
    d_saved_htrans    <= next_saved_htrans;
    d_saved_hwrite    <= next_saved_hwrite;
    d_saved_hsize     <= next_saved_hsize;
    d_saved_hburst    <= next_saved_hburst;
    d_saved_hprot     <= next_saved_hprot;
    d_saved_hmastlock <= next_saved_hmastlock;
    d_pending         <= next_pending;

  end process p_route_bus;

  -- Commit the route and transaction state together on the bus clock edge.
  p_registers : process (hclk)
  begin

    if rising_edge(hclk) then
      if (hreset_n = '0') then
        state           <= STATE_IDLE;
        rr              <= 0;
        owner           <= 0;
        target          <= 0;
        saved_haddr     <= (others => '0');
        saved_htrans    <= (others => '0');
        saved_hwrite    <= (others => '0');
        saved_hsize     <= (others => '0');
        saved_hburst    <= (others => '0');
        saved_hprot     <= (others => '0');
        saved_hmastlock <= (others => '0');
        pending         <= (others => '0');
      else
        state           <= d_state;
        rr              <= d_rr;
        owner           <= d_owner;
        target          <= d_target;
        saved_haddr     <= d_saved_haddr;
        saved_htrans    <= d_saved_htrans;
        saved_hwrite    <= d_saved_hwrite;
        saved_hsize     <= d_saved_hsize;
        saved_hburst    <= d_saved_hburst;
        saved_hprot     <= d_saved_hprot;
        saved_hmastlock <= d_saved_hmastlock;
        pending         <= d_pending;
      end if;
    end if;

  end process p_registers;

end architecture model;
