// Copyright (c) 2022-2023 by the author(s)
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// furnished to do so, subject to the following conditions:
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
// THE SOFTWARE.
// Author(s):
// Paco Reina Campo <pacoreinacampo@queenfield.tech>

package lifecycle.msi.bb

import chisel3._
import chiseltest._
import org.scalatest.flatspec.AnyFlatSpec

object PeripheralChecks {
  def design(): PeripheralDesign = new PeripheralDesign()

  def run(dut: PeripheralDesign): Unit = {
    dut.io.s_per_en.foreach(_.poke(false.B))
    dut.io.s_per_addr.foreach(_.poke(0.U))
    dut.io.s_per_din.foreach(_.poke(0.U))
    dut.io.s_per_we.foreach(_.poke(0.U))
    dut.io.m_per_dout.foreach(_.poke(0.U))
    dut.io.target_base.foreach(_.poke(0.U))
    dut.io.target_mask.foreach(_.poke(0.U))
    dut.io.target_enable.foreach(_.poke(false.B))
    dut.io.target_mask.foreach(_.poke(0x3000.U))
    dut.io.target_base(1).poke(0x1000.U)
    dut.io.target_enable.foreach(_.poke(true.B))
    dut.io.puc_rst.poke(true.B)
    dut.clock.step(2)
    dut.io.puc_rst.poke(false.B)

    dut.io.s_per_en(0).poke(true.B)
    dut.io.s_per_en(1).poke(true.B)
    dut.io.s_per_addr(0).poke(3.U)
    dut.io.s_per_addr(1).poke(0x1002.U)
    dut.io.m_per_dout(0).poke(0x1234.U)
    dut.io.m_per_dout(1).poke(0x5678.U)
    dut.io.s_per_ready(0).expect(true.B)
    dut.io.m_per_addr(0).expect(3.U)
    dut.io.s_per_dout(0).expect(0x1234.U)
    dut.clock.step()
    dut.io.s_per_ready(1).expect(true.B)
    dut.io.s_per_dout(1).expect(0x5678.U)
  }
}

class PeripheralTest extends AnyFlatSpec with ChiselScalatestTester {
  "The MSI BB interconnect" should "route transactions to the selected target" in {
    test(PeripheralChecks.design())(PeripheralChecks.run)
  }
}
