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

package lifecycle.msi.ahb4

import chisel3._
import chisel3.util._

class PeripheralDesign(masters: Int = 2, targets: Int = 2) extends Module {
  require(masters > 0 && targets > 0)
  val io = IO(new Bundle {
    val s_hsel = Input(Vec(masters, Bool()))
    val s_haddr = Input(Vec(masters, UInt(32.W)))
    val s_htrans = Input(Vec(masters, UInt(2.W)))
    val s_hwrite = Input(Vec(masters, Bool()))
    val s_hsize = Input(Vec(masters, UInt(3.W)))
    val s_hburst = Input(Vec(masters, UInt(3.W)))
    val s_hprot = Input(Vec(masters, UInt(4.W)))
    val s_hmastlock = Input(Vec(masters, Bool()))
    val s_hwdata = Input(Vec(masters, UInt(32.W)))
    val s_hready = Input(Vec(masters, Bool()))
    val hresetn = Input(Bool())
    val m_hrdata = Input(Vec(targets, UInt(32.W)))
    val m_hreadyout = Input(Vec(targets, Bool()))
    val m_hresp = Input(Vec(targets, Bool()))
    val target_base = Input(Vec(targets, UInt(32.W)))
    val target_mask = Input(Vec(targets, UInt(32.W)))
    val target_enable = Input(Vec(targets, Bool()))
    val s_hrdata = Output(Vec(masters, UInt(32.W)))
    val s_hreadyout = Output(Vec(masters, Bool()))
    val s_hresp = Output(Vec(masters, Bool()))
    val m_hsel = Output(Vec(targets, Bool()))
    val m_haddr = Output(Vec(targets, UInt(32.W)))
    val m_htrans = Output(Vec(targets, UInt(2.W)))
    val m_hwrite = Output(Vec(targets, Bool()))
    val m_hsize = Output(Vec(targets, UInt(3.W)))
    val m_hburst = Output(Vec(targets, UInt(3.W)))
    val m_hprot = Output(Vec(targets, UInt(4.W)))
    val m_hmastlock = Output(Vec(targets, Bool()))
    val m_hwdata = Output(Vec(targets, UInt(32.W)))
    val m_hready = Output(Vec(targets, Bool()))
  })

  val masterWidth = math.max(1, log2Ceil(masters))
  val targetWidth = math.max(1, log2Ceil(targets))
  val busReset = reset.asBool || !io.hresetn
  val enabled = !busReset

  io.s_hrdata := 0.U.asTypeOf(io.s_hrdata)
  io.s_hreadyout := 0.U.asTypeOf(io.s_hreadyout)
  io.s_hresp := 0.U.asTypeOf(io.s_hresp)
  io.m_hsel := 0.U.asTypeOf(io.m_hsel)
  io.m_haddr := 0.U.asTypeOf(io.m_haddr)
  io.m_htrans := 0.U.asTypeOf(io.m_htrans)
  io.m_hwrite := 0.U.asTypeOf(io.m_hwrite)
  io.m_hsize := 0.U.asTypeOf(io.m_hsize)
  io.m_hburst := 0.U.asTypeOf(io.m_hburst)
  io.m_hprot := 0.U.asTypeOf(io.m_hprot)
  io.m_hmastlock := 0.U.asTypeOf(io.m_hmastlock)
  io.m_hwdata := 0.U.asTypeOf(io.m_hwdata)
  io.m_hready := 0.U.asTypeOf(io.m_hready)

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
    // Buffer one address per requester. The selected address and data phases use one route.
    val idle :: addressPhase :: dataPhase :: errorFirst :: errorLast :: Nil = Enum(5)
    val state = RegInit(idle)
    val priority = RegInit(0.U(masterWidth.W))
    val owner = Reg(UInt(masterWidth.W))
    val target = Reg(UInt(targetWidth.W))
    val pending = RegInit(VecInit(Seq.fill(masters)(false.B)))
    val saved_haddr = Reg(chiselTypeOf(io.s_haddr))
    val saved_htrans = Reg(chiselTypeOf(io.s_htrans))
    val saved_hwrite = Reg(chiselTypeOf(io.s_hwrite))
    val saved_hsize = Reg(chiselTypeOf(io.s_hsize))
    val saved_hburst = Reg(chiselTypeOf(io.s_hburst))
    val saved_hprot = Reg(chiselTypeOf(io.s_hprot))
    val saved_hmastlock = Reg(chiselTypeOf(io.s_hmastlock))
    val (valid, winner) = choose(pending, priority)
    val (mapped, selection) = decode(saved_haddr(winner), saved_haddr(winner))
    val complete = WireDefault(false.B)

    when(enabled) {
      switch(state) {
        is(idle) {
          when(valid) {
            owner := winner
            priority := after(winner)
            target := selection
            val legal = saved_hsize(winner) <= 2.U && saved_hburst(winner) === 0.U &&
              saved_htrans(winner) === 2.U && !saved_hmastlock(winner)
            state := Mux(mapped && legal, addressPhase, errorFirst)
          }
        }
        is(addressPhase) {
          io.m_hready(target) := true.B
          io.m_hsel(target) := true.B
          io.m_haddr(target) := saved_haddr(owner)
          io.m_htrans(target) := saved_htrans(owner)
          io.m_hwrite(target) := saved_hwrite(owner)
          io.m_hsize(target) := saved_hsize(owner)
          io.m_hburst(target) := saved_hburst(owner)
          io.m_hprot(target) := saved_hprot(owner)
          io.m_hmastlock(target) := saved_hmastlock(owner)
          state := dataPhase
        }
        is(dataPhase) {
          io.m_hwdata(target) := io.s_hwdata(owner)
          io.s_hrdata(owner) := io.m_hrdata(target)
          io.s_hresp(owner) := io.m_hresp(target)
          complete := io.m_hreadyout(target)
          when(io.m_hreadyout(target) && io.s_hready(owner)) {
            io.m_hready(target) := true.B
            state := idle
          }
        }
        is(errorFirst) {
          io.s_hresp(owner) := true.B
          state := errorLast
        }
        is(errorLast) {
          io.s_hresp(owner) := true.B
          complete := true.B
          when(io.s_hready(owner)) { state := idle }
        }
      }

      for (i <- 0 until masters) {
        val ready = !pending(i) || complete && owner === i.U
        io.s_hreadyout(i) := ready
        when(ready && io.s_hready(i)) {
          val take = io.s_hsel(i) && io.s_htrans(i)(1)
          pending(i) := take
          when(take) {
            saved_haddr(i) := io.s_haddr(i)
            saved_htrans(i) := io.s_htrans(i)
            saved_hwrite(i) := io.s_hwrite(i)
            saved_hsize(i) := io.s_hsize(i)
            saved_hburst(i) := io.s_hburst(i)
            saved_hprot(i) := io.s_hprot(i)
            saved_hmastlock(i) := io.s_hmastlock(i)
          }
        }
      }
    }
  }
}
