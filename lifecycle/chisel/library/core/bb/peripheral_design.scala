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
import chisel3.util._

class PeripheralDesign(masters: Int = 2, targets: Int = 2) extends Module {
  require(masters > 0 && targets > 0)
  val io = IO(new Bundle {
    val s_per_en = Input(Vec(masters, Bool()))
    val s_per_addr = Input(Vec(masters, UInt(14.W)))
    val s_per_din = Input(Vec(masters, UInt(16.W)))
    val s_per_we = Input(Vec(masters, UInt(2.W)))
    val puc_rst = Input(Bool())
    val m_per_dout = Input(Vec(targets, UInt(16.W)))
    val target_base = Input(Vec(targets, UInt(14.W)))
    val target_mask = Input(Vec(targets, UInt(14.W)))
    val target_enable = Input(Vec(targets, Bool()))
    val s_per_dout = Output(Vec(masters, UInt(16.W)))
    val m_per_addr = Output(Vec(targets, UInt(14.W)))
    val m_per_en = Output(Vec(targets, Bool()))
    val m_per_we = Output(Vec(targets, UInt(2.W)))
    val m_per_din = Output(Vec(targets, UInt(16.W)))
    val s_per_ready = Output(Vec(masters, Bool()))
    val s_per_error = Output(Vec(masters, Bool()))
  })

  val masterWidth = math.max(1, log2Ceil(masters))
  val targetWidth = math.max(1, log2Ceil(targets))
  val busReset = reset.asBool || io.puc_rst
  val enabled = !busReset

  io.s_per_dout := 0.U.asTypeOf(io.s_per_dout)
  io.m_per_addr := 0.U.asTypeOf(io.m_per_addr)
  io.m_per_en := 0.U.asTypeOf(io.m_per_en)
  io.m_per_we := 0.U.asTypeOf(io.m_per_we)
  io.m_per_din := 0.U.asTypeOf(io.m_per_din)
  io.s_per_ready := 0.U.asTypeOf(io.s_per_ready)
  io.s_per_error := 0.U.asTypeOf(io.s_per_error)

  def after(owner: UInt): UInt = Mux(owner === (masters - 1).U, 0.U, owner + 1.U)

  def choose(requests: Vec[Bool], start: UInt): (Bool, UInt) = {
    val order = VecInit((0 until masters).map { offset =>
      val sum = start +& offset.U
      Mux(sum >= masters.U, sum - masters.U, sum)(masterWidth - 1, 0)
    })
    val eligible = VecInit((0 until masters).map(i => requests(order(i)))).asUInt
    val selection = if (masters == 1) 0.U else order(PriorityEncoder(eligible))
    (eligible.orR, selection)
  }

  // Reject overlapping, malformed, or partial address-window matches.
  def decode(first: UInt, last: UInt): (Bool, UInt) = {
    val overlaps = Wire(Vec(targets, Bool()))
    val matches = Wire(Vec(targets, Bool()))
    for (i <- 0 until targets) {
      val mask = io.target_mask(i)
      val span = ~mask
      val low = io.target_base(i) & mask
      val high = low | span
      val window = span +& 1.U
      overlaps(i) := io.target_enable(i) && first <= high && last >= low
      matches(i) := overlaps(i) && first >= low && last <= high &&
        (span & window(13, 0)) === 0.U && window >= 1.U
    }
    val selection = if (targets == 1) 0.U else PriorityEncoder(matches.asUInt)
    (matches.asUInt.orR && PopCount(overlaps) === 1.U, selection)
  }

  withReset(busReset) {
    // One BackBone transfer completes per edge. Arbitration rotates across requesters.
    val priority = RegInit(0.U(masterWidth.W))
    val (valid, owner) = choose(io.s_per_en, priority)
    val (mapped, target) = decode(io.s_per_addr(owner), io.s_per_addr(owner))
    when(enabled && valid) {
      priority := after(owner)
      io.s_per_ready(owner) := true.B
      io.s_per_error(owner) := !mapped
      when(mapped) {
        io.m_per_en(target) := io.s_per_en(owner)
        io.m_per_addr(target) := io.s_per_addr(owner)
        io.m_per_we(target) := io.s_per_we(owner)
        io.m_per_din(target) := io.s_per_din(owner)
        io.s_per_dout(owner) := io.m_per_dout(target)
      }
    }
  }
}
