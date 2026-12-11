-- APB4 master/slave interconnect.
-- All ports share the bus clock and a synchronous reset.
-- s_* connects initiators. m_* connects targets. Port zero occupies the low bits.
-- Configure one nonoverlapping base/mask window per enabled target.
-- Set TARGET_ENABLE only for populated ports. Keep the map stable during transfers.
-- Addresses and bus attributes retain the UART bus conventions.
-- Windows cover at least one aligned 32-bit word.
-- Transfers wait for their turn in the access phase, with one active target at a time.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity peripheral_msi_apb4 is
    generic (
        MASTERS : positive := 2;
        TARGETS : positive := 2
    );
    port (
        -- Shared clock and reset.
        pclk : in std_logic;
        presetn : in std_logic;

        -- Initiator-facing bus ports.
        s_psel : in std_logic_vector(MASTERS - 1 downto 0);
        s_penable : in std_logic_vector(MASTERS - 1 downto 0);
        s_paddr : in std_logic_vector(MASTERS * 32 - 1 downto 0);
        s_pwrite : in std_logic_vector(MASTERS - 1 downto 0);
        s_pprot : in std_logic_vector(MASTERS * 3 - 1 downto 0);
        s_pwdata : in std_logic_vector(MASTERS * 32 - 1 downto 0);
        s_pstrb : in std_logic_vector(MASTERS * 4 - 1 downto 0);
        s_prdata : out std_logic_vector(MASTERS * 32 - 1 downto 0);
        s_pready : out std_logic_vector(MASTERS - 1 downto 0);
        s_pslverr : out std_logic_vector(MASTERS - 1 downto 0);

        -- Target-facing bus ports.
        m_psel : out std_logic_vector(TARGETS - 1 downto 0);
        m_penable : out std_logic_vector(TARGETS - 1 downto 0);
        m_paddr : out std_logic_vector(TARGETS * 32 - 1 downto 0);
        m_pwrite : out std_logic_vector(TARGETS - 1 downto 0);
        m_pprot : out std_logic_vector(TARGETS * 3 - 1 downto 0);
        m_pwdata : out std_logic_vector(TARGETS * 32 - 1 downto 0);
        m_pstrb : out std_logic_vector(TARGETS * 4 - 1 downto 0);
        m_prdata : in std_logic_vector(TARGETS * 32 - 1 downto 0);
        m_pready : in std_logic_vector(TARGETS - 1 downto 0);
        m_pslverr : in std_logic_vector(TARGETS - 1 downto 0);

        -- Target address windows.
        target_base : in std_logic_vector(TARGETS * 32 - 1 downto 0);
        target_mask : in std_logic_vector(TARGETS * 32 - 1 downto 0);
        target_enable : in std_logic_vector(TARGETS - 1 downto 0)
    );
end entity peripheral_msi_apb4;

architecture model of peripheral_msi_apb4 is
    type state_t is (IDLE, SETUP, ACCESS_PHASE);
    signal state, d_state : state_t;
    signal rr, d_rr : integer;
    signal owner, d_owner : integer;
    signal target, d_target : integer;

    -- Match a whole inclusive interval to one enabled power-of-two address window.
    -- A mask contains high-order ones, followed by low-order zeros. Reject overlaps.
    function decode_range(
        first_addr, last_addr : std_logic_vector(32-1 downto 0);
        bases, masks, enables : std_logic_vector
    ) return integer is
        variable mask, span, low_addr, high_addr : unsigned(32-1 downto 0);
        variable match : integer := -1;
    begin
        for t in 0 to TARGETS - 1 loop
            mask := unsigned(masks((t+1)*32-1 downto t*32));
            span := not mask;
            low_addr := unsigned(bases((t+1)*32-1 downto t*32)) and mask;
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
    end function;

