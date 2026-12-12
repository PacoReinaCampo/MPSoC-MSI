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

import ahb4.peripheral_design;

public final class peripheral_ahb4_test {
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
    input.s_hsel[1] = 1;
    input.s_haddr[1] = 0x1004;
    input.s_htrans[1] = 2;
    input.s_hsize[1] = 2;
    input.s_hready[1] = 1;
    check(core.tick(input).s_hreadyout[1] == 1, "Accept AHB address phase");
    input.s_htrans[1] = 0;
    core.tick(input);
    peripheral_design.Outputs output = core.tick(input);
    check(output.m_hsel[1] == 1 && output.m_haddr[1] == 0x1004, "Forward buffered AHB address");
    check(core.tick(input).s_hreadyout[1] == 0, "Stall AHB data phase");
    input.m_hreadyout[1] = 1;
    input.m_hrdata[1] = 0x8765;
    output = core.tick(input);
    check(output.s_hreadyout[1] == 1 && output.s_hrdata[1] == 0x8765, "Forward AHB data phase");
    System.out.println("MSI AHB4 certification passed");
  }
}
