// Wishbone Classic master/slave interconnect.
// All ports share the bus clock and a synchronous reset.
// s_* connects initiators. m_* connects targets. Port zero occupies the low bits.
// Configure one nonoverlapping base/mask window per enabled target.
// Set TARGET_ENABLE only for populated ports. Keep the map stable during transfers.
// Addresses and bus attributes retain the UART bus conventions.
// Windows cover at least one aligned 32-bit word.
// Each Classic transfer is arbitrated through ACK, ERR, or initiator abort.
// With WB_WORD_ADDRESSING = 1, the window configuration still uses byte addresses.

// Route Wishbone transactions between multiple masters and slaves.
module peripheral_msi_wb #(
  // Number of initiator and target ports.
  parameter int MASTERS            = 2,
  parameter int TARGETS            = 2,
  parameter int WB_WORD_ADDRESSING = 0
) (
  // Shared clock and reset.
  input logic clk_i,
  input logic rst_i,

  // Initiator-facing bus ports.
  input  logic [MASTERS * 32 - 1:0] s_adr_i,
  input  logic [MASTERS * 32 - 1:0] s_dat_i,
  input  logic [ MASTERS * 4 - 1:0] s_sel_i,
  input  logic [     MASTERS - 1:0] s_we_i,
  input  logic [     MASTERS - 1:0] s_cyc_i,
  input  logic [     MASTERS - 1:0] s_stb_i,
  output logic [MASTERS * 32 - 1:0] s_dat_o,
  output logic [     MASTERS - 1:0] s_ack_o,
  output logic [     MASTERS - 1:0] s_err_o,

  // Target-facing bus ports.
  output logic [TARGETS * 32 - 1:0] m_adr_i,
  output logic [TARGETS * 32 - 1:0] m_dat_i,
  output logic [ TARGETS * 4 - 1:0] m_sel_i,
  output logic [     TARGETS - 1:0] m_we_i,
  output logic [     TARGETS - 1:0] m_cyc_i,
  output logic [     TARGETS - 1:0] m_stb_i,
  input  logic [TARGETS * 32 - 1:0] m_dat_o,
  input  logic [     TARGETS - 1:0] m_ack_o,
  input  logic [     TARGETS - 1:0] m_err_o,

  // Target address windows.
  input logic [TARGETS * 32 - 1:0] target_base,
  input logic [TARGETS * 32 - 1:0] target_mask,
  input logic [     TARGETS - 1:0] target_enable
);

  // Transfer phases used by the controller.
  typedef enum int {
    STATE_IDLE,
    STATE_WAIT_TARGET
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
    state_t            next_state;
    integer            next_rr;
    integer            next_owner;
    integer            next_target;
    integer            winner;
    integer            index;
    integer            route;
    logic   [32 - 1:0] byte_addr;

    // Idle outputs are inactive. State and buffered payload persist until updated.
    s_dat_o     = '0;
    s_ack_o     = '0;
    s_err_o     = '0;
    m_adr_i     = '0;
    m_dat_i     = '0;
    m_sel_i     = '0;
    m_we_i      = '0;
    m_cyc_i     = '0;
    m_stb_i     = '0;
    next_state  = state;
    next_rr     = rr;
    next_owner  = owner;
    next_target = target;
    winner      = -1;
    index       = 0;
    route       = -1;
    byte_addr   = '0;

    if ((rst_i != 1'b1)) begin
      case (state)
        STATE_IDLE: begin
          // Search from the round-robin pointer and select the first pending initiator.
          for (int offset = 0; offset < MASTERS; offset++) begin
            index = (rr + offset) % MASTERS;
            if (((winner == -1) && ((s_cyc_i[index] == 1'b1) && (s_stb_i[index] == 1'b1)))) begin
              winner = index;
            end
          end
          if (winner >= 0) begin
            byte_addr = s_adr_i[winner*32+:32];
            if ((WB_WORD_ADDRESSING == 1)) begin
              byte_addr = s_adr_i[winner*32+:32] << 2;
            end
            if (((WB_WORD_ADDRESSING == 0) || ((s_adr_i[winner*32+:32] & 32'hc0000000) == 0))) begin
              route = decode_range(byte_addr, byte_addr, target_base, target_mask, target_enable);
            end
            next_rr = (winner + 1) % MASTERS;
            if (route < 0) begin
              s_err_o[winner] = 1'b1;
            end else begin
              m_adr_i[route*32+:32]  = s_adr_i[winner*32+:32];
              m_dat_i[route*32+:32]  = s_dat_i[winner*32+:32];
              m_sel_i[route*4+:4]    = s_sel_i[winner*4+:4];
              m_we_i[route]          = s_we_i[winner];
              m_cyc_i[route]         = s_cyc_i[winner];
              m_stb_i[route]         = s_stb_i[winner];
              s_dat_o[winner*32+:32] = m_dat_o[route*32+:32];
              s_ack_o[winner]        = m_ack_o[route];
              s_err_o[winner]        = m_err_o[route];
              if (((m_ack_o[route] == 1'b0) && (m_err_o[route] == 1'b0))) begin
                next_owner  = winner;
                next_target = route;
                next_state  = STATE_WAIT_TARGET;
              end
            end
          end
        end
        STATE_WAIT_TARGET: begin
          // Do not switch targets or initiators while the selected cycle is waiting.
          if ((s_cyc_i[owner] == 1'b1)) begin
            m_adr_i[target*32+:32] = s_adr_i[owner*32+:32];
            m_dat_i[target*32+:32] = s_dat_i[owner*32+:32];
            m_sel_i[target*4+:4]   = s_sel_i[owner*4+:4];
            m_we_i[target]         = s_we_i[owner];
            m_cyc_i[target]        = s_cyc_i[owner];
            m_stb_i[target]        = s_stb_i[owner];
            if ((s_stb_i[owner] == 1'b1)) begin
              s_dat_o[owner*32+:32] = m_dat_o[target*32+:32];
              s_ack_o[owner]        = m_ack_o[target];
              s_err_o[owner]        = m_err_o[target];
              if (((m_ack_o[target] == 1'b1) || (m_err_o[target] == 1'b1))) begin
                next_state = STATE_IDLE;
              end
            end
          end else begin
            next_state = STATE_IDLE;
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
  always_ff @(posedge clk_i) begin : p_register_control
    if ((rst_i == 1'b1)) begin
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
