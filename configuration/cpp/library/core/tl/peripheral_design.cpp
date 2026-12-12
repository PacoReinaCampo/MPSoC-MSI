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
namespace tl
{

namespace detail
{
enum BusPhase { PHASE_IDLE, PHASE_DENIED_D, PHASE_SEND_A, PHASE_WAIT_D };
struct BusState {
    BusPhase phase;
    int next_master;
    int owner;
    int target;
    std::uint32_t saved_a_opcode;
    std::uint32_t saved_a_param;
    std::uint32_t saved_a_size;
    std::uint32_t saved_a_source;
    std::uint32_t saved_a_address;
    std::uint32_t saved_a_mask;
    std::uint32_t saved_a_data;
    std::uint32_t saved_a_corrupt;
};

struct ModelState {
    int masters, targets;
    unsigned id_width;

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
        if (s[index].a_valid > UINT32_C(1) || s[index].a_opcode > UINT32_C(7) ||
            s[index].a_param > UINT32_C(7) || s[index].a_size > UINT32_C(7) ||
            s[index].a_source > ((UINT32_C(1) << m->id_width) - 1) ||
            s[index].a_mask > UINT32_C(15) || s[index].a_corrupt > UINT32_C(1) ||
            s[index].d_ready > UINT32_C(1))
            return false;
    }
    for (int index = 0; index < m->targets; ++index) {
        if (t[index].a_ready > UINT32_C(1) || t[index].d_valid > UINT32_C(1) ||
            t[index].d_opcode > UINT32_C(7) || t[index].d_param > UINT32_C(3) ||
            t[index].d_size > UINT32_C(7) ||
            t[index].d_source > ((UINT32_C(1) << m->id_width) - 1) ||
            t[index].d_sink > UINT32_C(1) || t[index].d_denied > UINT32_C(1) ||
            t[index].d_corrupt > UINT32_C(1) || t[index].enable > UINT32_C(1))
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
    int owner = current.owner;
    int target = current.target;
    if (current.phase == PHASE_IDLE) {
        /* Search the initiators in round-robin order, starting at the next priority. */
        int winner = -1;
        for (int offset = 0; offset < masters; ++offset) {
            int index = ((current.next_master + offset) % masters);
            if (s[index].a_valid == 1) {
                winner = index;
                break;
            }
        }
        if (winner >= 0) {
            s_out[winner].a_ready = 1;
            int route = decode_range(m, s[winner].a_address, s[winner].a_address, t);
            next_state.saved_a_opcode = s[winner].a_opcode;
            next_state.saved_a_param = s[winner].a_param;
            next_state.saved_a_size = s[winner].a_size;
            next_state.saved_a_source = s[winner].a_source;
            next_state.saved_a_address = s[winner].a_address;
            next_state.saved_a_mask = s[winner].a_mask;
            next_state.saved_a_data = s[winner].a_data;
            next_state.saved_a_corrupt = s[winner].a_corrupt;
            next_state.owner = winner;
            next_state.next_master = ((winner + 1) % masters);
            if ((route < 0) || (s[winner].a_size > 2)) {
                next_state.phase = PHASE_DENIED_D;
            } else {
                next_state.target = route;
                next_state.phase = PHASE_SEND_A;
            }
        }
    } else if (current.phase == PHASE_SEND_A) {
        t_out[target].a_valid = 1;
        t_out[target].a_opcode = current.saved_a_opcode;
        t_out[target].a_param = current.saved_a_param;
        t_out[target].a_size = current.saved_a_size;
        t_out[target].a_source = current.saved_a_source;
        t_out[target].a_address = current.saved_a_address;
        t_out[target].a_mask = current.saved_a_mask;
        t_out[target].a_data = current.saved_a_data;
        t_out[target].a_corrupt = current.saved_a_corrupt;
        if (t[target].a_ready == 1) {
            next_state.phase = PHASE_WAIT_D;
        }
    } else if (current.phase == PHASE_WAIT_D) {
        s_out[owner].d_valid = t[target].d_valid;
        s_out[owner].d_opcode = t[target].d_opcode;
        s_out[owner].d_param = t[target].d_param;
        s_out[owner].d_size = t[target].d_size;
        s_out[owner].d_source = t[target].d_source;
        s_out[owner].d_sink = t[target].d_sink;
        s_out[owner].d_denied = t[target].d_denied;
        s_out[owner].d_data = t[target].d_data;
        s_out[owner].d_corrupt = t[target].d_corrupt;
        t_out[target].d_ready = s[owner].d_ready;
        if ((s[owner].d_ready == 1) && (t[target].d_valid == 1)) {
            next_state.phase = PHASE_IDLE;
        }
    } else if (current.phase == PHASE_DENIED_D) {
        s_out[owner].d_valid = 1;
        s_out[owner].d_denied = 1;
        s_out[owner].d_size = current.saved_a_size;
        s_out[owner].d_source = current.saved_a_source;
        if (current.saved_a_opcode == 4) {
            s_out[owner].d_opcode = 1;
            s_out[owner].d_corrupt = 1;
        }
        if (s[owner].d_ready == 1) {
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
    (void)word_addressed;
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

} // namespace tl
} // namespace msi
} // namespace mpsoc
