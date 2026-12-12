// Copyright (c) 2020-2024 by the author(s)                                      //
//                                                                               //
// Permission is hereby granted, free of charge, to any person obtaining a copy  //
// of this software and associated documentation files (the "Software"), to deal //
// in the Software without restriction, including without limitation the rights  //
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell     //
// copies of the Software, and to permit persons to whom the Software is         //
// furnished to do so, subject to the following conditions:                      //
//                                                                               //
// The above copyright notice and this permission notice shall be included in    //
// all copies or substantial portions of the Software.                           //
//                                                                               //
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR    //
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,      //
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE   //
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER        //
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, //
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN     //
// THE SOFTWARE.                                                                 //
//                                                                               //
// ============================================================================= //
// Author(s):                                                                    //
//   Paco Reina Campo <pacoreinacampo@queenfield.tech>                           //
//                                                                               //
///////////////////////////////////////////////////////////////////////////////////

#include "../../../library/core/axi4/peripheral_design.hpp"

#include <algorithm>
#include <cstdio>
#include <cstdlib>
#include <stdexcept>
#include <vector>

using namespace mpsoc::msi::axi4;

#define CHECK(expr)                                                                                \
    do {                                                                                           \
        if (!(expr)) {                                                                             \
            std::fprintf(stderr, "MSI / AXI4:%d: %s\n", __LINE__, #expr);                          \
            return EXIT_FAILURE;                                                                   \
        }                                                                                          \
    } while (0)

static bool same_master_signals(const InitiatorOutput &a, const InitiatorOutput &b)
{
    return a.awready == b.awready && a.wready == b.wready && a.bid == b.bid && a.bresp == b.bresp &&
           a.bvalid == b.bvalid && a.arready == b.arready && a.rid == b.rid && a.rdata == b.rdata &&
           a.rresp == b.rresp && a.rlast == b.rlast && a.rvalid == b.rvalid;
}

static bool same_target_signals(const TargetOutput &a, const TargetOutput &b)
{
    return a.awid == b.awid && a.awaddr == b.awaddr && a.awlen == b.awlen && a.awsize == b.awsize &&
           a.awburst == b.awburst && a.awlock == b.awlock && a.awcache == b.awcache &&
           a.awprot == b.awprot && a.awqos == b.awqos && a.awregion == b.awregion &&
           a.awvalid == b.awvalid && a.wdata == b.wdata && a.wstrb == b.wstrb &&
           a.wlast == b.wlast && a.wvalid == b.wvalid && a.bready == b.bready && a.arid == b.arid &&
           a.araddr == b.araddr && a.arlen == b.arlen && a.arsize == b.arsize &&
           a.arburst == b.arburst && a.arlock == b.arlock && a.arcache == b.arcache &&
           a.arprot == b.arprot && a.arqos == b.arqos && a.arregion == b.arregion &&
           a.arvalid == b.arvalid && a.rready == b.rready;
}

int main()
{
    bool rejected = false;
    try {
        PeripheralDesign invalid(0, 2);
    } catch (const std::invalid_argument &) {
        rejected = true;
    }
    CHECK(rejected);

    PeripheralDesign model;
    std::vector<InitiatorInput> initiators(2);
    std::vector<TargetInput> targets(2);
    std::vector<InitiatorOutput> master(2), preview_master(2);
    std::vector<TargetOutput> target(2), preview_target(2);

    /* Reset and verify the routed transaction. */
    std::fill(initiators.begin(), initiators.end(), InitiatorInput{});
    std::fill(targets.begin(), targets.end(), TargetInput{});
    CHECK(model.evaluate(true, initiators, targets, preview_master, preview_target));
    CHECK(model.tick(true, initiators, targets, master, target));
    CHECK(std::equal(master.begin(), master.end(), preview_master.begin(), same_master_signals));
    CHECK(std::equal(target.begin(), target.end(), preview_target.begin(), same_target_signals));
    std::fill(initiators.begin(), initiators.end(), InitiatorInput{});
    std::fill(targets.begin(), targets.end(), TargetInput{});
    targets[0].enable = UINT32_C(1);
    targets[1].enable = UINT32_C(1);
    targets[0].base = UINT32_C(256);
    targets[1].base = UINT32_C(512);
    targets[0].mask = UINT32_C(4294967040);
    targets[1].mask = UINT32_C(4294967040);
    initiators[0].arvalid = UINT32_C(1);
    initiators[0].araddr = UINT32_C(516);
    initiators[0].arsize = UINT32_C(2);
    initiators[0].arburst = UINT32_C(1);
    initiators[0].arid = UINT32_C(3);
    initiators[0].rready = UINT32_C(1);
    targets[0].arready = UINT32_C(1);
    targets[1].arready = UINT32_C(1);
    targets[1].rvalid = UINT32_C(1);
    targets[1].rlast = UINT32_C(1);
    targets[1].rid = UINT32_C(3);
    targets[1].rdata = UINT32_C(4660);
    CHECK(model.evaluate(false, initiators, targets, preview_master, preview_target));
    CHECK(model.tick(false, initiators, targets, master, target));
    CHECK(std::equal(master.begin(), master.end(), preview_master.begin(), same_master_signals));
    CHECK(std::equal(target.begin(), target.end(), preview_target.begin(), same_target_signals));
    CHECK(master[0].arready == UINT32_C(1));
    CHECK(model.evaluate(false, initiators, targets, preview_master, preview_target));
    CHECK(model.tick(false, initiators, targets, master, target));
    CHECK(std::equal(master.begin(), master.end(), preview_master.begin(), same_master_signals));
    CHECK(std::equal(target.begin(), target.end(), preview_target.begin(), same_target_signals));
    CHECK(target[1].arid == UINT32_C(3));
    CHECK(target[1].araddr == UINT32_C(516));
    CHECK(target[1].arsize == UINT32_C(2));
    CHECK(target[1].arburst == UINT32_C(1));
    CHECK(target[1].arvalid == UINT32_C(1));
    CHECK(model.evaluate(false, initiators, targets, preview_master, preview_target));
    CHECK(model.tick(false, initiators, targets, master, target));
    CHECK(std::equal(master.begin(), master.end(), preview_master.begin(), same_master_signals));
    CHECK(std::equal(target.begin(), target.end(), preview_target.begin(), same_target_signals));
    CHECK(master[0].rid == UINT32_C(3));
    CHECK(master[0].rdata == UINT32_C(4660));
    CHECK(master[0].rlast == UINT32_C(1));
    CHECK(master[0].rvalid == UINT32_C(1));
    CHECK(target[1].rready == UINT32_C(1));
    CHECK(model.evaluate(false, initiators, targets, preview_master, preview_target));
    CHECK(model.tick(false, initiators, targets, master, target));
    CHECK(std::equal(master.begin(), master.end(), preview_master.begin(), same_master_signals));
    CHECK(std::equal(target.begin(), target.end(), preview_target.begin(), same_target_signals));
    CHECK(master[0].arready == UINT32_C(1));
    CHECK(model.evaluate(false, initiators, targets, preview_master, preview_target));
    CHECK(model.tick(false, initiators, targets, master, target));
    CHECK(std::equal(master.begin(), master.end(), preview_master.begin(), same_master_signals));
    CHECK(std::equal(target.begin(), target.end(), preview_target.begin(), same_target_signals));
    CHECK(target[1].arid == UINT32_C(3));
    CHECK(target[1].araddr == UINT32_C(516));
    CHECK(target[1].arsize == UINT32_C(2));
    CHECK(target[1].arburst == UINT32_C(1));
    CHECK(target[1].arvalid == UINT32_C(1));

    /* Reset and verify the response to an unmapped address. */
    std::fill(initiators.begin(), initiators.end(), InitiatorInput{});
    std::fill(targets.begin(), targets.end(), TargetInput{});
    CHECK(model.evaluate(true, initiators, targets, preview_master, preview_target));
    CHECK(model.tick(true, initiators, targets, master, target));
    CHECK(std::equal(master.begin(), master.end(), preview_master.begin(), same_master_signals));
    CHECK(std::equal(target.begin(), target.end(), preview_target.begin(), same_target_signals));
    std::fill(initiators.begin(), initiators.end(), InitiatorInput{});
    std::fill(targets.begin(), targets.end(), TargetInput{});
    targets[0].enable = UINT32_C(1);
    targets[1].enable = UINT32_C(1);
    targets[0].base = UINT32_C(256);
    targets[1].base = UINT32_C(512);
    targets[0].mask = UINT32_C(4294967040);
    targets[1].mask = UINT32_C(4294967040);
    initiators[0].arvalid = UINT32_C(1);
    initiators[0].araddr = UINT32_C(772);
    initiators[0].arsize = UINT32_C(2);
    initiators[0].arburst = UINT32_C(1);
    initiators[0].arid = UINT32_C(3);
    initiators[0].rready = UINT32_C(1);
    targets[0].arready = UINT32_C(1);
    targets[1].arready = UINT32_C(1);
    targets[1].rvalid = UINT32_C(1);
    targets[1].rlast = UINT32_C(1);
    targets[1].rid = UINT32_C(3);
    targets[1].rdata = UINT32_C(4660);
    CHECK(model.evaluate(false, initiators, targets, preview_master, preview_target));
    CHECK(model.tick(false, initiators, targets, master, target));
    CHECK(std::equal(master.begin(), master.end(), preview_master.begin(), same_master_signals));
    CHECK(std::equal(target.begin(), target.end(), preview_target.begin(), same_target_signals));
    CHECK(master[0].arready == UINT32_C(1));
    CHECK(model.evaluate(false, initiators, targets, preview_master, preview_target));
    CHECK(model.tick(false, initiators, targets, master, target));
    CHECK(std::equal(master.begin(), master.end(), preview_master.begin(), same_master_signals));
    CHECK(std::equal(target.begin(), target.end(), preview_target.begin(), same_target_signals));
    CHECK(master[0].rid == UINT32_C(3));
    CHECK(master[0].rresp == UINT32_C(3));
    CHECK(master[0].rlast == UINT32_C(1));
    CHECK(master[0].rvalid == UINT32_C(1));
    CHECK(model.evaluate(false, initiators, targets, preview_master, preview_target));
    CHECK(model.tick(false, initiators, targets, master, target));
    CHECK(std::equal(master.begin(), master.end(), preview_master.begin(), same_master_signals));
    CHECK(std::equal(target.begin(), target.end(), preview_target.begin(), same_target_signals));
    CHECK(master[0].arready == UINT32_C(1));
    CHECK(model.evaluate(false, initiators, targets, preview_master, preview_target));
    CHECK(model.tick(false, initiators, targets, master, target));
    CHECK(std::equal(master.begin(), master.end(), preview_master.begin(), same_master_signals));
    CHECK(std::equal(target.begin(), target.end(), preview_target.begin(), same_target_signals));
    CHECK(master[0].rid == UINT32_C(3));
    CHECK(master[0].rresp == UINT32_C(3));
    CHECK(master[0].rlast == UINT32_C(1));
    CHECK(master[0].rvalid == UINT32_C(1));
    CHECK(model.evaluate(false, initiators, targets, preview_master, preview_target));
    CHECK(model.tick(false, initiators, targets, master, target));
    CHECK(std::equal(master.begin(), master.end(), preview_master.begin(), same_master_signals));
    CHECK(std::equal(target.begin(), target.end(), preview_target.begin(), same_target_signals));
    CHECK(master[0].arready == UINT32_C(1));
    std::puts("MSI / AXI4 passed");
    return EXIT_SUCCESS;
}
