-- BackBone master/slave interconnect.
-- All ports share the bus clock and a synchronous reset.
-- s_* connects initiators. m_* connects targets. Port zero occupies the low bits.
-- Configure one nonoverlapping base/mask window per enabled target.
-- Set TARGET_ENABLE only for populated ports. Keep the map stable during transfers.
-- Addresses and bus attributes retain the UART bus conventions.
-- BackBone has no native stall or error pins. A wrapper keeps PER_EN and
-- its payload asserted until s_per_ready, and samples s_per_error at that edge.
-- Targets use the original 14-bit word address and combinational read data.

library ieee;
  use ieee.std_logic_1164.all;
  use ieee.numeric_std.all;

-- Route BB transfers between the configured masters and slaves.

entity peripheral_msi_bb is
  generic (
    -- Port counts and interface dimensions.
    MASTERS : positive := 2;
    TARGETS : positive := 2
  );
  port (
    -- Shared clock and reset.
    mclk    : in    std_logic;
    puc_rst : in    std_logic;

    -- Initiator-facing bus ports.
    s_per_addr  : in    std_logic_vector(MASTERS * 14 - 1 downto 0);
    s_per_en    : in    std_logic_vector(MASTERS - 1 downto 0);
    s_per_we    : in    std_logic_vector(MASTERS * 2 - 1 downto 0);
    s_per_din   : in    std_logic_vector(MASTERS * 16 - 1 downto 0);
    s_per_dout  : out   std_logic_vector(MASTERS * 16 - 1 downto 0);
    s_per_ready : out   std_logic_vector(MASTERS - 1 downto 0);
    s_per_error : out   std_logic_vector(MASTERS - 1 downto 0);

    -- Target-facing bus ports.
    m_per_addr : out   std_logic_vector(TARGETS * 14 - 1 downto 0);
    m_per_en   : out   std_logic_vector(TARGETS - 1 downto 0);
    m_per_we   : out   std_logic_vector(TARGETS * 2 - 1 downto 0);
    m_per_din  : out   std_logic_vector(TARGETS * 16 - 1 downto 0);
    m_per_dout : in    std_logic_vector(TARGETS * 16 - 1 downto 0);

    -- Target address windows.
    target_base   : in    std_logic_vector(TARGETS * 14 - 1 downto 0);
    target_mask   : in    std_logic_vector(TARGETS * 14 - 1 downto 0);
    target_enable : in    std_logic_vector(TARGETS - 1 downto 0)
  );
end entity peripheral_msi_bb;

-- Model transfer selection and response routing across the configured ports.

architecture model of peripheral_msi_bb is

  -- Round-robin selection and saved transaction state.
  signal rr   : integer;
  signal d_rr : integer;

  -- Match a whole inclusive interval to one enabled power-of-two address window.
  -- A mask contains high-order ones, followed by low-order zeros. Reject overlaps.

  function decode_range (
    -- Transfer bounds and target window configuration.
    first_addr : std_logic_vector(14 - 1 downto 0);
    last_addr : std_logic_vector(14 - 1 downto 0);
    bases : std_logic_vector;
    masks : std_logic_vector;
    enables : std_logic_vector
  ) return integer is

    -- Track address masks and window bounds.
    variable mask      : unsigned(14 - 1 downto 0);
    variable span      : unsigned(14 - 1 downto 0);
    variable low_addr  : unsigned(14 - 1 downto 0);
    variable high_addr : unsigned(14 - 1 downto 0);
    variable match     : integer := -1;

  begin

    for t in 0 to TARGETS - 1 loop

      mask      := unsigned(masks((t + 1) * 14 - 1 downto t * 14));
      span      := not mask;
      low_addr  := unsigned(bases((t + 1) * 14 - 1 downto t * 14)) and mask;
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

begin

  -- Route the selected request and response combinationally.
  p_route_bus : process (all)

    -- Compute the next round-robin position.
    variable next_rr : integer;
    variable winner  : integer;
    variable index   : integer;
    variable route   : integer;

  begin

    -- Idle outputs are inactive. State and buffered payload persist until updated.
    s_per_dout  <= (others => '0');
    m_per_addr  <= (others => '0');
    m_per_en    <= (others => '0');
    m_per_we    <= (others => '0');
    m_per_din   <= (others => '0');
    s_per_ready <= (others => '0');
    s_per_error <= (others => '0');
    next_rr     := rr;
    winner      := -1;
    index       := 0;
    route       := -1;

    if (puc_rst /= '1') then
      -- Search from the round-robin pointer and select the first pending initiator.
      for offset in 0 to MASTERS - 1 loop

        index := (rr + offset) mod MASTERS;
        if ((winner = -1) and (s_per_en(index) = '1')) then
          winner := index;
        end if;

      end loop;

      if winner >= 0 then
        route               := decode_range(s_per_addr(winner * 14 + 14 - 1 downto winner * 14),
                                            s_per_addr(winner * 14 + 14 - 1 downto winner * 14), target_base, target_mask, target_enable);
        s_per_ready(winner) <= '1';
        if route < 0 then
          s_per_error(winner) <= '1';
        else
          m_per_en(route)                                     <= s_per_en(winner);
          m_per_addr(route * 14 + 14 - 1 downto route * 14)   <= s_per_addr(winner * 14 + 14 - 1 downto winner * 14);
          m_per_we(route * 2 + 2 - 1 downto route * 2)        <= s_per_we(winner * 2 + 2 - 1 downto winner * 2);
          m_per_din(route * 16 + 16 - 1 downto route * 16)    <= s_per_din(winner * 16 + 16 - 1 downto winner * 16);
          s_per_dout(winner * 16 + 16 - 1 downto winner * 16) <= m_per_dout(route * 16 + 16 - 1 downto route * 16);
        end if;
        next_rr := (winner + 1) mod MASTERS;
      end if;
    end if;

    d_rr <= next_rr;

  end process p_route_bus;

  -- Commit the route and transaction state together on the bus clock edge.
  p_registers : process (mclk)
  begin

    if rising_edge(mclk) then
      if (puc_rst = '1') then
        rr <= 0;
      else
        rr <= d_rr;
      end if;
    end if;

  end process p_registers;

end architecture model;
