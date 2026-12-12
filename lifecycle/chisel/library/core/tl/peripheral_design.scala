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
import chisel3.util._

class PeripheralDesign(masters: Int = 2, targets: Int = 2, idWidth: Int = 4) extends Module {
  require(masters > 0 && targets > 0)
  val io = IO(new Bundle {
    val s_a_valid = Input(Vec(masters, Bool()))
    val s_a_opcode = Input(Vec(masters, UInt(3.W)))
    val s_a_param = Input(Vec(masters, UInt(3.W)))
    val s_a_size = Input(Vec(masters, UInt(3.W)))
    val s_a_source = Input(Vec(masters, UInt(idWidth.W)))
    val s_a_address = Input(Vec(masters, UInt(32.W)))
    val s_a_mask = Input(Vec(masters, UInt(4.W)))
    val s_a_data = Input(Vec(masters, UInt(32.W)))
    val s_a_corrupt = Input(Vec(masters, Bool()))
    val s_d_ready = Input(Vec(masters, Bool()))
    val rst = Input(Bool())
    val m_a_ready = Input(Vec(targets, Bool()))
    val m_d_valid = Input(Vec(targets, Bool()))
    val m_d_opcode = Input(Vec(targets, UInt(3.W)))
    val m_d_param = Input(Vec(targets, UInt(2.W)))
    val m_d_size = Input(Vec(targets, UInt(3.W)))
    val m_d_source = Input(Vec(targets, UInt(idWidth.W)))
    val m_d_sink = Input(Vec(targets, Bool()))
    val m_d_denied = Input(Vec(targets, Bool()))
    val m_d_data = Input(Vec(targets, UInt(32.W)))
    val m_d_corrupt = Input(Vec(targets, Bool()))
    val target_base = Input(Vec(targets, UInt(32.W)))
    val target_mask = Input(Vec(targets, UInt(32.W)))
    val target_enable = Input(Vec(targets, Bool()))
    val s_a_ready = Output(Vec(masters, Bool()))
    val s_d_valid = Output(Vec(masters, Bool()))
    val s_d_opcode = Output(Vec(masters, UInt(3.W)))
    val s_d_param = Output(Vec(masters, UInt(2.W)))
    val s_d_size = Output(Vec(masters, UInt(3.W)))
    val s_d_source = Output(Vec(masters, UInt(idWidth.W)))
    val s_d_sink = Output(Vec(masters, Bool()))
    val s_d_denied = Output(Vec(masters, Bool()))
    val s_d_data = Output(Vec(masters, UInt(32.W)))
    val s_d_corrupt = Output(Vec(masters, Bool()))
    val m_a_valid = Output(Vec(targets, Bool()))
    val m_a_opcode = Output(Vec(targets, UInt(3.W)))
    val m_a_param = Output(Vec(targets, UInt(3.W)))
    val m_a_size = Output(Vec(targets, UInt(3.W)))
    val m_a_source = Output(Vec(targets, UInt(idWidth.W)))
    val m_a_address = Output(Vec(targets, UInt(32.W)))
    val m_a_mask = Output(Vec(targets, UInt(4.W)))
    val m_a_data = Output(Vec(targets, UInt(32.W)))
    val m_a_corrupt = Output(Vec(targets, Bool()))
    val m_d_ready = Output(Vec(targets, Bool()))
  })

  val masterWidth = math.max(1, log2Ceil(masters))
  val targetWidth = math.max(1, log2Ceil(targets))
  val busReset = reset.asBool || io.rst
  val enabled = !busReset

