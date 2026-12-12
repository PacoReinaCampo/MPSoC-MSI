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

typedef enum { PHASE_IDLE, PHASE_ACCESS_PHASE, PHASE_SETUP } bus_phase;
typedef struct {
    bus_phase phase;
    int next_master;
    int owner;
    int target;
} bus_state;

struct peripheral_design {
    int masters, targets;
    unsigned id_width;

    bus_state state;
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

    return m;
}

void peripheral_destroy(peripheral_design *m)
{
    if (m) {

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
        if (s[index].psel > UINT32_C(1) || s[index].penable > UINT32_C(1) ||
            s[index].pwrite > UINT32_C(1) || s[index].pstrb > UINT32_C(15) ||
            s[index].pprot > UINT32_C(7))
            return false;
    }
    for (int index = 0; index < m->targets; ++index) {
        if (t[index].pready > UINT32_C(1) || t[index].pslverr > UINT32_C(1) ||
            t[index].enable > UINT32_C(1))
            return false;
    }
    memset(s_out, 0, m->masters * sizeof(*s_out));
    memset(t_out, 0, m->targets * sizeof(*t_out));
    if (reset) {
        if (commit) {
            memset(&m->state, 0, sizeof(m->state));
        }
        return true;
    }
    const bus_state current = m->state;
    bus_state next_state = current;

    int masters = m->masters;
    int owner = current.owner;
    int target = current.target;
    if (current.phase == PHASE_IDLE) {
        /* Search the initiators in round-robin order, starting at the next priority. */
        int winner = -1;
        for (int offset = 0; offset < masters; ++offset) {
            int index = ((current.next_master + offset) % masters);
            if (s[index].psel == 1) {
                winner = index;
                break;
            }
        }
        if (winner >= 0) {
            int route = decode_range(m, s[winner].paddr, s[winner].paddr, t);
            next_state.owner = winner;
            next_state.target = route;
            next_state.phase = PHASE_SETUP;
            next_state.next_master = ((winner + 1) % masters);
        }
    } else if (current.phase == PHASE_SETUP) {
        /* Re-create a downstream setup cycle even if the initiator is already waiting in ACCESS. */
        if (target >= 0) {
            t_out[target].psel = 1;
            t_out[target].paddr = s[owner].paddr;
            t_out[target].pwrite = s[owner].pwrite;
            t_out[target].pprot = s[owner].pprot;
            t_out[target].pwdata = s[owner].pwdata;
            t_out[target].pstrb = s[owner].pstrb;
        }
        next_state.phase = PHASE_ACCESS_PHASE;
    } else if (current.phase == PHASE_ACCESS_PHASE) {
        if ((s[owner].psel == 1) && (s[owner].penable == 1)) {
            if (target < 0) {
                s_out[owner].pready = 1;
                s_out[owner].pslverr = 1;
                next_state.phase = PHASE_IDLE;
            } else {
                t_out[target].psel = 1;
                t_out[target].penable = 1;
                t_out[target].paddr = s[owner].paddr;
                t_out[target].pwrite = s[owner].pwrite;
                t_out[target].pprot = s[owner].pprot;
                t_out[target].pwdata = s[owner].pwdata;
                t_out[target].pstrb = s[owner].pstrb;
                s_out[owner].pready = t[target].pready;
                s_out[owner].pslverr = t[target].pslverr;
                s_out[owner].prdata = t[target].prdata;
                if (t[target].pready == 1) {
                    next_state.phase = PHASE_IDLE;
                }
            }
        }
    }

    if (commit) {
        m->state = next_state;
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
