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

package wb;

/** Clocked WB interconnect with round-robin arbitration and programmable windows. */
public final class peripheral_design {
  private static final long ADDRESS_MASK = 0xffff_ffffL;
  private enum State { IDLE, SETUP, ACCESS, RESPONSE, ERROR_FIRST, ERROR_LAST }
  private final int masters, targets;
  private int priority;
  private State state = State.IDLE;
  private int owner, target;
  private final boolean wordAddressed;

  public peripheral_design() {
    this(2, 2, false);
  }

  public peripheral_design(int masters, int targets, boolean wordAddressed) {
    if (masters < 1 || targets < 1) {
      throw new IllegalArgumentException("Expected at least one initiator and target");
    }
    this.masters = masters;
    this.targets = targets;
    this.wordAddressed = wordAddressed;
  }

  public static final class Inputs {
    public final long[] s_cyc_i;
    public final long[] s_stb_i;
    public final long[] s_we_i;
    public final long[] s_adr_i;
    public final long[] s_dat_i;
    public final long[] s_sel_i;
    public boolean rst_i;
    public final long[] m_dat_o;
    public final long[] m_ack_o;
    public final long[] m_err_o;
    public final long[] target_base;
    public final long[] target_mask;
    public final long[] target_enable;

    public Inputs(int masters, int targets) {
      s_cyc_i = new long[masters];
      s_stb_i = new long[masters];
      s_we_i = new long[masters];
      s_adr_i = new long[masters];
      s_dat_i = new long[masters];
      s_sel_i = new long[masters];
      m_dat_o = new long[targets];
      m_ack_o = new long[targets];
      m_err_o = new long[targets];
      target_base = new long[targets];
      target_mask = new long[targets];
      target_enable = new long[targets];
    }
  }

  public static final class Outputs {
    public final long[] s_dat_o;
    public final long[] s_ack_o;
    public final long[] s_err_o;
    public final long[] m_adr_i;
    public final long[] m_dat_i;
    public final long[] m_sel_i;
    public final long[] m_we_i;
    public final long[] m_cyc_i;
    public final long[] m_stb_i;

    public Outputs(int masters, int targets) {
      s_dat_o = new long[masters];
      s_ack_o = new long[masters];
      s_err_o = new long[masters];
      m_adr_i = new long[targets];
      m_dat_i = new long[targets];
      m_sel_i = new long[targets];
      m_we_i = new long[targets];
      m_cyc_i = new long[targets];
      m_stb_i = new long[targets];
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
    if (in.rst_i) {
      priority = 0;
      state = State.IDLE;
      return out;
    }

    if (state == State.IDLE) {
      long[] requests = new long[masters];
      for (int i = 0; i < masters; i++) {
        requests[i] = in.s_cyc_i[i] & in.s_stb_i[i];
      }
      owner = choose(requests);
      if (owner < 0) {
        return out;
      }
      long address = in.s_adr_i[owner] * (wordAddressed ? 4 : 1);
      target = decode(in, address, address);
      if (target < 0) {
        out.s_err_o[owner] = 1;
        return out;
      }
      state = State.ACCESS;
    }
    if (in.s_cyc_i[owner] == 0) {
      state = State.IDLE;
      return out;
    }
        out.m_adr_i[target] = in.s_adr_i[owner];
        out.m_dat_i[target] = in.s_dat_i[owner];
        out.m_sel_i[target] = in.s_sel_i[owner];
        out.m_we_i[target] = in.s_we_i[owner];
        out.m_cyc_i[target] = in.s_cyc_i[owner];
        out.m_stb_i[target] = in.s_stb_i[owner];
    if (in.s_stb_i[owner] != 0) {
        out.s_ack_o[owner] = in.m_ack_o[target];
        out.s_err_o[owner] = in.m_err_o[target];
        out.s_dat_o[owner] = in.m_dat_o[target];
      if (out.s_ack_o[owner] != 0 || out.s_err_o[owner] != 0) {
        state = State.IDLE;
      }
    }
    return out;
  }
}
