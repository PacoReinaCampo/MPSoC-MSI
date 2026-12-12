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
    pub aw_valid: u32,
    pub aw_addr: u32,
    pub aw_len: u32,
    pub aw_size: u32,
    pub aw_burst: u32,
    pub awid: u32,
    pub aw_lock: u32,
    pub w_valid: u32,
    pub w_data: u32,
    pub w_strb: u32,
    pub w_last: u32,
    pub b_ready: u32,
    pub ar_valid: u32,
    pub ar_addr: u32,
    pub ar_len: u32,
    pub ar_size: u32,
    pub ar_burst: u32,
    pub arid: u32,
    pub ar_lock: u32,
    pub r_ready: u32,
    pub aw_cache: u32,
    pub aw_prot: u32,
    pub aw_qos: u32,
    pub aw_region: u32,
    pub ar_cache: u32,
    pub ar_prot: u32,
    pub ar_qos: u32,
    pub ar_region: u32,
}

// TargetInput contains the signals for one interconnect port.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub struct TargetInput {
    pub aw_ready: u32,
    pub w_ready: u32,
    pub bid: u32,
    pub b_resp: u32,
    pub b_valid: u32,
    pub ar_ready: u32,
    pub rid: u32,
    pub r_data: u32,
    pub r_resp: u32,
    pub r_last: u32,
    pub r_valid: u32,
    pub base: u32,
    pub mask: u32,
    pub enable: u32,
}

// InitiatorOutput contains the signals for one interconnect port.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub struct InitiatorOutput {
    pub aw_ready: u32,
    pub w_ready: u32,
    pub bid: u32,
    pub b_resp: u32,
    pub b_valid: u32,
    pub ar_ready: u32,
    pub rid: u32,
    pub r_data: u32,
    pub r_resp: u32,
    pub r_last: u32,
    pub r_valid: u32,
}

// TargetOutput contains the signals for one interconnect port.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub struct TargetOutput {
    pub awid: u32,
    pub aw_addr: u32,
    pub aw_len: u32,
    pub aw_size: u32,
    pub aw_burst: u32,
    pub aw_lock: u32,
    pub aw_cache: u32,
    pub aw_prot: u32,
    pub aw_qos: u32,
    pub aw_region: u32,
    pub aw_valid: u32,
    pub w_data: u32,
    pub w_strb: u32,
    pub w_last: u32,
    pub w_valid: u32,
    pub b_ready: u32,
    pub arid: u32,
    pub ar_addr: u32,
    pub ar_len: u32,
    pub ar_size: u32,
    pub ar_burst: u32,
    pub ar_lock: u32,
    pub ar_cache: u32,
    pub ar_prot: u32,
    pub ar_qos: u32,
    pub ar_region: u32,
    pub ar_valid: u32,
    pub r_ready: u32,
}

type BusPhase = u32;

