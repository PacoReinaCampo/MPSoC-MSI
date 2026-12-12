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

package ahb4;

/** Clocked AHB4 interconnect with round-robin arbitration and programmable windows. */
public final class peripheral_design {
  private static final long ADDRESS_MASK = 0xffff_ffffL;
  private enum State { IDLE, SETUP, ACCESS, RESPONSE, ERROR_FIRST, ERROR_LAST }
  private final int masters, targets;
  private int priority;
  private State state = State.IDLE;
  private int owner, target;
  private final long[][] saved;
  private final long[] pending;

  public peripheral_design() {
    this(2, 2);
  }

  public peripheral_design(int masters, int targets) {
    if (masters < 1 || targets < 1) {
      throw new IllegalArgumentException("Expected at least one initiator and target");
    }
    this.masters = masters;
    this.targets = targets;
    saved = new long[masters][];
    pending = new long[masters];
  }

  public static final class Inputs {
    public final long[] s_hsel;
    public final long[] s_haddr;
    public final long[] s_htrans;
    public final long[] s_hwrite;
    public final long[] s_hsize;
    public final long[] s_hburst;
    public final long[] s_hprot;
    public final long[] s_hmastlock;
    public final long[] s_hwdata;
    public final long[] s_hready;
    public boolean hresetn = true;
    public final long[] m_hrdata;
    public final long[] m_hreadyout;
    public final long[] m_hresp;
    public final long[] target_base;
    public final long[] target_mask;
    public final long[] target_enable;

    public Inputs(int masters, int targets) {
      s_hsel = new long[masters];
      s_haddr = new long[masters];
      s_htrans = new long[masters];
      s_hwrite = new long[masters];
      s_hsize = new long[masters];
      s_hburst = new long[masters];
      s_hprot = new long[masters];
      s_hmastlock = new long[masters];
      s_hwdata = new long[masters];
      s_hready = new long[masters];
      m_hrdata = new long[targets];
      m_hreadyout = new long[targets];
      m_hresp = new long[targets];
      target_base = new long[targets];
      target_mask = new long[targets];
      target_enable = new long[targets];
    }
  }

  public static final class Outputs {
    public final long[] s_hrdata;
    public final long[] s_hreadyout;
    public final long[] s_hresp;
    public final long[] m_hsel;
    public final long[] m_haddr;
    public final long[] m_htrans;
    public final long[] m_hwrite;
    public final long[] m_hsize;
    public final long[] m_hburst;
    public final long[] m_hprot;
    public final long[] m_hmastlock;
    public final long[] m_hwdata;
    public final long[] m_hready;

    public Outputs(int masters, int targets) {
      s_hrdata = new long[masters];
      s_hreadyout = new long[masters];
      s_hresp = new long[masters];
      m_hsel = new long[targets];
      m_haddr = new long[targets];
      m_htrans = new long[targets];
      m_hwrite = new long[targets];
      m_hsize = new long[targets];
      m_hburst = new long[targets];
      m_hprot = new long[targets];
      m_hmastlock = new long[targets];
      m_hwdata = new long[targets];
      m_hready = new long[targets];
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
        if (selected >= 0 || (span & (span + 1)) != 0 || span + 1 < 4 ||
            first < low || last > high) {
          return -1;
        }
        selected = i;
      }
    }
    return selected;
  }

  /** Return the sampled bus outputs and advance routing state by one edge. */
  public Outputs tick(Inputs in) {
    Outputs out = new Outputs(masters, targets);
    if (!in.hresetn) {
      priority = 0;
      state = State.IDLE;
      java.util.Arrays.fill(pending, 0);
      return out;
    }

    int complete = -1;
    switch (state) {
      case IDLE:
        owner = choose(pending);
        if (owner >= 0) {
          long address = saved[owner][0];
          target = decode(in, address, address);
          boolean legal = saved[owner][1] == 2 && saved[owner][3] <= 2 &&
              saved[owner][4] == 0 && saved[owner][6] == 0;
          state = target >= 0 && legal ? State.SETUP : State.ERROR_FIRST;
        }
        break;
      case SETUP:
        out.m_hsel[target] = out.m_hready[target] = 1;
        out.m_haddr[target] = saved[owner][0];
        out.m_htrans[target] = saved[owner][1];
        out.m_hwrite[target] = saved[owner][2];
        out.m_hsize[target] = saved[owner][3];
        out.m_hburst[target] = saved[owner][4];
        out.m_hprot[target] = saved[owner][5];
        out.m_hmastlock[target] = saved[owner][6];
        state = State.ACCESS;
        break;
      case ACCESS:
        out.m_hwdata[target] = in.s_hwdata[owner];
        out.s_hrdata[owner] = in.m_hrdata[target];
        out.s_hresp[owner] = in.m_hresp[target];
        if (in.m_hreadyout[target] != 0) {
          complete = owner;
          if (in.s_hready[owner] != 0) {
            out.m_hready[target] = 1;
            state = State.IDLE;
          }
        }
        break;
      case ERROR_FIRST:
        out.s_hresp[owner] = 1;
        state = State.ERROR_LAST;
        break;
      case ERROR_LAST:
        out.s_hresp[owner] = 1;
        complete = owner;
        if (in.s_hready[owner] != 0) {
          state = State.IDLE;
        }
        break;
      default: throw new AssertionError(state);
    }
    for (int i = 0; i < masters; i++) {
      if (pending[i] == 0 || complete == i) {
        out.s_hreadyout[i] = 1;
        if (in.s_hready[i] != 0) {
          pending[i] = in.s_hsel[i] != 0 && (in.s_htrans[i] & 2) != 0 ? 1 : 0;
          if (pending[i] != 0) {
            saved[i] = new long[] { in.s_haddr[i], in.s_htrans[i], in.s_hwrite[i], in.s_hsize[i], in.s_hburst[i], in.s_hprot[i], in.s_hmastlock[i] };
          }
        }
      }
    }
    return out;
  }
}
