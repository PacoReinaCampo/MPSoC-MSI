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

"""Drive the Wishbone Classic interconnect through its normal bus-cycle interface."""

from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "library" / "core" / "wb"))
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
    model = PeripheralDesign(masters=2, targets=2, wb_word_addressing=0)
    common = dict(target_base=(0, 0x100), target_mask=(0xffffff00, 0xffffff00), target_enable=(1, 1))
    steps = [

        # Reset the routing state and check idle outputs.
        (dict(rst_i=1),
         dict(s_dat_o=(0, 0), s_ack_o=(0, 0), s_err_o=(0, 0), m_adr_i=(0, 0), m_dat_i=(0, 0), m_sel_i=(0, 0),
             m_we_i=(0, 0), m_cyc_i=(0, 0), m_stb_i=(0, 0))),
        (dict(),
         dict()),

        # Lock the Classic transfer until the selected target responds.
        (dict(s_cyc_i=(1, 1), s_stb_i=(1, 1), s_we_i=(1, 0), s_adr_i=(16, 0x120), s_dat_i=(0xdeadbeef, 0),
            s_sel_i=(15, 15)),
         dict(m_cyc_i=(1, 0), m_adr_i=(16, 0), m_dat_i=(0xdeadbeef, 0), s_ack_o=(0, 0))),
        (dict(s_cyc_i=(1, 1), s_stb_i=(1, 1), s_we_i=(1, 0), s_adr_i=(16, 0x120), s_dat_i=(0xdeadbeef, 0),
            s_sel_i=(15, 15), m_ack_o=(0, 1)),
         dict(m_cyc_i=(1, 0), s_ack_o=(0, 0))),
        (dict(s_cyc_i=(1, 1), s_stb_i=(1, 1), s_we_i=(1, 0), s_adr_i=(16, 0x120), s_dat_i=(0xdeadbeef, 0),
            s_sel_i=(15, 15), m_ack_o=(1, 0)),
         dict(m_cyc_i=(1, 0), s_ack_o=(1, 0))),
        (dict(s_cyc_i=(0, 1), s_stb_i=(0, 1), s_we_i=(1, 0), s_adr_i=(16, 0x120), s_dat_i=(0xdeadbeef, 0),
            s_sel_i=(15, 15), m_ack_o=(0, 1), m_dat_o=(0, 153)),
         dict(m_cyc_i=(0, 1), m_adr_i=(0, 0x120), s_ack_o=(0, 1), s_dat_o=(0, 153))),
        (dict(s_cyc_i=(1, 0), s_stb_i=(1, 0), s_adr_i=(0x300, 0)),
         dict(s_err_o=(1, 0), m_cyc_i=(0, 0))),
        (dict(s_cyc_i=(1, 1), s_stb_i=(1, 1), s_we_i=(1, 0), s_adr_i=(16, 0x120), s_dat_i=(0xdeadbeef, 0),
            s_sel_i=(15, 15)),
         dict()),
        (dict(),
         dict(m_cyc_i=(0, 0), s_err_o=(0, 0))),

        # Reject word addresses that overflow the byte address space.
        (dict(rst_i=1),
         dict(s_dat_o=(0, 0), s_ack_o=(0, 0), s_err_o=(0, 0), m_adr_i=(0, 0), m_dat_i=(0, 0), m_sel_i=(0, 0),
             m_we_i=(0, 0), m_cyc_i=(0, 0), m_stb_i=(0, 0))),
        (dict(),
         dict(s_ack_o=(0, 0), s_err_o=(0, 0))),
    ]
    total += run_case(model, common, steps)

    # WB_WORD_ADDRESSING = 1
    model = PeripheralDesign(masters=2, targets=2, wb_word_addressing=1)
    common = dict(target_base=(0, 0x100), target_mask=(0xffffff00, 0xffffff00), target_enable=(1, 1))
    steps = [

        # Reset the routing state and check idle outputs.
        (dict(rst_i=1),
         dict(s_dat_o=(0, 0), s_ack_o=(0, 0), s_err_o=(0, 0), m_adr_i=(0, 0), m_dat_i=(0, 0), m_sel_i=(0, 0),
             m_we_i=(0, 0), m_cyc_i=(0, 0), m_stb_i=(0, 0))),
        (dict(),
         dict()),

        # Lock the Classic transfer until the selected target responds.
        (dict(s_cyc_i=(1, 1), s_stb_i=(1, 1), s_we_i=(1, 0), s_adr_i=(4, 72), s_dat_i=(0xdeadbeef, 0),
            s_sel_i=(15, 15)),
         dict(m_cyc_i=(1, 0), m_adr_i=(4, 0), m_dat_i=(0xdeadbeef, 0), s_ack_o=(0, 0))),
        (dict(s_cyc_i=(1, 1), s_stb_i=(1, 1), s_we_i=(1, 0), s_adr_i=(4, 72), s_dat_i=(0xdeadbeef, 0),
            s_sel_i=(15, 15), m_ack_o=(0, 1)),
         dict(m_cyc_i=(1, 0), s_ack_o=(0, 0))),
        (dict(s_cyc_i=(1, 1), s_stb_i=(1, 1), s_we_i=(1, 0), s_adr_i=(4, 72), s_dat_i=(0xdeadbeef, 0),
            s_sel_i=(15, 15), m_ack_o=(1, 0)),
         dict(m_cyc_i=(1, 0), s_ack_o=(1, 0))),
        (dict(s_cyc_i=(0, 1), s_stb_i=(0, 1), s_we_i=(1, 0), s_adr_i=(4, 72), s_dat_i=(0xdeadbeef, 0),
            s_sel_i=(15, 15), m_ack_o=(0, 1), m_dat_o=(0, 153)),
         dict(m_cyc_i=(0, 1), m_adr_i=(0, 72), s_ack_o=(0, 1), s_dat_o=(0, 153))),
        (dict(s_cyc_i=(1, 0), s_stb_i=(1, 0), s_adr_i=(192, 0)),
         dict(s_err_o=(1, 0), m_cyc_i=(0, 0))),
        (dict(s_cyc_i=(1, 1), s_stb_i=(1, 1), s_we_i=(1, 0), s_adr_i=(4, 72), s_dat_i=(0xdeadbeef, 0),
            s_sel_i=(15, 15)),
         dict()),
        (dict(),
         dict(m_cyc_i=(0, 0), s_err_o=(0, 0))),

        # Reject word addresses that overflow the byte address space.
        (dict(s_cyc_i=(0, 1), s_stb_i=(0, 1), s_adr_i=(0, 0x40000000)),
         dict(s_err_o=(0, 1), m_cyc_i=(0, 0))),
        (dict(rst_i=1),
         dict(s_dat_o=(0, 0), s_ack_o=(0, 0), s_err_o=(0, 0), m_adr_i=(0, 0), m_dat_i=(0, 0), m_sel_i=(0, 0),
             m_we_i=(0, 0), m_cyc_i=(0, 0), m_stb_i=(0, 0))),
        (dict(),
         dict(s_ack_o=(0, 0), s_err_o=(0, 0))),
    ]
    total += run_case(model, common, steps)

    print(f"Wishbone Classic MSI passed {total} cycles.")


if __name__ == "__main__":
    main()