begin
    route_bus : process(all)
        variable next_state : state_t;
        variable next_rr : integer;
        variable next_owner : integer;
        variable next_target : integer;
        variable winner : integer;
        variable index : integer;
        variable route : integer;
    begin

        -- Idle outputs are inactive. State and buffered payload persist until updated.
        s_prdata <= (others => '0');
        s_pready <= (others => '0');
        s_pslverr <= (others => '0');
        m_psel <= (others => '0');
        m_penable <= (others => '0');
        m_paddr <= (others => '0');
        m_pwrite <= (others => '0');
        m_pprot <= (others => '0');
        m_pwdata <= (others => '0');
        m_pstrb <= (others => '0');
        next_state := state;
        next_rr := rr;
        next_owner := owner;
        next_target := target;
        winner := -1;
        index := 0;
        route := -1;

        if (presetn /= '0') then
            case state is
                when IDLE =>
                    -- Search from the round-robin pointer and select the first pending initiator.
                    for offset in 0 to MASTERS - 1 loop
                        index := (rr + offset) mod MASTERS;
                        if ((winner = -1) and (s_psel(index) = '1')) then
                            winner := index;
                        end if;
                    end loop;
                    if winner >= 0 then
                        route := decode_range(s_paddr(winner * 32 + 32 - 1 downto winner * 32),
                            s_paddr(winner * 32 + 32 - 1 downto winner * 32), target_base, target_mask, target_enable);
                        next_owner := winner;
                        next_target := route;
                        next_state := SETUP;
                        next_rr := (winner + 1) mod MASTERS;
                    end if;
                when SETUP =>
                    -- Re-create a downstream setup cycle even if the initiator is already waiting in ACCESS.
                    if target >= 0 then
                        m_psel(target) <= '1';
                        m_paddr(target * 32 + 32 - 1 downto target * 32) <= s_paddr(owner * 32 + 32 - 1 downto owner * 32);
                        m_pwrite(target) <= s_pwrite(owner);
                        m_pprot(target * 3 + 3 - 1 downto target * 3) <= s_pprot(owner * 3 + 3 - 1 downto owner * 3);
                        m_pwdata(target * 32 + 32 - 1 downto target * 32) <= s_pwdata(owner * 32 + 32 - 1 downto owner * 32);
                        m_pstrb(target * 4 + 4 - 1 downto target * 4) <= s_pstrb(owner * 4 + 4 - 1 downto owner * 4);
                    end if;
                    next_state := ACCESS_PHASE;
                when ACCESS_PHASE =>
                    if ((s_psel(owner) = '1') and (s_penable(owner) = '1')) then
                        if target < 0 then
                            s_pready(owner) <= '1';
                            s_pslverr(owner) <= '1';
                            next_state := IDLE;
                        else
                            m_psel(target) <= '1';
                            m_penable(target) <= '1';
                            m_paddr(target * 32 + 32 - 1 downto target * 32) <= s_paddr(owner * 32 + 32 - 1 downto owner * 32);
                            m_pwrite(target) <= s_pwrite(owner);
                            m_pprot(target * 3 + 3 - 1 downto target * 3) <= s_pprot(owner * 3 + 3 - 1 downto owner * 3);
                            m_pwdata(target * 32 + 32 - 1 downto target * 32) <= s_pwdata(owner * 32 + 32 - 1 downto owner * 32);
                            m_pstrb(target * 4 + 4 - 1 downto target * 4) <= s_pstrb(owner * 4 + 4 - 1 downto owner * 4);
                            s_pready(owner) <= m_pready(target);
                            s_pslverr(owner) <= m_pslverr(target);
                            s_prdata(owner * 32 + 32 - 1 downto owner * 32) <= m_prdata(target * 32 + 32 - 1 downto target * 32);
                            if (m_pready(target) = '1') then
                                next_state := IDLE;
                            end if;
                        end if;
                    end if;
            end case;
        end if;

        d_state <= next_state;
        d_rr <= next_rr;
        d_owner <= next_owner;
        d_target <= next_target;
    end process;

    -- Commit the route and transaction state together on the bus clock edge.
    registers : process(pclk)
    begin
        if rising_edge(pclk) then
            if (presetn = '0') then
                state <= IDLE;
                rr <= 0;
                owner <= 0;
                target <= 0;
            else
                state <= d_state;
                rr <= d_rr;
                owner <= d_owner;
                target <= d_target;
            end if;
        end if;
    end process;
end architecture model;
