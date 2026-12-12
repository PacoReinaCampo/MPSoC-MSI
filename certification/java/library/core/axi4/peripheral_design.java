// Copyright (c) 2020-2024 by the author(s)
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
// THE SOFTWARE.
// Author(s):
// Paco Reina Campo <pacoreinacampo@queenfield.tech>

package axi4;

/** Clocked AXI4 interconnect with round-robin arbitration and programmable windows. */
public final class peripheral_design {
  private static final long ADDRESS_MASK = 0xffff_ffffL;
  private enum State { IDLE, SETUP, ACCESS, RESPONSE, ERROR_FIRST, ERROR_LAST }
  private final int masters, targets;
  private int priority;
  private State state = State.IDLE;
  private int owner, target;
  private final long[][] saved;
  private boolean reading;
  private int left;
  private final int idWidth;

  public peripheral_design() {
    this(2, 2, 4);
  }

  public peripheral_design(int masters, int targets, int idWidth) {
    if (masters < 1 || targets < 1) {
      throw new IllegalArgumentException("Expected at least one initiator and target");
    }
    this.masters = masters;
    this.targets = targets;
    if (idWidth < 1 || idWidth > 16) { throw new IllegalArgumentException("Invalid ID width"); }
    this.idWidth = idWidth;
    saved = new long[masters][];
  }

  public static final class Inputs {
    public final long[] s_awvalid;
    public final long[] s_awaddr;
    public final long[] s_awlen;
    public final long[] s_awsize;
    public final long[] s_awburst;
    public final long[] s_awid;
    public final long[] s_awlock;
    public final long[] s_wvalid;
    public final long[] s_wdata;
    public final long[] s_wstrb;
    public final long[] s_wlast;
    public final long[] s_bready;
    public final long[] s_arvalid;
    public final long[] s_araddr;
    public final long[] s_arlen;
    public final long[] s_arsize;
    public final long[] s_arburst;
    public final long[] s_arid;
    public final long[] s_arlock;
    public final long[] s_rready;
    public boolean aresetn = true;
    public final long[] s_awcache;
    public final long[] s_awprot;
    public final long[] s_awqos;
    public final long[] s_awregion;
    public final long[] s_arcache;
    public final long[] s_arprot;
    public final long[] s_arqos;
    public final long[] s_arregion;
    public final long[] m_awready;
    public final long[] m_wready;
    public final long[] m_bid;
    public final long[] m_bresp;
    public final long[] m_bvalid;
    public final long[] m_arready;
    public final long[] m_rid;
    public final long[] m_rdata;
    public final long[] m_rresp;
    public final long[] m_rlast;
    public final long[] m_rvalid;
    public final long[] target_base;
    public final long[] target_mask;
    public final long[] target_enable;

    public Inputs(int masters, int targets) {
      s_awvalid = new long[masters];
      s_awaddr = new long[masters];
      s_awlen = new long[masters];
      s_awsize = new long[masters];
      s_awburst = new long[masters];
      s_awid = new long[masters];
      s_awlock = new long[masters];
      s_wvalid = new long[masters];
      s_wdata = new long[masters];
      s_wstrb = new long[masters];
      s_wlast = new long[masters];
      s_bready = new long[masters];
      s_arvalid = new long[masters];
      s_araddr = new long[masters];
      s_arlen = new long[masters];
      s_arsize = new long[masters];
      s_arburst = new long[masters];
      s_arid = new long[masters];
      s_arlock = new long[masters];
      s_rready = new long[masters];
      s_awcache = new long[masters];
      s_awprot = new long[masters];
      s_awqos = new long[masters];
      s_awregion = new long[masters];
      s_arcache = new long[masters];
      s_arprot = new long[masters];
      s_arqos = new long[masters];
      s_arregion = new long[masters];
      m_awready = new long[targets];
      m_wready = new long[targets];
      m_bid = new long[targets];
      m_bresp = new long[targets];
      m_bvalid = new long[targets];
      m_arready = new long[targets];
      m_rid = new long[targets];
      m_rdata = new long[targets];
      m_rresp = new long[targets];
      m_rlast = new long[targets];
      m_rvalid = new long[targets];
      target_base = new long[targets];
      target_mask = new long[targets];
      target_enable = new long[targets];
    }
  }

