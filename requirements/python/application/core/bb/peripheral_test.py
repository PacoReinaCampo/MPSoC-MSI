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

"""Drive the BackBone interconnect through its normal bus-cycle interface."""

from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "library" / "core" / "bb"))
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
    common = dict(target_mask=(0x3f00, 0x3f00), target_enable=(1, 1))
    steps = [

        # Reset the routing state and check idle outputs.
        (dict(puc_rst=1, target_base=(0, 0x100)),
         dict(s_per_dout=(0, 0), m_per_addr=(0, 0), m_per_en=(0, 0), m_per_we=(0, 0), m_per_din=(0, 0),
             s_per_ready=(0, 0), s_per_error=(0, 0))),
        (dict(target_base=(0, 0x100)),
         dict()),

        # Rotate grants, return the selected read data, and reject invalid address windows.
        (dict(target_base=(0, 0x100), m_per_dout=(0xcafe, 0xbeef), s_per_en=(1, 1), s_per_addr=(0, 0x104),
            s_per_we=(3, 0), s_per_din=(0x1234, 0)),
         dict(s_per_ready=(1, 0), m_per_en=(1, 0), s_per_dout=(0xcafe, 0), m_per_din=(0x1234, 0), m_per_we=(3,
             0))),
        (dict(target_base=(0, 0x100), m_per_dout=(0xcafe, 0xbeef), s_per_en=(1, 1), s_per_addr=(0, 0x104),
            s_per_we=(3, 0), s_per_din=(0x1234, 0)),
         dict(s_per_ready=(0, 1), m_per_en=(0, 1), s_per_dout=(0, 0xbeef), m_per_din=(0, 0), m_per_we=(0, 0))),
        (dict(target_base=(0, 0x100), m_per_dout=(0xcafe, 0xbeef), s_per_en=(1, 1), s_per_addr=(0, 0x104),
            s_per_we=(3, 0), s_per_din=(0x1234, 0)),
         dict(s_per_ready=(1, 0), m_per_en=(1, 0), s_per_dout=(0xcafe, 0), m_per_din=(0x1234, 0), m_per_we=(3,
             0))),
        (dict(target_base=(0, 0x100), m_per_dout=(0xcafe, 0xbeef), s_per_en=(0, 1), s_per_addr=(0, 0x205)),
         dict(s_per_ready=(0, 1), s_per_error=(0, 1), m_per_en=(0, 0))),
        (dict(m_per_dout=(0xcafe, 0xbeef), s_per_en=(1, 0)),
         dict(s_per_ready=(1, 0), s_per_error=(1, 0), m_per_en=(0, 0))),
        (dict(puc_rst=1, target_base=(0, 0x100), m_per_dout=(0xcafe, 0xbeef)),
         dict(s_per_dout=(0, 0), m_per_addr=(0, 0), m_per_en=(0, 0), m_per_we=(0, 0), m_per_din=(0, 0),
             s_per_ready=(0, 0), s_per_error=(0, 0))),
        (dict(target_base=(0, 0x100), m_per_dout=(0xcafe, 0xbeef)),
         dict(s_per_ready=(0, 0))),
    ]
    total += run_case(model, common, steps)

    # MASTERS = 3, TARGETS = 1
    model = PeripheralDesign(masters=3, targets=1)
    common = dict(target_mask=(0x3f00,), target_enable=(1,))
    steps = [

        # Reset the routing state and check idle outputs.
        (dict(puc_rst=1),
         dict(s_per_dout=(0, 0, 0), m_per_addr=(0,), m_per_en=(0,), m_per_we=(0,), m_per_din=(0,),
             s_per_ready=(0, 0, 0), s_per_error=(0, 0, 0))),
        (dict(),
         dict()),

        # Rotate grants, return the selected read data, and reject invalid address windows.
        (dict(m_per_dout=(0xcafe,), s_per_en=(1, 1, 1), s_per_we=(3, 0, 0), s_per_din=(0x1234, 0, 0)),
         dict(s_per_ready=(1, 0, 0), m_per_en=(1,), s_per_dout=(0xcafe, 0, 0), m_per_din=(0x1234,),
             m_per_we=(3,))),
        (dict(m_per_dout=(0xcafe,), s_per_en=(1, 1, 1), s_per_we=(3, 0, 0), s_per_din=(0x1234, 0, 0)),
         dict(s_per_ready=(0, 1, 0), m_per_en=(1,), s_per_dout=(0, 0xcafe, 0), m_per_din=(0,), m_per_we=(0,))),
        (dict(m_per_dout=(0xcafe,), s_per_en=(1, 1, 1), s_per_we=(3, 0, 0), s_per_din=(0x1234, 0, 0)),
         dict(s_per_ready=(0, 0, 1), m_per_en=(1,), s_per_dout=(0, 0, 0xcafe), m_per_din=(0,), m_per_we=(0,))),
        (dict(m_per_dout=(0xcafe,), s_per_en=(1, 1, 1), s_per_we=(3, 0, 0), s_per_din=(0x1234, 0, 0)),
         dict(s_per_ready=(1, 0, 0), m_per_en=(1,), s_per_dout=(0xcafe, 0, 0), m_per_din=(0x1234,),
             m_per_we=(3,))),
        (dict(m_per_dout=(0xcafe,), s_per_en=(0, 1, 0), s_per_addr=(0, 0x205, 0)),
         dict(s_per_ready=(0, 1, 0), s_per_error=(0, 1, 0), m_per_en=(0,))),
        (dict(puc_rst=1, m_per_dout=(0xcafe,)),
         dict(s_per_dout=(0, 0, 0), m_per_addr=(0,), m_per_en=(0,), m_per_we=(0,), m_per_din=(0,),
             s_per_ready=(0, 0, 0), s_per_error=(0, 0, 0))),
        (dict(m_per_dout=(0xcafe,)),
         dict(s_per_ready=(0, 0, 0))),
    ]
    total += run_case(model, common, steps)

    print(f"BackBone MSI passed {total} cycles.")


if __name__ == "__main__":
    main()
