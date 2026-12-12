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

// InitiatorInput contains the signals for one interconnect port.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub struct InitiatorInput {
    pub a_valid: u32,
    pub a_opcode: u32,
    pub a_param: u32,
    pub a_size: u32,
    pub a_source: u32,
    pub a_address: u32,
    pub a_mask: u32,
    pub a_data: u32,
    pub a_corrupt: u32,
    pub d_ready: u32,
}

// TargetInput contains the signals for one interconnect port.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub struct TargetInput {
    pub a_ready: u32,
    pub d_valid: u32,
    pub d_opcode: u32,
    pub d_param: u32,
    pub d_size: u32,
    pub d_source: u32,
    pub d_sink: u32,
    pub d_denied: u32,
    pub d_data: u32,
    pub d_corrupt: u32,
    pub base: u32,
    pub mask: u32,
    pub enable: u32,
}

// InitiatorOutput contains the signals for one interconnect port.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub struct InitiatorOutput {
    pub a_ready: u32,
    pub d_valid: u32,
    pub d_opcode: u32,
    pub d_param: u32,
    pub d_size: u32,
    pub d_source: u32,
    pub d_sink: u32,
    pub d_denied: u32,
    pub d_data: u32,
    pub d_corrupt: u32,
}

// TargetOutput contains the signals for one interconnect port.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub struct TargetOutput {
    pub a_valid: u32,
    pub a_opcode: u32,
    pub a_param: u32,
    pub a_size: u32,
    pub a_source: u32,
    pub a_address: u32,
    pub a_mask: u32,
    pub a_data: u32,
    pub a_corrupt: u32,
    pub d_ready: u32,
}

type BusPhase = u32;

const PHASE_IDLE: u32 = 0;
const PHASE_DENIED_D: u32 = 1;
const PHASE_SEND_A: u32 = 2;
const PHASE_WAIT_D: u32 = 3;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
struct BusState {
    phase: BusPhase,
    next_master: isize,
    owner: isize,
    target: isize,
    saved_a_opcode: u32,
    saved_a_param: u32,
    saved_a_size: u32,
    saved_a_source: u32,
    saved_a_address: u32,
    saved_a_mask: u32,
    saved_a_data: u32,
    saved_a_corrupt: u32,
}

// Model holds the peripheral and bus state.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub struct Model {
    masters: isize,
    targets: isize,
    id_width: u32,
    state: BusState,
}

// The entire transfer must belong to one enabled, power-of-two address window.
fn decode_range(first_addr: u64, last_addr: u64, t: &[TargetInput]) -> isize {
    let mut selected: isize = -1;
    for target in 0..(t.len() as isize) {
        if t[target as usize].enable == 0 {
            continue;
        }
        let mask = t[target as usize].mask as u64;
        let span = 0xffffffff ^ mask;
        let low = t[target as usize].base as u64 & mask;
        let high = low | span;
        if first_addr <= high && last_addr >= low {
            if selected >= 0
                || span & span + 1 != 0
                || span + 1 < 4
                || first_addr < low
                || last_addr > high
            {
                return -1;
            }
            selected = target;
        }
    }
    selected
}