  public static final class Outputs {
    public final long[] s_awready;
    public final long[] s_wready;
    public final long[] s_bid;
    public final long[] s_bresp;
    public final long[] s_bvalid;
    public final long[] s_arready;
    public final long[] s_rid;
    public final long[] s_rdata;
    public final long[] s_rresp;
    public final long[] s_rlast;
    public final long[] s_rvalid;
    public final long[] m_awid;
    public final long[] m_awaddr;
    public final long[] m_awlen;
    public final long[] m_awsize;
    public final long[] m_awburst;
    public final long[] m_awlock;
    public final long[] m_awcache;
    public final long[] m_awprot;
    public final long[] m_awqos;
    public final long[] m_awregion;
    public final long[] m_awvalid;
    public final long[] m_wdata;
    public final long[] m_wstrb;
    public final long[] m_wlast;
    public final long[] m_wvalid;
    public final long[] m_bready;
    public final long[] m_arid;
    public final long[] m_araddr;
    public final long[] m_arlen;
    public final long[] m_arsize;
    public final long[] m_arburst;
    public final long[] m_arlock;
    public final long[] m_arcache;
    public final long[] m_arprot;
    public final long[] m_arqos;
    public final long[] m_arregion;
    public final long[] m_arvalid;
    public final long[] m_rready;

    public Outputs(int masters, int targets) {
      s_awready = new long[masters];
      s_wready = new long[masters];
      s_bid = new long[masters];
      s_bresp = new long[masters];
      s_bvalid = new long[masters];
      s_arready = new long[masters];
      s_rid = new long[masters];
      s_rdata = new long[masters];
      s_rresp = new long[masters];
      s_rlast = new long[masters];
      s_rvalid = new long[masters];
      m_awid = new long[targets];
      m_awaddr = new long[targets];
      m_awlen = new long[targets];
      m_awsize = new long[targets];
      m_awburst = new long[targets];
      m_awlock = new long[targets];
      m_awcache = new long[targets];
      m_awprot = new long[targets];
      m_awqos = new long[targets];
      m_awregion = new long[targets];
      m_awvalid = new long[targets];
      m_wdata = new long[targets];
      m_wstrb = new long[targets];
      m_wlast = new long[targets];
      m_wvalid = new long[targets];
      m_bready = new long[targets];
      m_arid = new long[targets];
      m_araddr = new long[targets];
      m_arlen = new long[targets];
      m_arsize = new long[targets];
      m_arburst = new long[targets];
      m_arlock = new long[targets];
      m_arcache = new long[targets];
      m_arprot = new long[targets];
      m_arqos = new long[targets];
      m_arregion = new long[targets];
      m_arvalid = new long[targets];
      m_rready = new long[targets];
    }
  }

  private int choose(long[] requests) {
    for (int step = 0; step < masters; step++) {
      int index = (priority + step) % masters;
      if (requests[index] != 0) {
        priority = (index + 1) % masters;
        return index;
      }
    }
    return -1;
  }

  // Reject partial and overlapping matches, including malformed address masks.
  private int decode(Inputs input, long first, long last) {
    if (first < 0 || last < first || last > ADDRESS_MASK) {
      return -1;
    }
    int selected = -1;
    for (int i = 0; i < targets; i++) {
      if (input.target_enable[i] == 0) {
        continue;
      }
      long mask = input.target_mask[i] & ADDRESS_MASK;
      long span = ADDRESS_MASK ^ mask;
      long low = input.target_base[i] & mask;
      long high = low | span;
      if (first <= high && last >= low) {
        if (selected >= 0 || (span & (span + 1)) != 0 || span + 1 < 1 ||
            first < low || last > high) {
          return -1;
        }
        selected = i;
      }
    }
    return selected;
  }


