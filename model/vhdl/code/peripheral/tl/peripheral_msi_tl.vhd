-- TileLink UL master/slave interconnect.
-- All ports share the bus clock and a synchronous reset.
-- s_* connects initiators. m_* connects targets. Port zero occupies the low bits.
-- Configure one nonoverlapping base/mask window per enabled target.
-- Set TARGET_ENABLE only for populated ports. Keep the map stable during transfers.
-- Addresses and bus attributes retain the UART bus conventions.
-- Windows cover at least one aligned 32-bit word.
-- One A request is outstanding. The saved payload stays stable until A completes.
-- A local denial preserves the request source, size, and response type.

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;

-- Route TileLink transfers between the configured masters and slaves.

entity peripheral_msi_tl is
  generic (
    -- Port counts and interface dimensions.
    MASTERS      : positive := 2;
    TARGETS      : positive := 2;
    SOURCE_WIDTH : positive := 4
  );
  port (
    -- Shared clock and reset.
    clk : in    std_logic;
    rst : in    std_logic;

    -- Initiator-facing bus ports.
    s_a_valid   : in    std_logic_vector(MASTERS - 1 downto 0);
    s_a_ready   : out   std_logic_vector(MASTERS - 1 downto 0);
    s_a_opcode  : in    std_logic_vector(MASTERS * 3 - 1 downto 0);
    s_a_param   : in    std_logic_vector(MASTERS * 3 - 1 downto 0);
    s_a_size    : in    std_logic_vector(MASTERS * 3 - 1 downto 0);
    s_a_source  : in    std_logic_vector(MASTERS * SOURCE_WIDTH - 1 downto 0);
    s_a_address : in    std_logic_vector(MASTERS * 32 - 1 downto 0);
    s_a_mask    : in    std_logic_vector(MASTERS * 4 - 1 downto 0);
    s_a_data    : in    std_logic_vector(MASTERS * 32 - 1 downto 0);
    s_a_corrupt : in    std_logic_vector(MASTERS - 1 downto 0);
    s_d_valid   : out   std_logic_vector(MASTERS - 1 downto 0);
    s_d_ready   : in    std_logic_vector(MASTERS - 1 downto 0);
    s_d_opcode  : out   std_logic_vector(MASTERS * 3 - 1 downto 0);
    s_d_param   : out   std_logic_vector(MASTERS * 2 - 1 downto 0);
    s_d_size    : out   std_logic_vector(MASTERS * 3 - 1 downto 0);
    s_d_source  : out   std_logic_vector(MASTERS * SOURCE_WIDTH - 1 downto 0);
    s_d_sink    : out   std_logic_vector(MASTERS - 1 downto 0);
    s_d_denied  : out   std_logic_vector(MASTERS - 1 downto 0);
    s_d_data    : out   std_logic_vector(MASTERS * 32 - 1 downto 0);
    s_d_corrupt : out   std_logic_vector(MASTERS - 1 downto 0);

    -- Target-facing bus ports.
    m_a_valid   : out   std_logic_vector(TARGETS - 1 downto 0);
    m_a_ready   : in    std_logic_vector(TARGETS - 1 downto 0);
    m_a_opcode  : out   std_logic_vector(TARGETS * 3 - 1 downto 0);
    m_a_param   : out   std_logic_vector(TARGETS * 3 - 1 downto 0);
    m_a_size    : out   std_logic_vector(TARGETS * 3 - 1 downto 0);
    m_a_source  : out   std_logic_vector(TARGETS * SOURCE_WIDTH - 1 downto 0);
    m_a_address : out   std_logic_vector(TARGETS * 32 - 1 downto 0);
    m_a_mask    : out   std_logic_vector(TARGETS * 4 - 1 downto 0);
    m_a_data    : out   std_logic_vector(TARGETS * 32 - 1 downto 0);
    m_a_corrupt : out   std_logic_vector(TARGETS - 1 downto 0);
    m_d_valid   : in    std_logic_vector(TARGETS - 1 downto 0);
    m_d_ready   : out   std_logic_vector(TARGETS - 1 downto 0);
    m_d_opcode  : in    std_logic_vector(TARGETS * 3 - 1 downto 0);
    m_d_param   : in    std_logic_vector(TARGETS * 2 - 1 downto 0);
    m_d_size    : in    std_logic_vector(TARGETS * 3 - 1 downto 0);
    m_d_source  : in    std_logic_vector(TARGETS * SOURCE_WIDTH - 1 downto 0);
    m_d_sink    : in    std_logic_vector(TARGETS - 1 downto 0);
    m_d_denied  : in    std_logic_vector(TARGETS - 1 downto 0);
    m_d_data    : in    std_logic_vector(TARGETS * 32 - 1 downto 0);
    m_d_corrupt : in    std_logic_vector(TARGETS - 1 downto 0);

    -- Target address windows.
    target_base   : in    std_logic_vector(TARGETS * 32 - 1 downto 0);
    target_mask   : in    std_logic_vector(TARGETS * 32 - 1 downto 0);
    target_enable : in    std_logic_vector(TARGETS - 1 downto 0)
  );
