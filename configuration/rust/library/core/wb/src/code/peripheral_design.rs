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
    pub cyc: u32,
    pub stb: u32,
    pub we: u32,
    pub addr: u32,
    pub data: u32,
    pub sel: u32,
}

// TargetInput contains the signals for one interconnect port.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub struct TargetInput {
    pub data: u32,
    pub ack: u32,
    pub err: u32,
    pub base: u32,
    pub mask: u32,
    pub enable: u32,
}

// InitiatorOutput contains the signals for one interconnect port.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub struct InitiatorOutput {
    pub data: u32,
    pub ack: u32,
    pub err: u32,
}

// TargetOutput contains the signals for one interconnect port.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub struct TargetOutput {
    pub addr: u32,
    pub data: u32,
    pub sel: u32,
    pub we: u32,
    pub cyc: u32,
    pub stb: u32,
}

type BusPhase = u32;

const PHASE_IDLE: u32 = 0;
const PHASE_WAIT_TARGET: u32 = 1;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
struct BusState {
    phase: BusPhase,
    next_master: isize,
    owner: isize,
    target: isize,
}

// Model holds the peripheral and bus state.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub struct Model {
    masters: isize,
    targets: isize,
    wb_word_addressing: bool,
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
        if s[index as usize].cyc > 0x1
            || s[index as usize].stb > 0x1
            || s[index as usize].we > 0x1
            || s[index as usize].sel > 0xf
        {
            return false;
        }
    }
    for index in 0..m.targets {
        if t[index as usize].ack > 0x1 || t[index as usize].err > 0x1 || t[index as usize].enable > 0x1 {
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
    let wb_word_addressing = m.wb_word_addressing;
    let mut route: isize = -1;
    let owner = current.owner;
    let target = current.target;
    if current.phase == PHASE_IDLE {
        // Search the initiators in round-robin order, starting at the next priority.
        let mut winner: isize = -1;
        for offset in 0..masters {
            let index = (current.next_master + offset) % masters;
            if s[index as usize].cyc == 1 && s[index as usize].stb == 1 {
                winner = index;
                break;
            }
        }
        if winner >= 0 {
            let mut byte_addr = s[winner as usize].addr as u64;
            if wb_word_addressing == true {
                byte_addr = (s[winner as usize].addr << 2) as u64;
            }
            if wb_word_addressing == false || s[winner as usize].addr < 1073741824 {
                route = decode_range(byte_addr, byte_addr, t);
            }
            next_state.next_master = (winner + 1) % masters;
            if route < 0 {
                s_out[winner as usize].err = 1;
            } else {
                t_out[route as usize].addr = s[winner as usize].addr;
                t_out[route as usize].data = s[winner as usize].data;
                t_out[route as usize].sel = s[winner as usize].sel;
                t_out[route as usize].we = s[winner as usize].we;
                t_out[route as usize].cyc = s[winner as usize].cyc;
                t_out[route as usize].stb = s[winner as usize].stb;
                s_out[winner as usize].data = t[route as usize].data;
                s_out[winner as usize].ack = t[route as usize].ack;
                s_out[winner as usize].err = t[route as usize].err;
                if t[route as usize].ack == 0 && t[route as usize].err == 0 {
                    next_state.owner = winner;
                    next_state.target = route;
                    next_state.phase = PHASE_WAIT_TARGET;
                }
            }
        }
    } else if current.phase == PHASE_WAIT_TARGET {
        // Do not switch targets or initiators while the selected cycle is waiting.
        if s[owner as usize].cyc == 1 {
            t_out[target as usize].addr = s[owner as usize].addr;
            t_out[target as usize].data = s[owner as usize].data;
            t_out[target as usize].sel = s[owner as usize].sel;
            t_out[target as usize].we = s[owner as usize].we;
            t_out[target as usize].cyc = s[owner as usize].cyc;
            t_out[target as usize].stb = s[owner as usize].stb;
            if s[owner as usize].stb == 1 {
                s_out[owner as usize].data = t[target as usize].data;
                s_out[owner as usize].ack = t[target as usize].ack;
                s_out[owner as usize].err = t[target as usize].err;
                if t[target as usize].ack == 1 || t[target as usize].err == 1 {
                    next_state.phase = PHASE_IDLE;
                }
            }
        } else {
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
            masters: config.masters, targets: config.targets, state: BusState::default(),
            wb_word_addressing: config.word_addressed,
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
