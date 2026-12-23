-- Wishbone Classic master/slave interconnect.
-- All ports share the bus clock and a synchronous reset.
-- s_* connects initiators. m_* connects targets. Port zero occupies the low bits.
-- Configure one nonoverlapping base/mask window per enabled target.
-- Set TARGET_ENABLE only for populated ports. Keep the map stable during transfers.
-- Addresses and bus attributes retain the UART bus conventions.
-- Windows cover at least one aligned 32-bit word.
-- Each Classic transfer is arbitrated through ACK, ERR, or initiator abort.
-- With WB_WORD_ADDRESSING = 1, the window configuration still uses byte addresses.

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;

-- Route Wishbone transfers between the configured masters and slaves.

entity peripheral_msi_wb is
  generic (
    -- Port counts and interface dimensions.
    MASTERS            : positive := 2;
    TARGETS            : positive := 2;
    WB_WORD_ADDRESSING : natural  := 0
  );
  port (
    -- Shared clock and reset.
    clk_i : in    std_logic;
    rst_i : in    std_logic;

    -- Initiator-facing bus ports.
    s_adr_i : in    std_logic_vector(MASTERS * 32 - 1 downto 0);
    s_dat_i : in    std_logic_vector(MASTERS * 32 - 1 downto 0);
    s_sel_i : in    std_logic_vector(MASTERS * 4 - 1 downto 0);
    s_we_i  : in    std_logic_vector(MASTERS - 1 downto 0);
    s_cyc_i : in    std_logic_vector(MASTERS - 1 downto 0);
    s_stb_i : in    std_logic_vector(MASTERS - 1 downto 0);
    s_dat_o : out   std_logic_vector(MASTERS * 32 - 1 downto 0);
    s_ack_o : out   std_logic_vector(MASTERS - 1 downto 0);
    s_err_o : out   std_logic_vector(MASTERS - 1 downto 0);

    -- Target-facing bus ports.
    m_adr_i : out   std_logic_vector(TARGETS * 32 - 1 downto 0);
    m_dat_i : out   std_logic_vector(TARGETS * 32 - 1 downto 0);
    m_sel_i : out   std_logic_vector(TARGETS * 4 - 1 downto 0);
    m_we_i  : out   std_logic_vector(TARGETS - 1 downto 0);
    m_cyc_i : out   std_logic_vector(TARGETS - 1 downto 0);
    m_stb_i : out   std_logic_vector(TARGETS - 1 downto 0);
    m_dat_o : in    std_logic_vector(TARGETS * 32 - 1 downto 0);
    m_ack_o : in    std_logic_vector(TARGETS - 1 downto 0);
    m_err_o : in    std_logic_vector(TARGETS - 1 downto 0);

    -- Target address windows.
    target_base   : in    std_logic_vector(TARGETS * 32 - 1 downto 0);
    target_mask   : in    std_logic_vector(TARGETS * 32 - 1 downto 0);
    target_enable : in    std_logic_vector(TARGETS - 1 downto 0)
  );
end entity peripheral_msi_wb;

-- Model transfer selection and response routing across the configured ports.

