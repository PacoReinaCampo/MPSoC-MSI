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

package lifecycle.msi.apb4

import chisel3._
import chiseltest._
import org.scalatest.flatspec.AnyFlatSpec

object PeripheralChecks {
  def design(): PeripheralDesign = new PeripheralDesign()

  def run(dut: PeripheralDesign): Unit = {
    dut.io.s_psel.foreach(_.poke(false.B))
    dut.io.s_penable.foreach(_.poke(false.B))
    dut.io.s_paddr.foreach(_.poke(0.U))
    dut.io.s_pwrite.foreach(_.poke(false.B))
    dut.io.s_pwdata.foreach(_.poke(0.U))
    dut.io.s_pstrb.foreach(_.poke(0.U))
    dut.io.s_pprot.foreach(_.poke(0.U))
    dut.io.m_prdata.foreach(_.poke(0.U))
    dut.io.m_pready.foreach(_.poke(false.B))
    dut.io.m_pslverr.foreach(_.poke(false.B))
    dut.io.target_base.foreach(_.poke(0.U))
    dut.io.target_mask.foreach(_.poke(0.U))
    dut.io.target_enable.foreach(_.poke(false.B))
    dut.io.target_mask.foreach(_.poke("hfffff000".U))
    dut.io.target_base(1).poke(0x1000.U)
    dut.io.target_enable.foreach(_.poke(true.B))
    dut.io.presetn.poke(false.B)
    dut.clock.step(2)
    dut.io.presetn.poke(true.B)

    dut.io.s_psel(1).poke(true.B)
    dut.io.s_paddr(1).poke(0x1004.U)
    dut.clock.step()
    dut.io.s_penable(1).poke(true.B)
    dut.io.m_psel(1).expect(true.B)
    dut.io.m_penable(1).expect(false.B)
    dut.clock.step()
    dut.io.m_penable(1).expect(true.B)
    dut.io.s_pready(1).expect(false.B)
    dut.io.m_pready(1).poke(true.B)
    dut.io.m_prdata(1).poke(0x1234.U)
    dut.io.s_pready(1).expect(true.B)
    dut.io.s_prdata(1).expect(0x1234.U)
  }
}

class PeripheralTest extends AnyFlatSpec with ChiselScalatestTester {
  "The MSI APB4 interconnect" should "route transactions to the selected target" in {
    test(PeripheralChecks.design())(PeripheralChecks.run)
  }
}
