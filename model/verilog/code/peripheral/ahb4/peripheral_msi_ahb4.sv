// AHB4 master/slave interconnect.
// All ports share the bus clock and a synchronous reset.
// s_* connects initiators. m_* connects targets. Port zero occupies the low bits.
// Configure one nonoverlapping base/mask window per enabled target.
// Set TARGET_ENABLE only for populated ports. Keep the map stable during transfers.
// Addresses and bus attributes retain the UART bus conventions.
// Windows cover at least one aligned 32-bit word.
// Each initiator has a one-entry address buffer. Connect its HREADY to its HREADYOUT
// through the upstream response mux. HWDATA remains with the initiator until completion.
// Supports unlocked single NONSEQ transfers. Other transfer types receive a two-cycle ERROR.

module peripheral_msi_ahb4 #(
    parameter int MASTERS = 2,
    parameter int TARGETS = 2
) (
    // Shared clock and reset.
    input logic hclk,
    input logic hresetn,

    // Initiator-facing bus ports.
    input logic [MASTERS - 1:0] s_hsel,
    input logic [MASTERS * 32 - 1:0] s_haddr,
    input logic [MASTERS * 2 - 1:0] s_htrans,
    input logic [MASTERS - 1:0] s_hwrite,
    input logic [MASTERS * 3 - 1:0] s_hsize,
    input logic [MASTERS * 3 - 1:0] s_hburst,
    input logic [MASTERS * 4 - 1:0] s_hprot,
    input logic [MASTERS - 1:0] s_hmastlock,
    input logic [MASTERS * 32 - 1:0] s_hwdata,
    input logic [MASTERS - 1:0] s_hready,
    output logic [MASTERS * 32 - 1:0] s_hrdata,
    output logic [MASTERS - 1:0] s_hreadyout,
    output logic [MASTERS - 1:0] s_hresp,

    // Target-facing bus ports.
    output logic [TARGETS - 1:0] m_hsel,
    output logic [TARGETS * 32 - 1:0] m_haddr,
    output logic [TARGETS * 2 - 1:0] m_htrans,
    output logic [TARGETS - 1:0] m_hwrite,
    output logic [TARGETS * 3 - 1:0] m_hsize,
    output logic [TARGETS * 3 - 1:0] m_hburst,
    output logic [TARGETS * 4 - 1:0] m_hprot,
    output logic [TARGETS - 1:0] m_hmastlock,
    output logic [TARGETS * 32 - 1:0] m_hwdata,
    output logic [TARGETS - 1:0] m_hready,
    input logic [TARGETS * 32 - 1:0] m_hrdata,
    input logic [TARGETS - 1:0] m_hreadyout,
    input logic [TARGETS - 1:0] m_hresp,

    // Target address windows.
    input logic [TARGETS * 32 - 1:0] target_base,
    input logic [TARGETS * 32 - 1:0] target_mask,
    input logic [TARGETS - 1:0] target_enable
);

    typedef enum int { IDLE, ADDRESS_PHASE, DATA_PHASE, ERROR_FIRST, ERROR_LAST } state_t;
    state_t state, d_state;
    integer rr, d_rr;
    integer owner, d_owner;
    integer target, d_target;
    logic [MASTERS * 32 - 1:0] saved_haddr, d_saved_haddr;
    logic [MASTERS * 2 - 1:0] saved_htrans, d_saved_htrans;
    logic [MASTERS - 1:0] saved_hwrite, d_saved_hwrite;
    logic [MASTERS * 3 - 1:0] saved_hsize, d_saved_hsize;
    logic [MASTERS * 3 - 1:0] saved_hburst, d_saved_hburst;
    logic [MASTERS * 4 - 1:0] saved_hprot, d_saved_hprot;
    logic [MASTERS - 1:0] saved_hmastlock, d_saved_hmastlock;
    logic [MASTERS - 1:0] pending, d_pending;

    // Match a whole inclusive interval to one enabled power-of-two address window.
    // A mask contains high-order ones, followed by low-order zeros. Reject overlaps.
    function automatic integer decode_range(
        input logic [32-1:0] first_addr, last_addr,
        input logic [TARGETS*32-1:0] bases, masks,
        input logic [TARGETS-1:0] enables
    );
        logic [32-1:0] mask, span, low_addr, high_addr;
        integer match;
        match = -1;
        for (int t = 0; t < TARGETS; t++) begin
            mask = masks[t*32 +: 32];
            span = ~mask;
            low_addr = bases[t*32 +: 32] & mask;
            high_addr = low_addr | span;
            if (enables[t] && first_addr <= high_addr && last_addr >= low_addr) begin
                if (match != -1 || (span & (span + 1'b1)) != '0 || span[1:0] != 2'b11 ||
                    first_addr < low_addr || last_addr > high_addr)
                    return -1;
                match = t;
            end
        end
        return match;
    endfunction

    always_comb begin
        state_t next_state;
        integer next_rr;
        integer next_owner;
        integer next_target;
        logic [MASTERS * 32 - 1:0] next_saved_haddr;
        logic [MASTERS * 2 - 1:0] next_saved_htrans;
        logic [MASTERS - 1:0] next_saved_hwrite;
        logic [MASTERS * 3 - 1:0] next_saved_hsize;
        logic [MASTERS * 3 - 1:0] next_saved_hburst;
        logic [MASTERS * 4 - 1:0] next_saved_hprot;
        logic [MASTERS - 1:0] next_saved_hmastlock;
        logic [MASTERS - 1:0] next_pending;
        integer winner;
        integer index;
        integer route;
        integer completed;

        // Idle outputs are inactive. State and buffered payload persist until updated.
        s_hrdata = '0;
        s_hreadyout = '0;
        s_hresp = '0;
        m_hsel = '0;
        m_haddr = '0;
        m_htrans = '0;
        m_hwrite = '0;
        m_hsize = '0;
        m_hburst = '0;
        m_hprot = '0;
        m_hmastlock = '0;
        m_hwdata = '0;
        m_hready = '0;
        next_state = state;
        next_rr = rr;
        next_owner = owner;
        next_target = target;
        next_saved_haddr = saved_haddr;
        next_saved_htrans = saved_htrans;
        next_saved_hwrite = saved_hwrite;
        next_saved_hsize = saved_hsize;
        next_saved_hburst = saved_hburst;
        next_saved_hprot = saved_hprot;
        next_saved_hmastlock = saved_hmastlock;
        next_pending = pending;
        winner = -1;
        index = 0;
        route = -1;
        completed = -1;

        if ((hresetn != 1'b0)) begin
            case (state)
                IDLE: begin
                    // Search from the round-robin pointer and select the first pending initiator.
                    for (int offset = 0; offset < MASTERS; offset++) begin
                        index = (rr + offset) % MASTERS;
                        if (((winner == -1) && (pending[index] == 1'b1))) begin
                            winner = index;
                        end
                    end
                    if (winner >= 0) begin
                        route = decode_range(saved_haddr[winner * 32 +: 32], saved_haddr[winner * 32 +: 32],
                            target_base, target_mask, target_enable);
                        next_owner = winner;
                        next_rr = (winner + 1) % MASTERS;
                        if ((route < 0 || int'($unsigned(saved_hsize[winner * 3 +: 3])) > 2
                            || (saved_hburst[winner * 3 +: 3] != 3'd0) || (saved_htrans[winner * 2 +: 2] != 2'd2)
                            || (saved_hmastlock[winner] == 1'b1))) begin
                            next_state = ERROR_FIRST;
                        end else begin
                            next_target = route;
                            next_state = ADDRESS_PHASE;
                        end
                    end
                end
                ADDRESS_PHASE: begin
                    // Launch the selected address. The downstream port has no older transfer.
                    m_hready[target] = 1'b1;
                    m_hsel[target] = 1'b1;
                    m_haddr[target * 32 +: 32] = saved_haddr[owner * 32 +: 32];
                    m_htrans[target * 2 +: 2] = saved_htrans[owner * 2 +: 2];
                    m_hwrite[target] = saved_hwrite[owner];
                    m_hsize[target * 3 +: 3] = saved_hsize[owner * 3 +: 3];
                    m_hburst[target * 3 +: 3] = saved_hburst[owner * 3 +: 3];
                    m_hprot[target * 4 +: 4] = saved_hprot[owner * 4 +: 4];
                    m_hmastlock[target] = saved_hmastlock[owner];
                    next_state = DATA_PHASE;
                end
                DATA_PHASE: begin
                    m_hwdata[target * 32 +: 32] = s_hwdata[owner * 32 +: 32];
                    s_hrdata[owner * 32 +: 32] = m_hrdata[target * 32 +: 32];
                    s_hresp[owner] = m_hresp[target];
                    if ((m_hreadyout[target] == 1'b1)) begin
                        completed = owner;
                        if ((s_hready[owner] == 1'b1)) begin
                            m_hready[target] = 1'b1;
                            next_state = IDLE;
                        end
                    end
                end
                ERROR_FIRST: begin
                    s_hresp[owner] = 1'b1;
                    next_state = ERROR_LAST;
                end
                ERROR_LAST: begin
                    s_hresp[owner] = 1'b1;
                    completed = owner;
                    if ((s_hready[owner] == 1'b1)) begin
                        next_state = IDLE;
                    end
                end
            endcase

            // Accept a new address when the buffer is free or the preceding data phase completes.
            for (int i = 0; i < MASTERS; i++) begin
                if (((pending[i] == 1'b0) || (completed == i))) begin
                    s_hreadyout[i] = 1'b1;
                    if ((s_hready[i] == 1'b1)) begin
                        next_pending[i] = 1'b0;
                        if (((s_hsel[i] == 1'b1) && (s_htrans[(i * 2) + 1] == 1'b1))) begin
                            next_saved_haddr[i * 32 +: 32] = s_haddr[i * 32 +: 32];
                            next_saved_htrans[i * 2 +: 2] = s_htrans[i * 2 +: 2];
                            next_saved_hwrite[i] = s_hwrite[i];
                            next_saved_hsize[i * 3 +: 3] = s_hsize[i * 3 +: 3];
                            next_saved_hburst[i * 3 +: 3] = s_hburst[i * 3 +: 3];
                            next_saved_hprot[i * 4 +: 4] = s_hprot[i * 4 +: 4];
                            next_saved_hmastlock[i] = s_hmastlock[i];
                            next_pending[i] = 1'b1;
                        end
                    end
                end
            end
        end

        d_state = next_state;
        d_rr = next_rr;
        d_owner = next_owner;
        d_target = next_target;
        d_saved_haddr = next_saved_haddr;
        d_saved_htrans = next_saved_htrans;
        d_saved_hwrite = next_saved_hwrite;
        d_saved_hsize = next_saved_hsize;
        d_saved_hburst = next_saved_hburst;
        d_saved_hprot = next_saved_hprot;
        d_saved_hmastlock = next_saved_hmastlock;
        d_pending = next_pending;
    end

    // Commit the route and transaction state together on the bus clock edge.
    always_ff @(posedge hclk) begin
        if ((hresetn == 1'b0)) begin
            state <= IDLE;
            rr <= 0;
            owner <= 0;
            target <= 0;
            saved_haddr <= '0;
            saved_htrans <= '0;
            saved_hwrite <= '0;
            saved_hsize <= '0;
            saved_hburst <= '0;
            saved_hprot <= '0;
            saved_hmastlock <= '0;
            pending <= '0;
        end else begin
            state <= d_state;
            rr <= d_rr;
            owner <= d_owner;
            target <= d_target;
            saved_haddr <= d_saved_haddr;
            saved_htrans <= d_saved_htrans;
            saved_hwrite <= d_saved_hwrite;
            saved_hsize <= d_saved_hsize;
            saved_hburst <= d_saved_hburst;
            saved_hprot <= d_saved_hprot;
            saved_hmastlock <= d_saved_hmastlock;
            pending <= d_pending;
        end
    end
endmodule
