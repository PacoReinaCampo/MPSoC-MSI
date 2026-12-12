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

package main

import (
	"fmt"
	bus "go/library/core/wb"
	"os"
	"runtime"
)

func check(ok bool) {
	if !ok {
		_, _, line, _ := runtime.Caller(1)
		fmt.Fprintf(os.Stderr, "MSI / WB failed at line %d\n", line)
		os.Exit(1)
	}
}

func main() {
	invalid := bus.DefaultConfig()
	invalid.Masters = 0
	_, invalidErr := bus.New(invalid)
	check(invalidErr != nil)
	model, err := bus.New(bus.DefaultConfig())
	check(err == nil)
	var initiators [2]bus.InitiatorInput
	var targets [2]bus.TargetInput
	var master [2]bus.InitiatorOutput
	var previewMaster [2]bus.InitiatorOutput
	var target [2]bus.TargetOutput
	var previewTarget [2]bus.TargetOutput
	// Reset and verify the routed transaction.
	initiators = [2]bus.InitiatorInput{}
	targets = [2]bus.TargetInput{}
	check(model.Evaluate(true, initiators[:], targets[:], previewMaster[:], previewTarget[:]) == nil)
	check(model.Tick(true, initiators[:], targets[:], master[:], target[:]) == nil)
	check(master == previewMaster)
	check(target == previewTarget)
	initiators = [2]bus.InitiatorInput{}
	targets = [2]bus.TargetInput{}
	targets[0].Enable = 0x1
	targets[1].Enable = 0x1
	targets[0].Base = 0x100
	targets[1].Base = 0x200
	targets[0].Mask = 0xffffff00
	targets[1].Mask = 0xffffff00
	initiators[0].Cyc = 0x1
	initiators[0].Stb = 0x1
	initiators[0].Addr = 0x204
	initiators[0].Sel = 0xf
	targets[1].Ack = 0x1
	targets[1].Data = 0x1234
	check(model.Evaluate(false, initiators[:], targets[:], previewMaster[:], previewTarget[:]) == nil)
	check(model.Tick(false, initiators[:], targets[:], master[:], target[:]) == nil)
	check(master == previewMaster)
	check(target == previewTarget)
	check(master[0].Data == 0x1234)
	check(master[0].Ack == 0x1)
	check(target[1].Addr == 0x204)
	check(target[1].Sel == 0xf)
	check(target[1].Cyc == 0x1)
	check(target[1].Stb == 0x1)
	check(model.Evaluate(false, initiators[:], targets[:], previewMaster[:], previewTarget[:]) == nil)
	check(model.Tick(false, initiators[:], targets[:], master[:], target[:]) == nil)
	check(master == previewMaster)
	check(target == previewTarget)
	check(master[0].Data == 0x1234)
	check(master[0].Ack == 0x1)
	check(target[1].Addr == 0x204)
	check(target[1].Sel == 0xf)
	check(target[1].Cyc == 0x1)
	check(target[1].Stb == 0x1)
	check(model.Evaluate(false, initiators[:], targets[:], previewMaster[:], previewTarget[:]) == nil)
	check(model.Tick(false, initiators[:], targets[:], master[:], target[:]) == nil)
	check(master == previewMaster)
	check(target == previewTarget)
	check(master[0].Data == 0x1234)
	check(master[0].Ack == 0x1)
	check(target[1].Addr == 0x204)
	check(target[1].Sel == 0xf)
	check(target[1].Cyc == 0x1)
	check(target[1].Stb == 0x1)
	check(model.Evaluate(false, initiators[:], targets[:], previewMaster[:], previewTarget[:]) == nil)
	check(model.Tick(false, initiators[:], targets[:], master[:], target[:]) == nil)
	check(master == previewMaster)
	check(target == previewTarget)
	check(master[0].Data == 0x1234)
	check(master[0].Ack == 0x1)
	check(target[1].Addr == 0x204)
	check(target[1].Sel == 0xf)
	check(target[1].Cyc == 0x1)
	check(target[1].Stb == 0x1)
	check(model.Evaluate(false, initiators[:], targets[:], previewMaster[:], previewTarget[:]) == nil)
	check(model.Tick(false, initiators[:], targets[:], master[:], target[:]) == nil)
	check(master == previewMaster)
	check(target == previewTarget)
	check(master[0].Data == 0x1234)
	check(master[0].Ack == 0x1)
	check(target[1].Addr == 0x204)
	check(target[1].Sel == 0xf)
	check(target[1].Cyc == 0x1)
	check(target[1].Stb == 0x1)
	// Reset and verify the response to an unmapped address.
	initiators = [2]bus.InitiatorInput{}
	targets = [2]bus.TargetInput{}
	check(model.Evaluate(true, initiators[:], targets[:], previewMaster[:], previewTarget[:]) == nil)
	check(model.Tick(true, initiators[:], targets[:], master[:], target[:]) == nil)
	check(master == previewMaster)
	check(target == previewTarget)
	initiators = [2]bus.InitiatorInput{}
	targets = [2]bus.TargetInput{}
	targets[0].Enable = 0x1
	targets[1].Enable = 0x1
	targets[0].Base = 0x100
	targets[1].Base = 0x200
	targets[0].Mask = 0xffffff00
	targets[1].Mask = 0xffffff00
	initiators[0].Cyc = 0x1
	initiators[0].Stb = 0x1
	initiators[0].Addr = 0x304
	initiators[0].Sel = 0xf
	targets[1].Ack = 0x1
	targets[1].Data = 0x1234
	check(model.Evaluate(false, initiators[:], targets[:], previewMaster[:], previewTarget[:]) == nil)
	check(model.Tick(false, initiators[:], targets[:], master[:], target[:]) == nil)
	check(master == previewMaster)
	check(target == previewTarget)
	check(master[0].Err == 0x1)
	check(model.Evaluate(false, initiators[:], targets[:], previewMaster[:], previewTarget[:]) == nil)
	check(model.Tick(false, initiators[:], targets[:], master[:], target[:]) == nil)
	check(master == previewMaster)
	check(target == previewTarget)
	check(master[0].Err == 0x1)
	check(model.Evaluate(false, initiators[:], targets[:], previewMaster[:], previewTarget[:]) == nil)
	check(model.Tick(false, initiators[:], targets[:], master[:], target[:]) == nil)
	check(master == previewMaster)
	check(target == previewTarget)
	check(master[0].Err == 0x1)
	check(model.Evaluate(false, initiators[:], targets[:], previewMaster[:], previewTarget[:]) == nil)
	check(model.Tick(false, initiators[:], targets[:], master[:], target[:]) == nil)
	check(master == previewMaster)
	check(target == previewTarget)
	check(master[0].Err == 0x1)
	check(model.Evaluate(false, initiators[:], targets[:], previewMaster[:], previewTarget[:]) == nil)
	check(model.Tick(false, initiators[:], targets[:], master[:], target[:]) == nil)
	check(master == previewMaster)
	check(target == previewTarget)
	check(master[0].Err == 0x1)
	fmt.Println("MSI / WB passed")
}
