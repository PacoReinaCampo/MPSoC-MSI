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

// Package peripheral_design models the MSI peripheral on WB.
package peripheral_design

import "fmt"

// InitiatorInput contains the signals for one interconnect port.
type InitiatorInput struct {
	Cyc  uint32
	Stb  uint32
	WE   uint32
	Addr uint32
	Data uint32
	Sel  uint32
}

// TargetInput contains the signals for one interconnect port.
type TargetInput struct {
	Data   uint32
	Ack    uint32
	Err    uint32
	Base   uint32
	Mask   uint32
	Enable uint32
}

// InitiatorOutput contains the signals for one interconnect port.
type InitiatorOutput struct {
	Data uint32
	Ack  uint32
	Err  uint32
}

// TargetOutput contains the signals for one interconnect port.
type TargetOutput struct {
	Addr uint32
	Data uint32
	Sel  uint32
	WE   uint32
	Cyc  uint32
	Stb  uint32
}

type busPhase int

const (
	phaseIdle       = 0
	phaseWaitTarget = 1
)

type busState struct {
	phase      busPhase
	nextMaster int
	owner      int
	target     int
}

// Model holds the peripheral and bus state.
type Model struct {
	masters          int
	targets          int
	idWidth          uint32
	wbWordAddressing bool
	state            busState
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
		if s[index].Cyc > 0x1 || s[index].Stb > 0x1 || s[index].WE > 0x1 || s[index].Sel > 0xf {
			return false
		}
	}
	for index := 0; index < m.targets; index++ {
		if t[index].Ack > 0x1 || t[index].Err > 0x1 || t[index].Enable > 0x1 {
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
	wbWordAddressing := m.wbWordAddressing
	route := -1
	owner := current.owner
	target := current.target
	if current.phase == phaseIdle {
		// Search the initiators in round-robin order, starting at the next priority.
		winner := -1
		for offset := 0; offset < masters; offset++ {
			index := (current.nextMaster + offset) % masters
			if s[index].Cyc == 1 && s[index].Stb == 1 {
				winner = index
				break
			}
		}
		if winner >= 0 {
			byteAddr := uint64(s[winner].Addr)
			if wbWordAddressing == true {
				byteAddr = uint64(s[winner].Addr << 2)
			}
			if wbWordAddressing == false || s[winner].Addr < 1073741824 {
				route = decodeRange(m, byteAddr, byteAddr, t)
			}
			nextState.nextMaster = (winner + 1) % masters
			if route < 0 {
				sOut[winner].Err = 1
			} else {
				tOut[route].Addr = s[winner].Addr
				tOut[route].Data = s[winner].Data
				tOut[route].Sel = s[winner].Sel
				tOut[route].WE = s[winner].WE
				tOut[route].Cyc = s[winner].Cyc
				tOut[route].Stb = s[winner].Stb
				sOut[winner].Data = t[route].Data
				sOut[winner].Ack = t[route].Ack
				sOut[winner].Err = t[route].Err
				if t[route].Ack == 0 && t[route].Err == 0 {
					nextState.owner = winner
					nextState.target = route
					nextState.phase = phaseWaitTarget
				}
			}
		}
	} else if current.phase == phaseWaitTarget {
		// Do not switch targets or initiators while the selected cycle is waiting.
		if s[owner].Cyc == 1 {
			tOut[target].Addr = s[owner].Addr
			tOut[target].Data = s[owner].Data
			tOut[target].Sel = s[owner].Sel
			tOut[target].WE = s[owner].WE
			tOut[target].Cyc = s[owner].Cyc
			tOut[target].Stb = s[owner].Stb
			if s[owner].Stb == 1 {
				sOut[owner].Data = t[target].Data
				sOut[owner].Ack = t[target].Ack
				sOut[owner].Err = t[target].Err
				if t[target].Ack == 1 || t[target].Err == 1 {
					nextState.phase = phaseIdle
				}
			}
		} else {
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
	return &Model{masters: c.Masters, targets: c.Targets, idWidth: c.IDWidth, wbWordAddressing: c.WordAddressed}, nil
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
