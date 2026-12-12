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

package tl;

/** Clocked TL interconnect with round-robin arbitration and programmable windows. */
public final class peripheral_design {
  private static final long ADDRESS_MASK = 0xffff_ffffL;
  private enum State { IDLE, SETUP, ACCESS, RESPONSE, ERROR_FIRST, ERROR_LAST }
  private final int masters, targets;
  private int priority;
  private State state = State.IDLE;
  private int owner, target;
  private final long[][] saved;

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
  }

  public static final class Inputs {
    public final long[] s_a_valid;
    public final long[] s_a_opcode;
    public final long[] s_a_param;
    public final long[] s_a_size;
    public final long[] s_a_source;
    public final long[] s_a_address;
    public final long[] s_a_mask;
    public final long[] s_a_data;
    public final long[] s_a_corrupt;
    public final long[] s_d_ready;
    public boolean rst;
    public final long[] m_a_ready;
    public final long[] m_d_valid;
    public final long[] m_d_opcode;
    public final long[] m_d_param;
    public final long[] m_d_size;
    public final long[] m_d_source;
    public final long[] m_d_sink;
    public final long[] m_d_denied;
    public final long[] m_d_data;
    public final long[] m_d_corrupt;
    public final long[] target_base;
    public final long[] target_mask;
    public final long[] target_enable;

    public Inputs(int masters, int targets) {
      s_a_valid = new long[masters];
      s_a_opcode = new long[masters];
      s_a_param = new long[masters];
      s_a_size = new long[masters];
      s_a_source = new long[masters];
      s_a_address = new long[masters];
      s_a_mask = new long[masters];
      s_a_data = new long[masters];
      s_a_corrupt = new long[masters];
      s_d_ready = new long[masters];
      m_a_ready = new long[targets];
      m_d_valid = new long[targets];
      m_d_opcode = new long[targets];
      m_d_param = new long[targets];
      m_d_size = new long[targets];
      m_d_source = new long[targets];
      m_d_sink = new long[targets];
      m_d_denied = new long[targets];
      m_d_data = new long[targets];
      m_d_corrupt = new long[targets];
      target_base = new long[targets];
      target_mask = new long[targets];
      target_enable = new long[targets];
    }
  }

  public static final class Outputs {
    public final long[] s_a_ready;
    public final long[] s_d_valid;
    public final long[] s_d_opcode;
    public final long[] s_d_param;
    public final long[] s_d_size;
    public final long[] s_d_source;
    public final long[] s_d_sink;
    public final long[] s_d_denied;
    public final long[] s_d_data;
    public final long[] s_d_corrupt;
    public final long[] m_a_valid;
    public final long[] m_a_opcode;
    public final long[] m_a_param;
    public final long[] m_a_size;
    public final long[] m_a_source;
    public final long[] m_a_address;
    public final long[] m_a_mask;
    public final long[] m_a_data;
    public final long[] m_a_corrupt;
    public final long[] m_d_ready;

    public Outputs(int masters, int targets) {
      s_a_ready = new long[masters];
      s_d_valid = new long[masters];
      s_d_opcode = new long[masters];
      s_d_param = new long[masters];
      s_d_size = new long[masters];
      s_d_source = new long[masters];
      s_d_sink = new long[masters];
      s_d_denied = new long[masters];
      s_d_data = new long[masters];
      s_d_corrupt = new long[masters];
      m_a_valid = new long[targets];
      m_a_opcode = new long[targets];
      m_a_param = new long[targets];
      m_a_size = new long[targets];
      m_a_source = new long[targets];
      m_a_address = new long[targets];
      m_a_mask = new long[targets];
      m_a_data = new long[targets];
      m_a_corrupt = new long[targets];
      m_d_ready = new long[targets];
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
    if (in.rst) {
      priority = 0;
      state = State.IDLE;
      return out;
    }

    switch (state) {
      case IDLE:
        owner = choose(in.s_a_valid);
        if (owner >= 0) {
          target = decode(in, in.s_a_address[owner], in.s_a_address[owner]);
          saved[0] = new long[] { in.s_a_opcode[owner], in.s_a_param[owner], in.s_a_size[owner], in.s_a_source[owner], in.s_a_address[owner], in.s_a_mask[owner], in.s_a_data[owner], in.s_a_corrupt[owner] };
          out.s_a_ready[owner] = 1;
          state = target >= 0 && in.s_a_size[owner] <= 2 ? State.SETUP : State.ERROR_LAST;
        }
        break;
      case SETUP:
        out.m_a_valid[target] = 1;
        out.m_a_opcode[target] = saved[0][0];
        out.m_a_param[target] = saved[0][1];
        out.m_a_size[target] = saved[0][2];
        out.m_a_source[target] = saved[0][3];
        out.m_a_address[target] = saved[0][4];
        out.m_a_mask[target] = saved[0][5];
        out.m_a_data[target] = saved[0][6];
        out.m_a_corrupt[target] = saved[0][7];
        if (in.m_a_ready[target] != 0) {
          state = State.ACCESS;
        }
        break;
      case ACCESS:
        out.s_d_valid[owner] = in.m_d_valid[target];
        out.s_d_opcode[owner] = in.m_d_opcode[target];
        out.s_d_param[owner] = in.m_d_param[target];
        out.s_d_size[owner] = in.m_d_size[target];
        out.s_d_source[owner] = in.m_d_source[target];
        out.s_d_sink[owner] = in.m_d_sink[target];
        out.s_d_denied[owner] = in.m_d_denied[target];
        out.s_d_data[owner] = in.m_d_data[target];
        out.s_d_corrupt[owner] = in.m_d_corrupt[target];
        out.m_d_ready[target] = in.s_d_ready[owner];
        if (in.m_d_valid[target] != 0 && in.s_d_ready[owner] != 0) {
          state = State.IDLE;
        }
        break;
      case ERROR_LAST:
        out.s_d_valid[owner] = out.s_d_denied[owner] = 1;
        out.s_d_size[owner] = saved[0][2];
        out.s_d_source[owner] = saved[0][3];
        out.s_d_opcode[owner] = out.s_d_corrupt[owner] = saved[0][0] == 4 ? 1 : 0;
        if (in.s_d_ready[owner] != 0) {
          state = State.IDLE;
        }
        break;
      default: throw new AssertionError(state);
    }
    return out;
  }
}
