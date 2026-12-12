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

// Package peripheral_design models the MSI peripheral on AXI4.
package peripheral_design

import "fmt"

// InitiatorInput contains the signals for one interconnect port.
type InitiatorInput struct {
	AWValid  uint32
	AWAddr   uint32
	AWLen    uint32
	AWSize   uint32
	AWBurst  uint32
	AWID     uint32
	AWLock   uint32
	WValid   uint32
	WData    uint32
	WStrb    uint32
	WLast    uint32
	BReady   uint32
	ARValid  uint32
	ARAddr   uint32
	ARLen    uint32
	ARSize   uint32
	ARBurst  uint32
	ARID     uint32
	ARLock   uint32
	RReady   uint32
	AWCache  uint32
	AWProt   uint32
	AWQos    uint32
	AWRegion uint32
	ARCache  uint32
	ARProt   uint32
	ARQos    uint32
	ARRegion uint32
}

// TargetInput contains the signals for one interconnect port.
type TargetInput struct {
	AWReady uint32
	WReady  uint32
	BID     uint32
	BResp   uint32
	BValid  uint32
	ARReady uint32
	RID     uint32
	RData   uint32
	RResp   uint32
	RLast   uint32
	RValid  uint32
	Base    uint32
	Mask    uint32
	Enable  uint32
}

// InitiatorOutput contains the signals for one interconnect port.
type InitiatorOutput struct {
	AWReady uint32
	WReady  uint32
	BID     uint32
	BResp   uint32
	BValid  uint32
	ARReady uint32
	RID     uint32
	RData   uint32
	RResp   uint32
	RLast   uint32
	RValid  uint32
}

// TargetOutput contains the signals for one interconnect port.
type TargetOutput struct {
	AWID     uint32
	AWAddr   uint32
	AWLen    uint32
	AWSize   uint32
	AWBurst  uint32
	AWLock   uint32
	AWCache  uint32
	AWProt   uint32
	AWQos    uint32
	AWRegion uint32
	AWValid  uint32
	WData    uint32
	WStrb    uint32
	WLast    uint32
	WValid   uint32
	BReady   uint32
	ARID     uint32
	ARAddr   uint32
	ARLen    uint32
	ARSize   uint32
	ARBurst  uint32
	ARLock   uint32
	ARCache  uint32
	ARProt   uint32
	ARQos    uint32
	ARRegion uint32
	ARValid  uint32
	RReady   uint32
}

type busPhase int

const (
	phaseIdle   = 0
	phaseDropW  = 1
	phaseErrorB = 2
	phaseErrorR = 3
	phaseSendAr = 4
	phaseSendAw = 5
	phaseSendW  = 6
	phaseWaitB  = 7
	phaseWaitR  = 8
)

type busState struct {
	phase         busPhase
	nextMaster    int
	owner         int
	target        int
	beatsLeft     uint32
	savedAwid     uint32
	savedAwaddr   uint32
	savedAwlen    uint32
	savedAwsize   uint32
	savedAwburst  uint32
	savedAwlock   uint32
	savedAwcache  uint32
	savedAwprot   uint32
	savedAwqos    uint32
	savedAwregion uint32
	savedArid     uint32
	savedAraddr   uint32
	savedArlen    uint32
	savedArsize   uint32
	savedArburst  uint32
	savedArlock   uint32
	savedArcache  uint32
	savedArprot   uint32
	savedArqos    uint32
	savedArregion uint32
}

type portState struct {
	preferRead uint32
}

// Model holds the peripheral and bus state.
type Model struct {
	masters   int
	targets   int
	idWidth   uint32
	state     busState
	ports     []portState
	nextPorts []portState
}

// The entire transfer must belong to one enabled, power-of-two address window.
func decodeRange(m *Model, firstAddr uint64, lastAddr uint64, t []TargetInput) int {
	selected := -1
	for target := 0; target < m.targets; target++ {
		if t[target].Enable == 0 {
			continue
		}
		mask := uint64(t[target].Mask)
		span := 0xffffffff ^ mask
		low := uint64(t[target].Base) & mask
		high := low | span
		if firstAddr <= high && lastAddr >= low {
			if selected >= 0 || span&(span+1) != 0 || span+1 < 1 || firstAddr < low || lastAddr > high {
				return -1
			}
			selected = target
		}
	}
	return selected
}

