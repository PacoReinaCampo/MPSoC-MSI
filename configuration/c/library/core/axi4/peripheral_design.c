// Copyright (c) 2020-2024 by the author(s)                                      //
//                                                                               //
// Permission is hereby granted, free of charge, to any person obtaining a copy  //
// of this software and associated documentation files (the "Software"), to deal //
// in the Software without restriction, including without limitation the rights  //
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell     //
// copies of the Software, and to permit persons to whom the Software is         //
// furnished to do so, subject to the following conditions:                      //
//                                                                               //
// The above copyright notice and this permission notice shall be included in    //
// all copies or substantial portions of the Software.                           //
//                                                                               //
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR    //
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,      //
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE   //
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER        //
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, //
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN     //
// THE SOFTWARE.                                                                 //
//                                                                               //
// ============================================================================= //
// Author(s):                                                                    //
//   Paco Reina Campo <pacoreinacampo@queenfield.tech>                           //
//                                                                               //
///////////////////////////////////////////////////////////////////////////////////

#include "peripheral_design.h"

#include <stdlib.h>
#include <string.h>

typedef enum {
    PHASE_IDLE,
    PHASE_DROP_W,
    PHASE_ERROR_B,
    PHASE_ERROR_R,
    PHASE_SEND_AR,
    PHASE_SEND_AW,
    PHASE_SEND_W,
    PHASE_WAIT_B,
    PHASE_WAIT_R
} bus_phase;
typedef struct {
    bus_phase phase;
    int next_master;
    int owner;
    int target;
    unsigned beats_left;
    uint32_t saved_awid;
    uint32_t saved_awaddr;
    uint32_t saved_awlen;
    uint32_t saved_awsize;
    uint32_t saved_awburst;
    uint32_t saved_awlock;
    uint32_t saved_awcache;
    uint32_t saved_awprot;
    uint32_t saved_awqos;
    uint32_t saved_awregion;
    uint32_t saved_arid;
    uint32_t saved_araddr;
    uint32_t saved_arlen;
    uint32_t saved_arsize;
    uint32_t saved_arburst;
    uint32_t saved_arlock;
    uint32_t saved_arcache;
    uint32_t saved_arprot;
    uint32_t saved_arqos;
    uint32_t saved_arregion;
} bus_state;

typedef struct {
    uint32_t prefer_read;
} port_state;

struct peripheral_design {
    int masters, targets;
    unsigned id_width;

    bus_state state;
    port_state *ports, *next_ports;
};

peripheral_design *peripheral_create(int masters, int targets, unsigned id_width,
                                     bool word_addressed)
{
    if (masters < 1 || targets < 1 || masters > INT32_MAX / 2 || id_width < 1 || id_width > 16 ||
        (size_t)masters > SIZE_MAX / sizeof(peripheral_initiator_output) ||
        (size_t)targets > SIZE_MAX / sizeof(peripheral_target_output))
        return NULL;
    peripheral_design *m = (peripheral_design *)calloc(1, sizeof(*m));
    if (!m)
        return NULL;
    m->masters = masters;
    m->targets = targets;
    m->id_width = id_width;
    (void)word_addressed;

    m->ports = (port_state *)calloc(masters, sizeof(*m->ports));
    m->next_ports = (port_state *)calloc(masters, sizeof(*m->next_ports));
    if (!m->ports || !m->next_ports) {
        peripheral_destroy(m);
        return NULL;
    }

    return m;
}

void peripheral_destroy(peripheral_design *m)
{
    if (m) {
        free(m->ports);
        free(m->next_ports);
        free(m);
    }
}

/* The entire transfer must belong to one enabled, power-of-two address window. */
static int decode_range(const peripheral_design *m, uint64_t first_addr, uint64_t last_addr,
                        const peripheral_target_input *t)
{
    int selected = -1;
    for (int target = 0; target < m->targets; ++target) {
        if (!t[target].enable)
            continue;
        uint64_t mask = t[target].mask;
        uint64_t span = UINT64_C(4294967295) ^ mask;
        uint64_t low = t[target].base & mask;
        uint64_t high = low | span;
        if (first_addr <= high && last_addr >= low) {
            if (selected >= 0 || (span & (span + 1)) || span + 1 < 1 || first_addr < low ||
                last_addr > high)
                return -1;
            selected = target;
        }
    }
    return selected;
}

