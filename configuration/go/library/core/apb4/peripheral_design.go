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

// Package peripheral_design models the MSI peripheral on APB4.
package peripheral_design

import "fmt"

// InitiatorInput contains the signals for one interconnect port.
type InitiatorInput struct {
	PSel    uint32
	PEnable uint32
	PAddr   uint32
	PWrite  uint32
	PWData  uint32
	PStrb   uint32
	PProt   uint32
}

// TargetInput contains the signals for one interconnect port.
type TargetInput struct {
	PRData  uint32
	PReady  uint32
	PSlvErr uint32
	Base    uint32
	Mask    uint32
	Enable  uint32
}

// InitiatorOutput contains the signals for one interconnect port.
type InitiatorOutput struct {
	PRData  uint32
	PReady  uint32
	PSlvErr uint32
}

// TargetOutput contains the signals for one interconnect port.
type TargetOutput struct {
	PSel    uint32
	PEnable uint32
	PAddr   uint32
	PWrite  uint32
	PProt   uint32
	PWData  uint32
	PStrb   uint32
}

type busPhase int

const (
	phaseIdle        = 0
	phaseAccessPhase = 1
	phaseSetup       = 2
)

type busState struct {
	phase      busPhase
	nextMaster int
	owner      int
	target     int
}

// Model holds the peripheral and bus state.
type Model struct {
	masters int
	targets int
	idWidth uint32
	state   busState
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
		if s[index].PSel > 0x1 || s[index].PEnable > 0x1 || s[index].PWrite > 0x1 || s[index].PStrb > 0xf || s[index].PProt > 0x7 {
			return false
		}
	}
	for index := 0; index < m.targets; index++ {
		if t[index].PReady > 0x1 || t[index].PSlvErr > 0x1 || t[index].Enable > 0x1 {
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
		}
		return true
	}
	current := m.state
	nextState := current
	masters := m.masters
	owner := current.owner
	target := current.target
	if current.phase == phaseIdle {
		// Search the initiators in round-robin order, starting at the next priority.
		winner := -1
		for offset := 0; offset < masters; offset++ {
			index := (current.nextMaster + offset) % masters
			if s[index].PSel == 1 {
				winner = index
				break
			}
		}
		if winner >= 0 {
			route := decodeRange(m, uint64(s[winner].PAddr), uint64(s[winner].PAddr), t)
			nextState.owner = winner
			nextState.target = route
			nextState.phase = phaseSetup
			nextState.nextMaster = (winner + 1) % masters
		}
	} else if current.phase == phaseSetup {
		// Re-create a downstream setup cycle even if the initiator is already waiting in ACCESS.
		if target >= 0 {
			tOut[target].PSel = 1
			tOut[target].PAddr = s[owner].PAddr
			tOut[target].PWrite = s[owner].PWrite
			tOut[target].PProt = s[owner].PProt
			tOut[target].PWData = s[owner].PWData
			tOut[target].PStrb = s[owner].PStrb
		}
		nextState.phase = phaseAccessPhase
	} else if current.phase == phaseAccessPhase {
		if s[owner].PSel == 1 && s[owner].PEnable == 1 {
			if target < 0 {
				sOut[owner].PReady = 1
				sOut[owner].PSlvErr = 1
				nextState.phase = phaseIdle
			} else {
				tOut[target].PSel = 1
				tOut[target].PEnable = 1
				tOut[target].PAddr = s[owner].PAddr
				tOut[target].PWrite = s[owner].PWrite
				tOut[target].PProt = s[owner].PProt
				tOut[target].PWData = s[owner].PWData
				tOut[target].PStrb = s[owner].PStrb
				sOut[owner].PReady = t[target].PReady
				sOut[owner].PSlvErr = t[target].PSlvErr
				sOut[owner].PRData = t[target].PRData
				if t[target].PReady == 1 {
					nextState.phase = phaseIdle
				}
			}
		}
	}
	if commit {
		m.state = nextState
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
	return &Model{masters: c.Masters, targets: c.Targets, idWidth: c.IDWidth}, nil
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
