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

import apb4.peripheral_design;

public final class peripheral_apb4_test {
  private static void check(boolean outcome, String description) {
    if (!outcome) {
      throw new AssertionError(description);
    }
  }

  public static void main(String[] args) {
    peripheral_design core = new peripheral_design();
    peripheral_design.Inputs input = new peripheral_design.Inputs(2, 2);
    java.util.Arrays.fill(input.target_mask, 0xffff_f000L);
    java.util.Arrays.fill(input.target_enable, 1);
    input.target_base[1] = 0x1000;
    input.s_psel[1] = 1;
    input.s_paddr[1] = 0x1004;
    core.tick(input);
    input.s_penable[1] = 1;
    peripheral_design.Outputs output = core.tick(input);
    check(output.m_psel[1] == 1 && output.m_penable[1] == 0, "Replay APB SETUP");
    output = core.tick(input);
    check(output.m_penable[1] == 1 && output.s_pready[1] == 0, "Retain selection through wait");
    input.m_prdata[1] = 0x8765;
    input.m_pready[1] = 1;
    output = core.tick(input);
    check(output.s_pready[1] == 1 && output.s_prdata[1] == 0x8765, "Route APB response");
    System.out.println("MSI APB4 certification passed");
  }
}
