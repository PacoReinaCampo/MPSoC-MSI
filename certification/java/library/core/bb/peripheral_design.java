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

package bb;

/** Clocked BB interconnect with round-robin arbitration and programmable windows. */
public final class peripheral_design {
  private static final long ADDRESS_MASK = 0x3fffL;
  private enum State { IDLE, SETUP, ACCESS, RESPONSE, ERROR_FIRST, ERROR_LAST }
  private final int masters, targets;
  private int priority;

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
    public final long[] s_per_en;
    public final long[] s_per_addr;
    public final long[] s_per_din;
    public final long[] s_per_we;
    public boolean puc_rst;
    public final long[] m_per_dout;
    public final long[] target_base;
    public final long[] target_mask;
    public final long[] target_enable;

    public Inputs(int masters, int targets) {
      s_per_en = new long[masters];
      s_per_addr = new long[masters];
      s_per_din = new long[masters];
      s_per_we = new long[masters];
      m_per_dout = new long[targets];
      target_base = new long[targets];
      target_mask = new long[targets];
      target_enable = new long[targets];
    }
  }

  public static final class Outputs {
    public final long[] s_per_dout;
    public final long[] m_per_addr;
    public final long[] m_per_en;
    public final long[] m_per_we;
    public final long[] m_per_din;
    public final long[] s_per_ready;
    public final long[] s_per_error;

    public Outputs(int masters, int targets) {
      s_per_dout = new long[masters];
      m_per_addr = new long[targets];
      m_per_en = new long[targets];
      m_per_we = new long[targets];
      m_per_din = new long[targets];
      s_per_ready = new long[masters];
      s_per_error = new long[masters];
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

  /** Return the sampled bus outputs and advance routing state by one edge. */
  public Outputs tick(Inputs in) {
    Outputs out = new Outputs(masters, targets);
    if (in.puc_rst) {
      priority = 0;
      return out;
    }

    int owner = choose(in.s_per_en);
    if (owner >= 0) {
      int target = decode(in, in.s_per_addr[owner], in.s_per_addr[owner]);
      out.s_per_ready[owner] = 1;
      if (target < 0) {
        out.s_per_error[owner] = 1;
      } else {
        out.m_per_en[target] = in.s_per_en[owner];
        out.m_per_addr[target] = in.s_per_addr[owner];
        out.m_per_we[target] = in.s_per_we[owner];
        out.m_per_din[target] = in.s_per_din[owner];
        out.s_per_dout[owner] = in.m_per_dout[target];
      }
    }
    return out;
  }
}