architecture model of peripheral_msi_wb is

  -- Enumerate the transfer and response phases.

  type state_t is (STATE_IDLE, STATE_WAIT_TARGET);

  -- Track the current transfer and its saved control and data.
  signal state    : state_t;
  signal d_state  : state_t;
  signal rr       : integer;
  signal d_rr     : integer;
  signal owner    : integer;
  signal d_owner  : integer;
  signal target   : integer;
  signal d_target : integer;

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
    variable next_state  : state_t;
    variable next_rr     : integer;
    variable next_owner  : integer;
    variable next_target : integer;
    variable winner      : integer;
    variable index       : integer;
    variable route       : integer;
    variable byte_addr   : std_logic_vector(32 - 1 downto 0);

  begin

    -- Idle outputs are inactive. State and buffered payload persist until updated.
    s_dat_o     <= (others => '0');
    s_ack_o     <= (others => '0');
    s_err_o     <= (others => '0');
    m_adr_i     <= (others => '0');
    m_dat_i     <= (others => '0');
    m_sel_i     <= (others => '0');
    m_we_i      <= (others => '0');
    m_cyc_i     <= (others => '0');
    m_stb_i     <= (others => '0');
    next_state  := state;
    next_rr     := rr;
    next_owner  := owner;
    next_target := target;
    winner      := -1;
    index       := 0;
    route       := -1;
    byte_addr   := (others => '0');

    if (rst_i /= '1') then

      case state is

        when STATE_IDLE =>

          -- Search from the round-robin pointer and select the first pending initiator.
          for offset in 0 to MASTERS - 1 loop

            index := (rr + offset) mod MASTERS;
            if ((winner = -1) and ((s_cyc_i(index) = '1') and (s_stb_i(index) = '1'))) then
              winner := index;
            end if;

          end loop;

          if winner >= 0 then
            byte_addr := s_adr_i(winner * 32 + 32 - 1 downto winner * 32);
            if (WB_WORD_ADDRESSING = 1) then
              byte_addr := std_logic_vector(shift_left(unsigned(s_adr_i(winner * 32 + 32 - 1 downto winner * 32)), 2));
            end if;
            if ((WB_WORD_ADDRESSING = 0) or ((unsigned(s_adr_i(winner * 32 + 32 - 1 downto winner * 32))
                                              and x"C0000000") = 0)) then
              route := decode_range(byte_addr, byte_addr, target_base, target_mask, target_enable);
            end if;
            next_rr := (winner + 1) mod MASTERS;
            if route < 0 then
              s_err_o(winner) <= '1';
            else
              m_adr_i(route * 32 + 32 - 1 downto route * 32)   <= s_adr_i(winner * 32 + 32 - 1 downto winner * 32);
              m_dat_i(route * 32 + 32 - 1 downto route * 32)   <= s_dat_i(winner * 32 + 32 - 1 downto winner * 32);
              m_sel_i(route * 4 + 4 - 1 downto route * 4)      <= s_sel_i(winner * 4 + 4 - 1 downto winner * 4);
              m_we_i(route)                                    <= s_we_i(winner);
              m_cyc_i(route)                                   <= s_cyc_i(winner);
              m_stb_i(route)                                   <= s_stb_i(winner);
              s_dat_o(winner * 32 + 32 - 1 downto winner * 32) <= m_dat_o(route * 32 + 32 - 1 downto route * 32);
              s_ack_o(winner)                                  <= m_ack_o(route);
              s_err_o(winner)                                  <= m_err_o(route);
              if ((m_ack_o(route) = '0') and (m_err_o(route) = '0')) then
                next_owner  := winner;
                next_target := route;
                next_state  := STATE_WAIT_TARGET;
              end if;
            end if;
          end if;

        when STATE_WAIT_TARGET =>

          -- Do not switch targets or initiators while the selected cycle is waiting.
          if (s_cyc_i(owner) = '1') then
            m_adr_i(target * 32 + 32 - 1 downto target * 32) <= s_adr_i(owner * 32 + 32 - 1 downto owner * 32);
            m_dat_i(target * 32 + 32 - 1 downto target * 32) <= s_dat_i(owner * 32 + 32 - 1 downto owner * 32);
            m_sel_i(target * 4 + 4 - 1 downto target * 4)    <= s_sel_i(owner * 4 + 4 - 1 downto owner * 4);
            m_we_i(target)                                   <= s_we_i(owner);
            m_cyc_i(target)                                  <= s_cyc_i(owner);
            m_stb_i(target)                                  <= s_stb_i(owner);
            if (s_stb_i(owner) = '1') then
              s_dat_o(owner * 32 + 32 - 1 downto owner * 32) <= m_dat_o(target * 32 + 32 - 1 downto target * 32);
              s_ack_o(owner)                                 <= m_ack_o(target);
              s_err_o(owner)                                 <= m_err_o(target);
              if ((m_ack_o(target) = '1') or (m_err_o(target) = '1')) then
                next_state := STATE_IDLE;
              end if;
            end if;
          else
            next_state := STATE_IDLE;
          end if;

      end case;

    end if;

    d_state  <= next_state;
    d_rr     <= next_rr;
    d_owner  <= next_owner;
    d_target <= next_target;

  end process p_route_bus;

  -- Commit the route and transaction state together on the bus clock edge.
  p_registers : process (clk_i)
  begin

    if rising_edge(clk_i) then
      if (rst_i = '1') then
        state  <= STATE_IDLE;
        rr     <= 0;
        owner  <= 0;
        target <= 0;
      else
        state  <= d_state;
        rr     <= d_rr;
        owner  <= d_owner;
        target <= d_target;
      end if;
    end if;

  end process p_registers;

end architecture model;