  private int burstTarget(Inputs input, long[] address) {
    long start = address[0];
    long count = address[1] + 1;
    long size = address[2];
    long burst = address[3];
    if (start < 0 || start > ADDRESS_MASK || count < 1 || count > 256 || size < 0 || size > 2 ||
        burst < 0 || burst > 2 || address[5] != 0 || (burst == 0 && count > 16) ||
        address[4] < 0 || address[4] >= (1 << idWidth)) {
      return -1;
    }
    long bytes = 1L << size;
    long aligned = start & -bytes;
    long span = bytes * count;
    long end = aligned + (burst == 0 ? bytes : span) - 1;
    if (burst == 2) {
      if (start != aligned || (count != 2 && count != 4 && count != 8 && count != 16)) {
        return -1;
      }
      start = aligned & -span;
      end = start + span - 1;
    }
    return start >>> 12 == end >>> 12 ? decode(input, start, end) : -1;
  }
  /** Return the sampled bus outputs and advance routing state by one edge. */
  public Outputs tick(Inputs in) {
    Outputs out = new Outputs(masters, targets);
    if (!in.aresetn) {
      priority = 0;
      state = State.IDLE;
      return out;
    }

    switch (state) {
      case IDLE:
        // Arbitrate across initiators. Within the chosen port give AW priority.
        long[] requests = new long[masters];
        for (int i = 0; i < masters; i++) {
          requests[i] = in.s_awvalid[i] | in.s_arvalid[i];
        }
        owner = choose(requests);
        if (owner >= 0) {
          reading = in.s_awvalid[owner] == 0;
          if (reading) {
            out.s_arready[owner] = 1;
            saved[0] = new long[] { in.s_araddr[owner], in.s_arlen[owner], in.s_arsize[owner], in.s_arburst[owner], in.s_arid[owner], in.s_arlock[owner], in.s_arcache[owner], in.s_arprot[owner], in.s_arqos[owner], in.s_arregion[owner] };
          } else {
            out.s_awready[owner] = 1;
            saved[0] = new long[] { in.s_awaddr[owner], in.s_awlen[owner], in.s_awsize[owner], in.s_awburst[owner], in.s_awid[owner], in.s_awlock[owner], in.s_awcache[owner], in.s_awprot[owner], in.s_awqos[owner], in.s_awregion[owner] };
          }
          left = (int) saved[0][1] + 1;
          target = burstTarget(in, saved[0]);
          state = target >= 0 ? State.SETUP : reading ? State.ERROR_LAST : State.ERROR_FIRST;
        }
        break;
      case SETUP:
        if (reading) {
          out.m_arvalid[target] = 1;
          out.m_araddr[target] = saved[0][0];
          out.m_arlen[target] = saved[0][1];
          out.m_arsize[target] = saved[0][2];
          out.m_arburst[target] = saved[0][3];
          out.m_arid[target] = saved[0][4];
          out.m_arlock[target] = saved[0][5];
          out.m_arcache[target] = saved[0][6];
          out.m_arprot[target] = saved[0][7];
          out.m_arqos[target] = saved[0][8];
          out.m_arregion[target] = saved[0][9];
          if (in.m_arready[target] != 0) { state = State.RESPONSE; }
        } else {
          out.m_awvalid[target] = 1;
          out.m_awaddr[target] = saved[0][0];
          out.m_awlen[target] = saved[0][1];
          out.m_awsize[target] = saved[0][2];
          out.m_awburst[target] = saved[0][3];
          out.m_awid[target] = saved[0][4];
          out.m_awlock[target] = saved[0][5];
          out.m_awcache[target] = saved[0][6];
          out.m_awprot[target] = saved[0][7];
          out.m_awqos[target] = saved[0][8];
          out.m_awregion[target] = saved[0][9];
          if (in.m_awready[target] != 0) { state = State.ACCESS; }
        }
        break;
      case ACCESS:
        out.m_wvalid[target] = in.s_wvalid[owner];
        out.m_wlast[target] = in.s_wlast[owner];
        out.m_wdata[target] = in.s_wdata[owner];
        out.m_wstrb[target] = in.s_wstrb[owner];
        out.s_wready[owner] = in.m_wready[target];
        if (in.s_wvalid[owner] != 0 && in.m_wready[target] != 0 && in.s_wlast[owner] != 0) {
          state = State.RESPONSE;
        }
        break;
      case RESPONSE:
        if (reading) {
        out.m_rready[target] = in.s_rready[owner];
        out.s_rvalid[owner] = in.m_rvalid[target];
        out.s_rlast[owner] = in.m_rlast[target];
        out.s_rid[owner] = in.m_rid[target];
        out.s_rdata[owner] = in.m_rdata[target];
        out.s_rresp[owner] = in.m_rresp[target];
          if (in.m_rvalid[target] != 0 && in.m_rlast[target] != 0 && in.s_rready[owner] != 0) {
            state = State.IDLE;
          }
        } else {
        out.m_bready[target] = in.s_bready[owner];
        out.s_bvalid[owner] = in.m_bvalid[target];
        out.s_bid[owner] = in.m_bid[target];
        out.s_bresp[owner] = in.m_bresp[target];
          if (in.m_bvalid[target] != 0 && in.s_bready[owner] != 0) {
            state = State.IDLE;
          }
        }
        break;
      case ERROR_FIRST:
        out.s_wready[owner] = 1;
        if (in.s_wvalid[owner] != 0 && --left <= 0) {
          state = State.ERROR_LAST;
        }
        break;
      case ERROR_LAST:
        if (reading) {
          out.s_rvalid[owner] = 1;
          out.s_rid[owner] = saved[0][4];
          out.s_rresp[owner] = 3;
          out.s_rlast[owner] = left == 1 ? 1 : 0;
          if (in.s_rready[owner] != 0 && --left <= 0) {
            state = State.IDLE;
          }
        } else {
          out.s_bvalid[owner] = 1;
          out.s_bresp[owner] = 3;
          out.s_bid[owner] = saved[0][4];
          if (in.s_bready[owner] != 0) {
            state = State.IDLE;
          }
        }
        break;
      default: throw new AssertionError(state);
    }
    return out;
  }
}
