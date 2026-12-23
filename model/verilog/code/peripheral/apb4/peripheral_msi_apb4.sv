// APB4 master/slave interconnect.
// All ports share the bus clock and a synchronous reset.
// s_* connects initiators. m_* connects targets. Port zero occupies the low bits.
// Configure one nonoverlapping base/mask window per enabled target.
// Set TARGET_ENABLE only for populated ports. Keep the map stable during transfers.
// Addresses and bus attributes retain the UART bus conventions.
// Windows cover at least one aligned 32-bit word.
// Transfers wait for their turn in the access phase, with one active target at a time.

// Route APB4 transactions between multiple masters and slaves.
module peripheral_msi_apb4 #(
  // Number of initiator and target ports.
  parameter int MASTERS = 2,
  parameter int TARGETS = 2
) (
  // Shared clock and reset.
  input logic pclk,
  input logic preset_n,

  // Initiator-facing bus ports.
  input  logic [     MASTERS - 1:0] s_psel,
  input  logic [     MASTERS - 1:0] s_penable,
  input  logic [MASTERS * 32 - 1:0] s_paddr,
  input  logic [     MASTERS - 1:0] s_pwrite,
  input  logic [ MASTERS * 3 - 1:0] s_pprot,
  input  logic [MASTERS * 32 - 1:0] s_pwdata,
  input  logic [ MASTERS * 4 - 1:0] s_pstrb,
  output logic [MASTERS * 32 - 1:0] s_prdata,
  output logic [     MASTERS - 1:0] s_pready,
  output logic [     MASTERS - 1:0] s_pslverr,

  // Target-facing bus ports.
  output logic [     TARGETS - 1:0] m_psel,
  output logic [     TARGETS - 1:0] m_penable,
  output logic [TARGETS * 32 - 1:0] m_paddr,
  output logic [     TARGETS - 1:0] m_pwrite,
  output logic [ TARGETS * 3 - 1:0] m_pprot,
  output logic [TARGETS * 32 - 1:0] m_pwdata,
  output logic [ TARGETS * 4 - 1:0] m_pstrb,
  input  logic [TARGETS * 32 - 1:0] m_prdata,
  input  logic [     TARGETS - 1:0] m_pready,
  input  logic [     TARGETS - 1:0] m_pslverr,

  // Target address windows.
  input logic [TARGETS * 32 - 1:0] target_base,
  input logic [TARGETS * 32 - 1:0] target_mask,
  input logic [     TARGETS - 1:0] target_enable
);

  // Transfer phases used by the controller.
  typedef enum int {
    STATE_IDLE,
    STATE_SETUP,
    STATE_ACCESS_PHASE
  } state_t;

  // Current transaction phase and retained request information.
  state_t state;
  state_t d_state;
  // Round-robin position and saved arbitration context.
  integer rr;
  integer d_rr;
  integer owner;
  integer d_owner;
  integer target;
  integer d_target;

  // Match a whole inclusive interval to one enabled power-of-two address window.
  // A mask contains high-order ones, followed by low-order zeros. Reject overlaps.
  function automatic integer decode_range(input logic [32-1:0] first_addr,  // First included address.
                                          input logic [32-1:0] last_addr,  // Last included address.
                                          input logic [TARGETS*32-1:0] bases,  // Target base addresses.
                                          input logic [TARGETS*32-1:0] masks,  // Target address masks.
                                          /* Enabled target ports. */ input logic [TARGETS-1:0] enables);
    // Window bounds used to reject partial or overlapping matches.
    logic   [32-1:0] mask;
    logic   [32-1:0] span;
    logic   [32-1:0] low_addr;
    logic   [32-1:0] high_addr;
    integer          match;
    match = -1;
    for (int t = 0; t < TARGETS; t++) begin
      mask      = masks[t*32+:32];
      span      = ~mask;
      low_addr  = bases[t*32+:32] & mask;
      high_addr = low_addr | span;
      if (enables[t] && first_addr <= high_addr && last_addr >= low_addr) begin
        if (match != -1 || (span & (span + 1'b1)) != '0 || span[1:0] != 2'b11 || first_addr < low_addr ||
            last_addr > high_addr)
          return -1;
        match = t;
      end
    end
    return match;
  endfunction

  // Select a requesting master and route transfers to the decoded target.
  always_comb begin : p_arbitrate_and_route
    // Candidate arbitration and routing state for the next clock edge.
    state_t next_state;
    integer next_rr;
    integer next_owner;
    integer next_target;
    integer winner;
    integer index;
    integer route;

    // Idle outputs are inactive. State and buffered payload persist until updated.
    s_prdata    = '0;
    s_pready    = '0;
    s_pslverr   = '0;
    m_psel      = '0;
    m_penable   = '0;
    m_paddr     = '0;
    m_pwrite    = '0;
    m_pprot     = '0;
    m_pwdata    = '0;
    m_pstrb     = '0;
    next_state  = state;
    next_rr     = rr;
    next_owner  = owner;
    next_target = target;
    winner      = -1;
    index       = 0;
    route       = -1;

    if ((preset_n != 1'b0)) begin
      case (state)
        STATE_IDLE: begin
          // Search from the round-robin pointer and select the first pending initiator.
          for (int offset = 0; offset < MASTERS; offset++) begin
            index = (rr + offset) % MASTERS;
            if (((winner == -1) && (s_psel[index] == 1'b1))) begin
              winner = index;
            end
          end
          if (winner >= 0) begin
            route =
              decode_range(s_paddr[winner*32+:32], s_paddr[winner*32+:32], target_base, target_mask, target_enable);
            next_owner = winner;
            next_target = route;
            next_state = STATE_SETUP;
            next_rr = (winner + 1) % MASTERS;
          end
        end
        STATE_SETUP: begin
          // Re-create a downstream setup cycle even if the initiator is already waiting in ACCESS.
          if (target >= 0) begin
            m_psel[target]          = 1'b1;
            m_paddr[target*32+:32]  = s_paddr[owner*32+:32];
            m_pwrite[target]        = s_pwrite[owner];
            m_pprot[target*3+:3]    = s_pprot[owner*3+:3];
            m_pwdata[target*32+:32] = s_pwdata[owner*32+:32];
            m_pstrb[target*4+:4]    = s_pstrb[owner*4+:4];
          end
          next_state = STATE_ACCESS_PHASE;
        end
        STATE_ACCESS_PHASE: begin
          if (((s_psel[owner] == 1'b1) && (s_penable[owner] == 1'b1))) begin
            if (target < 0) begin
              s_pready[owner]  = 1'b1;
              s_pslverr[owner] = 1'b1;
              next_state       = STATE_IDLE;
            end else begin
              m_psel[target]          = 1'b1;
              m_penable[target]       = 1'b1;
              m_paddr[target*32+:32]  = s_paddr[owner*32+:32];
              m_pwrite[target]        = s_pwrite[owner];
              m_pprot[target*3+:3]    = s_pprot[owner*3+:3];
              m_pwdata[target*32+:32] = s_pwdata[owner*32+:32];
              m_pstrb[target*4+:4]    = s_pstrb[owner*4+:4];
              s_pready[owner]         = m_pready[target];
              s_pslverr[owner]        = m_pslverr[target];
              s_prdata[owner*32+:32]  = m_prdata[target*32+:32];
              if ((m_pready[target] == 1'b1)) begin
                next_state = STATE_IDLE;
              end
            end
          end
        end
      endcase
    end

    d_state  = next_state;
    d_rr     = next_rr;
    d_owner  = next_owner;
    d_target = next_target;
  end

  // Commit the route and transaction state together on the bus clock edge.
  always_ff @(posedge pclk) begin : p_register_control
    if ((preset_n == 1'b0)) begin
      state  <= STATE_IDLE;
      rr     <= 0;
      owner  <= 0;
      target <= 0;
    end else begin
      state  <= d_state;
      rr     <= d_rr;
      owner  <= d_owner;
      target <= d_target;
    end
  end
endmodule
