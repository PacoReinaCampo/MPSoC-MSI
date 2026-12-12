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
    pub per_en: u32,
    pub per_addr: u32,
    pub per_d_in: u32,
    pub per_we: u32,
}

// TargetInput contains the signals for one interconnect port.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub struct TargetInput {
    pub per_d_out: u32,
    pub base: u32,
    pub mask: u32,
    pub enable: u32,
}

// InitiatorOutput contains the signals for one interconnect port.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub struct InitiatorOutput {
    pub per_d_out: u32,
    pub per_ready: u32,
    pub per_error: u32,
}

// TargetOutput contains the signals for one interconnect port.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub struct TargetOutput {
    pub per_addr: u32,
    pub per_en: u32,
    pub per_we: u32,
    pub per_d_in: u32,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
struct BusState {
    next_master: isize,
}

// Model holds the peripheral and bus state.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub struct Model {
    masters: isize,
    targets: isize,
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
        let span = 0x3fff ^ mask;
        let low = t[target as usize].base as u64 & mask;
        let high = low | span;
        if first_addr <= high && last_addr >= low {
            if selected >= 0
                || span & span + 1 != 0
                || span + 1 < 1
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
        if s[index as usize].per_en > 0x1
            || s[index as usize].per_addr > 0x3fff
            || s[index as usize].per_d_in > 0xffff
            || s[index as usize].per_we > 0x3
        {
            return false;
        }
    }
    for index in 0..m.targets {
        if t[index as usize].per_d_out > 0xffff
            || t[index as usize].base > 0x3fff
            || t[index as usize].mask > 0x3fff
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
    // Search the initiators in round-robin order, starting at the next priority.
    let mut winner: isize = -1;
    for offset in 0..masters {
        let index = (current.next_master + offset) % masters;
        if s[index as usize].per_en == 1 {
            winner = index;
            break;
        }
    }
    if winner >= 0 {
        let route = decode_range(s[winner as usize].per_addr as u64, s[winner as usize].per_addr as u64, t);
        s_out[winner as usize].per_ready = 1;
        if route < 0 {
            s_out[winner as usize].per_error = 1;
        } else {
            t_out[route as usize].per_en = s[winner as usize].per_en;
            t_out[route as usize].per_addr = s[winner as usize].per_addr;
            t_out[route as usize].per_we = s[winner as usize].per_we;
            t_out[route as usize].per_d_in = s[winner as usize].per_d_in;
            s_out[winner as usize].per_d_out = t[route as usize].per_d_out;
        }
        next_state.next_master = (winner + 1) % masters;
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