// Validate the complete burst footprint before selecting a target.
func burstTarget(m *Model, address uint64, length uint32, size uint32, burst uint32, lock uint32, t []TargetInput) int {
	var lastAddr uint64
	if lock != 0 || size > 2 || burst == 3 {
		return -1
	}
	beats := uint64(length + 1)
	var beatSize uint64 = 0x1 << size
	aligned := address &^ (beatSize - 1)
	firstAddr := address
	if burst == 0 {
		if beats > 16 {
			return -1
		}
		lastAddr = aligned + beatSize - 1
	} else if burst == 1 {
		lastAddr = aligned + beats*beatSize - 1
	} else {
		if address != aligned || beats != 2 && beats != 4 && beats != 8 && beats != 16 {
			return -1
		}
		span := beats * beatSize
		firstAddr = aligned &^ (span - 1)
		lastAddr = firstAddr + span - 1
	}
	if lastAddr > 4294967295 || firstAddr/4096 != lastAddr/4096 {
		return -1
	}
	return decodeRange(m, firstAddr, lastAddr, t)
}

func cycle(m *Model, reset bool, commit bool, s []InitiatorInput, t []TargetInput, sOut []InitiatorOutput, tOut []TargetOutput) bool {
	if m == nil || s == nil || t == nil || sOut == nil || tOut == nil {
		return false
	}
	for index := 0; index < m.masters; index++ {
		if s[index].AWValid > 0x1 || s[index].AWLen > 0xff || s[index].AWSize > 0x7 || s[index].AWBurst > 0x3 || s[index].AWID > 0x1<<m.idWidth-1 || s[index].AWLock > 0x1 || s[index].WValid > 0x1 || s[index].WStrb > 0xf || s[index].WLast > 0x1 || s[index].BReady > 0x1 || s[index].ARValid > 0x1 || s[index].ARLen > 0xff || s[index].ARSize > 0x7 || s[index].ARBurst > 0x3 || s[index].ARID > 0x1<<m.idWidth-1 || s[index].ARLock > 0x1 || s[index].RReady > 0x1 || s[index].AWCache > 0xf || s[index].AWProt > 0x7 || s[index].AWQos > 0xf || s[index].AWRegion > 0xf || s[index].ARCache > 0xf || s[index].ARProt > 0x7 || s[index].ARQos > 0xf || s[index].ARRegion > 0xf {
			return false
		}
	}
	for index := 0; index < m.targets; index++ {
		if t[index].AWReady > 0x1 || t[index].WReady > 0x1 || t[index].BID > 0x1<<m.idWidth-1 || t[index].BResp > 0x3 || t[index].BValid > 0x1 || t[index].ARReady > 0x1 || t[index].RID > 0x1<<m.idWidth-1 || t[index].RResp > 0x3 || t[index].RLast > 0x1 || t[index].RValid > 0x1 || t[index].Enable > 0x1 {
			return false
		}
	}
	for k := range sOut {
		sOut[k] = InitiatorOutput{}
	}
	for k := range tOut {
		tOut[k] = TargetOutput{}
	}
	if reset {
		if commit {
			m.state = busState{}
			for k := range m.ports {
				m.ports[k] = portState{}
			}
		}
		return true
	}
	current := m.state
	nextState := current
	currentPorts := m.ports
	nextPorts := m.nextPorts
	copy(nextPorts, currentPorts)
	masters := m.masters
	owner := current.owner
	target := current.target
	beatsLeft := current.beatsLeft
	if current.phase == phaseIdle {
		// Search the initiators in round-robin order, starting at the next priority.
		winner := -1
		for offset := 0; offset < masters; offset++ {
			index := (current.nextMaster + offset) % masters
			if s[index].AWValid == 1 || s[index].ARValid == 1 {
				winner = index
				break
			}
		}
		if winner >= 0 {
			nextState.owner = winner
			nextState.nextMaster = (winner + 1) % masters
			if s[winner].ARValid == 1 && (currentPorts[winner].preferRead == 1 || s[winner].AWValid == 0) {
				sOut[winner].ARReady = 1
				nextState.savedArid = s[winner].ARID
				nextState.savedAraddr = s[winner].ARAddr
				nextState.savedArlen = s[winner].ARLen
				nextState.savedArsize = s[winner].ARSize
				nextState.savedArburst = s[winner].ARBurst
				nextState.savedArlock = s[winner].ARLock
				nextState.savedArcache = s[winner].ARCache
				nextState.savedArprot = s[winner].ARProt
				nextState.savedArqos = s[winner].ARQos
				nextState.savedArregion = s[winner].ARRegion
				nextPorts[winner].preferRead = 0
				route := burstTarget(m, uint64(s[winner].ARAddr), s[winner].ARLen, s[winner].ARSize, s[winner].ARBurst, s[winner].ARLock, t)
				nextState.beatsLeft = s[winner].ARLen + 1
				if route < 0 {
					nextState.phase = phaseErrorR
				} else {
					nextState.target = route
					nextState.phase = phaseSendAr
				}
			} else {
				sOut[winner].AWReady = 1
				nextState.savedAwid = s[winner].AWID
				nextState.savedAwaddr = s[winner].AWAddr
				nextState.savedAwlen = s[winner].AWLen
				nextState.savedAwsize = s[winner].AWSize
				nextState.savedAwburst = s[winner].AWBurst
				nextState.savedAwlock = s[winner].AWLock
				nextState.savedAwcache = s[winner].AWCache
				nextState.savedAwprot = s[winner].AWProt
				nextState.savedAwqos = s[winner].AWQos
				nextState.savedAwregion = s[winner].AWRegion
				nextPorts[winner].preferRead = 1
				route := burstTarget(m, uint64(s[winner].AWAddr), s[winner].AWLen, s[winner].AWSize, s[winner].AWBurst, s[winner].AWLock, t)
				nextState.beatsLeft = s[winner].AWLen + 1
				if route < 0 {
					nextState.phase = phaseDropW
				} else {
					nextState.target = route
					nextState.phase = phaseSendAw
				}
			}
		}
	} else if current.phase == phaseSendAw {
		tOut[target].AWValid = 1
		tOut[target].AWID = current.savedAwid
		tOut[target].AWAddr = current.savedAwaddr
		tOut[target].AWLen = current.savedAwlen
		tOut[target].AWSize = current.savedAwsize
		tOut[target].AWBurst = current.savedAwburst
		tOut[target].AWLock = current.savedAwlock
		tOut[target].AWCache = current.savedAwcache
		tOut[target].AWProt = current.savedAwprot
		tOut[target].AWQos = current.savedAwqos
		tOut[target].AWRegion = current.savedAwregion
		if t[target].AWReady == 1 {
			nextState.phase = phaseSendW
		}
	} else if current.phase == phaseSendAr {
		tOut[target].ARValid = 1
		tOut[target].ARID = current.savedArid
		tOut[target].ARAddr = current.savedAraddr
		tOut[target].ARLen = current.savedArlen
		tOut[target].ARSize = current.savedArsize
		tOut[target].ARBurst = current.savedArburst
		tOut[target].ARLock = current.savedArlock
		tOut[target].ARCache = current.savedArcache
		tOut[target].ARProt = current.savedArprot
		tOut[target].ARQos = current.savedArqos
		tOut[target].ARRegion = current.savedArregion
		if t[target].ARReady == 1 {
			nextState.phase = phaseWaitR
		}
	} else if current.phase == phaseSendW {
		tOut[target].WValid = s[owner].WValid
		tOut[target].WData = s[owner].WData
		tOut[target].WStrb = s[owner].WStrb
		tOut[target].WLast = s[owner].WLast
		sOut[owner].WReady = t[target].WReady
		if s[owner].WValid == 1 && t[target].WReady == 1 && s[owner].WLast == 1 {
			nextState.phase = phaseWaitB
		}
	} else if current.phase == phaseWaitB {
		sOut[owner].BValid = t[target].BValid
		sOut[owner].BID = t[target].BID
		sOut[owner].BResp = t[target].BResp
		tOut[target].BReady = s[owner].BReady
		if t[target].BValid == 1 && s[owner].BReady == 1 {
			nextState.phase = phaseIdle
		}
	} else if current.phase == phaseWaitR {
		sOut[owner].RValid = t[target].RValid
		sOut[owner].RID = t[target].RID
		sOut[owner].RData = t[target].RData
		sOut[owner].RResp = t[target].RResp
		sOut[owner].RLast = t[target].RLast
		tOut[target].RReady = s[owner].RReady
		if t[target].RValid == 1 && s[owner].RReady == 1 && t[target].RLast == 1 {
			nextState.phase = phaseIdle
		}
	} else if current.phase == phaseDropW {
		// Consume every W beat for the rejected AW before issuing a single B response.
		sOut[owner].WReady = 1
		if s[owner].WValid == 1 {
			nextState.beatsLeft = beatsLeft - 1
			if beatsLeft == 1 {
				nextState.phase = phaseErrorB
			}
		}
	} else if current.phase == phaseErrorB {
		sOut[owner].BValid = 1
		sOut[owner].BResp = 3
		sOut[owner].BID = current.savedAwid
		if s[owner].BReady == 1 {
			nextState.phase = phaseIdle
		}
	} else if current.phase == phaseErrorR {
		// Return the requested number of error beats under normal R backpressure.
		sOut[owner].RValid = 1
		sOut[owner].RResp = 3
		sOut[owner].RID = current.savedArid
		if beatsLeft == 1 {
			sOut[owner].RLast = 1
		}
		if s[owner].RReady == 1 {
			nextState.beatsLeft = beatsLeft - 1
			if beatsLeft == 1 {
				nextState.phase = phaseIdle
			}
		}
	}
	if commit {
		m.state = nextState
		m.ports, m.nextPorts = m.nextPorts, m.ports
	}
	return true
}