end entity peripheral_msi_tl;

-- Model transfer selection and response routing across the configured ports.

architecture model of peripheral_msi_tl is

  -- Enumerate the transfer and response phases.

  type state_t is (STATE_IDLE, STATE_SEND_A, STATE_WAIT_D, STATE_DENIED_D);

  -- Track the current transfer and its saved control and data.
  signal state             : state_t;
  signal d_state           : state_t;
  signal rr                : integer;
  signal d_rr              : integer;
  signal owner             : integer;
  signal d_owner           : integer;
  signal target            : integer;
  signal d_target          : integer;
  signal saved_a_opcode    : std_logic_vector(3 - 1 downto 0);
  signal d_saved_a_opcode  : std_logic_vector(3 - 1 downto 0);
  signal saved_a_param     : std_logic_vector(3 - 1 downto 0);
  signal d_saved_a_param   : std_logic_vector(3 - 1 downto 0);
  signal saved_a_size      : std_logic_vector(3 - 1 downto 0);
  signal d_saved_a_size    : std_logic_vector(3 - 1 downto 0);
  signal saved_a_source    : std_logic_vector(SOURCE_WIDTH - 1 downto 0);
  signal d_saved_a_source  : std_logic_vector(SOURCE_WIDTH - 1 downto 0);
  signal saved_a_address   : std_logic_vector(32 - 1 downto 0);
  signal d_saved_a_address : std_logic_vector(32 - 1 downto 0);
  signal saved_a_mask      : std_logic_vector(4 - 1 downto 0);
  signal d_saved_a_mask    : std_logic_vector(4 - 1 downto 0);
  signal saved_a_data      : std_logic_vector(32 - 1 downto 0);
  signal d_saved_a_data    : std_logic_vector(32 - 1 downto 0);
  signal saved_a_corrupt   : std_logic;
  signal d_saved_a_corrupt : std_logic;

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
    variable next_saved_a_opcode  : std_logic_vector(3 - 1 downto 0);
    variable next_saved_a_param   : std_logic_vector(3 - 1 downto 0);
    variable next_saved_a_size    : std_logic_vector(3 - 1 downto 0);
    variable next_saved_a_source  : std_logic_vector(SOURCE_WIDTH - 1 downto 0);
    variable next_saved_a_address : std_logic_vector(32 - 1 downto 0);
    variable next_saved_a_mask    : std_logic_vector(4 - 1 downto 0);
    variable next_saved_a_data    : std_logic_vector(32 - 1 downto 0);
    variable next_saved_a_corrupt : std_logic;
    variable winner               : integer;
    variable index                : integer;
    variable route                : integer;

  begin

    -- Idle outputs are inactive. State and buffered payload persist until updated.
    s_a_ready            <= (others => '0');
    s_d_valid            <= (others => '0');
    s_d_opcode           <= (others => '0');
    s_d_param            <= (others => '0');
    s_d_size             <= (others => '0');
    s_d_source           <= (others => '0');
    s_d_sink             <= (others => '0');
    s_d_denied           <= (others => '0');
    s_d_data             <= (others => '0');
    s_d_corrupt          <= (others => '0');
    m_a_valid            <= (others => '0');
    m_a_opcode           <= (others => '0');
    m_a_param            <= (others => '0');
    m_a_size             <= (others => '0');
    m_a_source           <= (others => '0');
    m_a_address          <= (others => '0');
    m_a_mask             <= (others => '0');
    m_a_data             <= (others => '0');
    m_a_corrupt          <= (others => '0');
    m_d_ready            <= (others => '0');
    next_state           := state;
    next_rr              := rr;
    next_owner           := owner;
    next_target          := target;
    next_saved_a_opcode  := saved_a_opcode;
    next_saved_a_param   := saved_a_param;
    next_saved_a_size    := saved_a_size;
    next_saved_a_source  := saved_a_source;
    next_saved_a_address := saved_a_address;
    next_saved_a_mask    := saved_a_mask;
    next_saved_a_data    := saved_a_data;
    next_saved_a_corrupt := saved_a_corrupt;
    winner               := -1;
    index                := 0;
    route                := -1;

    if (rst /= '1') then

      case state is

        when STATE_IDLE =>

          -- Search from the round-robin pointer and select the first pending initiator.
          for offset in 0 to MASTERS - 1 loop

            index := (rr + offset) mod MASTERS;
            if ((winner = -1) and (s_a_valid(index) = '1')) then
              winner := index;
            end if;

          end loop;

          if winner >= 0 then
            s_a_ready(winner)    <= '1';
            route                := decode_range(s_a_address(winner * 32 + 32 - 1 downto winner * 32),
                                                 s_a_address(winner * 32 + 32 - 1 downto winner * 32), target_base, target_mask,
                                                 target_enable);
            next_saved_a_opcode  := s_a_opcode(winner * 3 + 3 - 1 downto winner * 3);
            next_saved_a_param   := s_a_param(winner * 3 + 3 - 1 downto winner * 3);
            next_saved_a_size    := s_a_size(winner * 3 + 3 - 1 downto winner * 3);
            next_saved_a_source  := s_a_source(winner * SOURCE_WIDTH + SOURCE_WIDTH - 1 downto winner * SOURCE_WIDTH);
            next_saved_a_address := s_a_address(winner * 32 + 32 - 1 downto winner * 32);
            next_saved_a_mask    := s_a_mask(winner * 4 + 4 - 1 downto winner * 4);
            next_saved_a_data    := s_a_data(winner * 32 + 32 - 1 downto winner * 32);
            next_saved_a_corrupt := s_a_corrupt(winner);
            next_owner           := winner;
            next_rr              := (winner + 1) mod MASTERS;
            if (route < 0 or to_integer(unsigned(s_a_size(winner * 3 + 3 - 1 downto winner * 3))) > 2) then
              next_state := STATE_DENIED_D;
            else
              next_target := route;
              next_state  := STATE_SEND_A;
            end if;
          end if;

        when STATE_SEND_A =>

          m_a_valid(target)                                                                 <= '1';
          m_a_opcode(target * 3 + 3 - 1 downto target * 3)                                  <= saved_a_opcode;
          m_a_param(target * 3 + 3 - 1 downto target * 3)                                   <= saved_a_param;
          m_a_size(target * 3 + 3 - 1 downto target * 3)                                    <= saved_a_size;
          m_a_source(target * SOURCE_WIDTH + SOURCE_WIDTH - 1 downto target * SOURCE_WIDTH) <= saved_a_source;
          m_a_address(target * 32 + 32 - 1 downto target * 32)                              <= saved_a_address;
          m_a_mask(target * 4 + 4 - 1 downto target * 4)                                    <= saved_a_mask;
          m_a_data(target * 32 + 32 - 1 downto target * 32)                                 <= saved_a_data;
          m_a_corrupt(target)                                                               <= saved_a_corrupt;
          if (m_a_ready(target) = '1') then
            next_state := STATE_WAIT_D;
          end if;

        when STATE_WAIT_D =>

          s_d_valid(owner)                                                                <= m_d_valid(target);
          s_d_opcode(owner * 3 + 3 - 1 downto owner * 3)                                  <= m_d_opcode(target * 3 + 3 - 1 downto target * 3);
          s_d_param(owner * 2 + 2 - 1 downto owner * 2)                                   <= m_d_param(target * 2 + 2 - 1 downto target * 2);
          s_d_size(owner * 3 + 3 - 1 downto owner * 3)                                    <= m_d_size(target * 3 + 3 - 1 downto target * 3);
          s_d_source(owner * SOURCE_WIDTH + SOURCE_WIDTH - 1 downto owner * SOURCE_WIDTH) <= m_d_source(target * SOURCE_WIDTH + SOURCE_WIDTH - 1 downto target * SOURCE_WIDTH);
          s_d_sink(owner)                                                                 <= m_d_sink(target);
          s_d_denied(owner)                                                               <= m_d_denied(target);
          s_d_data(owner * 32 + 32 - 1 downto owner * 32)                                 <= m_d_data(target * 32 + 32 - 1 downto target * 32);
          s_d_corrupt(owner)                                                              <= m_d_corrupt(target);
          m_d_ready(target)                                                               <= s_d_ready(owner);
          if ((s_d_ready(owner) = '1') and (m_d_valid(target) = '1')) then
            next_state := STATE_IDLE;
          end if;

        when STATE_DENIED_D =>

          s_d_valid(owner)                                                                <= '1';
          s_d_denied(owner)                                                               <= '1';
          s_d_size(owner * 3 + 3 - 1 downto owner * 3)                                    <= saved_a_size;
          s_d_source(owner * SOURCE_WIDTH + SOURCE_WIDTH - 1 downto owner * SOURCE_WIDTH) <= saved_a_source;
          if (saved_a_opcode = "100") then
            s_d_opcode(owner * 3 + 3 - 1 downto owner * 3) <= "001";
            s_d_corrupt(owner)                             <= '1';
          end if;
          if (s_d_ready(owner) = '1') then
            next_state := STATE_IDLE;
          end if;

      end case;

    end if;

    d_state           <= next_state;
    d_rr              <= next_rr;
    d_owner           <= next_owner;
    d_target          <= next_target;
    d_saved_a_opcode  <= next_saved_a_opcode;
    d_saved_a_param   <= next_saved_a_param;
    d_saved_a_size    <= next_saved_a_size;
    d_saved_a_source  <= next_saved_a_source;
    d_saved_a_address <= next_saved_a_address;
    d_saved_a_mask    <= next_saved_a_mask;
    d_saved_a_data    <= next_saved_a_data;
    d_saved_a_corrupt <= next_saved_a_corrupt;

  end process p_route_bus;

  -- Commit the route and transaction state together on the bus clock edge.
  p_registers : process (clk)
  begin

    if rising_edge(clk) then
      if (rst = '1') then
        state           <= STATE_IDLE;
        rr              <= 0;
        owner           <= 0;
        target          <= 0;
        saved_a_opcode  <= (others => '0');
        saved_a_param   <= (others => '0');
        saved_a_size    <= (others => '0');
        saved_a_source  <= (others => '0');
        saved_a_address <= (others => '0');
        saved_a_mask    <= (others => '0');
        saved_a_data    <= (others => '0');
        saved_a_corrupt <= '0';
      else
        state           <= d_state;
        rr              <= d_rr;
        owner           <= d_owner;
        target          <= d_target;
        saved_a_opcode  <= d_saved_a_opcode;
        saved_a_param   <= d_saved_a_param;
        saved_a_size    <= d_saved_a_size;
        saved_a_source  <= d_saved_a_source;
        saved_a_address <= d_saved_a_address;
        saved_a_mask    <= d_saved_a_mask;
        saved_a_data    <= d_saved_a_data;
        saved_a_corrupt <= d_saved_a_corrupt;
      end if;
    end if;

  end process p_registers;

end architecture model;
