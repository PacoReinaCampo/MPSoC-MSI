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

package lifecycle.msi.tl

import chisel3._
import chiseltest._
import org.scalatest.flatspec.AnyFlatSpec

object PeripheralChecks {
  def design(): PeripheralDesign = new PeripheralDesign()

  def run(dut: PeripheralDesign): Unit = {
    dut.io.s_a_valid.foreach(_.poke(false.B))
    dut.io.s_a_opcode.foreach(_.poke(0.U))
    dut.io.s_a_param.foreach(_.poke(0.U))
    dut.io.s_a_size.foreach(_.poke(0.U))
    dut.io.s_a_source.foreach(_.poke(0.U))
    dut.io.s_a_address.foreach(_.poke(0.U))
    dut.io.s_a_mask.foreach(_.poke(0.U))
    dut.io.s_a_data.foreach(_.poke(0.U))
    dut.io.s_a_corrupt.foreach(_.poke(false.B))
    dut.io.s_d_ready.foreach(_.poke(false.B))
    dut.io.m_a_ready.foreach(_.poke(false.B))
    dut.io.m_d_valid.foreach(_.poke(false.B))
    dut.io.m_d_opcode.foreach(_.poke(0.U))
    dut.io.m_d_param.foreach(_.poke(0.U))
    dut.io.m_d_size.foreach(_.poke(0.U))
    dut.io.m_d_source.foreach(_.poke(0.U))
    dut.io.m_d_sink.foreach(_.poke(false.B))
    dut.io.m_d_denied.foreach(_.poke(false.B))
    dut.io.m_d_data.foreach(_.poke(0.U))
    dut.io.m_d_corrupt.foreach(_.poke(false.B))
    dut.io.target_base.foreach(_.poke(0.U))
    dut.io.target_mask.foreach(_.poke(0.U))
    dut.io.target_enable.foreach(_.poke(false.B))
    dut.io.target_mask.foreach(_.poke("hfffff000".U))
    dut.io.target_base(1).poke(0x1000.U)
    dut.io.target_enable.foreach(_.poke(true.B))
    dut.io.rst.poke(true.B)
    dut.clock.step(2)
    dut.io.rst.poke(false.B)

    dut.io.s_a_valid(1).poke(true.B)
    dut.io.s_a_address(1).poke(0x1004.U)
    dut.io.s_a_opcode(1).poke(4.U)
    dut.io.s_a_size(1).poke(2.U)
    dut.io.s_a_source(1).poke(3.U)
    dut.io.s_a_ready(1).expect(true.B)
    dut.clock.step()
    dut.io.s_a_valid(1).poke(false.B)
    dut.io.m_a_valid(1).expect(true.B)
    dut.io.m_a_source(1).expect(3.U)
    dut.io.m_a_ready(1).poke(true.B)
    dut.clock.step()
    dut.io.m_d_valid(1).poke(true.B)
    dut.io.m_d_data(1).poke(0x1234.U)
    dut.io.s_d_valid(1).expect(true.B)
    dut.io.s_d_data(1).expect(0x1234.U)
    dut.io.m_d_ready(1).expect(false.B)
    dut.io.s_d_ready(1).poke(true.B)
    dut.io.m_d_ready(1).expect(true.B)
  }
}

class PeripheralTest extends AnyFlatSpec with ChiselScalatestTester {
  "The MSI TL interconnect" should "route transactions to the selected target" in {
    test(PeripheralChecks.design())(PeripheralChecks.run)
  }
}