/* Validate the complete burst footprint before selecting a target. */
static int burst_target(const peripheral_design *m, uint64_t address, unsigned length,
                        unsigned size, unsigned burst, unsigned lock,
                        const peripheral_target_input *t)
{
    uint64_t last_addr;
    if (lock || (size > 2) || (burst == 3)) {
        return -1;
    }
    uint64_t beats = (length + 1);
    uint64_t beat_size = (UINT64_C(1) << size);
    uint64_t aligned = (address & ~(beat_size - 1));
    uint64_t first_addr = address;
    if (burst == 0) {
        if (beats > 16) {
            return -1;
        }
        last_addr = ((aligned + beat_size) - 1);
    } else if (burst == 1) {
        last_addr = ((aligned + (beats * beat_size)) - 1);
    } else {
        if ((address != aligned) || (beats != 2 && beats != 4 && beats != 8 && beats != 16)) {
            return -1;
        }
        uint64_t span = (beats * beat_size);
        first_addr = (aligned & ~(span - 1));
        last_addr = ((first_addr + span) - 1);
    }
    if ((last_addr > 4294967295) || ((first_addr / 4096) != (last_addr / 4096))) {
        return -1;
    }
    return decode_range(m, first_addr, last_addr, t);
}

static bool cycle(peripheral_design *m, bool reset, bool commit,
                  const peripheral_initiator_input *s, const peripheral_target_input *t,
                  peripheral_initiator_output *s_out, peripheral_target_output *t_out)
{
    if (!m || !s || !t || !s_out || !t_out)
        return false;
    for (int index = 0; index < m->masters; ++index) {
        if (s[index].awvalid > UINT32_C(1) || s[index].awlen > UINT32_C(255) ||
            s[index].awsize > UINT32_C(7) || s[index].awburst > UINT32_C(3) ||
            s[index].awid > ((UINT32_C(1) << m->id_width) - 1) || s[index].awlock > UINT32_C(1) ||
            s[index].wvalid > UINT32_C(1) || s[index].wstrb > UINT32_C(15) ||
            s[index].wlast > UINT32_C(1) || s[index].bready > UINT32_C(1) ||
            s[index].arvalid > UINT32_C(1) || s[index].arlen > UINT32_C(255) ||
            s[index].arsize > UINT32_C(7) || s[index].arburst > UINT32_C(3) ||
            s[index].arid > ((UINT32_C(1) << m->id_width) - 1) || s[index].arlock > UINT32_C(1) ||
            s[index].rready > UINT32_C(1) || s[index].awcache > UINT32_C(15) ||
            s[index].awprot > UINT32_C(7) || s[index].awqos > UINT32_C(15) ||
            s[index].awregion > UINT32_C(15) || s[index].arcache > UINT32_C(15) ||
            s[index].arprot > UINT32_C(7) || s[index].arqos > UINT32_C(15) ||
            s[index].arregion > UINT32_C(15))
            return false;
    }
    for (int index = 0; index < m->targets; ++index) {
        if (t[index].awready > UINT32_C(1) || t[index].wready > UINT32_C(1) ||
            t[index].bid > ((UINT32_C(1) << m->id_width) - 1) || t[index].bresp > UINT32_C(3) ||
            t[index].bvalid > UINT32_C(1) || t[index].arready > UINT32_C(1) ||
            t[index].rid > ((UINT32_C(1) << m->id_width) - 1) || t[index].rresp > UINT32_C(3) ||
            t[index].rlast > UINT32_C(1) || t[index].rvalid > UINT32_C(1) ||
            t[index].enable > UINT32_C(1))
            return false;
    }
    memset(s_out, 0, m->masters * sizeof(*s_out));
    memset(t_out, 0, m->targets * sizeof(*t_out));
    if (reset) {
        if (commit) {
            memset(&m->state, 0, sizeof(m->state));
            memset(m->ports, 0, m->masters * sizeof(*m->ports));
        }
        return true;
    }
    const bus_state current = m->state;
    bus_state next_state = current;

    const port_state *current_ports = m->ports;
    port_state *next_ports = m->next_ports;
    memcpy(next_ports, current_ports, m->masters * sizeof(*next_ports));

    int masters = m->masters;
    int owner = current.owner;
    int target = current.target;
    unsigned beats_left = current.beats_left;
    if (current.phase == PHASE_IDLE) {
        /* Search the initiators in round-robin order, starting at the next priority. */
        int winner = -1;
        for (int offset = 0; offset < masters; ++offset) {
            int index = ((current.next_master + offset) % masters);
            if ((s[index].awvalid == 1) || (s[index].arvalid == 1)) {
                winner = index;
                break;
            }
        }
        if (winner >= 0) {
            next_state.owner = winner;
            next_state.next_master = ((winner + 1) % masters);
            if ((s[winner].arvalid == 1) &&
                ((current_ports[winner].prefer_read == 1) || (s[winner].awvalid == 0))) {
                s_out[winner].arready = 1;
                next_state.saved_arid = s[winner].arid;
                next_state.saved_araddr = s[winner].araddr;
                next_state.saved_arlen = s[winner].arlen;
                next_state.saved_arsize = s[winner].arsize;
                next_state.saved_arburst = s[winner].arburst;
                next_state.saved_arlock = s[winner].arlock;
                next_state.saved_arcache = s[winner].arcache;
                next_state.saved_arprot = s[winner].arprot;
                next_state.saved_arqos = s[winner].arqos;
                next_state.saved_arregion = s[winner].arregion;
                next_ports[winner].prefer_read = 0;
                int route = burst_target(m, s[winner].araddr, s[winner].arlen, s[winner].arsize,
                                         s[winner].arburst, s[winner].arlock, t);
                next_state.beats_left = (s[winner].arlen + 1);
                if (route < 0) {
                    next_state.phase = PHASE_ERROR_R;
                } else {
                    next_state.target = route;
                    next_state.phase = PHASE_SEND_AR;
                }
            } else {
                s_out[winner].awready = 1;
                next_state.saved_awid = s[winner].awid;
                next_state.saved_awaddr = s[winner].awaddr;
                next_state.saved_awlen = s[winner].awlen;
                next_state.saved_awsize = s[winner].awsize;
                next_state.saved_awburst = s[winner].awburst;
                next_state.saved_awlock = s[winner].awlock;
                next_state.saved_awcache = s[winner].awcache;
                next_state.saved_awprot = s[winner].awprot;
                next_state.saved_awqos = s[winner].awqos;
                next_state.saved_awregion = s[winner].awregion;
                next_ports[winner].prefer_read = 1;
                int route = burst_target(m, s[winner].awaddr, s[winner].awlen, s[winner].awsize,
                                         s[winner].awburst, s[winner].awlock, t);
                next_state.beats_left = (s[winner].awlen + 1);
                if (route < 0) {
                    next_state.phase = PHASE_DROP_W;
                } else {
                    next_state.target = route;
                    next_state.phase = PHASE_SEND_AW;
                }
            }
        }
    } else if (current.phase == PHASE_SEND_AW) {
        t_out[target].awvalid = 1;
        t_out[target].awid = current.saved_awid;
        t_out[target].awaddr = current.saved_awaddr;
        t_out[target].awlen = current.saved_awlen;
        t_out[target].awsize = current.saved_awsize;
        t_out[target].awburst = current.saved_awburst;
        t_out[target].awlock = current.saved_awlock;
        t_out[target].awcache = current.saved_awcache;
        t_out[target].awprot = current.saved_awprot;
        t_out[target].awqos = current.saved_awqos;
        t_out[target].awregion = current.saved_awregion;
        if (t[target].awready == 1) {
            next_state.phase = PHASE_SEND_W;
        }
    } else if (current.phase == PHASE_SEND_AR) {
        t_out[target].arvalid = 1;
        t_out[target].arid = current.saved_arid;
        t_out[target].araddr = current.saved_araddr;
        t_out[target].arlen = current.saved_arlen;
        t_out[target].arsize = current.saved_arsize;
        t_out[target].arburst = current.saved_arburst;
        t_out[target].arlock = current.saved_arlock;
        t_out[target].arcache = current.saved_arcache;
        t_out[target].arprot = current.saved_arprot;
        t_out[target].arqos = current.saved_arqos;
        t_out[target].arregion = current.saved_arregion;
        if (t[target].arready == 1) {
            next_state.phase = PHASE_WAIT_R;
        }
    } else if (current.phase == PHASE_SEND_W) {
        t_out[target].wvalid = s[owner].wvalid;
        t_out[target].wdata = s[owner].wdata;
        t_out[target].wstrb = s[owner].wstrb;
        t_out[target].wlast = s[owner].wlast;
        s_out[owner].wready = t[target].wready;
        if ((s[owner].wvalid == 1) && (t[target].wready == 1) && (s[owner].wlast == 1)) {
            next_state.phase = PHASE_WAIT_B;
        }
    } else if (current.phase == PHASE_WAIT_B) {
        s_out[owner].bvalid = t[target].bvalid;
        s_out[owner].bid = t[target].bid;
        s_out[owner].bresp = t[target].bresp;
        t_out[target].bready = s[owner].bready;
        if ((t[target].bvalid == 1) && (s[owner].bready == 1)) {
            next_state.phase = PHASE_IDLE;
        }
    } else if (current.phase == PHASE_WAIT_R) {
        s_out[owner].rvalid = t[target].rvalid;
        s_out[owner].rid = t[target].rid;
        s_out[owner].rdata = t[target].rdata;
        s_out[owner].rresp = t[target].rresp;
        s_out[owner].rlast = t[target].rlast;
        t_out[target].rready = s[owner].rready;
        if ((t[target].rvalid == 1) && (s[owner].rready == 1) && (t[target].rlast == 1)) {
            next_state.phase = PHASE_IDLE;
        }
    } else if (current.phase == PHASE_DROP_W) {
        /* Consume every W beat for the rejected AW before issuing a single B response. */
        s_out[owner].wready = 1;
        if (s[owner].wvalid == 1) {
            next_state.beats_left = (beats_left - 1);
            if (beats_left == 1) {
                next_state.phase = PHASE_ERROR_B;
            }
        }
    } else if (current.phase == PHASE_ERROR_B) {
        s_out[owner].bvalid = 1;
        s_out[owner].bresp = 3;
        s_out[owner].bid = current.saved_awid;
        if (s[owner].bready == 1) {
            next_state.phase = PHASE_IDLE;
        }
    } else if (current.phase == PHASE_ERROR_R) {
        /* Return the requested number of error beats under normal R backpressure. */
        s_out[owner].rvalid = 1;
        s_out[owner].rresp = 3;
        s_out[owner].rid = current.saved_arid;
        if (beats_left == 1) {
            s_out[owner].rlast = 1;
        }
        if (s[owner].rready == 1) {
            next_state.beats_left = (beats_left - 1);
            if (beats_left == 1) {
                next_state.phase = PHASE_IDLE;
            }
        }
    }

    if (commit) {
        m->state = next_state;

        m->ports = m->next_ports;
        m->next_ports = (port_state *)current_ports;
    }
    return true;
}

bool peripheral_evaluate(peripheral_design *m, bool reset, const peripheral_initiator_input *s,
                         const peripheral_target_input *t, peripheral_initiator_output *s_out,
                         peripheral_target_output *t_out)
{
    return cycle(m, reset, false, s, t, s_out, t_out);
}

bool peripheral_tick(peripheral_design *m, bool reset, const peripheral_initiator_input *s,
                     const peripheral_target_input *t, peripheral_initiator_output *s_out,
                     peripheral_target_output *t_out)
{
    return cycle(m, reset, true, s, t, s_out, t_out);
}
