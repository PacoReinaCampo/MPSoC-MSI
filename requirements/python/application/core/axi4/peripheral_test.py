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

"""Drive the AXI4 interconnect through its normal bus-cycle interface."""

from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "library" / "core" / "axi4"))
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
    model = PeripheralDesign(masters=2, targets=2, id_width=4)
    common = dict(target_base=(0, 0x100), target_mask=(0xffffff00, 0xffffff00), target_enable=(1, 1))
    steps = [

        # Reset the routing state and check idle outputs.
        (dict(aresetn=0),
         dict(s_awready=(0, 0), s_wready=(0, 0), s_bid=(0, 0), s_bresp=(0, 0), s_bvalid=(0, 0), s_arready=(0,
             0), s_rid=(0, 0), s_rdata=(0, 0), s_rresp=(0, 0), s_rlast=(0, 0), s_rvalid=(0, 0), m_awid=(0, 0),
             m_awaddr=(0, 0), m_awlen=(0, 0), m_awsize=(0, 0), m_awburst=(0, 0), m_awlock=(0, 0), m_awcache=(0,
             0), m_awprot=(0, 0), m_awqos=(0, 0), m_awregion=(0, 0), m_awvalid=(0, 0), m_wdata=(0, 0),
             m_wstrb=(0, 0), m_wlast=(0, 0), m_wvalid=(0, 0), m_bready=(0, 0), m_arid=(0, 0), m_araddr=(0, 0),
             m_arlen=(0, 0), m_arsize=(0, 0), m_arburst=(0, 0), m_arlock=(0, 0), m_arcache=(0, 0), m_arprot=(0,
             0), m_arqos=(0, 0), m_arregion=(0, 0), m_arvalid=(0, 0), m_rready=(0, 0))),
        (dict(),
         dict()),

        # Route early W data, AXI IDs, and responses through independent channel handshakes.
        (dict(s_awvalid=(1, 0), s_awaddr=(20, 0), s_awid=(5, 0), s_awlen=(1, 0), s_awsize=(2, 0), s_awburst=(1,
            0), s_awcache=(5, 0), s_arvalid=(0, 1), s_araddr=(0, 0x130), s_arid=(0, 1), s_arlen=(0, 1),
            s_arsize=(0, 2), s_arburst=(0, 1), s_wvalid=(1, 0), s_wdata=(0x1234567, 0), s_wstrb=(15, 0)),
         dict(s_awready=(1, 0), s_arready=(0, 0), s_wready=(0, 0))),
        (dict(s_arvalid=(0, 1), s_araddr=(0, 0x130), s_arid=(0, 1), s_arlen=(0, 1), s_arsize=(0, 2),
            s_arburst=(0, 1), s_wvalid=(1, 0), s_wdata=(0x1234567, 0), s_wstrb=(15, 0)),
         dict(m_awvalid=(1, 0), m_awaddr=(20, 0), m_awid=(5, 0), m_awlen=(1, 0), m_awcache=(5, 0), s_wready=(0,
             0))),
        (dict(s_arvalid=(0, 1), s_araddr=(0, 0x130), s_arid=(0, 1), s_arlen=(0, 1), s_arsize=(0, 2),
            s_arburst=(0, 1), s_wvalid=(1, 0), s_wdata=(0x1234567, 0), s_wstrb=(15, 0), m_awready=(1, 0)),
         dict(m_awvalid=(1, 0), m_awaddr=(20, 0))),
        (dict(s_arvalid=(0, 1), s_araddr=(0, 0x130), s_arid=(0, 1), s_arlen=(0, 1), s_arsize=(0, 2),
            s_arburst=(0, 1), s_wvalid=(1, 0), s_wdata=(0x1234567, 0), s_wstrb=(15, 0)),
         dict(m_wvalid=(1, 0), m_wdata=(0x1234567, 0), s_wready=(0, 0), m_wlast=(0, 0))),
        (dict(s_arvalid=(0, 1), s_araddr=(0, 0x130), s_arid=(0, 1), s_arlen=(0, 1), s_arsize=(0, 2),
            s_arburst=(0, 1), s_wvalid=(1, 0), s_wdata=(0x1234567, 0), s_wstrb=(15, 0), m_wready=(1, 0)),
         dict(s_wready=(1, 0), m_wlast=(0, 0))),
        (dict(s_arvalid=(0, 1), s_araddr=(0, 0x130), s_arid=(0, 1), s_arlen=(0, 1), s_arsize=(0, 2),
            s_arburst=(0, 1), s_wvalid=(1, 0), s_wdata=(0x1234567, 0), s_wstrb=(15, 0), m_wready=(1, 0),
            s_wlast=(1, 0)),
         dict(s_wready=(1, 0), m_wlast=(1, 0))),
        (dict(s_arvalid=(0, 1), s_araddr=(0, 0x130), s_arid=(0, 1), s_arlen=(0, 1), s_arsize=(0, 2),
            s_arburst=(0, 1), m_bvalid=(1, 1), m_bid=(5, 0)),
         dict(s_bvalid=(1, 0), s_bid=(5, 0), m_bready=(0, 0))),
        (dict(s_arvalid=(0, 1), s_araddr=(0, 0x130), s_arid=(0, 1), s_arlen=(0, 1), s_arsize=(0, 2),
            s_arburst=(0, 1), m_bvalid=(1, 1), m_bid=(5, 0), s_bready=(1, 0)),
         dict(s_bvalid=(1, 0), s_bid=(5, 0), m_bready=(1, 0))),
        (dict(s_arvalid=(0, 1), s_araddr=(0, 0x130), s_arid=(0, 1), s_arlen=(0, 1), s_arsize=(0, 2),
            s_arburst=(0, 1)),
         dict(s_arready=(0, 1))),
        (dict(m_arready=(0, 1)),
         dict(m_arvalid=(0, 1), m_araddr=(0, 0x130), m_arid=(0, 1), m_arlen=(0, 1))),
        (dict(m_rvalid=(0, 1), m_rid=(0, 1), m_rdata=(0, 0xa0a0a0a0)),
         dict(s_rvalid=(0, 1), s_rid=(0, 1), s_rdata=(0, 0xa0a0a0a0), m_rready=(0, 0))),
        (dict(m_rvalid=(0, 1), m_rid=(0, 1), m_rdata=(0, 0xa0a0a0a0), s_rready=(0, 1)),
         dict(s_rvalid=(0, 1), m_rready=(0, 1), s_rlast=(0, 0))),
        (dict(m_rvalid=(0, 1), m_rid=(0, 1), m_rdata=(0, 0xa0a0a0a0), s_rready=(0, 1), m_rlast=(0, 1)),
         dict(s_rvalid=(0, 1), m_rready=(0, 1), s_rlast=(0, 1))),

        # Return one error beat per requested read beat when a burst crosses a window.
        (dict(s_arvalid=(1, 0), s_araddr=(252, 0), s_arid=(5, 0), s_arlen=(2, 0), s_arsize=(2, 0), s_arburst=(1,
            0)),
         dict(s_arready=(1, 0))),
        (dict(),
         dict(s_rvalid=(1, 0), s_rid=(5, 0), s_rresp=(3, 0), s_rlast=(0, 0), m_arvalid=(0, 0))),
        (dict(s_rready=(1, 0)),
         dict(s_rvalid=(1, 0), s_rid=(5, 0), s_rresp=(3, 0), s_rlast=(0, 0), m_arvalid=(0, 0))),
        (dict(s_rready=(1, 0)),
         dict(s_rvalid=(1, 0), s_rid=(5, 0), s_rresp=(3, 0), s_rlast=(0, 0), m_arvalid=(0, 0))),
        (dict(s_rready=(1, 0)),
         dict(s_rvalid=(1, 0), s_rid=(5, 0), s_rresp=(3, 0), s_rlast=(1, 0), m_arvalid=(0, 0))),

        # Consume the rejected write burst before returning its response.
        (dict(s_awvalid=(1, 0), s_awaddr=(0x410, 0), s_awid=(5, 0), s_awlen=(1, 0), s_awsize=(2, 0),
            s_awburst=(1, 0), s_awcache=(5, 0)),
         dict(s_awready=(1, 0))),
        (dict(),
         dict(s_wready=(1, 0), m_wvalid=(0, 0), s_bvalid=(0, 0))),
        (dict(s_wvalid=(1, 0), s_wdata=(0x1234567, 0), s_wstrb=(15, 0)),
         dict(s_wready=(1, 0), m_wvalid=(0, 0))),
        (dict(s_wvalid=(1, 0), s_wdata=(0x1234567, 0), s_wstrb=(15, 0), s_wlast=(1, 0)),
         dict(s_wready=(1, 0), m_wvalid=(0, 0))),
        (dict(),
         dict(s_bvalid=(1, 0), s_bresp=(3, 0), s_bid=(5, 0), m_awvalid=(0, 0))),
        (dict(s_bready=(1, 0)),
         dict(s_bvalid=(1, 0), s_bresp=(3, 0), s_bid=(5, 0), m_awvalid=(0, 0))),

        # Route a WRAP burst and reset while it is outstanding.
        (dict(s_arvalid=(1, 0), s_araddr=(0x11c, 0), s_arsize=(2, 0), s_arlen=(3, 0), s_arburst=(2, 0)),
         dict(s_arready=(1, 0))),
        (dict(),
         dict(m_arvalid=(0, 1), m_araddr=(0, 0x11c), m_arburst=(0, 2))),
        (dict(aresetn=0),
         dict(s_awready=(0, 0), s_wready=(0, 0), s_bid=(0, 0), s_bresp=(0, 0), s_bvalid=(0, 0), s_arready=(0,
             0), s_rid=(0, 0), s_rdata=(0, 0), s_rresp=(0, 0), s_rlast=(0, 0), s_rvalid=(0, 0), m_awid=(0, 0),
             m_awaddr=(0, 0), m_awlen=(0, 0), m_awsize=(0, 0), m_awburst=(0, 0), m_awlock=(0, 0), m_awcache=(0,
             0), m_awprot=(0, 0), m_awqos=(0, 0), m_awregion=(0, 0), m_awvalid=(0, 0), m_wdata=(0, 0),
             m_wstrb=(0, 0), m_wlast=(0, 0), m_wvalid=(0, 0), m_bready=(0, 0), m_arid=(0, 0), m_araddr=(0, 0),
             m_arlen=(0, 0), m_arsize=(0, 0), m_arburst=(0, 0), m_arlock=(0, 0), m_arcache=(0, 0), m_arprot=(0,
             0), m_arqos=(0, 0), m_arregion=(0, 0), m_arvalid=(0, 0), m_rready=(0, 0))),

        # Verify read/write fairness when another initiator sends only reads.
        (dict(s_awvalid=(1, 0), s_awaddr=(0x400, 0), s_awsize=(2, 0), s_arvalid=(1, 1), s_araddr=(0x404, 0x408),
            s_arsize=(2, 2)),
         dict(s_awready=(1, 0), s_arready=(0, 0))),
        (dict(s_awvalid=(1, 0), s_awaddr=(0x400, 0), s_awsize=(2, 0), s_arvalid=(1, 1), s_araddr=(0x404, 0x408),
            s_arsize=(2, 2), s_wvalid=(1, 0), s_wlast=(1, 0)),
         dict(s_wready=(1, 0))),
        (dict(s_awvalid=(1, 0), s_awaddr=(0x400, 0), s_awsize=(2, 0), s_arvalid=(1, 1), s_araddr=(0x404, 0x408),
            s_arsize=(2, 2), s_bready=(1, 0)),
         dict(s_bvalid=(1, 0), s_bresp=(3, 0))),
        (dict(s_awvalid=(1, 0), s_awaddr=(0x400, 0), s_awsize=(2, 0), s_arvalid=(1, 1), s_araddr=(0x404, 0x408),
            s_arsize=(2, 2)),
         dict(s_awready=(0, 0), s_arready=(0, 1))),
        (dict(s_awvalid=(1, 0), s_awaddr=(0x400, 0), s_awsize=(2, 0), s_arvalid=(1, 1), s_araddr=(0x404, 0x408),
            s_arsize=(2, 2), s_rready=(0, 1)),
         dict(s_rvalid=(0, 1), s_rlast=(0, 1), s_rresp=(0, 3))),
        (dict(s_awvalid=(1, 0), s_awaddr=(0x400, 0), s_awsize=(2, 0), s_arvalid=(1, 1), s_araddr=(0x404, 0x408),
            s_arsize=(2, 2)),
         dict(s_awready=(0, 0), s_arready=(1, 0))),
        (dict(s_awvalid=(1, 0), s_awaddr=(0x400, 0), s_awsize=(2, 0), s_arvalid=(1, 1), s_araddr=(0x404, 0x408),
            s_arsize=(2, 2), s_rready=(1, 0)),
         dict(s_rvalid=(1, 0), s_rlast=(1, 0), s_rresp=(3, 0))),
        (dict(aresetn=0),
         dict(s_awready=(0, 0), s_wready=(0, 0), s_bid=(0, 0), s_bresp=(0, 0), s_bvalid=(0, 0), s_arready=(0,
             0), s_rid=(0, 0), s_rdata=(0, 0), s_rresp=(0, 0), s_rlast=(0, 0), s_rvalid=(0, 0), m_awid=(0, 0),
             m_awaddr=(0, 0), m_awlen=(0, 0), m_awsize=(0, 0), m_awburst=(0, 0), m_awlock=(0, 0), m_awcache=(0,
             0), m_awprot=(0, 0), m_awqos=(0, 0), m_awregion=(0, 0), m_awvalid=(0, 0), m_wdata=(0, 0),
             m_wstrb=(0, 0), m_wlast=(0, 0), m_wvalid=(0, 0), m_bready=(0, 0), m_arid=(0, 0), m_araddr=(0, 0),
             m_arlen=(0, 0), m_arsize=(0, 0), m_arburst=(0, 0), m_arlock=(0, 0), m_arcache=(0, 0), m_arprot=(0,
             0), m_arqos=(0, 0), m_arregion=(0, 0), m_arvalid=(0, 0), m_rready=(0, 0))),
        (dict(),
         dict(s_rvalid=(0, 0), s_bvalid=(0, 0))),
    ]
    total += run_case(model, common, steps)

    # ID_WIDTH = 1
    model = PeripheralDesign(masters=2, targets=2, id_width=1)
    common = dict(target_base=(0, 0x100), target_mask=(0xffffff00, 0xffffff00), target_enable=(1, 1))
    steps = [

        # Reset the routing state and check idle outputs.
        (dict(aresetn=0),
         dict(s_awready=(0, 0), s_wready=(0, 0), s_bid=(0, 0), s_bresp=(0, 0), s_bvalid=(0, 0), s_arready=(0,
             0), s_rid=(0, 0), s_rdata=(0, 0), s_rresp=(0, 0), s_rlast=(0, 0), s_rvalid=(0, 0), m_awid=(0, 0),
             m_awaddr=(0, 0), m_awlen=(0, 0), m_awsize=(0, 0), m_awburst=(0, 0), m_awlock=(0, 0), m_awcache=(0,
             0), m_awprot=(0, 0), m_awqos=(0, 0), m_awregion=(0, 0), m_awvalid=(0, 0), m_wdata=(0, 0),
             m_wstrb=(0, 0), m_wlast=(0, 0), m_wvalid=(0, 0), m_bready=(0, 0), m_arid=(0, 0), m_araddr=(0, 0),
             m_arlen=(0, 0), m_arsize=(0, 0), m_arburst=(0, 0), m_arlock=(0, 0), m_arcache=(0, 0), m_arprot=(0,
             0), m_arqos=(0, 0), m_arregion=(0, 0), m_arvalid=(0, 0), m_rready=(0, 0))),
        (dict(),
         dict()),

        # Route early W data, AXI IDs, and responses through independent channel handshakes.
        (dict(s_awvalid=(1, 0), s_awaddr=(20, 0), s_awid=(1, 0), s_awlen=(1, 0), s_awsize=(2, 0), s_awburst=(1,
            0), s_awcache=(5, 0), s_arvalid=(0, 1), s_araddr=(0, 0x130), s_arid=(0, 1), s_arlen=(0, 1),
            s_arsize=(0, 2), s_arburst=(0, 1), s_wvalid=(1, 0), s_wdata=(0x1234567, 0), s_wstrb=(15, 0)),
         dict(s_awready=(1, 0), s_arready=(0, 0), s_wready=(0, 0))),
        (dict(s_arvalid=(0, 1), s_araddr=(0, 0x130), s_arid=(0, 1), s_arlen=(0, 1), s_arsize=(0, 2),
            s_arburst=(0, 1), s_wvalid=(1, 0), s_wdata=(0x1234567, 0), s_wstrb=(15, 0)),
         dict(m_awvalid=(1, 0), m_awaddr=(20, 0), m_awid=(1, 0), m_awlen=(1, 0), m_awcache=(5, 0), s_wready=(0,
             0))),
        (dict(s_arvalid=(0, 1), s_araddr=(0, 0x130), s_arid=(0, 1), s_arlen=(0, 1), s_arsize=(0, 2),
            s_arburst=(0, 1), s_wvalid=(1, 0), s_wdata=(0x1234567, 0), s_wstrb=(15, 0), m_awready=(1, 0)),
         dict(m_awvalid=(1, 0), m_awaddr=(20, 0))),
        (dict(s_arvalid=(0, 1), s_araddr=(0, 0x130), s_arid=(0, 1), s_arlen=(0, 1), s_arsize=(0, 2),
            s_arburst=(0, 1), s_wvalid=(1, 0), s_wdata=(0x1234567, 0), s_wstrb=(15, 0)),
         dict(m_wvalid=(1, 0), m_wdata=(0x1234567, 0), s_wready=(0, 0), m_wlast=(0, 0))),
        (dict(s_arvalid=(0, 1), s_araddr=(0, 0x130), s_arid=(0, 1), s_arlen=(0, 1), s_arsize=(0, 2),
            s_arburst=(0, 1), s_wvalid=(1, 0), s_wdata=(0x1234567, 0), s_wstrb=(15, 0), m_wready=(1, 0)),
         dict(s_wready=(1, 0), m_wlast=(0, 0))),
        (dict(s_arvalid=(0, 1), s_araddr=(0, 0x130), s_arid=(0, 1), s_arlen=(0, 1), s_arsize=(0, 2),
            s_arburst=(0, 1), s_wvalid=(1, 0), s_wdata=(0x1234567, 0), s_wstrb=(15, 0), m_wready=(1, 0),
            s_wlast=(1, 0)),
         dict(s_wready=(1, 0), m_wlast=(1, 0))),
        (dict(s_arvalid=(0, 1), s_araddr=(0, 0x130), s_arid=(0, 1), s_arlen=(0, 1), s_arsize=(0, 2),
            s_arburst=(0, 1), m_bvalid=(1, 1), m_bid=(1, 0)),
         dict(s_bvalid=(1, 0), s_bid=(1, 0), m_bready=(0, 0))),
        (dict(s_arvalid=(0, 1), s_araddr=(0, 0x130), s_arid=(0, 1), s_arlen=(0, 1), s_arsize=(0, 2),
            s_arburst=(0, 1), m_bvalid=(1, 1), m_bid=(1, 0), s_bready=(1, 0)),
         dict(s_bvalid=(1, 0), s_bid=(1, 0), m_bready=(1, 0))),
        (dict(s_arvalid=(0, 1), s_araddr=(0, 0x130), s_arid=(0, 1), s_arlen=(0, 1), s_arsize=(0, 2),
            s_arburst=(0, 1)),
         dict(s_arready=(0, 1))),
        (dict(m_arready=(0, 1)),
         dict(m_arvalid=(0, 1), m_araddr=(0, 0x130), m_arid=(0, 1), m_arlen=(0, 1))),
        (dict(m_rvalid=(0, 1), m_rid=(0, 1), m_rdata=(0, 0xa0a0a0a0)),
         dict(s_rvalid=(0, 1), s_rid=(0, 1), s_rdata=(0, 0xa0a0a0a0), m_rready=(0, 0))),
        (dict(m_rvalid=(0, 1), m_rid=(0, 1), m_rdata=(0, 0xa0a0a0a0), s_rready=(0, 1)),
         dict(s_rvalid=(0, 1), m_rready=(0, 1), s_rlast=(0, 0))),
        (dict(m_rvalid=(0, 1), m_rid=(0, 1), m_rdata=(0, 0xa0a0a0a0), s_rready=(0, 1), m_rlast=(0, 1)),
         dict(s_rvalid=(0, 1), m_rready=(0, 1), s_rlast=(0, 1))),

        # Return one error beat per requested read beat when a burst crosses a window.
        (dict(s_arvalid=(1, 0), s_araddr=(252, 0), s_arid=(1, 0), s_arlen=(2, 0), s_arsize=(2, 0), s_arburst=(1,
            0)),
         dict(s_arready=(1, 0))),
        (dict(),
         dict(s_rvalid=(1, 0), s_rid=(1, 0), s_rresp=(3, 0), s_rlast=(0, 0), m_arvalid=(0, 0))),
        (dict(s_rready=(1, 0)),
         dict(s_rvalid=(1, 0), s_rid=(1, 0), s_rresp=(3, 0), s_rlast=(0, 0), m_arvalid=(0, 0))),
        (dict(s_rready=(1, 0)),
         dict(s_rvalid=(1, 0), s_rid=(1, 0), s_rresp=(3, 0), s_rlast=(0, 0), m_arvalid=(0, 0))),
        (dict(s_rready=(1, 0)),
         dict(s_rvalid=(1, 0), s_rid=(1, 0), s_rresp=(3, 0), s_rlast=(1, 0), m_arvalid=(0, 0))),

        # Consume the rejected write burst before returning its response.
        (dict(s_awvalid=(1, 0), s_awaddr=(0x410, 0), s_awid=(1, 0), s_awlen=(1, 0), s_awsize=(2, 0),
            s_awburst=(1, 0), s_awcache=(5, 0)),
         dict(s_awready=(1, 0))),
        (dict(),
         dict(s_wready=(1, 0), m_wvalid=(0, 0), s_bvalid=(0, 0))),
        (dict(s_wvalid=(1, 0), s_wdata=(0x1234567, 0), s_wstrb=(15, 0)),
         dict(s_wready=(1, 0), m_wvalid=(0, 0))),
        (dict(s_wvalid=(1, 0), s_wdata=(0x1234567, 0), s_wstrb=(15, 0), s_wlast=(1, 0)),
         dict(s_wready=(1, 0), m_wvalid=(0, 0))),
        (dict(),
         dict(s_bvalid=(1, 0), s_bresp=(3, 0), s_bid=(1, 0), m_awvalid=(0, 0))),
        (dict(s_bready=(1, 0)),
         dict(s_bvalid=(1, 0), s_bresp=(3, 0), s_bid=(1, 0), m_awvalid=(0, 0))),

        # Route a WRAP burst and reset while it is outstanding.
        (dict(s_arvalid=(1, 0), s_araddr=(0x11c, 0), s_arsize=(2, 0), s_arlen=(3, 0), s_arburst=(2, 0)),
         dict(s_arready=(1, 0))),
        (dict(),
         dict(m_arvalid=(0, 1), m_araddr=(0, 0x11c), m_arburst=(0, 2))),
        (dict(aresetn=0),
         dict(s_awready=(0, 0), s_wready=(0, 0), s_bid=(0, 0), s_bresp=(0, 0), s_bvalid=(0, 0), s_arready=(0,
             0), s_rid=(0, 0), s_rdata=(0, 0), s_rresp=(0, 0), s_rlast=(0, 0), s_rvalid=(0, 0), m_awid=(0, 0),
             m_awaddr=(0, 0), m_awlen=(0, 0), m_awsize=(0, 0), m_awburst=(0, 0), m_awlock=(0, 0), m_awcache=(0,
             0), m_awprot=(0, 0), m_awqos=(0, 0), m_awregion=(0, 0), m_awvalid=(0, 0), m_wdata=(0, 0),
             m_wstrb=(0, 0), m_wlast=(0, 0), m_wvalid=(0, 0), m_bready=(0, 0), m_arid=(0, 0), m_araddr=(0, 0),
             m_arlen=(0, 0), m_arsize=(0, 0), m_arburst=(0, 0), m_arlock=(0, 0), m_arcache=(0, 0), m_arprot=(0,
             0), m_arqos=(0, 0), m_arregion=(0, 0), m_arvalid=(0, 0), m_rready=(0, 0))),

        # Verify read/write fairness when another initiator sends only reads.
        (dict(s_awvalid=(1, 0), s_awaddr=(0x400, 0), s_awsize=(2, 0), s_arvalid=(1, 1), s_araddr=(0x404, 0x408),
            s_arsize=(2, 2)),
         dict(s_awready=(1, 0), s_arready=(0, 0))),
        (dict(s_awvalid=(1, 0), s_awaddr=(0x400, 0), s_awsize=(2, 0), s_arvalid=(1, 1), s_araddr=(0x404, 0x408),
            s_arsize=(2, 2), s_wvalid=(1, 0), s_wlast=(1, 0)),
         dict(s_wready=(1, 0))),
        (dict(s_awvalid=(1, 0), s_awaddr=(0x400, 0), s_awsize=(2, 0), s_arvalid=(1, 1), s_araddr=(0x404, 0x408),
            s_arsize=(2, 2), s_bready=(1, 0)),
         dict(s_bvalid=(1, 0), s_bresp=(3, 0))),
        (dict(s_awvalid=(1, 0), s_awaddr=(0x400, 0), s_awsize=(2, 0), s_arvalid=(1, 1), s_araddr=(0x404, 0x408),
            s_arsize=(2, 2)),
         dict(s_awready=(0, 0), s_arready=(0, 1))),
        (dict(s_awvalid=(1, 0), s_awaddr=(0x400, 0), s_awsize=(2, 0), s_arvalid=(1, 1), s_araddr=(0x404, 0x408),
            s_arsize=(2, 2), s_rready=(0, 1)),
         dict(s_rvalid=(0, 1), s_rlast=(0, 1), s_rresp=(0, 3))),
        (dict(s_awvalid=(1, 0), s_awaddr=(0x400, 0), s_awsize=(2, 0), s_arvalid=(1, 1), s_araddr=(0x404, 0x408),
            s_arsize=(2, 2)),
         dict(s_awready=(0, 0), s_arready=(1, 0))),
        (dict(s_awvalid=(1, 0), s_awaddr=(0x400, 0), s_awsize=(2, 0), s_arvalid=(1, 1), s_araddr=(0x404, 0x408),
            s_arsize=(2, 2), s_rready=(1, 0)),
         dict(s_rvalid=(1, 0), s_rlast=(1, 0), s_rresp=(3, 0))),
        (dict(aresetn=0),
         dict(s_awready=(0, 0), s_wready=(0, 0), s_bid=(0, 0), s_bresp=(0, 0), s_bvalid=(0, 0), s_arready=(0,
             0), s_rid=(0, 0), s_rdata=(0, 0), s_rresp=(0, 0), s_rlast=(0, 0), s_rvalid=(0, 0), m_awid=(0, 0),
             m_awaddr=(0, 0), m_awlen=(0, 0), m_awsize=(0, 0), m_awburst=(0, 0), m_awlock=(0, 0), m_awcache=(0,
             0), m_awprot=(0, 0), m_awqos=(0, 0), m_awregion=(0, 0), m_awvalid=(0, 0), m_wdata=(0, 0),
             m_wstrb=(0, 0), m_wlast=(0, 0), m_wvalid=(0, 0), m_bready=(0, 0), m_arid=(0, 0), m_araddr=(0, 0),
             m_arlen=(0, 0), m_arsize=(0, 0), m_arburst=(0, 0), m_arlock=(0, 0), m_arcache=(0, 0), m_arprot=(0,
             0), m_arqos=(0, 0), m_arregion=(0, 0), m_arvalid=(0, 0), m_rready=(0, 0))),
        (dict(),
         dict(s_rvalid=(0, 0), s_bvalid=(0, 0))),
    ]
    total += run_case(model, common, steps)

    print(f"AXI4 MSI passed {total} cycles.")


if __name__ == "__main__":
    main()
