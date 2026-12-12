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

import axi4.peripheral_design;

public final class peripheral_axi4_test {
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
    input.s_arvalid[1] = 1;
    input.s_araddr[1] = 0x1004;
    input.s_arsize[1] = 2;
    input.s_arburst[1] = 1;
    input.s_arid[1] = 3;
    check(core.tick(input).s_arready[1] == 1, "Accept AXI AR");
    input.s_arvalid[1] = 0;
    input.m_arready[1] = 1;
    peripheral_design.Outputs output = core.tick(input);
    check(output.m_arvalid[1] == 1 && output.m_arid[1] == 3, "Route AXI AR");
    input.m_rvalid[1] = input.m_rlast[1] = 1;
    input.m_rdata[1] = 0x8765;
    input.s_rready[1] = 1;
    output = core.tick(input);
    check(output.s_rvalid[1] == 1 && output.s_rdata[1] == 0x8765, "Route AXI R");
    input.s_arvalid[1] = 1;
    input.s_araddr[1] = 0x1ffc;
    input.s_arlen[1] = 1;
    check(core.tick(input).s_arready[1] == 1, "Accept a crossing burst for local rejection");
    output = core.tick(input);
    check(output.s_rvalid[1] == 1 && output.s_rresp[1] == 3 && output.s_rlast[1] == 0,
        "First DECERR beat");
    output = core.tick(input);
    check(output.s_rvalid[1] == 1 && output.s_rresp[1] == 3 && output.s_rlast[1] == 1,
        "Last DECERR beat");
    System.out.println("MSI AXI4 certification passed");
  }
}
