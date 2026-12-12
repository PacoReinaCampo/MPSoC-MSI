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

package lifecycle.msi.axi4

import chisel3._
import chiseltest._
import org.scalatest.flatspec.AnyFlatSpec

object PeripheralChecks {
  def design(): PeripheralDesign = new PeripheralDesign()

  def run(dut: PeripheralDesign): Unit = {
    dut.io.s_awvalid.foreach(_.poke(false.B))
    dut.io.s_awaddr.foreach(_.poke(0.U))
    dut.io.s_awlen.foreach(_.poke(0.U))
    dut.io.s_awsize.foreach(_.poke(0.U))
    dut.io.s_awburst.foreach(_.poke(0.U))
    dut.io.s_awid.foreach(_.poke(0.U))
    dut.io.s_awlock.foreach(_.poke(false.B))
    dut.io.s_wvalid.foreach(_.poke(false.B))
    dut.io.s_wdata.foreach(_.poke(0.U))
    dut.io.s_wstrb.foreach(_.poke(0.U))
    dut.io.s_wlast.foreach(_.poke(false.B))
    dut.io.s_bready.foreach(_.poke(false.B))
    dut.io.s_arvalid.foreach(_.poke(false.B))
    dut.io.s_araddr.foreach(_.poke(0.U))
    dut.io.s_arlen.foreach(_.poke(0.U))
    dut.io.s_arsize.foreach(_.poke(0.U))
    dut.io.s_arburst.foreach(_.poke(0.U))
    dut.io.s_arid.foreach(_.poke(0.U))
    dut.io.s_arlock.foreach(_.poke(false.B))
    dut.io.s_rready.foreach(_.poke(false.B))
    dut.io.s_awcache.foreach(_.poke(0.U))
    dut.io.s_awprot.foreach(_.poke(0.U))
    dut.io.s_awqos.foreach(_.poke(0.U))
    dut.io.s_awregion.foreach(_.poke(0.U))
    dut.io.s_arcache.foreach(_.poke(0.U))
    dut.io.s_arprot.foreach(_.poke(0.U))
    dut.io.s_arqos.foreach(_.poke(0.U))
    dut.io.s_arregion.foreach(_.poke(0.U))
    dut.io.m_awready.foreach(_.poke(false.B))
    dut.io.m_wready.foreach(_.poke(false.B))
    dut.io.m_bid.foreach(_.poke(0.U))
    dut.io.m_bresp.foreach(_.poke(0.U))
    dut.io.m_bvalid.foreach(_.poke(false.B))
    dut.io.m_arready.foreach(_.poke(false.B))
    dut.io.m_rid.foreach(_.poke(0.U))
    dut.io.m_rdata.foreach(_.poke(0.U))
    dut.io.m_rresp.foreach(_.poke(0.U))
    dut.io.m_rlast.foreach(_.poke(false.B))
    dut.io.m_rvalid.foreach(_.poke(false.B))
    dut.io.target_base.foreach(_.poke(0.U))
    dut.io.target_mask.foreach(_.poke(0.U))
    dut.io.target_enable.foreach(_.poke(false.B))
    dut.io.target_mask.foreach(_.poke("hfffff000".U))
    dut.io.target_base(1).poke(0x1000.U)
    dut.io.target_enable.foreach(_.poke(true.B))
    dut.io.aresetn.poke(false.B)
    dut.clock.step(2)
    dut.io.aresetn.poke(true.B)

    dut.io.s_arvalid(1).poke(true.B)
    dut.io.s_araddr(1).poke(0x1004.U)
    dut.io.s_arsize(1).poke(2.U)
    dut.io.s_arburst(1).poke(1.U)
    dut.io.s_arid(1).poke(3.U)
    dut.io.s_arready(1).expect(true.B)
    dut.clock.step()
    dut.io.s_arvalid(1).poke(false.B)
    dut.io.m_arvalid(1).expect(true.B)
    dut.io.m_arid(1).expect(3.U)
    dut.io.m_arready(1).poke(true.B)
    dut.clock.step()
    dut.io.m_rvalid(1).poke(true.B)
    dut.io.m_rdata(1).poke(0x1234.U)
    dut.io.m_rlast(1).poke(true.B)
    dut.io.s_rvalid(1).expect(true.B)
    dut.io.s_rdata(1).expect(0x1234.U)
    dut.io.m_rready(1).expect(false.B)
    dut.io.s_rready(1).poke(true.B)
    dut.io.m_rready(1).expect(true.B)
  }
}

class PeripheralTest extends AnyFlatSpec with ChiselScalatestTester {
  "The MSI AXI4 interconnect" should "route transactions to the selected target" in {
    test(PeripheralChecks.design())(PeripheralChecks.run)
  }
}
