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

// Package peripheral_design models the MSI peripheral on TL.
package peripheral_design

import "fmt"

// InitiatorInput contains the signals for one interconnect port.
type InitiatorInput struct {
	AValid   uint32
	AOpcode  uint32
	AParam   uint32
	ASize    uint32
	ASource  uint32
	AAddress uint32
	AMask    uint32
	AData    uint32
	ACorrupt uint32
	DReady   uint32
}

// TargetInput contains the signals for one interconnect port.
type TargetInput struct {
	AReady   uint32
	DValid   uint32
	DOpcode  uint32
	DParam   uint32
	DSize    uint32
	DSource  uint32
	DSink    uint32
	DDenied  uint32
	DData    uint32
	DCorrupt uint32
	Base     uint32
	Mask     uint32
	Enable   uint32
}

// InitiatorOutput contains the signals for one interconnect port.
type InitiatorOutput struct {
	AReady   uint32
	DValid   uint32
	DOpcode  uint32
	DParam   uint32
	DSize    uint32
	DSource  uint32
	DSink    uint32
	DDenied  uint32
	DData    uint32
	DCorrupt uint32
}

// TargetOutput contains the signals for one interconnect port.
type TargetOutput struct {
	AValid   uint32
	AOpcode  uint32
	AParam   uint32
	ASize    uint32
	ASource  uint32
	AAddress uint32
	AMask    uint32
	AData    uint32
	ACorrupt uint32
	DReady   uint32
}

type busPhase int

const (
	phaseIdle    = 0
	phaseDeniedD = 1
	phaseSendA   = 2
	phaseWaitD   = 3
)

type busState struct {
	phase         busPhase
	nextMaster    int
	owner         int
	target        int
	savedAOpcode  uint32
	savedAParam   uint32
	savedASize    uint32
	savedASource  uint32
	savedAAddress uint32
	savedAMask    uint32
	savedAData    uint32
	savedACorrupt uint32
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
		if s[index].AValid > 0x1 || s[index].AOpcode > 0x7 || s[index].AParam > 0x7 || s[index].ASize > 0x7 || s[index].ASource > 0x1<<m.idWidth-1 || s[index].AMask > 0xf || s[index].ACorrupt > 0x1 || s[index].DReady > 0x1 {
			return false
		}
	}
	for index := 0; index < m.targets; index++ {
		if t[index].AReady > 0x1 || t[index].DValid > 0x1 || t[index].DOpcode > 0x7 || t[index].DParam > 0x3 || t[index].DSize > 0x7 || t[index].DSource > 0x1<<m.idWidth-1 || t[index].DSink > 0x1 || t[index].DDenied > 0x1 || t[index].DCorrupt > 0x1 || t[index].Enable > 0x1 {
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
			if s[index].AValid == 1 {
				winner = index
				break
			}
		}
		if winner >= 0 {
			sOut[winner].AReady = 1
			route := decodeRange(m, uint64(s[winner].AAddress), uint64(s[winner].AAddress), t)
			nextState.savedAOpcode = s[winner].AOpcode
			nextState.savedAParam = s[winner].AParam
			nextState.savedASize = s[winner].ASize
			nextState.savedASource = s[winner].ASource
			nextState.savedAAddress = s[winner].AAddress
			nextState.savedAMask = s[winner].AMask
			nextState.savedAData = s[winner].AData
			nextState.savedACorrupt = s[winner].ACorrupt
			nextState.owner = winner
			nextState.nextMaster = (winner + 1) % masters
			if route < 0 || s[winner].ASize > 2 {
				nextState.phase = phaseDeniedD
			} else {
				nextState.target = route
				nextState.phase = phaseSendA
			}
		}
	} else if current.phase == phaseSendA {
		tOut[target].AValid = 1
		tOut[target].AOpcode = current.savedAOpcode
		tOut[target].AParam = current.savedAParam
		tOut[target].ASize = current.savedASize
		tOut[target].ASource = current.savedASource
		tOut[target].AAddress = current.savedAAddress
		tOut[target].AMask = current.savedAMask
		tOut[target].AData = current.savedAData
		tOut[target].ACorrupt = current.savedACorrupt
		if t[target].AReady == 1 {
			nextState.phase = phaseWaitD
		}
	} else if current.phase == phaseWaitD {
		sOut[owner].DValid = t[target].DValid
		sOut[owner].DOpcode = t[target].DOpcode
		sOut[owner].DParam = t[target].DParam
		sOut[owner].DSize = t[target].DSize
		sOut[owner].DSource = t[target].DSource
		sOut[owner].DSink = t[target].DSink
		sOut[owner].DDenied = t[target].DDenied
		sOut[owner].DData = t[target].DData
		sOut[owner].DCorrupt = t[target].DCorrupt
		tOut[target].DReady = s[owner].DReady
		if s[owner].DReady == 1 && t[target].DValid == 1 {
			nextState.phase = phaseIdle
		}
	} else if current.phase == phaseDeniedD {
		sOut[owner].DValid = 1
		sOut[owner].DDenied = 1
		sOut[owner].DSize = current.savedASize
		sOut[owner].DSource = current.savedASource
		if current.savedAOpcode == 4 {
			sOut[owner].DOpcode = 1
			sOut[owner].DCorrupt = 1
		}
		if s[owner].DReady == 1 {
			nextState.phase = phaseIdle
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
