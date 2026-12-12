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
import chisel3.util._

class PeripheralDesign(masters: Int = 2, targets: Int = 2) extends Module {
  require(masters > 0 && targets > 0)
  val io = IO(new Bundle {
    val s_psel = Input(Vec(masters, Bool()))
    val s_penable = Input(Vec(masters, Bool()))
    val s_paddr = Input(Vec(masters, UInt(32.W)))
    val s_pwrite = Input(Vec(masters, Bool()))
    val s_pwdata = Input(Vec(masters, UInt(32.W)))
    val s_pstrb = Input(Vec(masters, UInt(4.W)))
    val s_pprot = Input(Vec(masters, UInt(3.W)))
    val presetn = Input(Bool())
    val m_prdata = Input(Vec(targets, UInt(32.W)))
    val m_pready = Input(Vec(targets, Bool()))
    val m_pslverr = Input(Vec(targets, Bool()))
    val target_base = Input(Vec(targets, UInt(32.W)))
    val target_mask = Input(Vec(targets, UInt(32.W)))
    val target_enable = Input(Vec(targets, Bool()))
    val s_prdata = Output(Vec(masters, UInt(32.W)))
    val s_pready = Output(Vec(masters, Bool()))
    val s_pslverr = Output(Vec(masters, Bool()))
    val m_psel = Output(Vec(targets, Bool()))
    val m_penable = Output(Vec(targets, Bool()))
    val m_paddr = Output(Vec(targets, UInt(32.W)))
    val m_pwrite = Output(Vec(targets, Bool()))
    val m_pprot = Output(Vec(targets, UInt(3.W)))
    val m_pwdata = Output(Vec(targets, UInt(32.W)))
    val m_pstrb = Output(Vec(targets, UInt(4.W)))
  })

  val masterWidth = math.max(1, log2Ceil(masters))
  val targetWidth = math.max(1, log2Ceil(targets))
  val busReset = reset.asBool || !io.presetn
  val enabled = !busReset

  io.s_prdata := 0.U.asTypeOf(io.s_prdata)
  io.s_pready := 0.U.asTypeOf(io.s_pready)
  io.s_pslverr := 0.U.asTypeOf(io.s_pslverr)
  io.m_psel := 0.U.asTypeOf(io.m_psel)
  io.m_penable := 0.U.asTypeOf(io.m_penable)
  io.m_paddr := 0.U.asTypeOf(io.m_paddr)
  io.m_pwrite := 0.U.asTypeOf(io.m_pwrite)
  io.m_pprot := 0.U.asTypeOf(io.m_pprot)
  io.m_pwdata := 0.U.asTypeOf(io.m_pwdata)
  io.m_pstrb := 0.U.asTypeOf(io.m_pstrb)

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
        (span & window(31, 0)) === 0.U && window >= 4.U
    }
    val selection = if (targets == 1) 0.U else PriorityEncoder(matches.asUInt)
    (matches.asUInt.orR && PopCount(overlaps) === 1.U, selection)
  }

  withReset(busReset) {
    // Replay SETUP downstream, then retain the same route through ACCESS wait states.
    val idle :: setup :: access :: Nil = Enum(3)
    val state = RegInit(idle)
    val priority = RegInit(0.U(masterWidth.W))
    val owner = Reg(UInt(masterWidth.W))
    val target = Reg(UInt(targetWidth.W))
    val mapped = Reg(Bool())
    val (valid, winner) = choose(io.s_psel, priority)
    val (hit, selection) = decode(io.s_paddr(winner), io.s_paddr(winner))

    when(enabled) {
      switch(state) {
        is(idle) {
          when(valid) {
            owner := winner
            target := selection
            mapped := hit
            priority := after(winner)
            state := setup
          }
        }
        is(setup) {
          when(mapped) {
            io.m_psel(target) := true.B
            io.m_paddr(target) := io.s_paddr(owner)
            io.m_pwrite(target) := io.s_pwrite(owner)
            io.m_pprot(target) := io.s_pprot(owner)
            io.m_pwdata(target) := io.s_pwdata(owner)
            io.m_pstrb(target) := io.s_pstrb(owner)
          }
          state := access
        }
        is(access) {
          when(io.s_psel(owner) && io.s_penable(owner)) {
            when(mapped) {
              io.m_psel(target) := true.B
              io.m_penable(target) := true.B
              io.m_paddr(target) := io.s_paddr(owner)
              io.m_pwrite(target) := io.s_pwrite(owner)
              io.m_pprot(target) := io.s_pprot(owner)
              io.m_pwdata(target) := io.s_pwdata(owner)
              io.m_pstrb(target) := io.s_pstrb(owner)
              io.s_prdata(owner) := io.m_prdata(target)
              io.s_pready(owner) := io.m_pready(target)
              io.s_pslverr(owner) := io.m_pslverr(target)
              when(io.m_pready(target)) { state := idle }
            }.otherwise {
              io.s_pready(owner) := true.B
              io.s_pslverr(owner) := true.B
              state := idle
            }
          }.elsewhen(!io.s_psel(owner)) {
            state := idle
          }
        }
      }
    }
  }
}