const PHASE_IDLE: u32 = 0;
const PHASE_DROP_W: u32 = 1;
const PHASE_ERROR_B: u32 = 2;
const PHASE_ERROR_R: u32 = 3;
const PHASE_SEND_AR: u32 = 4;
const PHASE_SEND_AW: u32 = 5;
const PHASE_SEND_W: u32 = 6;
const PHASE_WAIT_B: u32 = 7;
const PHASE_WAIT_R: u32 = 8;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
struct BusState {
    phase: BusPhase,
    next_master: isize,
    owner: isize,
    target: isize,
    beats_left: u32,
    saved_awid: u32,
    saved_awaddr: u32,
    saved_awlen: u32,
    saved_awsize: u32,
    saved_awburst: u32,
    saved_awlock: u32,
    saved_awcache: u32,
    saved_awprot: u32,
    saved_awqos: u32,
    saved_awregion: u32,
    saved_arid: u32,
    saved_araddr: u32,
    saved_arlen: u32,
    saved_arsize: u32,
    saved_arburst: u32,
    saved_arlock: u32,
    saved_arcache: u32,
    saved_arprot: u32,
    saved_arqos: u32,
    saved_arregion: u32,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
struct PortState {
    prefer_read: u32,
}

// Model holds the peripheral and bus state.
#[derive(Debug)]
pub struct Model {
    masters: isize,
    targets: isize,
    id_width: u32,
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

// Validate the complete burst footprint before selecting a target.
fn burst_target(
    address: u64,
    length: u32,
    size: u32,
    burst: u32,
    lock: u32,
    t: &[TargetInput],
) -> isize {
    let last_addr: u64;
    if lock != 0 || size > 2 || burst == 3 {
        return -1;
    }
    let beats = (length + 1) as u64;
    let beat_size: u64 = 0x1 << size;
    let aligned = address & !(beat_size - 1);
    let mut first_addr = address;
    if burst == 0 {
        if beats > 16 {
            return -1;
        }
        last_addr = aligned + beat_size - 1;
    } else if burst == 1 {
        last_addr = aligned + beats * beat_size - 1;
    } else {
        if address != aligned || beats != 2 && beats != 4 && beats != 8 && beats != 16 {
            return -1;
        }
        let span = beats * beat_size;
        first_addr = aligned & !(span - 1);
        last_addr = first_addr + span - 1;
    }
    if last_addr > 4294967295 || first_addr / 4096 != last_addr / 4096 {
        return -1;
    }
    decode_range(first_addr, last_addr, t)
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
        if s[index as usize].aw_valid > 0x1
            || s[index as usize].aw_len > 0xff
            || s[index as usize].aw_size > 0x7
            || s[index as usize].aw_burst > 0x3
            || s[index as usize].awid > (0x1 << m.id_width) - 1
            || s[index as usize].aw_lock > 0x1
            || s[index as usize].w_valid > 0x1
            || s[index as usize].w_strb > 0xf
            || s[index as usize].w_last > 0x1
            || s[index as usize].b_ready > 0x1
            || s[index as usize].ar_valid > 0x1
            || s[index as usize].ar_len > 0xff
            || s[index as usize].ar_size > 0x7
            || s[index as usize].ar_burst > 0x3
            || s[index as usize].arid > (0x1 << m.id_width) - 1
            || s[index as usize].ar_lock > 0x1
            || s[index as usize].r_ready > 0x1
            || s[index as usize].aw_cache > 0xf
            || s[index as usize].aw_prot > 0x7
            || s[index as usize].aw_qos > 0xf
            || s[index as usize].aw_region > 0xf
            || s[index as usize].ar_cache > 0xf
            || s[index as usize].ar_prot > 0x7
            || s[index as usize].ar_qos > 0xf
            || s[index as usize].ar_region > 0xf
        {
            return false;
        }
    }
    for index in 0..m.targets {
        if t[index as usize].aw_ready > 0x1
            || t[index as usize].w_ready > 0x1
            || t[index as usize].bid > (0x1 << m.id_width) - 1
            || t[index as usize].b_resp > 0x3
            || t[index as usize].b_valid > 0x1
            || t[index as usize].ar_ready > 0x1
            || t[index as usize].rid > (0x1 << m.id_width) - 1
            || t[index as usize].r_resp > 0x3
            || t[index as usize].r_last > 0x1
            || t[index as usize].r_valid > 0x1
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
    let beats_left = current.beats_left;
    if current.phase == PHASE_IDLE {
        // Search the initiators in round-robin order, starting at the next priority.
        let mut winner: isize = -1;
        for offset in 0..masters {
            let index = (current.next_master + offset) % masters;
            if s[index as usize].aw_valid == 1 || s[index as usize].ar_valid == 1 {
                winner = index;
                break;
            }
        }
        if winner >= 0 {
            next_state.owner = winner;
            next_state.next_master = (winner + 1) % masters;
            if s[winner as usize].ar_valid == 1
                && (current_ports[winner as usize].prefer_read == 1 || s[winner as usize].aw_valid == 0)
            {
                s_out[winner as usize].ar_ready = 1;
                next_state.saved_arid = s[winner as usize].arid;
                next_state.saved_araddr = s[winner as usize].ar_addr;
                next_state.saved_arlen = s[winner as usize].ar_len;
                next_state.saved_arsize = s[winner as usize].ar_size;
                next_state.saved_arburst = s[winner as usize].ar_burst;
                next_state.saved_arlock = s[winner as usize].ar_lock;
                next_state.saved_arcache = s[winner as usize].ar_cache;
                next_state.saved_arprot = s[winner as usize].ar_prot;
                next_state.saved_arqos = s[winner as usize].ar_qos;
                next_state.saved_arregion = s[winner as usize].ar_region;
                next_ports[winner as usize].prefer_read = 0;
                let route = burst_target(s[winner as usize].ar_addr as u64, s[winner as usize].ar_len, s[winner as usize].ar_size, s[winner as usize].ar_burst, s[winner as usize].ar_lock, t);
                next_state.beats_left = s[winner as usize].ar_len + 1;
                if route < 0 {
                    next_state.phase = PHASE_ERROR_R;
                } else {
                    next_state.target = route;
                    next_state.phase = PHASE_SEND_AR;
                }
            } else {
                s_out[winner as usize].aw_ready = 1;
                next_state.saved_awid = s[winner as usize].awid;
                next_state.saved_awaddr = s[winner as usize].aw_addr;
                next_state.saved_awlen = s[winner as usize].aw_len;
                next_state.saved_awsize = s[winner as usize].aw_size;
                next_state.saved_awburst = s[winner as usize].aw_burst;
                next_state.saved_awlock = s[winner as usize].aw_lock;
                next_state.saved_awcache = s[winner as usize].aw_cache;
                next_state.saved_awprot = s[winner as usize].aw_prot;
                next_state.saved_awqos = s[winner as usize].aw_qos;
                next_state.saved_awregion = s[winner as usize].aw_region;
                next_ports[winner as usize].prefer_read = 1;
                let route = burst_target(s[winner as usize].aw_addr as u64, s[winner as usize].aw_len, s[winner as usize].aw_size, s[winner as usize].aw_burst, s[winner as usize].aw_lock, t);
                next_state.beats_left = s[winner as usize].aw_len + 1;
                if route < 0 {
                    next_state.phase = PHASE_DROP_W;
                } else {
                    next_state.target = route;
                    next_state.phase = PHASE_SEND_AW;
                }
            }
        }
    } else if current.phase == PHASE_SEND_AW {
        t_out[target as usize].aw_valid = 1;
        t_out[target as usize].awid = current.saved_awid;
        t_out[target as usize].aw_addr = current.saved_awaddr;
        t_out[target as usize].aw_len = current.saved_awlen;
        t_out[target as usize].aw_size = current.saved_awsize;
        t_out[target as usize].aw_burst = current.saved_awburst;
        t_out[target as usize].aw_lock = current.saved_awlock;
        t_out[target as usize].aw_cache = current.saved_awcache;
        t_out[target as usize].aw_prot = current.saved_awprot;
        t_out[target as usize].aw_qos = current.saved_awqos;
        t_out[target as usize].aw_region = current.saved_awregion;
        if t[target as usize].aw_ready == 1 {
            next_state.phase = PHASE_SEND_W;
        }
    } else if current.phase == PHASE_SEND_AR {
        t_out[target as usize].ar_valid = 1;
        t_out[target as usize].arid = current.saved_arid;
        t_out[target as usize].ar_addr = current.saved_araddr;
        t_out[target as usize].ar_len = current.saved_arlen;
        t_out[target as usize].ar_size = current.saved_arsize;
        t_out[target as usize].ar_burst = current.saved_arburst;
        t_out[target as usize].ar_lock = current.saved_arlock;
        t_out[target as usize].ar_cache = current.saved_arcache;
        t_out[target as usize].ar_prot = current.saved_arprot;
        t_out[target as usize].ar_qos = current.saved_arqos;
        t_out[target as usize].ar_region = current.saved_arregion;
        if t[target as usize].ar_ready == 1 {
            next_state.phase = PHASE_WAIT_R;
        }
    } else if current.phase == PHASE_SEND_W {
        t_out[target as usize].w_valid = s[owner as usize].w_valid;
        t_out[target as usize].w_data = s[owner as usize].w_data;
        t_out[target as usize].w_strb = s[owner as usize].w_strb;
        t_out[target as usize].w_last = s[owner as usize].w_last;
        s_out[owner as usize].w_ready = t[target as usize].w_ready;
        if s[owner as usize].w_valid == 1
            && t[target as usize].w_ready == 1
            && s[owner as usize].w_last == 1
        {
            next_state.phase = PHASE_WAIT_B;
        }
    } else if current.phase == PHASE_WAIT_B {
        s_out[owner as usize].b_valid = t[target as usize].b_valid;
        s_out[owner as usize].bid = t[target as usize].bid;
        s_out[owner as usize].b_resp = t[target as usize].b_resp;
        t_out[target as usize].b_ready = s[owner as usize].b_ready;
        if t[target as usize].b_valid == 1 && s[owner as usize].b_ready == 1 {
            next_state.phase = PHASE_IDLE;
        }
    } else if current.phase == PHASE_WAIT_R {
        s_out[owner as usize].r_valid = t[target as usize].r_valid;
        s_out[owner as usize].rid = t[target as usize].rid;
        s_out[owner as usize].r_data = t[target as usize].r_data;
        s_out[owner as usize].r_resp = t[target as usize].r_resp;
        s_out[owner as usize].r_last = t[target as usize].r_last;
        t_out[target as usize].r_ready = s[owner as usize].r_ready;
        if t[target as usize].r_valid == 1
            && s[owner as usize].r_ready == 1
            && t[target as usize].r_last == 1
        {
            next_state.phase = PHASE_IDLE;
        }
    } else if current.phase == PHASE_DROP_W {
        // Consume every W beat for the rejected AW before issuing a single B response.
        s_out[owner as usize].w_ready = 1;
        if s[owner as usize].w_valid == 1 {
            next_state.beats_left = beats_left - 1;
            if beats_left == 1 {
                next_state.phase = PHASE_ERROR_B;
            }
        }
    } else if current.phase == PHASE_ERROR_B {
        s_out[owner as usize].b_valid = 1;
        s_out[owner as usize].b_resp = 3;
        s_out[owner as usize].bid = current.saved_awid;
        if s[owner as usize].b_ready == 1 {
            next_state.phase = PHASE_IDLE;
        }
    } else if current.phase == PHASE_ERROR_R {
        // Return the requested number of error beats under normal R backpressure.
        s_out[owner as usize].r_valid = 1;
        s_out[owner as usize].r_resp = 3;
        s_out[owner as usize].rid = current.saved_arid;
        if beats_left == 1 {
            s_out[owner as usize].r_last = 1;
        }
        if s[owner as usize].r_ready == 1 {
            next_state.beats_left = beats_left - 1;
            if beats_left == 1 {
                next_state.phase = PHASE_IDLE;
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
            masters: config.masters, targets: config.targets, id_width: config.id_width, state: BusState::default(),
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
