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
import chisel3.util._

class PeripheralDesign(masters: Int = 2, targets: Int = 2, idWidth: Int = 4) extends Module {
  require(masters > 0 && targets > 0)
  val io = IO(new Bundle {
    val s_awvalid = Input(Vec(masters, Bool()))
    val s_awaddr = Input(Vec(masters, UInt(32.W)))
    val s_awlen = Input(Vec(masters, UInt(8.W)))
    val s_awsize = Input(Vec(masters, UInt(3.W)))
    val s_awburst = Input(Vec(masters, UInt(2.W)))
    val s_awid = Input(Vec(masters, UInt(idWidth.W)))
    val s_awlock = Input(Vec(masters, Bool()))
    val s_wvalid = Input(Vec(masters, Bool()))
    val s_wdata = Input(Vec(masters, UInt(32.W)))
    val s_wstrb = Input(Vec(masters, UInt(4.W)))
    val s_wlast = Input(Vec(masters, Bool()))
    val s_bready = Input(Vec(masters, Bool()))
    val s_arvalid = Input(Vec(masters, Bool()))
    val s_araddr = Input(Vec(masters, UInt(32.W)))
    val s_arlen = Input(Vec(masters, UInt(8.W)))
    val s_arsize = Input(Vec(masters, UInt(3.W)))
    val s_arburst = Input(Vec(masters, UInt(2.W)))
    val s_arid = Input(Vec(masters, UInt(idWidth.W)))
    val s_arlock = Input(Vec(masters, Bool()))
    val s_rready = Input(Vec(masters, Bool()))
    val aresetn = Input(Bool())
    val s_awcache = Input(Vec(masters, UInt(4.W)))
    val s_awprot = Input(Vec(masters, UInt(3.W)))
    val s_awqos = Input(Vec(masters, UInt(4.W)))
    val s_awregion = Input(Vec(masters, UInt(4.W)))
    val s_arcache = Input(Vec(masters, UInt(4.W)))
    val s_arprot = Input(Vec(masters, UInt(3.W)))
    val s_arqos = Input(Vec(masters, UInt(4.W)))
    val s_arregion = Input(Vec(masters, UInt(4.W)))
    val m_awready = Input(Vec(targets, Bool()))
    val m_wready = Input(Vec(targets, Bool()))
    val m_bid = Input(Vec(targets, UInt(idWidth.W)))
    val m_bresp = Input(Vec(targets, UInt(2.W)))
    val m_bvalid = Input(Vec(targets, Bool()))
    val m_arready = Input(Vec(targets, Bool()))
    val m_rid = Input(Vec(targets, UInt(idWidth.W)))
    val m_rdata = Input(Vec(targets, UInt(32.W)))
    val m_rresp = Input(Vec(targets, UInt(2.W)))
    val m_rlast = Input(Vec(targets, Bool()))
    val m_rvalid = Input(Vec(targets, Bool()))
    val target_base = Input(Vec(targets, UInt(32.W)))
    val target_mask = Input(Vec(targets, UInt(32.W)))
    val target_enable = Input(Vec(targets, Bool()))
    val s_awready = Output(Vec(masters, Bool()))
    val s_wready = Output(Vec(masters, Bool()))
    val s_bid = Output(Vec(masters, UInt(idWidth.W)))
    val s_bresp = Output(Vec(masters, UInt(2.W)))
    val s_bvalid = Output(Vec(masters, Bool()))
    val s_arready = Output(Vec(masters, Bool()))
    val s_rid = Output(Vec(masters, UInt(idWidth.W)))
    val s_rdata = Output(Vec(masters, UInt(32.W)))
    val s_rresp = Output(Vec(masters, UInt(2.W)))
    val s_rlast = Output(Vec(masters, Bool()))
    val s_rvalid = Output(Vec(masters, Bool()))
    val m_awid = Output(Vec(targets, UInt(idWidth.W)))
    val m_awaddr = Output(Vec(targets, UInt(32.W)))
    val m_awlen = Output(Vec(targets, UInt(8.W)))
    val m_awsize = Output(Vec(targets, UInt(3.W)))
    val m_awburst = Output(Vec(targets, UInt(2.W)))
    val m_awlock = Output(Vec(targets, Bool()))
    val m_awcache = Output(Vec(targets, UInt(4.W)))
    val m_awprot = Output(Vec(targets, UInt(3.W)))
    val m_awqos = Output(Vec(targets, UInt(4.W)))
    val m_awregion = Output(Vec(targets, UInt(4.W)))
    val m_awvalid = Output(Vec(targets, Bool()))
    val m_wdata = Output(Vec(targets, UInt(32.W)))
    val m_wstrb = Output(Vec(targets, UInt(4.W)))
    val m_wlast = Output(Vec(targets, Bool()))
    val m_wvalid = Output(Vec(targets, Bool()))
    val m_bready = Output(Vec(targets, Bool()))
    val m_arid = Output(Vec(targets, UInt(idWidth.W)))
    val m_araddr = Output(Vec(targets, UInt(32.W)))
    val m_arlen = Output(Vec(targets, UInt(8.W)))
    val m_arsize = Output(Vec(targets, UInt(3.W)))
    val m_arburst = Output(Vec(targets, UInt(2.W)))
    val m_arlock = Output(Vec(targets, Bool()))
    val m_arcache = Output(Vec(targets, UInt(4.W)))
    val m_arprot = Output(Vec(targets, UInt(3.W)))
    val m_arqos = Output(Vec(targets, UInt(4.W)))
    val m_arregion = Output(Vec(targets, UInt(4.W)))
    val m_arvalid = Output(Vec(targets, Bool()))
    val m_rready = Output(Vec(targets, Bool()))
  })