  io.s_a_ready := 0.U.asTypeOf(io.s_a_ready)
  io.s_d_valid := 0.U.asTypeOf(io.s_d_valid)
  io.s_d_opcode := 0.U.asTypeOf(io.s_d_opcode)
  io.s_d_param := 0.U.asTypeOf(io.s_d_param)
  io.s_d_size := 0.U.asTypeOf(io.s_d_size)
  io.s_d_source := 0.U.asTypeOf(io.s_d_source)
  io.s_d_sink := 0.U.asTypeOf(io.s_d_sink)
  io.s_d_denied := 0.U.asTypeOf(io.s_d_denied)
  io.s_d_data := 0.U.asTypeOf(io.s_d_data)
  io.s_d_corrupt := 0.U.asTypeOf(io.s_d_corrupt)
  io.m_a_valid := 0.U.asTypeOf(io.m_a_valid)
  io.m_a_opcode := 0.U.asTypeOf(io.m_a_opcode)
  io.m_a_param := 0.U.asTypeOf(io.m_a_param)
  io.m_a_size := 0.U.asTypeOf(io.m_a_size)
  io.m_a_source := 0.U.asTypeOf(io.m_a_source)
  io.m_a_address := 0.U.asTypeOf(io.m_a_address)
  io.m_a_mask := 0.U.asTypeOf(io.m_a_mask)
  io.m_a_data := 0.U.asTypeOf(io.m_a_data)
  io.m_a_corrupt := 0.U.asTypeOf(io.m_a_corrupt)
  io.m_d_ready := 0.U.asTypeOf(io.m_d_ready)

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
    // Store the accepted A payload while arbitrating, then route D to the original owner.
    val idle :: sendA :: waitD :: denied :: Nil = Enum(4)
    val state = RegInit(idle)
    val priority = RegInit(0.U(masterWidth.W))
    val owner = Reg(UInt(masterWidth.W))
    val target = Reg(UInt(targetWidth.W))
    val saved_a_opcode = Reg(chiselTypeOf(io.s_a_opcode(0)))
    val saved_a_param = Reg(chiselTypeOf(io.s_a_param(0)))
    val saved_a_size = Reg(chiselTypeOf(io.s_a_size(0)))
    val saved_a_source = Reg(chiselTypeOf(io.s_a_source(0)))
    val saved_a_address = Reg(chiselTypeOf(io.s_a_address(0)))
    val saved_a_mask = Reg(chiselTypeOf(io.s_a_mask(0)))
    val saved_a_data = Reg(chiselTypeOf(io.s_a_data(0)))
    val saved_a_corrupt = Reg(chiselTypeOf(io.s_a_corrupt(0)))
    val (valid, winner) = choose(io.s_a_valid, priority)
    val (mapped, selection) = decode(io.s_a_address(winner), io.s_a_address(winner))

    when(enabled) {
      switch(state) {
        is(idle) {
          when(valid) {
            io.s_a_ready(winner) := true.B
            owner := winner
            target := selection
            priority := after(winner)
            saved_a_opcode := io.s_a_opcode(winner)
            saved_a_param := io.s_a_param(winner)
            saved_a_size := io.s_a_size(winner)
            saved_a_source := io.s_a_source(winner)
            saved_a_address := io.s_a_address(winner)
            saved_a_mask := io.s_a_mask(winner)
            saved_a_data := io.s_a_data(winner)
            saved_a_corrupt := io.s_a_corrupt(winner)
            state := Mux(mapped && io.s_a_size(winner) <= 2.U, sendA, denied)
          }
        }
        is(sendA) {
          io.m_a_valid(target) := true.B
          io.m_a_opcode(target) := saved_a_opcode
          io.m_a_param(target) := saved_a_param
          io.m_a_size(target) := saved_a_size
          io.m_a_source(target) := saved_a_source
          io.m_a_address(target) := saved_a_address
          io.m_a_mask(target) := saved_a_mask
          io.m_a_data(target) := saved_a_data
          io.m_a_corrupt(target) := saved_a_corrupt
          when(io.m_a_ready(target)) { state := waitD }
        }
        is(waitD) {
          io.s_d_valid(owner) := io.m_d_valid(target)
          io.s_d_opcode(owner) := io.m_d_opcode(target)
          io.s_d_param(owner) := io.m_d_param(target)
          io.s_d_size(owner) := io.m_d_size(target)
          io.s_d_source(owner) := io.m_d_source(target)
          io.s_d_sink(owner) := io.m_d_sink(target)
          io.s_d_denied(owner) := io.m_d_denied(target)
          io.s_d_data(owner) := io.m_d_data(target)
          io.s_d_corrupt(owner) := io.m_d_corrupt(target)
          io.m_d_ready(target) := io.s_d_ready(owner)
          when(io.m_d_valid(target) && io.s_d_ready(owner)) { state := idle }
        }
        is(denied) {
          val read = saved_a_opcode === 4.U
          io.s_d_valid(owner) := true.B
          io.s_d_denied(owner) := true.B
          io.s_d_size(owner) := saved_a_size
          io.s_d_source(owner) := saved_a_source
          io.s_d_opcode(owner) := read.asUInt
          io.s_d_corrupt(owner) := read
          when(io.s_d_ready(owner)) { state := idle }
        }
      }
    }
  }
}