fn cycle(
    m: &mut Model,
    reset: bool,
    commit: bool,
    s: &[InitiatorInput],
    t: &[TargetInput],
    s_out: &mut [InitiatorOutput],
    t_out: &mut [TargetOutput],
) -> bool {
    for index in 0..m.masters {
        if s[index as usize].a_valid > 0x1
            || s[index as usize].a_opcode > 0x7
            || s[index as usize].a_param > 0x7
            || s[index as usize].a_size > 0x7
            || s[index as usize].a_source > (0x1 << m.id_width) - 1
            || s[index as usize].a_mask > 0xf
            || s[index as usize].a_corrupt > 0x1
            || s[index as usize].d_ready > 0x1
        {
            return false;
        }
    }
    for index in 0..m.targets {
        if t[index as usize].a_ready > 0x1
            || t[index as usize].d_valid > 0x1
            || t[index as usize].d_opcode > 0x7
            || t[index as usize].d_param > 0x3
            || t[index as usize].d_size > 0x7
            || t[index as usize].d_source > (0x1 << m.id_width) - 1
            || t[index as usize].d_sink > 0x1
            || t[index as usize].d_denied > 0x1
            || t[index as usize].d_corrupt > 0x1
            || t[index as usize].enable > 0x1
        {
            return false;
        }
    }
    for k in 0..s_out.len() {
        s_out[k] = InitiatorOutput::default();
    }
    for k in 0..t_out.len() {
        t_out[k] = TargetOutput::default();
    }
    if reset {
        if commit {
            m.state = BusState::default();
        }
        return true;
    }
    let current = m.state;
    let mut next_state = current;
    let masters = m.masters;
    let owner = current.owner;
    let target = current.target;
    if current.phase == PHASE_IDLE {
        // Search the initiators in round-robin order, starting at the next priority.
        let mut winner: isize = -1;
        for offset in 0..masters {
            let index = (current.next_master + offset) % masters;
            if s[index as usize].a_valid == 1 {
                winner = index;
                break;
            }
        }
        if winner >= 0 {
            s_out[winner as usize].a_ready = 1;
            let route = decode_range(s[winner as usize].a_address as u64, s[winner as usize].a_address as u64, t);
            next_state.saved_a_opcode = s[winner as usize].a_opcode;
            next_state.saved_a_param = s[winner as usize].a_param;
            next_state.saved_a_size = s[winner as usize].a_size;
            next_state.saved_a_source = s[winner as usize].a_source;
            next_state.saved_a_address = s[winner as usize].a_address;
            next_state.saved_a_mask = s[winner as usize].a_mask;
            next_state.saved_a_data = s[winner as usize].a_data;
            next_state.saved_a_corrupt = s[winner as usize].a_corrupt;
            next_state.owner = winner;
            next_state.next_master = (winner + 1) % masters;
            if route < 0 || s[winner as usize].a_size > 2 {
                next_state.phase = PHASE_DENIED_D;
            } else {
                next_state.target = route;
                next_state.phase = PHASE_SEND_A;
            }
        }
    } else if current.phase == PHASE_SEND_A {
        t_out[target as usize].a_valid = 1;
        t_out[target as usize].a_opcode = current.saved_a_opcode;
        t_out[target as usize].a_param = current.saved_a_param;
        t_out[target as usize].a_size = current.saved_a_size;
        t_out[target as usize].a_source = current.saved_a_source;
        t_out[target as usize].a_address = current.saved_a_address;
        t_out[target as usize].a_mask = current.saved_a_mask;
        t_out[target as usize].a_data = current.saved_a_data;
        t_out[target as usize].a_corrupt = current.saved_a_corrupt;
        if t[target as usize].a_ready == 1 {
            next_state.phase = PHASE_WAIT_D;
        }
    } else if current.phase == PHASE_WAIT_D {
        s_out[owner as usize].d_valid = t[target as usize].d_valid;
        s_out[owner as usize].d_opcode = t[target as usize].d_opcode;
        s_out[owner as usize].d_param = t[target as usize].d_param;
        s_out[owner as usize].d_size = t[target as usize].d_size;
        s_out[owner as usize].d_source = t[target as usize].d_source;
        s_out[owner as usize].d_sink = t[target as usize].d_sink;
        s_out[owner as usize].d_denied = t[target as usize].d_denied;
        s_out[owner as usize].d_data = t[target as usize].d_data;
        s_out[owner as usize].d_corrupt = t[target as usize].d_corrupt;
        t_out[target as usize].d_ready = s[owner as usize].d_ready;
        if s[owner as usize].d_ready == 1 && t[target as usize].d_valid == 1 {
            next_state.phase = PHASE_IDLE;
        }
    } else if current.phase == PHASE_DENIED_D {
        s_out[owner as usize].d_valid = 1;
        s_out[owner as usize].d_denied = 1;
        s_out[owner as usize].d_size = current.saved_a_size;
        s_out[owner as usize].d_source = current.saved_a_source;
        if current.saved_a_opcode == 4 {
            s_out[owner as usize].d_opcode = 1;
            s_out[owner as usize].d_corrupt = 1;
        }
        if s[owner as usize].d_ready == 1 {
            next_state.phase = PHASE_IDLE;
        }
    }
    if commit {
        m.state = next_state;
    }
    true
}

// Config specifies interconnect port counts, ID width, and addressing mode.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Config {
    pub masters: isize,
    pub targets: isize,
    pub id_width: u32,
    pub word_addressed: bool,
}

// DefaultConfig returns the reference configuration for this model.

impl Default for Config {
    fn default() -> Self {
        Self { masters: 2, targets: 2, id_width: 4, word_addressed: false }
    }
}

impl Model {
    /// Validates the interconnect configuration and initializes its routing state.
    pub fn new(config: Config) -> Result<Self, &'static str> {
        if !(1..=1_073_741_823).contains(&config.masters) || config.targets < 1
            || !(1..=16).contains(&config.id_width)
        {
            return Err("invalid interconnect configuration");
        }
        Ok(Self {
            masters: config.masters, targets: config.targets, id_width: config.id_width, state: BusState::default(),
        })
    }

    /// Samples the routed outputs and advances one clock.
    pub fn tick(
        &mut self,
        reset: bool,
        initiators: &[InitiatorInput],
        targets: &[TargetInput],
        initiator_out: &mut [InitiatorOutput],
        target_out: &mut [TargetOutput],
    ) -> Result<(), &'static str> {
        self.route_cycle(reset, true, initiators, targets, initiator_out, target_out)
    }

    /// Samples outputs without advancing arbitration or channel state.
    pub fn evaluate(
        &mut self,
        reset: bool,
        initiators: &[InitiatorInput],
        targets: &[TargetInput],
        initiator_out: &mut [InitiatorOutput],
        target_out: &mut [TargetOutput],
    ) -> Result<(), &'static str> {
        self.route_cycle(reset, false, initiators, targets, initiator_out, target_out)
    }

    fn route_cycle(
        &mut self,
        reset: bool,
        commit: bool,
        initiators: &[InitiatorInput],
        targets: &[TargetInput],
        initiator_out: &mut [InitiatorOutput],
        target_out: &mut [TargetOutput],
    ) -> Result<(), &'static str> {
        if initiators.len() != self.masters as usize || initiator_out.len() != initiators.len()
            || targets.len() != self.targets as usize || target_out.len() != targets.len()
        {
            return Err("expected one input and output per configured port");
        }
        if cycle(self, reset, commit, initiators, targets, initiator_out, target_out) {
            Ok(())
        } else {
            Err("signal exceeds the configured bus width")
        }
    }
}
