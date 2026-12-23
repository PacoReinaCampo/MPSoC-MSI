// BackBone master/slave interconnect.
// All ports share the bus clock and a synchronous reset.
// s_* connects initiators. m_* connects targets. Port zero occupies the low bits.
// Configure one nonoverlapping base/mask window per enabled target.
// Set TARGET_ENABLE only for populated ports. Keep the map stable during transfers.
// Addresses and bus attributes retain the UART bus conventions.
// BackBone has no native stall or error pins. A wrapper keeps PER_EN and
// its payload asserted until s_per_ready, and samples s_per_error at that edge.
// Targets use the original 14-bit word address and combinational read data.

// Route BB transactions between multiple masters and slaves.
module peripheral_msi_bb #(
  // Number of initiator and target ports.
  parameter int MASTERS = 2,
  parameter int TARGETS = 2
) (
  // Shared clock and reset.
  input logic mclk,
  input logic puc_rst,

  // Initiator-facing bus ports.
  input  logic [MASTERS * 14 - 1:0] s_per_addr,
  input  logic [     MASTERS - 1:0] s_per_en,
  input  logic [ MASTERS * 2 - 1:0] s_per_we,
  input  logic [MASTERS * 16 - 1:0] s_per_din,
  output logic [MASTERS * 16 - 1:0] s_per_dout,
  output logic [     MASTERS - 1:0] s_per_ready,
  output logic [     MASTERS - 1:0] s_per_error,

  // Target-facing bus ports.
  output logic [TARGETS * 14 - 1:0] m_per_addr,
  output logic [     TARGETS - 1:0] m_per_en,
  output logic [ TARGETS * 2 - 1:0] m_per_we,
  output logic [TARGETS * 16 - 1:0] m_per_din,
  input  logic [TARGETS * 16 - 1:0] m_per_dout,

  // Target address windows.
  input logic [TARGETS * 14 - 1:0] target_base,
  input logic [TARGETS * 14 - 1:0] target_mask,
  input logic [     TARGETS - 1:0] target_enable
);

  // Round-robin position and saved arbitration context.
  integer rr;
  integer d_rr;

  // Match a whole inclusive interval to one enabled power-of-two address window.
  // A mask contains high-order ones, followed by low-order zeros. Reject overlaps.
  function automatic integer decode_range(input logic [14-1:0] first_addr,  // First included address.
                                          input logic [14-1:0] last_addr,  // Last included address.
                                          input logic [TARGETS*14-1:0] bases,  // Target base addresses.
                                          input logic [TARGETS*14-1:0] masks,  // Target address masks.
                                          /* Enabled target ports. */ input logic [TARGETS-1:0] enables);
    // Window bounds used to reject partial or overlapping matches.
    logic   [14-1:0] mask;
    logic   [14-1:0] span;
    logic   [14-1:0] low_addr;
    logic   [14-1:0] high_addr;
    integer          match;
    match = -1;
    for (int t = 0; t < TARGETS; t++) begin
      mask      = masks[t*14+:14];
      span      = ~mask;
      low_addr  = bases[t*14+:14] & mask;
      high_addr = low_addr | span;
      if (enables[t] && first_addr <= high_addr && last_addr >= low_addr) begin
        if (match != -1 || (span & (span + 1'b1)) != '0 || first_addr < low_addr || last_addr > high_addr) return -1;
        match = t;
      end
    end
    return match;
  endfunction

  // Select a requesting master and route transfers to the decoded target.
  always_comb begin : p_arbitrate_and_route
    // Candidate arbitration and routing state for the next clock edge.
    integer next_rr;
    integer winner;
    integer index;
    integer route;

    // Idle outputs are inactive. State and buffered payload persist until updated.
    s_per_dout  = '0;
    m_per_addr  = '0;
    m_per_en    = '0;
    m_per_we    = '0;
    m_per_din   = '0;
    s_per_ready = '0;
    s_per_error = '0;
    next_rr     = rr;
    winner      = -1;
    index       = 0;
    route       = -1;

    if ((puc_rst != 1'b1)) begin
      // Search from the round-robin pointer and select the first pending initiator.
      for (int offset = 0; offset < MASTERS; offset++) begin
        index = (rr + offset) % MASTERS;
        if (((winner == -1) && (s_per_en[index] == 1'b1))) begin
          winner = index;
        end
      end
      if (winner >= 0) begin
        route =
          decode_range(s_per_addr[winner*14+:14], s_per_addr[winner*14+:14], target_base, target_mask, target_enable);
        s_per_ready[winner] = 1'b1;
        if (route < 0) begin
          s_per_error[winner] = 1'b1;
        end else begin
          m_per_en[route]           = s_per_en[winner];
          m_per_addr[route*14+:14]  = s_per_addr[winner*14+:14];
          m_per_we[route*2+:2]      = s_per_we[winner*2+:2];
          m_per_din[route*16+:16]   = s_per_din[winner*16+:16];
          s_per_dout[winner*16+:16] = m_per_dout[route*16+:16];
        end
        next_rr = (winner + 1) % MASTERS;
      end
    end

    d_rr = next_rr;
  end

  // Commit the route and transaction state together on the bus clock edge.
  always_ff @(posedge mclk) begin : p_register_control
    if ((puc_rst == 1'b1)) begin
      rr <= 0;
    end else begin
      rr <= d_rr;
    end
  end
endmodule
