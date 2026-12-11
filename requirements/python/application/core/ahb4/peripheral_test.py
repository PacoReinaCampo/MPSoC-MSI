###################################################################################
## Copyright (c) 2022-2023 by the author(s)                                      ##
##                                                                               ##
## Permission is hereby granted, free of charge, to any person obtaining a copy  ##
## of this software and associated documentation files (the "Software"), to deal ##
## in the Software without restriction, including without limitation the rights  ##
## to use, copy, modify, merge, publish, distribute, sublicense, and/or sell     ##
## copies of the Software, and to permit persons to whom the Software is         ##
## furnished to do so, subject to the following conditions:                      ##
##                                                                               ##
## The above copyright notice and this permission notice shall be included in    ##
## all copies or substantial portions of the Software.                           ##
##                                                                               ##
## THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR    ##
## IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,      ##
## FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE   ##
## AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER        ##
## LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, ##
## OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN     ##
## THE SOFTWARE.                                                                 ##
##                                                                               ##
## ============================================================================= ##
## Author(s):                                                                    ##
##   Paco Reina Campo <pacoreinacampo@queenfield.tech>                           ##
##                                                                               ##
###################################################################################

"""Drive the AHB4 interconnect through its normal bus-cycle interface."""

from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "library" / "core" / "ahb4"))
from peripheral_design import PeripheralDesign


def run_case(model, common, steps):
    for cycle, (drive, expected) in enumerate(steps, 1):
        signals = dict(common, **drive)
        preview = model.evaluate(**signals)
        actual = model.tick(**signals)
        assert preview == actual, f"Cycle {cycle}: evaluate changed the routing state"
        for pin, value in expected.items():
            assert actual[pin] == value, (
                f"Cycle {cycle}, {pin}: expected {value}, got {actual[pin]}"
            )
    return len(steps)


def main():
    total = 0

    # Default port configuration.
    model = PeripheralDesign(masters=2, targets=2)
    common = dict(target_base=(0, 0x100), target_mask=(0xffffff00, 0xffffff00), target_enable=(1, 1))
    steps = [

        # Reset the routing state and check idle outputs.
        (dict(hresetn=0),
         dict(s_hrdata=(0, 0), s_hreadyout=(0, 0), s_hresp=(0, 0), m_hsel=(0, 0), m_haddr=(0, 0), m_htrans=(0,
             0), m_hwrite=(0, 0), m_hsize=(0, 0), m_hburst=(0, 0), m_hprot=(0, 0), m_hmastlock=(0, 0),
             m_hwdata=(0, 0), m_hready=(0, 0))),
        (dict(),
         dict()),

        # Queue concurrent addresses and hold write data through a target stall.
        (dict(s_hready=(1, 1), m_hreadyout=(1, 1), s_hsel=(1, 1), s_htrans=(2, 2), s_haddr=(16, 0x120),
            s_hsize=(2, 2), s_hwrite=(1, 0)),
         dict(s_hreadyout=(1, 1))),
        (dict(s_hready=(1, 1), m_hreadyout=(1, 1), s_hwdata=(0x10203040, 0)),
         dict(s_hreadyout=(0, 0), m_hsel=(0, 0))),
        (dict(s_hready=(1, 1), m_hreadyout=(1, 1), s_hwdata=(0x10203040, 0)),
         dict(m_hsel=(1, 0), m_hready=(1, 0), m_haddr=(16, 0), m_hwrite=(1, 0), s_hreadyout=(0, 0))),
        (dict(s_hready=(1, 1), m_hreadyout=(0, 1), s_hwdata=(0x10203040, 0)),
         dict(m_hwdata=(0x10203040, 0), s_hreadyout=(0, 0), m_hready=(0, 0))),

        # Accept a pipelined address while completing its preceding transfer.
        (dict(s_hready=(1, 1), m_hreadyout=(1, 1), s_hwdata=(0x10203040, 0), s_hsel=(1, 0), s_htrans=(2, 0),
            s_haddr=(0x210, 0), s_hsize=(2, 0)),
         dict(m_hwdata=(0x10203040, 0), s_hreadyout=(1, 0), m_hready=(1, 0))),
        (dict(s_hready=(1, 1), m_hreadyout=(1, 1)),
         dict(s_hreadyout=(0, 0), m_hsel=(0, 0))),
        (dict(s_hready=(1, 1), m_hreadyout=(1, 1)),
         dict(s_hreadyout=(0, 0), m_hsel=(0, 1), m_hready=(0, 1), m_haddr=(0, 0x120))),
        (dict(s_hready=(1, 1), m_hreadyout=(1, 1), m_hrdata=(0, 0xabcdef55)),
         dict(s_hreadyout=(0, 1), s_hrdata=(0, 0xabcdef55), m_hready=(0, 1))),
        (dict(s_hready=(1, 1), m_hreadyout=(1, 1)),
         dict(s_hreadyout=(0, 1), m_hsel=(0, 0))),
        (dict(s_hready=(1, 1), m_hreadyout=(1, 1)),
         dict(s_hreadyout=(0, 1), s_hresp=(1, 0), m_hsel=(0, 0))),
        (dict(s_hready=(1, 1), m_hreadyout=(1, 1)),
         dict(s_hreadyout=(1, 1), s_hresp=(1, 0), m_hsel=(0, 0))),
        (dict(s_hready=(1, 1), m_hreadyout=(1, 1)),
         dict(s_hreadyout=(1, 1), s_hresp=(0, 0))),

        # Reject a burst with the standard two-cycle ERROR response.
        (dict(s_hready=(1, 1), m_hreadyout=(1, 1), s_hsel=(0, 1), s_htrans=(0, 2), s_haddr=(0, 32), s_hburst=(0,
            2), s_hsize=(0, 2)),
         dict()),
        (dict(s_hready=(1, 1), m_hreadyout=(1, 1)),
         dict()),
        (dict(s_hready=(1, 1), m_hreadyout=(1, 1)),
         dict(s_hresp=(0, 1), s_hreadyout=(1, 0), m_hsel=(0, 0))),
        (dict(s_hready=(1, 1), m_hreadyout=(1, 1)),
         dict(s_hresp=(0, 1), s_hreadyout=(1, 1), m_hsel=(0, 0))),
        (dict(hresetn=0, s_hready=(1, 1), m_hreadyout=(1, 1)),
         dict(s_hrdata=(0, 0), s_hreadyout=(0, 0), s_hresp=(0, 0), m_hsel=(0, 0), m_haddr=(0, 0), m_htrans=(0,
             0), m_hwrite=(0, 0), m_hsize=(0, 0), m_hburst=(0, 0), m_hprot=(0, 0), m_hmastlock=(0, 0),
             m_hwdata=(0, 0), m_hready=(0, 0))),
        (dict(s_hready=(1, 1), m_hreadyout=(1, 1)),
         dict(s_hresp=(0, 0))),
    ]
    total += run_case(model, common, steps)

    print(f"AHB4 MSI passed {total} cycles.")


if __name__ == "__main__":
    main()
