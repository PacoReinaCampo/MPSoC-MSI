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

package apb4;

/** Clocked APB4 interconnect with round-robin arbitration and programmable windows. */
public final class peripheral_design {
  private static final long ADDRESS_MASK = 0xffff_ffffL;
  private enum State { IDLE, SETUP, ACCESS, RESPONSE, ERROR_FIRST, ERROR_LAST }
  private final int masters, targets;
  private int priority;
  private State state = State.IDLE;
  private int owner, target;

  public peripheral_design() {
    this(2, 2);
  }

  public peripheral_design(int masters, int targets) {
    if (masters < 1 || targets < 1) {
      throw new IllegalArgumentException("Expected at least one initiator and target");
    }
    this.masters = masters;
    this.targets = targets;
  }

  public static final class Inputs {
    public final long[] s_psel;
    public final long[] s_penable;
    public final long[] s_paddr;
    public final long[] s_pwrite;
    public final long[] s_pwdata;
    public final long[] s_pstrb;
    public final long[] s_pprot;
    public boolean presetn = true;
    public final long[] m_prdata;
    public final long[] m_pready;
    public final long[] m_pslverr;
    public final long[] target_base;
    public final long[] target_mask;
    public final long[] target_enable;

    public Inputs(int masters, int targets) {
      s_psel = new long[masters];
      s_penable = new long[masters];
      s_paddr = new long[masters];
      s_pwrite = new long[masters];
      s_pwdata = new long[masters];
      s_pstrb = new long[masters];
      s_pprot = new long[masters];
      m_prdata = new long[targets];
      m_pready = new long[targets];
      m_pslverr = new long[targets];
      target_base = new long[targets];
      target_mask = new long[targets];
      target_enable = new long[targets];
    }
  }

  public static final class Outputs {
    public final long[] s_prdata;
    public final long[] s_pready;
    public final long[] s_pslverr;
    public final long[] m_psel;
    public final long[] m_penable;
    public final long[] m_paddr;
    public final long[] m_pwrite;
    public final long[] m_pprot;
    public final long[] m_pwdata;
    public final long[] m_pstrb;

    public Outputs(int masters, int targets) {
      s_prdata = new long[masters];
      s_pready = new long[masters];
      s_pslverr = new long[masters];
      m_psel = new long[targets];
      m_penable = new long[targets];
      m_paddr = new long[targets];
      m_pwrite = new long[targets];
      m_pprot = new long[targets];
      m_pwdata = new long[targets];
      m_pstrb = new long[targets];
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
    if (!in.presetn) {
      priority = 0;
      state = State.IDLE;
      return out;
    }

    switch (state) {
      case IDLE:
        owner = choose(in.s_psel);
        if (owner >= 0) {
          target = decode(in, in.s_paddr[owner], in.s_paddr[owner]);
          state = State.SETUP;
        }
        break;
      case SETUP:
      case ACCESS:
        if (state == State.ACCESS && in.s_psel[owner] == 0) {
          state = State.IDLE;
          break;
        }
        boolean setup = state == State.SETUP;
        if (!setup && in.s_penable[owner] == 0) {
          break;
        }
        if (target >= 0) {
          out.m_psel[target] = 1;
          out.m_penable[target] = setup ? 0 : 1;
        out.m_paddr[target] = in.s_paddr[owner];
        out.m_pwrite[target] = in.s_pwrite[owner];
        out.m_pprot[target] = in.s_pprot[owner];
        out.m_pwdata[target] = in.s_pwdata[owner];
        out.m_pstrb[target] = in.s_pstrb[owner];
          if (!setup) {
        out.s_pready[owner] = in.m_pready[target];
        out.s_pslverr[owner] = in.m_pslverr[target];
        out.s_prdata[owner] = in.m_prdata[target];
            if (out.s_pready[owner] != 0) {
              state = State.IDLE;
            }
          }
        } else if (!setup) {
          out.s_pready[owner] = out.s_pslverr[owner] = 1;
          state = State.IDLE;
        }
        if (setup) {
          state = State.ACCESS;
        }
        break;
      default: throw new AssertionError(state);
    }
    return out;
  }
}
