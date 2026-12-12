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
namespace wb
{

namespace detail
{
enum BusPhase { PHASE_IDLE, PHASE_WAIT_TARGET };
struct BusState {
    BusPhase phase;
    int next_master;
    int owner;
    int target;
};

struct ModelState {
    int masters, targets;
    unsigned id_width;
    bool wb_word_addressing;
    BusState state;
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
        if (s[index].cyc_i > UINT32_C(1) || s[index].stb_i > UINT32_C(1) ||
            s[index].we_i > UINT32_C(1) || s[index].sel_i > UINT32_C(15))
            return false;
    }
    for (int index = 0; index < m->targets; ++index) {
        if (t[index].ack_o > UINT32_C(1) || t[index].err_o > UINT32_C(1) ||
            t[index].enable > UINT32_C(1))
            return false;
    }
    std::fill_n(s_out, m->masters, InitiatorOutput{});
    std::fill_n(t_out, m->targets, TargetOutput{});
    if (reset) {
        if (commit) {
            m->state = BusState{};
        }
        return true;
    }
    const BusState current = m->state;
    BusState next_state = current;

    int masters = m->masters;
    bool wb_word_addressing = m->wb_word_addressing;
    int route = -1;
    int owner = current.owner;
    int target = current.target;
    if (current.phase == PHASE_IDLE) {
        /* Search the initiators in round-robin order, starting at the next priority. */
        int winner = -1;
        for (int offset = 0; offset < masters; ++offset) {
            int index = ((current.next_master + offset) % masters);
            if ((s[index].cyc_i == 1) && (s[index].stb_i == 1)) {
                winner = index;
                break;
            }
        }
        if (winner >= 0) {
            std::uint64_t byte_addr = s[winner].adr_i;
            if (wb_word_addressing == 1) {
                byte_addr = (s[winner].adr_i << 2);
            }
            if ((wb_word_addressing == 0) || (s[winner].adr_i < 1073741824)) {
                route = decode_range(m, byte_addr, byte_addr, t);
            }
            next_state.next_master = ((winner + 1) % masters);
            if (route < 0) {
                s_out[winner].err_o = 1;
            } else {
                t_out[route].adr_i = s[winner].adr_i;
                t_out[route].dat_i = s[winner].dat_i;
                t_out[route].sel_i = s[winner].sel_i;
                t_out[route].we_i = s[winner].we_i;
                t_out[route].cyc_i = s[winner].cyc_i;
                t_out[route].stb_i = s[winner].stb_i;
                s_out[winner].dat_o = t[route].dat_o;
                s_out[winner].ack_o = t[route].ack_o;
                s_out[winner].err_o = t[route].err_o;
                if ((t[route].ack_o == 0) && (t[route].err_o == 0)) {
                    next_state.owner = winner;
                    next_state.target = route;
                    next_state.phase = PHASE_WAIT_TARGET;
                }
            }
        }
    } else if (current.phase == PHASE_WAIT_TARGET) {
        /* Do not switch targets or initiators while the selected cycle is waiting. */
        if (s[owner].cyc_i == 1) {
            t_out[target].adr_i = s[owner].adr_i;
            t_out[target].dat_i = s[owner].dat_i;
            t_out[target].sel_i = s[owner].sel_i;
            t_out[target].we_i = s[owner].we_i;
            t_out[target].cyc_i = s[owner].cyc_i;
            t_out[target].stb_i = s[owner].stb_i;
            if (s[owner].stb_i == 1) {
                s_out[owner].dat_o = t[target].dat_o;
                s_out[owner].ack_o = t[target].ack_o;
                s_out[owner].err_o = t[target].err_o;
                if ((t[target].ack_o == 1) || (t[target].err_o == 1)) {
                    next_state.phase = PHASE_IDLE;
                }
            }
        } else {
            next_state.phase = PHASE_IDLE;
        }
    }

    if (commit) {
        m->state = next_state;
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
    m->wb_word_addressing = word_addressed;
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

} // namespace wb
} // namespace msi
} // namespace mpsoc
