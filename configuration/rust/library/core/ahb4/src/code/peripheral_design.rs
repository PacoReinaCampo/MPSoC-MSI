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
    pub h_sel: u32,
    pub h_addr: u32,
    pub h_trans: u32,
    pub h_write: u32,
    pub h_size: u32,
    pub h_burst: u32,
    pub h_prot: u32,
    pub h_mast_lock: u32,
    pub hw_data: u32,
    pub h_ready: u32,
}

// TargetInput contains the signals for one interconnect port.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub struct TargetInput {
    pub hr_data: u32,
    pub h_ready_out: u32,
    pub h_resp: u32,
    pub base: u32,
    pub mask: u32,
    pub enable: u32,
}

// InitiatorOutput contains the signals for one interconnect port.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub struct InitiatorOutput {
    pub hr_data: u32,
    pub h_ready_out: u32,
    pub h_resp: u32,
}

// TargetOutput contains the signals for one interconnect port.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub struct TargetOutput {
    pub h_sel: u32,
    pub h_addr: u32,
    pub h_trans: u32,
    pub h_write: u32,
    pub h_size: u32,
    pub h_burst: u32,
    pub h_prot: u32,
    pub h_mast_lock: u32,
    pub hw_data: u32,
    pub h_ready: u32,
}

type BusPhase = u32;

const PHASE_IDLE: u32 = 0;
const PHASE_ADDRESS_PHASE: u32 = 1;
const PHASE_DATA_PHASE: u32 = 2;
const PHASE_ERROR_FIRST: u32 = 3;
const PHASE_ERROR_LAST: u32 = 4;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
struct BusState {
    phase: BusPhase,
    next_master: isize,
    owner: isize,
    target: isize,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
struct PortState {
    saved_haddr: u32,
    saved_htrans: u32,
    saved_hwrite: u32,
    saved_hsize: u32,
    saved_hburst: u32,
    saved_hprot: u32,
    saved_hmastlock: u32,
    pending: u32,
}

// Model holds the peripheral and bus state.
#[derive(Debug)]
pub struct Model {
    masters: isize,
    targets: isize,
    state: BusState,
    ports: Vec<PortState>,
    next_ports: Vec<PortState>,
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
        if s[index as usize].h_sel > 0x1
            || s[index as usize].h_trans > 0x3
            || s[index as usize].h_write > 0x1
            || s[index as usize].h_size > 0x7
            || s[index as usize].h_burst > 0x7
            || s[index as usize].h_prot > 0xf
            || s[index as usize].h_mast_lock > 0x1
            || s[index as usize].h_ready > 0x1
        {
            return false;
        }
    }
    for index in 0..m.targets {
        if t[index as usize].h_ready_out > 0x1
            || t[index as usize].h_resp > 0x1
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
            for k in 0..m.ports.len() {
                m.ports[k] = PortState::default();
            }
        }
        return true;
    }
    let current = m.state;
    let mut next_state = current;
    let current_ports = &m.ports;
    let next_ports = &mut m.next_ports;
    next_ports.copy_from_slice(current_ports);
    let masters = m.masters;
    let owner = current.owner;
    let target = current.target;
    let mut completed: isize = -1;
    if current.phase == PHASE_IDLE {
        // Search the initiators in round-robin order, starting at the next priority.
        let mut winner: isize = -1;
        for offset in 0..masters {
            let index = (current.next_master + offset) % masters;
            if current_ports[index as usize].pending == 1 {
                winner = index;
                break;
            }
        }
        if winner >= 0 {
            let route = decode_range(current_ports[winner as usize].saved_haddr as u64, current_ports[winner as usize].saved_haddr as u64, t);
            next_state.owner = winner;
            next_state.next_master = (winner + 1) % masters;
            if route < 0
                || current_ports[winner as usize].saved_hsize > 2
                || current_ports[winner as usize].saved_hburst != 0
                || current_ports[winner as usize].saved_htrans != 2
                || current_ports[winner as usize].saved_hmastlock == 1
            {
                next_state.phase = PHASE_ERROR_FIRST;
            } else {
                next_state.target = route;
                next_state.phase = PHASE_ADDRESS_PHASE;
            }
        }
    } else if current.phase == PHASE_ADDRESS_PHASE {
        // Launch the selected address. The downstream port has no older transfer.
        t_out[target as usize].h_ready = 1;
        t_out[target as usize].h_sel = 1;
        t_out[target as usize].h_addr = current_ports[owner as usize].saved_haddr;
        t_out[target as usize].h_trans = current_ports[owner as usize].saved_htrans;
        t_out[target as usize].h_write = current_ports[owner as usize].saved_hwrite;
        t_out[target as usize].h_size = current_ports[owner as usize].saved_hsize;
        t_out[target as usize].h_burst = current_ports[owner as usize].saved_hburst;
        t_out[target as usize].h_prot = current_ports[owner as usize].saved_hprot;
        t_out[target as usize].h_mast_lock = current_ports[owner as usize].saved_hmastlock;
        next_state.phase = PHASE_DATA_PHASE;
    } else if current.phase == PHASE_DATA_PHASE {
        t_out[target as usize].hw_data = s[owner as usize].hw_data;
        s_out[owner as usize].hr_data = t[target as usize].hr_data;
        s_out[owner as usize].h_resp = t[target as usize].h_resp;
        if t[target as usize].h_ready_out == 1 {
            completed = owner;
            if s[owner as usize].h_ready == 1 {
                t_out[target as usize].h_ready = 1;
                next_state.phase = PHASE_IDLE;
            }
        }
    } else if current.phase == PHASE_ERROR_FIRST {
        s_out[owner as usize].h_resp = 1;
        next_state.phase = PHASE_ERROR_LAST;
    } else if current.phase == PHASE_ERROR_LAST {
        s_out[owner as usize].h_resp = 1;
        completed = owner;
        if s[owner as usize].h_ready == 1 {
            next_state.phase = PHASE_IDLE;
        }
    }
    // Accept a new address when the buffer is free or the preceding data phase completes.
    for i in 0..masters {
        if current_ports[i as usize].pending == 0 || completed == i {
            s_out[i as usize].h_ready_out = 1;
            if s[i as usize].h_ready == 1 {
                next_ports[i as usize].pending = 0;
                if s[i as usize].h_sel == 1 && s[i as usize].h_trans >> 1 & 1 == 1 {
                    next_ports[i as usize].saved_haddr = s[i as usize].h_addr;
                    next_ports[i as usize].saved_htrans = s[i as usize].h_trans;
                    next_ports[i as usize].saved_hwrite = s[i as usize].h_write;
                    next_ports[i as usize].saved_hsize = s[i as usize].h_size;
                    next_ports[i as usize].saved_hburst = s[i as usize].h_burst;
                    next_ports[i as usize].saved_hprot = s[i as usize].h_prot;
                    next_ports[i as usize].saved_hmastlock = s[i as usize].h_mast_lock;
                    next_ports[i as usize].pending = 1;
                }
            }
        }
    }
    if commit {
        m.state = next_state;
        std::mem::swap(&mut m.ports, &mut m.next_ports);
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
            ports: vec![PortState::default(); config.masters as usize],
            next_ports: vec![PortState::default(); config.masters as usize],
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
