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
    PHASE_ADDRESS_PHASE,
    PHASE_DATA_PHASE,
    PHASE_ERROR_FIRST,
    PHASE_ERROR_LAST
} bus_phase;
typedef struct {
    bus_phase phase;
    int next_master;
    int owner;
    int target;
} bus_state;

typedef struct {
    uint32_t saved_haddr;
    uint32_t saved_htrans;
    uint32_t saved_hwrite;
    uint32_t saved_hsize;
    uint32_t saved_hburst;
    uint32_t saved_hprot;
    uint32_t saved_hmastlock;
    uint32_t pending;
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
            if (selected >= 0 || (span & (span + 1)) || span + 1 < 4 || first_addr < low ||
                last_addr > high)
                return -1;
            selected = target;
        }
    }
    return selected;
}

static bool cycle(peripheral_design *m, bool reset, bool commit,
                  const peripheral_initiator_input *s, const peripheral_target_input *t,
                  peripheral_initiator_output *s_out, peripheral_target_output *t_out)
{
    if (!m || !s || !t || !s_out || !t_out)
        return false;
    for (int index = 0; index < m->masters; ++index) {
        if (s[index].hsel > UINT32_C(1) || s[index].htrans > UINT32_C(3) ||
            s[index].hwrite > UINT32_C(1) || s[index].hsize > UINT32_C(7) ||
            s[index].hburst > UINT32_C(7) || s[index].hprot > UINT32_C(15) ||
            s[index].hmastlock > UINT32_C(1) || s[index].hready > UINT32_C(1))
            return false;
    }
    for (int index = 0; index < m->targets; ++index) {
        if (t[index].hreadyout > UINT32_C(1) || t[index].hresp > UINT32_C(1) ||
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
    int completed = -1;
    if (current.phase == PHASE_IDLE) {
        /* Search the initiators in round-robin order, starting at the next priority. */
        int winner = -1;
        for (int offset = 0; offset < masters; ++offset) {
            int index = ((current.next_master + offset) % masters);
            if (current_ports[index].pending == 1) {
                winner = index;
                break;
            }
        }
        if (winner >= 0) {
            int route = decode_range(m, current_ports[winner].saved_haddr,
                                     current_ports[winner].saved_haddr, t);
            next_state.owner = winner;
            next_state.next_master = ((winner + 1) % masters);
            if ((route < 0) || (current_ports[winner].saved_hsize > 2) ||
                (current_ports[winner].saved_hburst != 0) ||
                (current_ports[winner].saved_htrans != 2) ||
                (current_ports[winner].saved_hmastlock == 1)) {
                next_state.phase = PHASE_ERROR_FIRST;
            } else {
                next_state.target = route;
                next_state.phase = PHASE_ADDRESS_PHASE;
            }
        }
    } else if (current.phase == PHASE_ADDRESS_PHASE) {
        /* Launch the selected address. The downstream port has no older transfer. */
        t_out[target].hready = 1;
        t_out[target].hsel = 1;
        t_out[target].haddr = current_ports[owner].saved_haddr;
        t_out[target].htrans = current_ports[owner].saved_htrans;
        t_out[target].hwrite = current_ports[owner].saved_hwrite;
        t_out[target].hsize = current_ports[owner].saved_hsize;
        t_out[target].hburst = current_ports[owner].saved_hburst;
        t_out[target].hprot = current_ports[owner].saved_hprot;
        t_out[target].hmastlock = current_ports[owner].saved_hmastlock;
        next_state.phase = PHASE_DATA_PHASE;
    } else if (current.phase == PHASE_DATA_PHASE) {
        t_out[target].hwdata = s[owner].hwdata;
        s_out[owner].hrdata = t[target].hrdata;
        s_out[owner].hresp = t[target].hresp;
        if (t[target].hreadyout == 1) {
            completed = owner;
            if (s[owner].hready == 1) {
                t_out[target].hready = 1;
                next_state.phase = PHASE_IDLE;
            }
        }
    } else if (current.phase == PHASE_ERROR_FIRST) {
        s_out[owner].hresp = 1;
        next_state.phase = PHASE_ERROR_LAST;
    } else if (current.phase == PHASE_ERROR_LAST) {
        s_out[owner].hresp = 1;
        completed = owner;
        if (s[owner].hready == 1) {
            next_state.phase = PHASE_IDLE;
        }
    }
    /* Accept a new address when the buffer is free or the preceding data phase completes. */
    for (int i = 0; i < masters; ++i) {
        if ((current_ports[i].pending == 0) || (completed == i)) {
            s_out[i].hreadyout = 1;
            if (s[i].hready == 1) {
                next_ports[i].pending = 0;
                if ((s[i].hsel == 1) && (((s[i].htrans >> 1) & 1) == 1)) {
                    next_ports[i].saved_haddr = s[i].haddr;
                    next_ports[i].saved_htrans = s[i].htrans;
                    next_ports[i].saved_hwrite = s[i].hwrite;
                    next_ports[i].saved_hsize = s[i].hsize;
                    next_ports[i].saved_hburst = s[i].hburst;
                    next_ports[i].saved_hprot = s[i].hprot;
                    next_ports[i].saved_hmastlock = s[i].hmastlock;
                    next_ports[i].pending = 1;
                }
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
