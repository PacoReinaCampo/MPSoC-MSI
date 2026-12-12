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

// Package peripheral_design models the MSI peripheral on BB.
package peripheral_design

import "fmt"

// InitiatorInput contains the signals for one interconnect port.
type InitiatorInput struct {
	PerEn   uint32
	PerAddr uint32
	PerDIn  uint32
	PerWE   uint32
}

// TargetInput contains the signals for one interconnect port.
type TargetInput struct {
	PerDOut uint32
	Base    uint32
	Mask    uint32
	Enable  uint32
}

// InitiatorOutput contains the signals for one interconnect port.
type InitiatorOutput struct {
	PerDOut  uint32
	PerReady uint32
	PerError uint32
}

// TargetOutput contains the signals for one interconnect port.
type TargetOutput struct {
	PerAddr uint32
	PerEn   uint32
	PerWE   uint32
	PerDIn  uint32
}

type busState struct {
	nextMaster int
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
		span := 0x3fff ^ mask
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

func cycle(m *Model, reset bool, commit bool, s []InitiatorInput, t []TargetInput, sOut []InitiatorOutput, tOut []TargetOutput) bool {
	if m == nil || s == nil || t == nil || sOut == nil || tOut == nil {
		return false
	}
	for index := 0; index < m.masters; index++ {
		if s[index].PerEn > 0x1 || s[index].PerAddr > 0x3fff || s[index].PerDIn > 0xffff || s[index].PerWE > 0x3 {
			return false
		}
	}
	for index := 0; index < m.targets; index++ {
		if t[index].PerDOut > 0xffff || t[index].Base > 0x3fff || t[index].Mask > 0x3fff || t[index].Enable > 0x1 {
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
	// Search the initiators in round-robin order, starting at the next priority.
	winner := -1
	for offset := 0; offset < masters; offset++ {
		index := (current.nextMaster + offset) % masters
		if s[index].PerEn == 1 {
			winner = index
			break
		}
	}
	if winner >= 0 {
		route := decodeRange(m, uint64(s[winner].PerAddr), uint64(s[winner].PerAddr), t)
		sOut[winner].PerReady = 1
		if route < 0 {
			sOut[winner].PerError = 1
		} else {
			tOut[route].PerEn = s[winner].PerEn
			tOut[route].PerAddr = s[winner].PerAddr
			tOut[route].PerWE = s[winner].PerWE
			tOut[route].PerDIn = s[winner].PerDIn
			sOut[winner].PerDOut = t[route].PerDOut
		}
		nextState.nextMaster = (winner + 1) % masters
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
