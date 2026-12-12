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


#include "peripheral_design.hpp"

#include <algorithm>
#include <stdexcept>
#include <vector>

namespace mpsoc
{
namespace msi
{
namespace ahb4
{

namespace detail
{
enum BusPhase {
    PHASE_IDLE,
    PHASE_ADDRESS_PHASE,
    PHASE_DATA_PHASE,
    PHASE_ERROR_FIRST,
    PHASE_ERROR_LAST
};
struct BusState {
    BusPhase phase;
    int next_master;
    int owner;
    int target;
};

struct PortState {
    std::uint32_t saved_haddr;
    std::uint32_t saved_htrans;
    std::uint32_t saved_hwrite;
    std::uint32_t saved_hsize;
    std::uint32_t saved_hburst;
    std::uint32_t saved_hprot;
    std::uint32_t saved_hmastlock;
    std::uint32_t pending;
};

struct ModelState {
    int masters, targets;
    unsigned id_width;

    BusState state;
    std::vector<PortState> ports, next_ports;
};

/* The entire transfer must belong to one enabled, power-of-two address window. */
static int decode_range(const ModelState *m, std::uint64_t first_addr, std::uint64_t last_addr,
                        const TargetInput *t)
{
    int selected = -1;
    for (int target = 0; target < m->targets; ++target) {
        if (!t[target].enable)
            continue;
        std::uint64_t mask = t[target].mask;
        std::uint64_t span = UINT64_C(4294967295) ^ mask;
        std::uint64_t low = t[target].base & mask;
        std::uint64_t high = low | span;
        if (first_addr <= high && last_addr >= low) {
            if (selected >= 0 || (span & (span + 1)) || span + 1 < 4 || first_addr < low ||
                last_addr > high)
                return -1;
            selected = target;
        }
    }
    return selected;
}

static bool cycle(ModelState *m, bool reset, bool commit, const InitiatorInput *s,
                  const TargetInput *t, InitiatorOutput *s_out, TargetOutput *t_out)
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
    std::fill_n(s_out, m->masters, InitiatorOutput{});
    std::fill_n(t_out, m->targets, TargetOutput{});
    if (reset) {
        if (commit) {
            m->state = BusState{};
            std::fill(m->ports.begin(), m->ports.end(), PortState{});
        }
        return true;
    }
    const BusState current = m->state;
    BusState next_state = current;

    const auto &current_ports = m->ports;
    auto &next_ports = m->next_ports;
    std::copy(current_ports.begin(), current_ports.end(), next_ports.begin());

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

        m->ports.swap(m->next_ports);
    }
    return true;
}

} // namespace detail

PeripheralDesign::PeripheralDesign(int masters, int targets, unsigned id_width, bool word_addressed)
    : state_(new detail::ModelState{})
{
    if (masters < 1 || targets < 1 || masters > INT32_MAX / 2 || id_width < 1 || id_width > 16 ||
        static_cast<std::size_t>(masters) > SIZE_MAX / sizeof(InitiatorOutput) ||
        static_cast<std::size_t>(targets) > SIZE_MAX / sizeof(TargetOutput))
        throw std::invalid_argument("Invalid interconnect configuration");

    auto *m = state_.get();
    m->masters = masters;
    m->targets = targets;
    m->id_width = id_width;
    (void)word_addressed;
    m->ports.resize(masters);
    m->next_ports.resize(masters);
}

PeripheralDesign::~PeripheralDesign() = default;

bool PeripheralDesign::tick(bool reset, const std::vector<InitiatorInput> &initiators,
                            const std::vector<TargetInput> &targets,
                            std::vector<InitiatorOutput> &initiator_out,
                            std::vector<TargetOutput> &target_out)
{
    if (initiators.size() != static_cast<std::size_t>(state_->masters) ||
        targets.size() != static_cast<std::size_t>(state_->targets))
        return false;

    initiator_out.resize(initiators.size());
    target_out.resize(targets.size());
    return detail::cycle(state_.get(), reset, true, initiators.data(), targets.data(),
                         initiator_out.data(), target_out.data());
}

bool PeripheralDesign::evaluate(bool reset, const std::vector<InitiatorInput> &initiators,
                                const std::vector<TargetInput> &targets,
                                std::vector<InitiatorOutput> &initiator_out,
                                std::vector<TargetOutput> &target_out) const
{
    if (initiators.size() != static_cast<std::size_t>(state_->masters) ||
        targets.size() != static_cast<std::size_t>(state_->targets))
        return false;

    initiator_out.resize(initiators.size());
    target_out.resize(targets.size());
    return detail::cycle(state_.get(), reset, false, initiators.data(), targets.data(),
                         initiator_out.data(), target_out.data());
}

} // namespace ahb4
} // namespace msi
} // namespace mpsoc
