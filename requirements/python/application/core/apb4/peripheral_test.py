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

"""Drive the APB4 interconnect through its normal bus-cycle interface."""

from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "library" / "core" / "apb4"))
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
        (dict(presetn=0),
         dict(s_prdata=(0, 0), s_pready=(0, 0), s_pslverr=(0, 0), m_psel=(0, 0), m_penable=(0, 0), m_paddr=(0,
             0), m_pwrite=(0, 0), m_pprot=(0, 0), m_pwdata=(0, 0), m_pstrb=(0, 0))),
        (dict(),
         dict()),

        # Reconstruct SETUP for each waiting initiator and hold ACCESS while stalled.
        (dict(s_psel=(1, 1), s_paddr=(16, 0x120), s_pwrite=(0, 1), s_pwdata=(0, 0x12345678), s_pstrb=(0, 15),
            s_pprot=(0, 5)),
         dict(m_psel=(0, 0), s_pready=(0, 0))),
        (dict(s_psel=(1, 1), s_paddr=(16, 0x120), s_pwrite=(0, 1), s_pwdata=(0, 0x12345678), s_pstrb=(0, 15),
            s_pprot=(0, 5), s_penable=(1, 1)),
         dict(m_psel=(1, 0), m_penable=(0, 0), m_paddr=(16, 0), s_pready=(0, 0))),
        (dict(s_psel=(1, 1), s_paddr=(16, 0x120), s_pwrite=(0, 1), s_pwdata=(0, 0x12345678), s_pstrb=(0, 15),
            s_pprot=(0, 5), s_penable=(1, 1)),
         dict(m_psel=(1, 0), m_penable=(1, 0), s_pready=(0, 0))),
        (dict(s_psel=(1, 1), s_paddr=(16, 0x120), s_pwrite=(0, 1), s_pwdata=(0, 0x12345678), s_pstrb=(0, 15),
            s_pprot=(0, 5), s_penable=(1, 1), m_pready=(1, 1), m_prdata=(0x11223344, 0)),
         dict(s_pready=(1, 0), s_prdata=(0x11223344, 0))),
        (dict(s_psel=(0, 1), s_paddr=(16, 0x120), s_pwrite=(0, 1), s_pwdata=(0, 0x12345678), s_pstrb=(0, 15),
            s_pprot=(0, 5), s_penable=(0, 1)),
         dict(m_psel=(0, 0))),
        (dict(s_psel=(0, 1), s_paddr=(16, 0x120), s_pwrite=(0, 1), s_pwdata=(0, 0x12345678), s_pstrb=(0, 15),
            s_pprot=(0, 5), s_penable=(0, 1)),
         dict(m_paddr=(0, 0x120), m_pwdata=(0, 0x12345678), m_pstrb=(0, 15), m_pprot=(0, 5), m_psel=(0, 1),
             m_penable=(0, 0))),
        (dict(s_psel=(0, 1), s_paddr=(16, 0x120), s_pwrite=(0, 1), s_pwdata=(0, 0x12345678), s_pstrb=(0, 15),
            s_pprot=(0, 5), s_penable=(0, 1), m_pready=(0, 1), m_pslverr=(0, 1)),
         dict(m_paddr=(0, 0x120), m_pwdata=(0, 0x12345678), m_pstrb=(0, 15), m_pprot=(0, 5), m_psel=(0, 1),
             m_penable=(0, 1), s_pready=(0, 1), s_pslverr=(0, 1))),

        # Finish an unmapped access with PSLVERR and no target selection.
        (dict(s_psel=(1, 0), s_paddr=(0x200, 0)),
         dict()),
        (dict(s_psel=(1, 0), s_paddr=(0x200, 0), s_penable=(1, 0)),
         dict(m_psel=(0, 0), s_pready=(0, 0))),
        (dict(s_psel=(1, 0), s_paddr=(0x200, 0), s_penable=(1, 0)),
         dict(m_psel=(0, 0), s_pready=(1, 0), s_pslverr=(1, 0))),
        (dict(presetn=0),
         dict(s_prdata=(0, 0), s_pready=(0, 0), s_pslverr=(0, 0), m_psel=(0, 0), m_penable=(0, 0), m_paddr=(0,
             0), m_pwrite=(0, 0), m_pprot=(0, 0), m_pwdata=(0, 0), m_pstrb=(0, 0))),
        (dict(),
         dict(s_pready=(0, 0))),
    ]
    total += run_case(model, common, steps)

    print(f"APB4 MSI passed {total} cycles.")


if __name__ == "__main__":
    main()
