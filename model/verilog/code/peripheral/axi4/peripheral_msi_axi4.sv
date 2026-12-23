// AXI4 master/slave interconnect.
// All ports share the bus clock and a synchronous reset.
// s_* connects initiators. m_* connects targets. Port zero occupies the low bits.
// Configure one nonoverlapping base/mask window per enabled target.
// Set TARGET_ENABLE only for populated ports. Keep the map stable during transfers.
// Addresses and bus attributes retain the UART bus conventions.
// One burst is outstanding across all initiators. Read and write grants alternate
// when both channels are pending at the same initiator.
// Exclusive accesses and bursts outside one address window return DECERR.
// W can arrive early and is backpressured until the AW route is known.

// Route AXI4 transactions between multiple masters and slaves.
module peripheral_msi_axi4 #(
  // Number of initiator and target ports.
  parameter int MASTERS  = 2,
  parameter int TARGETS  = 2,
  parameter int ID_WIDTH = 4
) (
  // Shared clock and reset.
  input logic aclk,
  input logic areset_n,

  // Initiator-facing bus ports.
  input  logic [MASTERS * ID_WIDTH - 1:0] s_awid,
  input  logic [      MASTERS * 32 - 1:0] s_awaddr,
  input  logic [       MASTERS * 8 - 1:0] s_awlen,
  input  logic [       MASTERS * 3 - 1:0] s_awsize,
  input  logic [       MASTERS * 2 - 1:0] s_awburst,
  input  logic [           MASTERS - 1:0] s_awlock,
  input  logic [       MASTERS * 4 - 1:0] s_awcache,
  input  logic [       MASTERS * 3 - 1:0] s_awprot,
  input  logic [       MASTERS * 4 - 1:0] s_awqos,
  input  logic [       MASTERS * 4 - 1:0] s_awregion,
  input  logic [           MASTERS - 1:0] s_awvalid,
  output logic [           MASTERS - 1:0] s_awready,
  input  logic [      MASTERS * 32 - 1:0] s_wdata,
  input  logic [       MASTERS * 4 - 1:0] s_wstrb,
  input  logic [           MASTERS - 1:0] s_wlast,
  input  logic [           MASTERS - 1:0] s_wvalid,
  output logic [           MASTERS - 1:0] s_wready,
  output logic [MASTERS * ID_WIDTH - 1:0] s_bid,
  output logic [       MASTERS * 2 - 1:0] s_bresp,
  output logic [           MASTERS - 1:0] s_bvalid,
  input  logic [           MASTERS - 1:0] s_bready,
  input  logic [MASTERS * ID_WIDTH - 1:0] s_arid,
  input  logic [      MASTERS * 32 - 1:0] s_araddr,
  input  logic [       MASTERS * 8 - 1:0] s_arlen,
  input  logic [       MASTERS * 3 - 1:0] s_arsize,
  input  logic [       MASTERS * 2 - 1:0] s_arburst,
  input  logic [           MASTERS - 1:0] s_arlock,
  input  logic [       MASTERS * 4 - 1:0] s_arcache,
  input  logic [       MASTERS * 3 - 1:0] s_arprot,
  input  logic [       MASTERS * 4 - 1:0] s_arqos,
  input  logic [       MASTERS * 4 - 1:0] s_arregion,
  input  logic [           MASTERS - 1:0] s_arvalid,
  output logic [           MASTERS - 1:0] s_arready,
  output logic [MASTERS * ID_WIDTH - 1:0] s_rid,
  output logic [      MASTERS * 32 - 1:0] s_rdata,
  output logic [       MASTERS * 2 - 1:0] s_rresp,
  output logic [           MASTERS - 1:0] s_rlast,
  output logic [           MASTERS - 1:0] s_rvalid,
  input  logic [           MASTERS - 1:0] s_rready,

  // Target-facing bus ports.
  output logic [TARGETS * ID_WIDTH - 1:0] m_awid,
  output logic [      TARGETS * 32 - 1:0] m_awaddr,
  output logic [       TARGETS * 8 - 1:0] m_awlen,
  output logic [       TARGETS * 3 - 1:0] m_awsize,
  output logic [       TARGETS * 2 - 1:0] m_awburst,
  output logic [           TARGETS - 1:0] m_awlock,
  output logic [       TARGETS * 4 - 1:0] m_awcache,
  output logic [       TARGETS * 3 - 1:0] m_awprot,
  output logic [       TARGETS * 4 - 1:0] m_awqos,
  output logic [       TARGETS * 4 - 1:0] m_awregion,
  output logic [           TARGETS - 1:0] m_awvalid,
  input  logic [           TARGETS - 1:0] m_awready,
  output logic [      TARGETS * 32 - 1:0] m_wdata,
  output logic [       TARGETS * 4 - 1:0] m_wstrb,
  output logic [           TARGETS - 1:0] m_wlast,
  output logic [           TARGETS - 1:0] m_wvalid,
  input  logic [           TARGETS - 1:0] m_wready,
  input  logic [TARGETS * ID_WIDTH - 1:0] m_bid,
  input  logic [       TARGETS * 2 - 1:0] m_bresp,
  input  logic [           TARGETS - 1:0] m_bvalid,
  output logic [           TARGETS - 1:0] m_bready,
  output logic [TARGETS * ID_WIDTH - 1:0] m_arid,
  output logic [      TARGETS * 32 - 1:0] m_araddr,
  output logic [       TARGETS * 8 - 1:0] m_arlen,
  output logic [       TARGETS * 3 - 1:0] m_arsize,
  output logic [       TARGETS * 2 - 1:0] m_arburst,
  output logic [           TARGETS - 1:0] m_arlock,
  output logic [       TARGETS * 4 - 1:0] m_arcache,
  output logic [       TARGETS * 3 - 1:0] m_arprot,
  output logic [       TARGETS * 4 - 1:0] m_arqos,
  output logic [       TARGETS * 4 - 1:0] m_arregion,
  output logic [           TARGETS - 1:0] m_arvalid,
  input  logic [           TARGETS - 1:0] m_arready,
  input  logic [TARGETS * ID_WIDTH - 1:0] m_rid,
  input  logic [      TARGETS * 32 - 1:0] m_rdata,
  input  logic [       TARGETS * 2 - 1:0] m_rresp,
  input  logic [           TARGETS - 1:0] m_rlast,
  input  logic [           TARGETS - 1:0] m_rvalid,
  output logic [           TARGETS - 1:0] m_rready,

  // Target address windows.
  input logic [TARGETS * 32 - 1:0] target_base,
  input logic [TARGETS * 32 - 1:0] target_mask,
  input logic [     TARGETS - 1:0] target_enable
);

  // Transfer phases used by the controller.
  typedef enum int {
    STATE_IDLE,
    STATE_SEND_AW,
    STATE_SEND_W,
    STATE_WAIT_B,
    STATE_SEND_AR,
    STATE_WAIT_R,
    STATE_DROP_W,
    STATE_ERROR_B,
    STATE_ERROR_R
  } state_t;

  // Current transaction phase and retained request information.
  state_t                  state;
  state_t                  d_state;
  // Round-robin position and saved arbitration context.
  integer                  rr;
  integer                  d_rr;
  integer                  owner;
  integer                  d_owner;
  integer                  target;
  integer                  d_target;
  logic   [ MASTERS - 1:0] prefer_read;
  logic   [ MASTERS - 1:0] d_prefer_read;
  integer                  beats_left;
  integer                  d_beats_left;
  logic   [ID_WIDTH - 1:0] saved_awid;
  logic   [ID_WIDTH - 1:0] d_saved_awid;
  logic   [      32 - 1:0] saved_awaddr;
  logic   [      32 - 1:0] d_saved_awaddr;
  logic   [       8 - 1:0] saved_awlen;
  logic   [       8 - 1:0] d_saved_awlen;
  logic   [       3 - 1:0] saved_awsize;
  logic   [       3 - 1:0] d_saved_awsize;
  logic   [       2 - 1:0] saved_awburst;
  logic   [       2 - 1:0] d_saved_awburst;
  logic                    saved_awlock;
  logic                    d_saved_awlock;
  logic   [       4 - 1:0] saved_awcache;
  logic   [       4 - 1:0] d_saved_awcache;
  logic   [       3 - 1:0] saved_awprot;
  logic   [       3 - 1:0] d_saved_awprot;
  logic   [       4 - 1:0] saved_awqos;
  logic   [       4 - 1:0] d_saved_awqos;
  logic   [       4 - 1:0] saved_awregion;
  logic   [       4 - 1:0] d_saved_awregion;
  logic   [ID_WIDTH - 1:0] saved_arid;
  logic   [ID_WIDTH - 1:0] d_saved_arid;
  logic   [      32 - 1:0] saved_araddr;
  logic   [      32 - 1:0] d_saved_araddr;
  logic   [       8 - 1:0] saved_arlen;
  logic   [       8 - 1:0] d_saved_arlen;
  logic   [       3 - 1:0] saved_arsize;
  logic   [       3 - 1:0] d_saved_arsize;
  logic   [       2 - 1:0] saved_arburst;
  logic   [       2 - 1:0] d_saved_arburst;
  logic                    saved_arlock;
  logic                    d_saved_arlock;
  logic   [       4 - 1:0] saved_arcache;
  logic   [       4 - 1:0] d_saved_arcache;
  logic   [       3 - 1:0] saved_arprot;
  logic   [       3 - 1:0] d_saved_arprot;
  logic   [       4 - 1:0] saved_arqos;
  logic   [       4 - 1:0] d_saved_arqos;
  logic   [       4 - 1:0] saved_arregion;
  logic   [       4 - 1:0] d_saved_arregion;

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
        if (match != -1 || (span & (span + 1'b1)) != '0 || first_addr < low_addr || last_addr > high_addr) return -1;
        match = t;
      end
    end
    return match;
  endfunction

  // Compute all bytes covered by FIXED, INCR, or WRAP, without 32-bit overflow.
  function automatic integer burst_target(input logic [31:0] addr,  // Transfer address.
                                          input logic [7:0] len,  // Encoded burst length.
                                          input logic [2:0] size,  // Transfer size code.
                                          input logic [1:0] burst,  // Burst mode encoding.
                                          input logic lock,  // Locked transfer flag.
                                          input logic [TARGETS*32-1:0] bases,  // Target base addresses.
                                          input logic [TARGETS*32-1:0] masks,  // Target address masks.
                                          /* Enabled target ports. */ input logic [TARGETS-1:0] enables);
    // Bounds and alignment of the transfer range.
    logic   [32:0] first_addr;
    logic   [32:0] last_addr;
    logic   [32:0] aligned;
    logic   [32:0] bytes_per_beat;
    logic   [32:0] span;
    integer        beats;
    if (lock || size > 2 || burst == 3) return -1;
    beats          = int'(len) + 1;
    bytes_per_beat = 33'd1 << size;
    first_addr     = {1'b0, addr};
    aligned        = first_addr & ~(bytes_per_beat - 1'b1);
    span           = bytes_per_beat * 33'(beats);
    case (burst)
      0: begin
        if (beats > 16) return -1;
        last_addr = aligned + bytes_per_beat - 1'b1;
      end
      1: last_addr = aligned + span - 1'b1;
      default: begin
        if (first_addr != aligned || !(beats inside {2, 4, 8, 16})) return -1;
        first_addr = aligned & ~(span - 1'b1);
        last_addr  = first_addr + span - 1'b1;
      end
    endcase
    if (last_addr[32] || first_addr[31:12] != last_addr[31:12]) return -1;
    return decode_range(first_addr[31:0], last_addr[31:0], bases, masks, enables);
  endfunction

  // Select a requesting master and route transfers to the decoded target.
  always_comb begin : p_arbitrate_and_route
    // Candidate arbitration and routing state for the next clock edge.
    state_t                  next_state;
    integer                  next_rr;
    integer                  next_owner;
    integer                  next_target;
    logic   [ MASTERS - 1:0] next_prefer_read;
    integer                  next_beats_left;
    logic   [ID_WIDTH - 1:0] next_saved_awid;
    logic   [      32 - 1:0] next_saved_awaddr;
    logic   [       8 - 1:0] next_saved_awlen;
    logic   [       3 - 1:0] next_saved_awsize;
    logic   [       2 - 1:0] next_saved_awburst;
    logic                    next_saved_awlock;
    logic   [       4 - 1:0] next_saved_awcache;
    logic   [       3 - 1:0] next_saved_awprot;
    logic   [       4 - 1:0] next_saved_awqos;
    logic   [       4 - 1:0] next_saved_awregion;
    logic   [ID_WIDTH - 1:0] next_saved_arid;
    logic   [      32 - 1:0] next_saved_araddr;
    logic   [       8 - 1:0] next_saved_arlen;
    logic   [       3 - 1:0] next_saved_arsize;
    logic   [       2 - 1:0] next_saved_arburst;
    logic                    next_saved_arlock;
    logic   [       4 - 1:0] next_saved_arcache;
    logic   [       3 - 1:0] next_saved_arprot;
    logic   [       4 - 1:0] next_saved_arqos;
    logic   [       4 - 1:0] next_saved_arregion;
    integer                  winner;
    integer                  index;
    integer                  route;

    // Idle outputs are inactive. State and buffered payload persist until updated.
    s_awready           = '0;
    s_wready            = '0;
    s_bid               = '0;
    s_bresp             = '0;
    s_bvalid            = '0;
    s_arready           = '0;
    s_rid               = '0;
    s_rdata             = '0;
    s_rresp             = '0;
    s_rlast             = '0;
    s_rvalid            = '0;
    m_awid              = '0;
    m_awaddr            = '0;
    m_awlen             = '0;
    m_awsize            = '0;
    m_awburst           = '0;
    m_awlock            = '0;
    m_awcache           = '0;
    m_awprot            = '0;
    m_awqos             = '0;
    m_awregion          = '0;
    m_awvalid           = '0;
    m_wdata             = '0;
    m_wstrb             = '0;
    m_wlast             = '0;
    m_wvalid            = '0;
    m_bready            = '0;
    m_arid              = '0;
    m_araddr            = '0;
    m_arlen             = '0;
    m_arsize            = '0;
    m_arburst           = '0;
    m_arlock            = '0;
    m_arcache           = '0;
    m_arprot            = '0;
    m_arqos             = '0;
    m_arregion          = '0;
    m_arvalid           = '0;
    m_rready            = '0;
    next_state          = state;
    next_rr             = rr;
    next_owner          = owner;
    next_target         = target;
    next_prefer_read    = prefer_read;
    next_beats_left     = beats_left;
    next_saved_awid     = saved_awid;
    next_saved_awaddr   = saved_awaddr;
    next_saved_awlen    = saved_awlen;
    next_saved_awsize   = saved_awsize;
    next_saved_awburst  = saved_awburst;
    next_saved_awlock   = saved_awlock;
    next_saved_awcache  = saved_awcache;
    next_saved_awprot   = saved_awprot;
    next_saved_awqos    = saved_awqos;
    next_saved_awregion = saved_awregion;
    next_saved_arid     = saved_arid;
    next_saved_araddr   = saved_araddr;
    next_saved_arlen    = saved_arlen;
    next_saved_arsize   = saved_arsize;
    next_saved_arburst  = saved_arburst;
    next_saved_arlock   = saved_arlock;
    next_saved_arcache  = saved_arcache;
    next_saved_arprot   = saved_arprot;
    next_saved_arqos    = saved_arqos;
    next_saved_arregion = saved_arregion;
    winner              = -1;
    index               = 0;
    route               = -1;

    if ((areset_n != 1'b0)) begin
      case (state)
        STATE_IDLE: begin
          // Search from the round-robin pointer and select the first pending initiator.
          for (int offset = 0; offset < MASTERS; offset++) begin
            index = (rr + offset) % MASTERS;
            if (((winner == -1) && ((s_awvalid[index] == 1'b1) || (s_arvalid[index] == 1'b1)))) begin
              winner = index;
            end
          end
          if (winner >= 0) begin
            next_owner = winner;
            next_rr    = (winner + 1) % MASTERS;
            if (((s_arvalid[winner] == 1'b1) && ((prefer_read[winner] == 1'b1) || (s_awvalid[winner] == 1'b0)))) begin
              s_arready[winner] = 1'b1;
              next_saved_arid = s_arid[winner*ID_WIDTH+:ID_WIDTH];
              next_saved_araddr = s_araddr[winner*32+:32];
              next_saved_arlen = s_arlen[winner*8+:8];
              next_saved_arsize = s_arsize[winner*3+:3];
              next_saved_arburst = s_arburst[winner*2+:2];
              next_saved_arlock = s_arlock[winner];
              next_saved_arcache = s_arcache[winner*4+:4];
              next_saved_arprot = s_arprot[winner*3+:3];
              next_saved_arqos = s_arqos[winner*4+:4];
              next_saved_arregion = s_arregion[winner*4+:4];
              next_prefer_read[winner] = 1'b0;
              route = burst_target(
                s_araddr[winner*32+:32],
                s_arlen[winner*8+:8],
                s_arsize[winner*3+:3],
                s_arburst[winner*2+:2],
                s_arlock[winner],
                target_base,
                target_mask,
                target_enable
              );
              next_beats_left = int'($unsigned(s_arlen[winner*8+:8])) + 1;
              if (route < 0) begin
                next_state = STATE_ERROR_R;
              end else begin
                next_target = route;
                next_state  = STATE_SEND_AR;
              end
            end else begin
              s_awready[winner] = 1'b1;
              next_saved_awid = s_awid[winner*ID_WIDTH+:ID_WIDTH];
              next_saved_awaddr = s_awaddr[winner*32+:32];
              next_saved_awlen = s_awlen[winner*8+:8];
              next_saved_awsize = s_awsize[winner*3+:3];
              next_saved_awburst = s_awburst[winner*2+:2];
              next_saved_awlock = s_awlock[winner];
              next_saved_awcache = s_awcache[winner*4+:4];
              next_saved_awprot = s_awprot[winner*3+:3];
              next_saved_awqos = s_awqos[winner*4+:4];
              next_saved_awregion = s_awregion[winner*4+:4];
              next_prefer_read[winner] = 1'b1;
              route = burst_target(
                s_awaddr[winner*32+:32],
                s_awlen[winner*8+:8],
                s_awsize[winner*3+:3],
                s_awburst[winner*2+:2],
                s_awlock[winner],
                target_base,
                target_mask,
                target_enable
              );
              next_beats_left = int'($unsigned(s_awlen[winner*8+:8])) + 1;
              if (route < 0) begin
                next_state = STATE_DROP_W;
              end else begin
                next_target = route;
                next_state  = STATE_SEND_AW;
              end
            end
          end
        end
        STATE_SEND_AW: begin
          m_awvalid[target]                 = 1'b1;
          m_awid[target*ID_WIDTH+:ID_WIDTH] = saved_awid;
          m_awaddr[target*32+:32]           = saved_awaddr;
          m_awlen[target*8+:8]              = saved_awlen;
          m_awsize[target*3+:3]             = saved_awsize;
          m_awburst[target*2+:2]            = saved_awburst;
          m_awlock[target]                  = saved_awlock;
          m_awcache[target*4+:4]            = saved_awcache;
          m_awprot[target*3+:3]             = saved_awprot;
          m_awqos[target*4+:4]              = saved_awqos;
          m_awregion[target*4+:4]           = saved_awregion;
          if ((m_awready[target] == 1'b1)) begin
            next_state = STATE_SEND_W;
          end
        end
        STATE_SEND_AR: begin
          m_arvalid[target]                 = 1'b1;
          m_arid[target*ID_WIDTH+:ID_WIDTH] = saved_arid;
          m_araddr[target*32+:32]           = saved_araddr;
          m_arlen[target*8+:8]              = saved_arlen;
          m_arsize[target*3+:3]             = saved_arsize;
          m_arburst[target*2+:2]            = saved_arburst;
          m_arlock[target]                  = saved_arlock;
          m_arcache[target*4+:4]            = saved_arcache;
          m_arprot[target*3+:3]             = saved_arprot;
          m_arqos[target*4+:4]              = saved_arqos;
          m_arregion[target*4+:4]           = saved_arregion;
          if ((m_arready[target] == 1'b1)) begin
            next_state = STATE_WAIT_R;
          end
        end
        STATE_SEND_W: begin
          m_wvalid[target]       = s_wvalid[owner];
          m_wdata[target*32+:32] = s_wdata[owner*32+:32];
          m_wstrb[target*4+:4]   = s_wstrb[owner*4+:4];
          m_wlast[target]        = s_wlast[owner];
          s_wready[owner]        = m_wready[target];
          if (((s_wvalid[owner] == 1'b1) && (m_wready[target] == 1'b1) && (s_wlast[owner] == 1'b1))) begin
            next_state = STATE_WAIT_B;
          end
        end
        STATE_WAIT_B: begin
          s_bvalid[owner]                 = m_bvalid[target];
          s_bid[owner*ID_WIDTH+:ID_WIDTH] = m_bid[target*ID_WIDTH+:ID_WIDTH];
          s_bresp[owner*2+:2]             = m_bresp[target*2+:2];
          m_bready[target]                = s_bready[owner];
          if (((m_bvalid[target] == 1'b1) && (s_bready[owner] == 1'b1))) begin
            next_state = STATE_IDLE;
          end
        end
        STATE_WAIT_R: begin
          s_rvalid[owner]                 = m_rvalid[target];
          s_rid[owner*ID_WIDTH+:ID_WIDTH] = m_rid[target*ID_WIDTH+:ID_WIDTH];
          s_rdata[owner*32+:32]           = m_rdata[target*32+:32];
          s_rresp[owner*2+:2]             = m_rresp[target*2+:2];
          s_rlast[owner]                  = m_rlast[target];
          m_rready[target]                = s_rready[owner];
          if (((m_rvalid[target] == 1'b1) && (s_rready[owner] == 1'b1) && (m_rlast[target] == 1'b1))) begin
            next_state = STATE_IDLE;
          end
        end
        STATE_DROP_W: begin
          // Consume every W beat for the rejected AW before issuing a single B response.
          s_wready[owner] = 1'b1;
          if ((s_wvalid[owner] == 1'b1)) begin
            next_beats_left = beats_left - 1;
            if ((beats_left == 1)) begin
              next_state = STATE_ERROR_B;
            end
          end
        end
        STATE_ERROR_B: begin
          s_bvalid[owner]                 = 1'b1;
          s_bresp[owner*2+:2]             = 2'd3;
          s_bid[owner*ID_WIDTH+:ID_WIDTH] = saved_awid;
          if ((s_bready[owner] == 1'b1)) begin
            next_state = STATE_IDLE;
          end
        end
        STATE_ERROR_R: begin
          // Return the requested number of error beats under normal R backpressure.
          s_rvalid[owner]                 = 1'b1;
          s_rresp[owner*2+:2]             = 2'd3;
          s_rid[owner*ID_WIDTH+:ID_WIDTH] = saved_arid;
          if ((beats_left == 1)) begin
            s_rlast[owner] = 1'b1;
          end
          if ((s_rready[owner] == 1'b1)) begin
            next_beats_left = beats_left - 1;
            if ((beats_left == 1)) begin
              next_state = STATE_IDLE;
            end
          end
        end
      endcase
    end

    d_state          = next_state;
    d_rr             = next_rr;
    d_owner          = next_owner;
    d_target         = next_target;
    d_prefer_read    = next_prefer_read;
    d_beats_left     = next_beats_left;
    d_saved_awid     = next_saved_awid;
    d_saved_awaddr   = next_saved_awaddr;
    d_saved_awlen    = next_saved_awlen;
    d_saved_awsize   = next_saved_awsize;
    d_saved_awburst  = next_saved_awburst;
    d_saved_awlock   = next_saved_awlock;
    d_saved_awcache  = next_saved_awcache;
    d_saved_awprot   = next_saved_awprot;
    d_saved_awqos    = next_saved_awqos;
    d_saved_awregion = next_saved_awregion;
    d_saved_arid     = next_saved_arid;
    d_saved_araddr   = next_saved_araddr;
    d_saved_arlen    = next_saved_arlen;
    d_saved_arsize   = next_saved_arsize;
    d_saved_arburst  = next_saved_arburst;
    d_saved_arlock   = next_saved_arlock;
    d_saved_arcache  = next_saved_arcache;
    d_saved_arprot   = next_saved_arprot;
    d_saved_arqos    = next_saved_arqos;
    d_saved_arregion = next_saved_arregion;
  end

  // Commit the route and transaction state together on the bus clock edge.
  always_ff @(posedge aclk) begin : p_register_control
    if ((areset_n == 1'b0)) begin
      state          <= STATE_IDLE;
      rr             <= 0;
      owner          <= 0;
      target         <= 0;
      prefer_read    <= '0;
      beats_left     <= 0;
      saved_awid     <= '0;
      saved_awaddr   <= '0;
      saved_awlen    <= '0;
      saved_awsize   <= '0;
      saved_awburst  <= '0;
      saved_awlock   <= '0;
      saved_awcache  <= '0;
      saved_awprot   <= '0;
      saved_awqos    <= '0;
      saved_awregion <= '0;
      saved_arid     <= '0;
      saved_araddr   <= '0;
      saved_arlen    <= '0;
      saved_arsize   <= '0;
      saved_arburst  <= '0;
      saved_arlock   <= '0;
      saved_arcache  <= '0;
      saved_arprot   <= '0;
      saved_arqos    <= '0;
      saved_arregion <= '0;
    end else begin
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
    end
  end
endmodule
