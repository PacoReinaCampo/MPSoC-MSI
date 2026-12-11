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

"""Drive the TileLink UL interconnect through its normal bus-cycle interface."""

from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "library" / "core" / "tl"))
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
    model = PeripheralDesign(masters=2, targets=2, source_width=4)
    common = dict(target_base=(0, 0x100), target_mask=(0xffffff00, 0xffffff00), target_enable=(1, 1))
    steps = [

        # Reset the routing state and check idle outputs.
        (dict(rst=1),
         dict(s_a_ready=(0, 0), s_d_valid=(0, 0), s_d_opcode=(0, 0), s_d_param=(0, 0), s_d_size=(0, 0),
             s_d_source=(0, 0), s_d_sink=(0, 0), s_d_denied=(0, 0), s_d_data=(0, 0), s_d_corrupt=(0, 0),
             m_a_valid=(0, 0), m_a_opcode=(0, 0), m_a_param=(0, 0), m_a_size=(0, 0), m_a_source=(0, 0),
             m_a_address=(0, 0), m_a_mask=(0, 0), m_a_data=(0, 0), m_a_corrupt=(0, 0), m_d_ready=(0, 0))),
        (dict(),
         dict()),

        # Buffer the A request and route D responses only to the recorded initiator.
        (dict(s_a_valid=(1, 1), s_a_opcode=(4, 1), s_a_source=(5, 1), s_a_address=(16, 0x120), s_a_size=(2, 2),
            s_a_mask=(15, 10), s_a_data=(0, 0x87654321)),
         dict(s_a_ready=(1, 0), m_a_valid=(0, 0))),
        (dict(),
         dict(s_a_ready=(0, 0), m_a_valid=(1, 0), m_a_address=(16, 0), m_a_source=(5, 0), m_a_opcode=(4, 0),
             m_a_mask=(15, 0))),
        (dict(m_a_ready=(1, 0)),
         dict(m_a_valid=(1, 0), m_a_address=(16, 0))),
        (dict(m_d_valid=(1, 1), m_d_source=(5, 1), m_d_data=(0xdeadbeef, 0), m_d_opcode=(1, 0), m_d_size=(2, 0),
            s_d_ready=(0, 1)),
         dict(s_d_valid=(1, 0), m_d_ready=(0, 0), s_d_data=(0xdeadbeef, 0), s_d_source=(5, 0))),
        (dict(m_d_valid=(1, 1), m_d_source=(5, 1), m_d_data=(0xdeadbeef, 0), m_d_opcode=(1, 0), m_d_size=(2, 0),
            s_d_ready=(1, 0)),
         dict(s_d_valid=(1, 0), m_d_ready=(1, 0))),
        (dict(s_a_valid=(1, 1), s_a_opcode=(4, 1), s_a_source=(5, 1), s_a_address=(16, 0x120), s_a_size=(2, 2),
            s_a_mask=(15, 10), s_a_data=(0, 0x87654321)),
         dict(s_a_ready=(0, 1))),
        (dict(m_a_ready=(0, 1)),
         dict(m_a_valid=(0, 1), m_a_address=(0, 0x120), m_a_opcode=(0, 1), m_a_data=(0, 0x87654321))),
        (dict(s_d_ready=(0, 1), m_d_valid=(0, 1), m_d_source=(0, 1)),
         dict(s_d_valid=(0, 1), m_d_ready=(0, 1), s_d_source=(0, 1))),

        # Return a local denied read response with the original source ID.
        (dict(s_a_valid=(1, 0), s_a_address=(0x500, 0), s_a_source=(5, 0), s_a_opcode=(4, 0), s_a_size=(2, 0)),
         dict(s_a_ready=(1, 0))),
        (dict(),
         dict(s_d_valid=(1, 0), s_d_denied=(1, 0), s_d_corrupt=(1, 0), s_d_size=(2, 0), s_d_opcode=(1, 0),
             s_d_source=(5, 0), m_a_valid=(0, 0))),
        (dict(s_d_ready=(1, 0)),
         dict(s_d_valid=(1, 0), s_d_denied=(1, 0), s_d_corrupt=(1, 0), s_d_size=(2, 0), s_d_opcode=(1, 0),
             s_d_source=(5, 0), m_a_valid=(0, 0))),
        (dict(rst=1),
         dict(s_a_ready=(0, 0), s_d_valid=(0, 0), s_d_opcode=(0, 0), s_d_param=(0, 0), s_d_size=(0, 0),
             s_d_source=(0, 0), s_d_sink=(0, 0), s_d_denied=(0, 0), s_d_data=(0, 0), s_d_corrupt=(0, 0),
             m_a_valid=(0, 0), m_a_opcode=(0, 0), m_a_param=(0, 0), m_a_size=(0, 0), m_a_source=(0, 0),
             m_a_address=(0, 0), m_a_mask=(0, 0), m_a_data=(0, 0), m_a_corrupt=(0, 0), m_d_ready=(0, 0))),
        (dict(),
         dict(s_d_valid=(0, 0))),
    ]
    total += run_case(model, common, steps)

    # SOURCE_WIDTH = 1
    model = PeripheralDesign(masters=2, targets=2, source_width=1)
    common = dict(target_base=(0, 0x100), target_mask=(0xffffff00, 0xffffff00), target_enable=(1, 1))
    steps = [

        # Reset the routing state and check idle outputs.
        (dict(rst=1),
         dict(s_a_ready=(0, 0), s_d_valid=(0, 0), s_d_opcode=(0, 0), s_d_param=(0, 0), s_d_size=(0, 0),
             s_d_source=(0, 0), s_d_sink=(0, 0), s_d_denied=(0, 0), s_d_data=(0, 0), s_d_corrupt=(0, 0),
             m_a_valid=(0, 0), m_a_opcode=(0, 0), m_a_param=(0, 0), m_a_size=(0, 0), m_a_source=(0, 0),
             m_a_address=(0, 0), m_a_mask=(0, 0), m_a_data=(0, 0), m_a_corrupt=(0, 0), m_d_ready=(0, 0))),
        (dict(),
         dict()),

        # Buffer the A request and route D responses only to the recorded initiator.
        (dict(s_a_valid=(1, 1), s_a_opcode=(4, 1), s_a_source=(1, 1), s_a_address=(16, 0x120), s_a_size=(2, 2),
            s_a_mask=(15, 10), s_a_data=(0, 0x87654321)),
         dict(s_a_ready=(1, 0), m_a_valid=(0, 0))),
        (dict(),
         dict(s_a_ready=(0, 0), m_a_valid=(1, 0), m_a_address=(16, 0), m_a_source=(1, 0), m_a_opcode=(4, 0),
             m_a_mask=(15, 0))),
        (dict(m_a_ready=(1, 0)),
         dict(m_a_valid=(1, 0), m_a_address=(16, 0))),
        (dict(m_d_valid=(1, 1), m_d_source=(1, 1), m_d_data=(0xdeadbeef, 0), m_d_opcode=(1, 0), m_d_size=(2, 0),
            s_d_ready=(0, 1)),
         dict(s_d_valid=(1, 0), m_d_ready=(0, 0), s_d_data=(0xdeadbeef, 0), s_d_source=(1, 0))),
        (dict(m_d_valid=(1, 1), m_d_source=(1, 1), m_d_data=(0xdeadbeef, 0), m_d_opcode=(1, 0), m_d_size=(2, 0),
            s_d_ready=(1, 0)),
         dict(s_d_valid=(1, 0), m_d_ready=(1, 0))),
        (dict(s_a_valid=(1, 1), s_a_opcode=(4, 1), s_a_source=(1, 1), s_a_address=(16, 0x120), s_a_size=(2, 2),
            s_a_mask=(15, 10), s_a_data=(0, 0x87654321)),
         dict(s_a_ready=(0, 1))),
        (dict(m_a_ready=(0, 1)),
         dict(m_a_valid=(0, 1), m_a_address=(0, 0x120), m_a_opcode=(0, 1), m_a_data=(0, 0x87654321))),
        (dict(s_d_ready=(0, 1), m_d_valid=(0, 1), m_d_source=(0, 1)),
         dict(s_d_valid=(0, 1), m_d_ready=(0, 1), s_d_source=(0, 1))),

        # Return a local denied read response with the original source ID.
        (dict(s_a_valid=(1, 0), s_a_address=(0x500, 0), s_a_source=(1, 0), s_a_opcode=(4, 0), s_a_size=(2, 0)),
         dict(s_a_ready=(1, 0))),
        (dict(),
         dict(s_d_valid=(1, 0), s_d_denied=(1, 0), s_d_corrupt=(1, 0), s_d_size=(2, 0), s_d_opcode=(1, 0),
             s_d_source=(1, 0), m_a_valid=(0, 0))),
        (dict(s_d_ready=(1, 0)),
         dict(s_d_valid=(1, 0), s_d_denied=(1, 0), s_d_corrupt=(1, 0), s_d_size=(2, 0), s_d_opcode=(1, 0),
             s_d_source=(1, 0), m_a_valid=(0, 0))),
        (dict(rst=1),
         dict(s_a_ready=(0, 0), s_d_valid=(0, 0), s_d_opcode=(0, 0), s_d_param=(0, 0), s_d_size=(0, 0),
             s_d_source=(0, 0), s_d_sink=(0, 0), s_d_denied=(0, 0), s_d_data=(0, 0), s_d_corrupt=(0, 0),
             m_a_valid=(0, 0), m_a_opcode=(0, 0), m_a_param=(0, 0), m_a_size=(0, 0), m_a_source=(0, 0),
             m_a_address=(0, 0), m_a_mask=(0, 0), m_a_data=(0, 0), m_a_corrupt=(0, 0), m_d_ready=(0, 0))),
        (dict(),
         dict(s_d_valid=(0, 0))),
    ]
    total += run_case(model, common, steps)

    print(f"TileLink UL MSI passed {total} cycles.")


if __name__ == "__main__":
    main()
