// TileLink UL master/slave interconnect.
// All ports share the bus clock and a synchronous reset.
// s_* connects initiators. m_* connects targets. Port zero occupies the low bits.
// Configure one nonoverlapping base/mask window per enabled target.
// Set TARGET_ENABLE only for populated ports. Keep the map stable during transfers.
// Addresses and bus attributes retain the UART bus conventions.
// Windows cover at least one aligned 32-bit word.
// One A request is outstanding. The saved payload stays stable until A completes.
// A local denial preserves the request source, size, and response type.

// Route TileLink transactions between multiple masters and slaves.
module peripheral_msi_tl #(
  // Number of initiator and target ports.
  parameter int MASTERS      = 2,
  parameter int TARGETS      = 2,
  parameter int SOURCE_WIDTH = 4
) (
  // Shared clock and reset.
  input logic clk,
  input logic rst,

  // Initiator-facing bus ports.
  input  logic [               MASTERS - 1:0] s_a_valid,
  output logic [               MASTERS - 1:0] s_a_ready,
  input  logic [           MASTERS * 3 - 1:0] s_a_opcode,
  input  logic [           MASTERS * 3 - 1:0] s_a_param,
  input  logic [           MASTERS * 3 - 1:0] s_a_size,
  input  logic [MASTERS * SOURCE_WIDTH - 1:0] s_a_source,
  input  logic [          MASTERS * 32 - 1:0] s_a_address,
  input  logic [           MASTERS * 4 - 1:0] s_a_mask,
  input  logic [          MASTERS * 32 - 1:0] s_a_data,
  input  logic [               MASTERS - 1:0] s_a_corrupt,
  output logic [               MASTERS - 1:0] s_d_valid,
  input  logic [               MASTERS - 1:0] s_d_ready,
  output logic [           MASTERS * 3 - 1:0] s_d_opcode,
  output logic [           MASTERS * 2 - 1:0] s_d_param,
  output logic [           MASTERS * 3 - 1:0] s_d_size,
  output logic [MASTERS * SOURCE_WIDTH - 1:0] s_d_source,
  output logic [               MASTERS - 1:0] s_d_sink,
  output logic [               MASTERS - 1:0] s_d_denied,
  output logic [          MASTERS * 32 - 1:0] s_d_data,
  output logic [               MASTERS - 1:0] s_d_corrupt,

  // Target-facing bus ports.
  output logic [               TARGETS - 1:0] m_a_valid,
  input  logic [               TARGETS - 1:0] m_a_ready,
  output logic [           TARGETS * 3 - 1:0] m_a_opcode,
  output logic [           TARGETS * 3 - 1:0] m_a_param,
  output logic [           TARGETS * 3 - 1:0] m_a_size,
  output logic [TARGETS * SOURCE_WIDTH - 1:0] m_a_source,
  output logic [          TARGETS * 32 - 1:0] m_a_address,
  output logic [           TARGETS * 4 - 1:0] m_a_mask,
  output logic [          TARGETS * 32 - 1:0] m_a_data,
  output logic [               TARGETS - 1:0] m_a_corrupt,
  input  logic [               TARGETS - 1:0] m_d_valid,
  output logic [               TARGETS - 1:0] m_d_ready,
  input  logic [           TARGETS * 3 - 1:0] m_d_opcode,
  input  logic [           TARGETS * 2 - 1:0] m_d_param,
  input  logic [           TARGETS * 3 - 1:0] m_d_size,
  input  logic [TARGETS * SOURCE_WIDTH - 1:0] m_d_source,
  input  logic [               TARGETS - 1:0] m_d_sink,
  input  logic [               TARGETS - 1:0] m_d_denied,
  input  logic [          TARGETS * 32 - 1:0] m_d_data,
  input  logic [               TARGETS - 1:0] m_d_corrupt,

  // Target address windows.
  input logic [TARGETS * 32 - 1:0] target_base,
  input logic [TARGETS * 32 - 1:0] target_mask,
  input logic [     TARGETS - 1:0] target_enable
);

  // Transfer phases used by the controller.
  typedef enum int {
    STATE_IDLE,
    STATE_SEND_A,
    STATE_WAIT_D,
    STATE_DENIED_D
  } state_t;

  // Current transaction phase and retained request information.
  state_t                      state;
  state_t                      d_state;
  // Round-robin position and saved arbitration context.
  integer                      rr;
  integer                      d_rr;
  integer                      owner;
  integer                      d_owner;
  integer                      target;
  integer                      d_target;
  logic   [           3 - 1:0] saved_a_opcode;
  logic   [           3 - 1:0] d_saved_a_opcode;
  logic   [           3 - 1:0] saved_a_param;
  logic   [           3 - 1:0] d_saved_a_param;
  logic   [           3 - 1:0] saved_a_size;
  logic   [           3 - 1:0] d_saved_a_size;
  logic   [SOURCE_WIDTH - 1:0] saved_a_source;
  logic   [SOURCE_WIDTH - 1:0] d_saved_a_source;
  logic   [          32 - 1:0] saved_a_address;
  logic   [          32 - 1:0] d_saved_a_address;
  logic   [           4 - 1:0] saved_a_mask;
  logic   [           4 - 1:0] d_saved_a_mask;
  logic   [          32 - 1:0] saved_a_data;
  logic   [          32 - 1:0] d_saved_a_data;
  logic                        saved_a_corrupt;
  logic                        d_saved_a_corrupt;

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
    state_t                      next_state;
    integer                      next_rr;
    integer                      next_owner;
    integer                      next_target;
    logic   [           3 - 1:0] next_saved_a_opcode;
    logic   [           3 - 1:0] next_saved_a_param;
    logic   [           3 - 1:0] next_saved_a_size;
    logic   [SOURCE_WIDTH - 1:0] next_saved_a_source;
    logic   [          32 - 1:0] next_saved_a_address;
    logic   [           4 - 1:0] next_saved_a_mask;
    logic   [          32 - 1:0] next_saved_a_data;
    logic                        next_saved_a_corrupt;
    integer                      winner;
    integer                      index;
    integer                      route;

    // Idle outputs are inactive. State and buffered payload persist until updated.
    s_a_ready            = '0;
    s_d_valid            = '0;
    s_d_opcode           = '0;
    s_d_param            = '0;
    s_d_size             = '0;
    s_d_source           = '0;
    s_d_sink             = '0;
    s_d_denied           = '0;
    s_d_data             = '0;
    s_d_corrupt          = '0;
    m_a_valid            = '0;
    m_a_opcode           = '0;
    m_a_param            = '0;
    m_a_size             = '0;
    m_a_source           = '0;
    m_a_address          = '0;
    m_a_mask             = '0;
    m_a_data             = '0;
    m_a_corrupt          = '0;
    m_d_ready            = '0;
    next_state           = state;
    next_rr              = rr;
    next_owner           = owner;
    next_target          = target;
    next_saved_a_opcode  = saved_a_opcode;
    next_saved_a_param   = saved_a_param;
    next_saved_a_size    = saved_a_size;
    next_saved_a_source  = saved_a_source;
    next_saved_a_address = saved_a_address;
    next_saved_a_mask    = saved_a_mask;
    next_saved_a_data    = saved_a_data;
    next_saved_a_corrupt = saved_a_corrupt;
    winner               = -1;
    index                = 0;
    route                = -1;

    if ((rst != 1'b1)) begin
      case (state)
        STATE_IDLE: begin
          // Search from the round-robin pointer and select the first pending initiator.
          for (int offset = 0; offset < MASTERS; offset++) begin
            index = (rr + offset) % MASTERS;
            if (((winner == -1) && (s_a_valid[index] == 1'b1))) begin
              winner = index;
            end
          end
          if (winner >= 0) begin
            s_a_ready[winner] = 1'b1;
            route = decode_range(s_a_address[winner*32+:32], s_a_address[winner*32+:32], target_base, target_mask,
                                 target_enable);
            next_saved_a_opcode = s_a_opcode[winner*3+:3];
            next_saved_a_param = s_a_param[winner*3+:3];
            next_saved_a_size = s_a_size[winner*3+:3];
            next_saved_a_source = s_a_source[winner*SOURCE_WIDTH+:SOURCE_WIDTH];
            next_saved_a_address = s_a_address[winner*32+:32];
            next_saved_a_mask = s_a_mask[winner*4+:4];
            next_saved_a_data = s_a_data[winner*32+:32];
            next_saved_a_corrupt = s_a_corrupt[winner];
            next_owner = winner;
            next_rr = (winner + 1) % MASTERS;
            if ((route < 0 || int'($unsigned(s_a_size[winner*3+:3])) > 2)) begin
              next_state = STATE_DENIED_D;
            end else begin
              next_target = route;
              next_state  = STATE_SEND_A;
            end
          end
        end
        STATE_SEND_A: begin
          m_a_valid[target]                             = 1'b1;
          m_a_opcode[target*3+:3]                       = saved_a_opcode;
          m_a_param[target*3+:3]                        = saved_a_param;
          m_a_size[target*3+:3]                         = saved_a_size;
          m_a_source[target*SOURCE_WIDTH+:SOURCE_WIDTH] = saved_a_source;
          m_a_address[target*32+:32]                    = saved_a_address;
          m_a_mask[target*4+:4]                         = saved_a_mask;
          m_a_data[target*32+:32]                       = saved_a_data;
          m_a_corrupt[target]                           = saved_a_corrupt;
          if ((m_a_ready[target] == 1'b1)) begin
            next_state = STATE_WAIT_D;
          end
        end
        STATE_WAIT_D: begin
          s_d_valid[owner]                             = m_d_valid[target];
          s_d_opcode[owner*3+:3]                       = m_d_opcode[target*3+:3];
          s_d_param[owner*2+:2]                        = m_d_param[target*2+:2];
          s_d_size[owner*3+:3]                         = m_d_size[target*3+:3];
          s_d_source[owner*SOURCE_WIDTH+:SOURCE_WIDTH] = m_d_source[target*SOURCE_WIDTH+:SOURCE_WIDTH];
          s_d_sink[owner]                              = m_d_sink[target];
          s_d_denied[owner]                            = m_d_denied[target];
          s_d_data[owner*32+:32]                       = m_d_data[target*32+:32];
          s_d_corrupt[owner]                           = m_d_corrupt[target];
          m_d_ready[target]                            = s_d_ready[owner];
          if (((s_d_ready[owner] == 1'b1) && (m_d_valid[target] == 1'b1))) begin
            next_state = STATE_IDLE;
          end
        end
        STATE_DENIED_D: begin
          s_d_valid[owner]                             = 1'b1;
          s_d_denied[owner]                            = 1'b1;
          s_d_size[owner*3+:3]                         = saved_a_size;
          s_d_source[owner*SOURCE_WIDTH+:SOURCE_WIDTH] = saved_a_source;
          if ((saved_a_opcode == 3'd4)) begin
            s_d_opcode[owner*3+:3] = 3'd1;
            s_d_corrupt[owner]     = 1'b1;
          end
          if ((s_d_ready[owner] == 1'b1)) begin
            next_state = STATE_IDLE;
          end
        end
      endcase
    end

    d_state           = next_state;
    d_rr              = next_rr;
    d_owner           = next_owner;
    d_target          = next_target;
    d_saved_a_opcode  = next_saved_a_opcode;
    d_saved_a_param   = next_saved_a_param;
    d_saved_a_size    = next_saved_a_size;
    d_saved_a_source  = next_saved_a_source;
    d_saved_a_address = next_saved_a_address;
    d_saved_a_mask    = next_saved_a_mask;
    d_saved_a_data    = next_saved_a_data;
    d_saved_a_corrupt = next_saved_a_corrupt;
  end

  // Commit the route and transaction state together on the bus clock edge.
  always_ff @(posedge clk) begin : p_register_control
    if ((rst == 1'b1)) begin
      state           <= STATE_IDLE;
      rr              <= 0;
      owner           <= 0;
      target          <= 0;
      saved_a_opcode  <= '0;
      saved_a_param   <= '0;
      saved_a_size    <= '0;
      saved_a_source  <= '0;
      saved_a_address <= '0;
      saved_a_mask    <= '0;
      saved_a_data    <= '0;
      saved_a_corrupt <= '0;
    end else begin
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
    end
  end
endmodule