// Config specifies interconnect port counts, ID width, and addressing mode.
type Config struct {
	Masters, Targets int
	IDWidth          uint32
	WordAddressed    bool
}

// DefaultConfig returns the reference configuration for this model.
func DefaultConfig() Config {
	return Config{Masters: 2, Targets: 2, IDWidth: 4}
}

// New validates the interconnect configuration and allocates its state.
func New(c Config) (*Model, error) {
	if c.Masters < 1 || c.Targets < 1 || c.Masters > 1073741823 || c.IDWidth < 1 || c.IDWidth > 16 {
		return nil, fmt.Errorf("invalid interconnect configuration")
	}
	return &Model{masters: c.Masters, targets: c.Targets, idWidth: c.IDWidth, ports: make([]portState, c.Masters), nextPorts: make([]portState, c.Masters)}, nil
}

// Tick returns the outputs and advances one interconnect clock.
// Supply one input and output entry per configured initiator and target.
func (m *Model) Tick(reset bool, initiators []InitiatorInput, targets []TargetInput,
	initiatorOut []InitiatorOutput, targetOut []TargetOutput) error {
	if len(initiators) != m.masters || len(initiatorOut) != m.masters ||
		len(targets) != m.targets || len(targetOut) != m.targets {
		return fmt.Errorf("expected one input and output per configured port")
	}
	if !cycle(m, reset, true, initiators, targets, initiatorOut, targetOut) {
		return fmt.Errorf("signal exceeds the configured bus width")
	}
	return nil
}

// Evaluate computes outputs without advancing arbitration or channels.
// Supply one input and output entry per configured initiator and target.
func (m *Model) Evaluate(reset bool, initiators []InitiatorInput, targets []TargetInput,
	initiatorOut []InitiatorOutput, targetOut []TargetOutput) error {
	if len(initiators) != m.masters || len(initiatorOut) != m.masters ||
		len(targets) != m.targets || len(targetOut) != m.targets {
		return fmt.Errorf("expected one input and output per configured port")
	}
	if !cycle(m, reset, false, initiators, targets, initiatorOut, targetOut) {
		return fmt.Errorf("signal exceeds the configured bus width")
	}
	return nil
}
