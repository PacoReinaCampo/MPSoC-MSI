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

#include "../../../library/core/tl/peripheral_design.hpp"

#include <algorithm>
#include <cstdio>
#include <cstdlib>
#include <stdexcept>
#include <vector>

using namespace mpsoc::msi::tl;

#define CHECK(expr)                                                                                \
    do {                                                                                           \
        if (!(expr)) {                                                                             \
            std::fprintf(stderr, "MSI / TL:%d: %s\n", __LINE__, #expr);                            \
            return EXIT_FAILURE;                                                                   \
        }                                                                                          \
    } while (0)

static bool same_master_signals(const InitiatorOutput &a, const InitiatorOutput &b)
{
    return a.a_ready == b.a_ready && a.d_valid == b.d_valid && a.d_opcode == b.d_opcode &&
           a.d_param == b.d_param && a.d_size == b.d_size && a.d_source == b.d_source &&
           a.d_sink == b.d_sink && a.d_denied == b.d_denied && a.d_data == b.d_data &&
           a.d_corrupt == b.d_corrupt;
}

static bool same_target_signals(const TargetOutput &a, const TargetOutput &b)
{
    return a.a_valid == b.a_valid && a.a_opcode == b.a_opcode && a.a_param == b.a_param &&
           a.a_size == b.a_size && a.a_source == b.a_source && a.a_address == b.a_address &&
           a.a_mask == b.a_mask && a.a_data == b.a_data && a.a_corrupt == b.a_corrupt &&
           a.d_ready == b.d_ready;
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
    initiators[0].a_valid = UINT32_C(1);
    initiators[0].a_opcode = UINT32_C(4);
    initiators[0].a_size = UINT32_C(2);
    initiators[0].a_mask = UINT32_C(15);
    initiators[0].a_address = UINT32_C(516);
    initiators[0].d_ready = UINT32_C(1);
    targets[0].a_ready = UINT32_C(1);
    targets[1].a_ready = UINT32_C(1);
    targets[1].d_valid = UINT32_C(1);
    targets[1].d_opcode = UINT32_C(1);
    targets[1].d_size = UINT32_C(2);
    targets[1].d_data = UINT32_C(4660);
    CHECK(model.evaluate(false, initiators, targets, preview_master, preview_target));
    CHECK(model.tick(false, initiators, targets, master, target));
    CHECK(std::equal(master.begin(), master.end(), preview_master.begin(), same_master_signals));
    CHECK(std::equal(target.begin(), target.end(), preview_target.begin(), same_target_signals));
    CHECK(master[0].a_ready == UINT32_C(1));
    CHECK(model.evaluate(false, initiators, targets, preview_master, preview_target));
    CHECK(model.tick(false, initiators, targets, master, target));
    CHECK(std::equal(master.begin(), master.end(), preview_master.begin(), same_master_signals));
    CHECK(std::equal(target.begin(), target.end(), preview_target.begin(), same_target_signals));
    CHECK(target[1].a_valid == UINT32_C(1));
    CHECK(target[1].a_opcode == UINT32_C(4));
    CHECK(target[1].a_size == UINT32_C(2));
    CHECK(target[1].a_address == UINT32_C(516));
    CHECK(target[1].a_mask == UINT32_C(15));
    CHECK(model.evaluate(false, initiators, targets, preview_master, preview_target));
    CHECK(model.tick(false, initiators, targets, master, target));
    CHECK(std::equal(master.begin(), master.end(), preview_master.begin(), same_master_signals));
    CHECK(std::equal(target.begin(), target.end(), preview_target.begin(), same_target_signals));
    CHECK(master[0].d_valid == UINT32_C(1));
    CHECK(master[0].d_opcode == UINT32_C(1));
    CHECK(master[0].d_size == UINT32_C(2));
    CHECK(master[0].d_data == UINT32_C(4660));
    CHECK(target[1].d_ready == UINT32_C(1));
    CHECK(model.evaluate(false, initiators, targets, preview_master, preview_target));
    CHECK(model.tick(false, initiators, targets, master, target));
    CHECK(std::equal(master.begin(), master.end(), preview_master.begin(), same_master_signals));
    CHECK(std::equal(target.begin(), target.end(), preview_target.begin(), same_target_signals));
    CHECK(master[0].a_ready == UINT32_C(1));
    CHECK(model.evaluate(false, initiators, targets, preview_master, preview_target));
    CHECK(model.tick(false, initiators, targets, master, target));
    CHECK(std::equal(master.begin(), master.end(), preview_master.begin(), same_master_signals));
    CHECK(std::equal(target.begin(), target.end(), preview_target.begin(), same_target_signals));
    CHECK(target[1].a_valid == UINT32_C(1));
    CHECK(target[1].a_opcode == UINT32_C(4));
    CHECK(target[1].a_size == UINT32_C(2));
    CHECK(target[1].a_address == UINT32_C(516));
    CHECK(target[1].a_mask == UINT32_C(15));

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
    initiators[0].a_valid = UINT32_C(1);
    initiators[0].a_opcode = UINT32_C(4);
    initiators[0].a_size = UINT32_C(2);
    initiators[0].a_mask = UINT32_C(15);
    initiators[0].a_address = UINT32_C(772);
    initiators[0].d_ready = UINT32_C(1);
    targets[0].a_ready = UINT32_C(1);
    targets[1].a_ready = UINT32_C(1);
    targets[1].d_valid = UINT32_C(1);
    targets[1].d_opcode = UINT32_C(1);
    targets[1].d_size = UINT32_C(2);
    targets[1].d_data = UINT32_C(4660);
    CHECK(model.evaluate(false, initiators, targets, preview_master, preview_target));
    CHECK(model.tick(false, initiators, targets, master, target));
    CHECK(std::equal(master.begin(), master.end(), preview_master.begin(), same_master_signals));
    CHECK(std::equal(target.begin(), target.end(), preview_target.begin(), same_target_signals));
    CHECK(master[0].a_ready == UINT32_C(1));
    CHECK(model.evaluate(false, initiators, targets, preview_master, preview_target));
    CHECK(model.tick(false, initiators, targets, master, target));
    CHECK(std::equal(master.begin(), master.end(), preview_master.begin(), same_master_signals));
    CHECK(std::equal(target.begin(), target.end(), preview_target.begin(), same_target_signals));
    CHECK(master[0].d_valid == UINT32_C(1));
    CHECK(master[0].d_opcode == UINT32_C(1));
    CHECK(master[0].d_size == UINT32_C(2));
    CHECK(master[0].d_denied == UINT32_C(1));
    CHECK(master[0].d_corrupt == UINT32_C(1));
    CHECK(model.evaluate(false, initiators, targets, preview_master, preview_target));
    CHECK(model.tick(false, initiators, targets, master, target));
    CHECK(std::equal(master.begin(), master.end(), preview_master.begin(), same_master_signals));
    CHECK(std::equal(target.begin(), target.end(), preview_target.begin(), same_target_signals));
    CHECK(master[0].a_ready == UINT32_C(1));
    CHECK(model.evaluate(false, initiators, targets, preview_master, preview_target));
    CHECK(model.tick(false, initiators, targets, master, target));
    CHECK(std::equal(master.begin(), master.end(), preview_master.begin(), same_master_signals));
    CHECK(std::equal(target.begin(), target.end(), preview_target.begin(), same_target_signals));
    CHECK(master[0].d_valid == UINT32_C(1));
    CHECK(master[0].d_opcode == UINT32_C(1));
    CHECK(master[0].d_size == UINT32_C(2));
    CHECK(master[0].d_denied == UINT32_C(1));
    CHECK(master[0].d_corrupt == UINT32_C(1));
    CHECK(model.evaluate(false, initiators, targets, preview_master, preview_target));
    CHECK(model.tick(false, initiators, targets, master, target));
    CHECK(std::equal(master.begin(), master.end(), preview_master.begin(), same_master_signals));
    CHECK(std::equal(target.begin(), target.end(), preview_target.begin(), same_target_signals));
    CHECK(master[0].a_ready == UINT32_C(1));
    std::puts("MSI / TL passed");
    return EXIT_SUCCESS;
}
