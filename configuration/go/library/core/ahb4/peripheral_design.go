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

// Package peripheral_design models the MSI peripheral on AHB4.
package peripheral_design

import "fmt"

// InitiatorInput contains the signals for one interconnect port.
type InitiatorInput struct {
	HSel      uint32
	HAddr     uint32
	HTrans    uint32
	HWrite    uint32
	HSize     uint32
	HBurst    uint32
	HProt     uint32
	HMastLock uint32
	HWData    uint32
	HReady    uint32
}

// TargetInput contains the signals for one interconnect port.
type TargetInput struct {
	HRData    uint32
	HReadyOut uint32
	HResp     uint32
	Base      uint32
	Mask      uint32
	Enable    uint32
}

// InitiatorOutput contains the signals for one interconnect port.
type InitiatorOutput struct {
	HRData    uint32
	HReadyOut uint32
	HResp     uint32
}

// TargetOutput contains the signals for one interconnect port.
type TargetOutput struct {
	HSel      uint32
	HAddr     uint32
	HTrans    uint32
	HWrite    uint32
	HSize     uint32
	HBurst    uint32
	HProt     uint32
	HMastLock uint32
	HWData    uint32
	HReady    uint32
}

type busPhase int

const (
	phaseIdle         = 0
	phaseAddressPhase = 1
	phaseDataPhase    = 2
	phaseErrorFirst   = 3
	phaseErrorLast    = 4
)

type busState struct {
	phase      busPhase
	nextMaster int
	owner      int
	target     int
}

type portState struct {
	savedHaddr     uint32
	savedHtrans    uint32
	savedHwrite    uint32
	savedHsize     uint32
	savedHburst    uint32
	savedHprot     uint32
	savedHmastlock uint32
	pending        uint32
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
			if selected >= 0 || span&(span+1) != 0 || span+1 < 4 || firstAddr < low || lastAddr > high {
				return -1
			}
			selected = target
		}
	}
	return selected
}

func cycle(m *Model, reset bool, commit bool, s []InitiatorInput, t []TargetInput, sOut []InitiatorOutput, tOut []TargetOutput) bool {
	if m == nil || s == nil || t == nil || sOut == nil || tOut == nil {
		return false
	}
	for index := 0; index < m.masters; index++ {
		if s[index].HSel > 0x1 || s[index].HTrans > 0x3 || s[index].HWrite > 0x1 || s[index].HSize > 0x7 || s[index].HBurst > 0x7 || s[index].HProt > 0xf || s[index].HMastLock > 0x1 || s[index].HReady > 0x1 {
			return false
		}
	}
	for index := 0; index < m.targets; index++ {
		if t[index].HReadyOut > 0x1 || t[index].HResp > 0x1 || t[index].Enable > 0x1 {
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
	completed := -1
	if current.phase == phaseIdle {
		// Search the initiators in round-robin order, starting at the next priority.
		winner := -1
		for offset := 0; offset < masters; offset++ {
			index := (current.nextMaster + offset) % masters
			if currentPorts[index].pending == 1 {
				winner = index
				break
			}
		}
		if winner >= 0 {
			route := decodeRange(m, uint64(currentPorts[winner].savedHaddr), uint64(currentPorts[winner].savedHaddr), t)
			nextState.owner = winner
			nextState.nextMaster = (winner + 1) % masters
			if route < 0 || currentPorts[winner].savedHsize > 2 || currentPorts[winner].savedHburst != 0 || currentPorts[winner].savedHtrans != 2 || currentPorts[winner].savedHmastlock == 1 {
				nextState.phase = phaseErrorFirst
			} else {
				nextState.target = route
				nextState.phase = phaseAddressPhase
			}
		}
	} else if current.phase == phaseAddressPhase {
		// Launch the selected address. The downstream port has no older transfer.
		tOut[target].HReady = 1
		tOut[target].HSel = 1
		tOut[target].HAddr = currentPorts[owner].savedHaddr
		tOut[target].HTrans = currentPorts[owner].savedHtrans
		tOut[target].HWrite = currentPorts[owner].savedHwrite
		tOut[target].HSize = currentPorts[owner].savedHsize
		tOut[target].HBurst = currentPorts[owner].savedHburst
		tOut[target].HProt = currentPorts[owner].savedHprot
		tOut[target].HMastLock = currentPorts[owner].savedHmastlock
		nextState.phase = phaseDataPhase
	} else if current.phase == phaseDataPhase {
		tOut[target].HWData = s[owner].HWData
		sOut[owner].HRData = t[target].HRData
		sOut[owner].HResp = t[target].HResp
		if t[target].HReadyOut == 1 {
			completed = owner
			if s[owner].HReady == 1 {
				tOut[target].HReady = 1
				nextState.phase = phaseIdle
			}
		}
	} else if current.phase == phaseErrorFirst {
		sOut[owner].HResp = 1
		nextState.phase = phaseErrorLast
	} else if current.phase == phaseErrorLast {
		sOut[owner].HResp = 1
		completed = owner
		if s[owner].HReady == 1 {
			nextState.phase = phaseIdle
		}
	}
	// Accept a new address when the buffer is free or the preceding data phase completes.
	for i := 0; i < masters; i++ {
		if currentPorts[i].pending == 0 || completed == i {
			sOut[i].HReadyOut = 1
			if s[i].HReady == 1 {
				nextPorts[i].pending = 0
				if s[i].HSel == 1 && s[i].HTrans>>1&1 == 1 {
					nextPorts[i].savedHaddr = s[i].HAddr
					nextPorts[i].savedHtrans = s[i].HTrans
					nextPorts[i].savedHwrite = s[i].HWrite
					nextPorts[i].savedHsize = s[i].HSize
					nextPorts[i].savedHburst = s[i].HBurst
					nextPorts[i].savedHprot = s[i].HProt
					nextPorts[i].savedHmastlock = s[i].HMastLock
					nextPorts[i].pending = 1
				}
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
