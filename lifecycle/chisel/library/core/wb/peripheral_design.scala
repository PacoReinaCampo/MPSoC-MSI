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

package lifecycle.msi.wb

import chisel3._
import chisel3.util._

class PeripheralDesign(masters: Int = 2, targets: Int = 2, wordAddressed: Boolean = false) extends Module {
  require(masters > 0 && targets > 0)
  val io = IO(new Bundle {
    val s_cyc_i = Input(Vec(masters, Bool()))
    val s_stb_i = Input(Vec(masters, Bool()))
    val s_we_i = Input(Vec(masters, Bool()))
    val s_adr_i = Input(Vec(masters, UInt(32.W)))
    val s_dat_i = Input(Vec(masters, UInt(32.W)))
    val s_sel_i = Input(Vec(masters, UInt(4.W)))
    val rst_i = Input(Bool())
    val m_dat_o = Input(Vec(targets, UInt(32.W)))
    val m_ack_o = Input(Vec(targets, Bool()))
    val m_err_o = Input(Vec(targets, Bool()))
    val target_base = Input(Vec(targets, UInt(32.W)))
    val target_mask = Input(Vec(targets, UInt(32.W)))
    val target_enable = Input(Vec(targets, Bool()))
    val s_dat_o = Output(Vec(masters, UInt(32.W)))
    val s_ack_o = Output(Vec(masters, Bool()))
    val s_err_o = Output(Vec(masters, Bool()))
    val m_adr_i = Output(Vec(targets, UInt(32.W)))
    val m_dat_i = Output(Vec(targets, UInt(32.W)))
    val m_sel_i = Output(Vec(targets, UInt(4.W)))
    val m_we_i = Output(Vec(targets, Bool()))
    val m_cyc_i = Output(Vec(targets, Bool()))
    val m_stb_i = Output(Vec(targets, Bool()))
  })

  val masterWidth = math.max(1, log2Ceil(masters))
  val targetWidth = math.max(1, log2Ceil(targets))
  val busReset = reset.asBool || io.rst_i
  val enabled = !busReset

  io.s_dat_o := 0.U.asTypeOf(io.s_dat_o)
  io.s_ack_o := 0.U.asTypeOf(io.s_ack_o)
  io.s_err_o := 0.U.asTypeOf(io.s_err_o)
  io.m_adr_i := 0.U.asTypeOf(io.m_adr_i)
  io.m_dat_i := 0.U.asTypeOf(io.m_dat_i)
  io.m_sel_i := 0.U.asTypeOf(io.m_sel_i)
  io.m_we_i := 0.U.asTypeOf(io.m_we_i)
  io.m_cyc_i := 0.U.asTypeOf(io.m_cyc_i)
  io.m_stb_i := 0.U.asTypeOf(io.m_stb_i)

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
    // Reserve the route until ACK, ERR, or cancellation of the Classic cycle.
    val busy = RegInit(false.B)
    val savedOwner = Reg(UInt(masterWidth.W))
    val savedTarget = Reg(UInt(targetWidth.W))
    val priority = RegInit(0.U(masterWidth.W))
    val requests = VecInit((0 until masters).map(i => io.s_cyc_i(i) && io.s_stb_i(i)))
    val (valid, winner) = choose(requests, priority)
    val raw = io.s_adr_i(winner)
    val address = if (wordAddressed) (raw << 2)(31, 0) else raw
    val (mapped, selection) = decode(address, address)
    val hit = mapped && (!wordAddressed.B || !raw(31, 30).orR)
    val owner = Mux(busy, savedOwner, winner)
    val target = Mux(busy, savedTarget, selection)

    when(enabled && (busy || valid)) {
      when(!busy) { priority := after(winner) }
      when((busy || hit) && io.s_cyc_i(owner)) {
        io.m_adr_i(target) := io.s_adr_i(owner)
        io.m_dat_i(target) := io.s_dat_i(owner)
        io.m_sel_i(target) := io.s_sel_i(owner)
        io.m_we_i(target) := io.s_we_i(owner)
        io.m_cyc_i(target) := io.s_cyc_i(owner)
        io.m_stb_i(target) := io.s_stb_i(owner)
        when(io.s_stb_i(owner)) {
          io.s_ack_o(owner) := io.m_ack_o(target)
          io.s_err_o(owner) := io.m_err_o(target)
          io.s_dat_o(owner) := io.m_dat_o(target)
          busy := !io.m_ack_o(target) && !io.m_err_o(target)
          savedOwner := owner
          savedTarget := target
        }
      }.otherwise {
        busy := false.B
        when(!busy) { io.s_err_o(owner) := true.B }
      }
    }
  }
}