  val masterWidth = math.max(1, log2Ceil(masters))
  val targetWidth = math.max(1, log2Ceil(targets))
  val busReset = reset.asBool || !io.aresetn
  val enabled = !busReset

  io.s_awready := 0.U.asTypeOf(io.s_awready)
  io.s_wready := 0.U.asTypeOf(io.s_wready)
  io.s_bid := 0.U.asTypeOf(io.s_bid)
  io.s_bresp := 0.U.asTypeOf(io.s_bresp)
  io.s_bvalid := 0.U.asTypeOf(io.s_bvalid)
  io.s_arready := 0.U.asTypeOf(io.s_arready)
  io.s_rid := 0.U.asTypeOf(io.s_rid)
  io.s_rdata := 0.U.asTypeOf(io.s_rdata)
  io.s_rresp := 0.U.asTypeOf(io.s_rresp)
  io.s_rlast := 0.U.asTypeOf(io.s_rlast)
  io.s_rvalid := 0.U.asTypeOf(io.s_rvalid)
  io.m_awid := 0.U.asTypeOf(io.m_awid)
  io.m_awaddr := 0.U.asTypeOf(io.m_awaddr)
  io.m_awlen := 0.U.asTypeOf(io.m_awlen)
  io.m_awsize := 0.U.asTypeOf(io.m_awsize)
  io.m_awburst := 0.U.asTypeOf(io.m_awburst)
  io.m_awlock := 0.U.asTypeOf(io.m_awlock)
  io.m_awcache := 0.U.asTypeOf(io.m_awcache)
  io.m_awprot := 0.U.asTypeOf(io.m_awprot)
  io.m_awqos := 0.U.asTypeOf(io.m_awqos)
  io.m_awregion := 0.U.asTypeOf(io.m_awregion)
  io.m_awvalid := 0.U.asTypeOf(io.m_awvalid)
  io.m_wdata := 0.U.asTypeOf(io.m_wdata)
  io.m_wstrb := 0.U.asTypeOf(io.m_wstrb)
  io.m_wlast := 0.U.asTypeOf(io.m_wlast)
  io.m_wvalid := 0.U.asTypeOf(io.m_wvalid)
  io.m_bready := 0.U.asTypeOf(io.m_bready)
  io.m_arid := 0.U.asTypeOf(io.m_arid)
  io.m_araddr := 0.U.asTypeOf(io.m_araddr)
  io.m_arlen := 0.U.asTypeOf(io.m_arlen)
  io.m_arsize := 0.U.asTypeOf(io.m_arsize)
  io.m_arburst := 0.U.asTypeOf(io.m_arburst)
  io.m_arlock := 0.U.asTypeOf(io.m_arlock)
  io.m_arcache := 0.U.asTypeOf(io.m_arcache)
  io.m_arprot := 0.U.asTypeOf(io.m_arprot)
  io.m_arqos := 0.U.asTypeOf(io.m_arqos)
  io.m_arregion := 0.U.asTypeOf(io.m_arregion)
  io.m_arvalid := 0.U.asTypeOf(io.m_arvalid)
  io.m_rready := 0.U.asTypeOf(io.m_rready)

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
        (span & window(31, 0)) === 0.U && window >= 1.U
    }
    val selection = if (targets == 1) 0.U else PriorityEncoder(matches.asUInt)
    (matches.asUInt.orR && PopCount(overlaps) === 1.U, selection)
  }

  withReset(busReset) {
    // Check the complete burst window before sending an AXI address downstream.
    def burstRoute(address: UInt, length: UInt, size: UInt, burst: UInt, locked: Bool): (Bool, UInt) = {
      val bytes = 1.U << size
      val beats = length +& 1.U
      val span = beats << size
      val wrapMask = (span - 1.U).pad(32)
      val wrapBase = address & ~wrapMask
      val alignedAddress = address & ~(bytes - 1.U).pad(32)
      val start = Mux(burst === 2.U, wrapBase, address)
      val extent = Mux(burst === 0.U, bytes, span)
      val stop = Mux(burst === 2.U, wrapBase, alignedAddress) +& extent - 1.U
      val wrapLength = length === 1.U || length === 3.U || length === 7.U || length === 15.U
      val aligned = (address & (bytes - 1.U)) === 0.U
      val valid = !locked && size <= 2.U && burst =/= 3.U &&
        (burst =/= 0.U || length <= 15.U) && (burst =/= 2.U || wrapLength && aligned) &&
        stop <= "hffffffff".U && (stop >> 12) === (address >> 12)
      val (hit, target) = decode(start, stop(31, 0))
      (valid && hit, target)
    }

    // The write direction retains its own arbitration and burst state.
    locally {
      val idle :: sendAddress :: forward :: reject :: localResponse :: Nil = Enum(5)
      val state = RegInit(idle)
      val priority = RegInit(0.U(masterWidth.W))
      val owner = Reg(UInt(masterWidth.W))
      val target = Reg(UInt(targetWidth.W))
      val left = Reg(UInt(8.W))
      val saved_awaddr = Reg(chiselTypeOf(io.s_awaddr(0)))
      val saved_awlen = Reg(chiselTypeOf(io.s_awlen(0)))
      val saved_awsize = Reg(chiselTypeOf(io.s_awsize(0)))
      val saved_awburst = Reg(chiselTypeOf(io.s_awburst(0)))
      val saved_awid = Reg(chiselTypeOf(io.s_awid(0)))
      val saved_awlock = Reg(chiselTypeOf(io.s_awlock(0)))
      val saved_awcache = Reg(chiselTypeOf(io.s_awcache(0)))
      val saved_awprot = Reg(chiselTypeOf(io.s_awprot(0)))
      val saved_awqos = Reg(chiselTypeOf(io.s_awqos(0)))
      val saved_awregion = Reg(chiselTypeOf(io.s_awregion(0)))
      val (valid, winner) = choose(io.s_awvalid, priority)
      val (mapped, selection) = burstRoute(io.s_awaddr(winner), io.s_awlen(winner),
        io.s_awsize(winner), io.s_awburst(winner), io.s_awlock(winner))

      when(enabled) {
        switch(state) {
          is(idle) {
            when(valid) {
              io.s_awready(winner) := true.B
              owner := winner
              target := selection
              priority := after(winner)
              left := io.s_awlen(winner)
              saved_awaddr := io.s_awaddr(winner)
              saved_awlen := io.s_awlen(winner)
              saved_awsize := io.s_awsize(winner)
              saved_awburst := io.s_awburst(winner)
              saved_awid := io.s_awid(winner)
              saved_awlock := io.s_awlock(winner)
              saved_awcache := io.s_awcache(winner)
              saved_awprot := io.s_awprot(winner)
              saved_awqos := io.s_awqos(winner)
              saved_awregion := io.s_awregion(winner)
              state := Mux(mapped, sendAddress, reject)
            }
          }
          is(sendAddress) {
            io.m_awvalid(target) := true.B
            io.m_awaddr(target) := saved_awaddr
            io.m_awlen(target) := saved_awlen
            io.m_awsize(target) := saved_awsize
            io.m_awburst(target) := saved_awburst
            io.m_awid(target) := saved_awid
            io.m_awlock(target) := saved_awlock
            io.m_awcache(target) := saved_awcache
            io.m_awprot(target) := saved_awprot
            io.m_awqos(target) := saved_awqos
            io.m_awregion(target) := saved_awregion
            when(io.m_awready(target)) { state := forward }
          }
          is(forward) {
            io.m_wvalid(target) := io.s_wvalid(owner)
            io.m_wdata(target) := io.s_wdata(owner)
            io.m_wstrb(target) := io.s_wstrb(owner)
            io.m_wlast(target) := io.s_wlast(owner)
            io.s_wready(owner) := io.m_wready(target)
            io.s_bvalid(owner) := io.m_bvalid(target)
            io.s_bid(owner) := io.m_bid(target)
            io.s_bresp(owner) := io.m_bresp(target)
            io.m_bready(target) := io.s_bready(owner)
            when(io.m_bvalid(target) && io.s_bready(owner)) { state := idle }
          }
          is(reject) {
            io.s_wready(owner) := true.B
            when(io.s_wvalid(owner)) {
              left := left - 1.U
              when(left === 0.U) { state := localResponse }
            }
          }
          is(localResponse) {
            io.s_bvalid(owner) := true.B
            io.s_bid(owner) := saved_awid
            io.s_bresp(owner) := 3.U
            when(io.s_bready(owner)) { state := idle }
          }
        }
      }
    }


    // The read direction retains its own arbitration and burst state.
    locally {
      val idle :: sendAddress :: forward :: reject :: localResponse :: Nil = Enum(5)
      val state = RegInit(idle)
      val priority = RegInit(0.U(masterWidth.W))
      val owner = Reg(UInt(masterWidth.W))
      val target = Reg(UInt(targetWidth.W))
      val left = Reg(UInt(8.W))
      val saved_araddr = Reg(chiselTypeOf(io.s_araddr(0)))
      val saved_arlen = Reg(chiselTypeOf(io.s_arlen(0)))
      val saved_arsize = Reg(chiselTypeOf(io.s_arsize(0)))
      val saved_arburst = Reg(chiselTypeOf(io.s_arburst(0)))
      val saved_arid = Reg(chiselTypeOf(io.s_arid(0)))
      val saved_arlock = Reg(chiselTypeOf(io.s_arlock(0)))
      val saved_arcache = Reg(chiselTypeOf(io.s_arcache(0)))
      val saved_arprot = Reg(chiselTypeOf(io.s_arprot(0)))
      val saved_arqos = Reg(chiselTypeOf(io.s_arqos(0)))
      val saved_arregion = Reg(chiselTypeOf(io.s_arregion(0)))
      val (valid, winner) = choose(io.s_arvalid, priority)
      val (mapped, selection) = burstRoute(io.s_araddr(winner), io.s_arlen(winner),
        io.s_arsize(winner), io.s_arburst(winner), io.s_arlock(winner))

      when(enabled) {
        switch(state) {
          is(idle) {
            when(valid) {
              io.s_arready(winner) := true.B
              owner := winner
              target := selection
              priority := after(winner)
              left := io.s_arlen(winner)
              saved_araddr := io.s_araddr(winner)
              saved_arlen := io.s_arlen(winner)
              saved_arsize := io.s_arsize(winner)
              saved_arburst := io.s_arburst(winner)
              saved_arid := io.s_arid(winner)
              saved_arlock := io.s_arlock(winner)
              saved_arcache := io.s_arcache(winner)
              saved_arprot := io.s_arprot(winner)
              saved_arqos := io.s_arqos(winner)
              saved_arregion := io.s_arregion(winner)
              state := Mux(mapped, sendAddress, reject)
            }
          }
          is(sendAddress) {
            io.m_arvalid(target) := true.B
            io.m_araddr(target) := saved_araddr
            io.m_arlen(target) := saved_arlen
            io.m_arsize(target) := saved_arsize
            io.m_arburst(target) := saved_arburst
            io.m_arid(target) := saved_arid
            io.m_arlock(target) := saved_arlock
            io.m_arcache(target) := saved_arcache
            io.m_arprot(target) := saved_arprot
            io.m_arqos(target) := saved_arqos
            io.m_arregion(target) := saved_arregion
            when(io.m_arready(target)) { state := forward }
          }
          is(forward) {

            io.s_rvalid(owner) := io.m_rvalid(target)
            io.s_rid(owner) := io.m_rid(target)
            io.s_rresp(owner) := io.m_rresp(target)
            io.s_rlast(owner) := io.m_rlast(target)
            io.s_rdata(owner) := io.m_rdata(target)
            io.m_rready(target) := io.s_rready(owner)
            when(io.m_rvalid(target) && io.s_rready(owner) && io.m_rlast(target)) { state := idle }
          }
          is(reject) {
            io.s_rvalid(owner) := true.B
            io.s_rid(owner) := saved_arid
            io.s_rresp(owner) := 3.U
            io.s_rlast(owner) := left === 0.U
            when(io.s_rready(owner)) {
              left := left - 1.U
              when(left === 0.U) { state := idle }
            }
          }
          is(localResponse) {
            io.s_rvalid(owner) := true.B
            io.s_rid(owner) := saved_arid
            io.s_rresp(owner) := 3.U
            when(io.s_rready(owner)) { state := idle }
          }
        }
      }
    }
  }
}
