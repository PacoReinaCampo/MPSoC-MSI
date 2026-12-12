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

#include "../../../library/core/tl/peripheral_design.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define CHECK(expr)                                                                                \
    do {                                                                                           \
        if (!(expr)) {                                                                             \
            fprintf(stderr, "MSI / TL:%d: %s\n", __LINE__, #expr);                                 \
            peripheral_destroy(model);                                                             \
            return EXIT_FAILURE;                                                                   \
        }                                                                                          \
    } while (0)

int main(void)
{
    peripheral_design *model = peripheral_create(2, 2, 4, false);
    peripheral_initiator_input initiators[2];
    peripheral_target_input targets[2];
    peripheral_initiator_output master[2], preview_master[2];
    peripheral_target_output target[2], preview_target[2];
    CHECK(model != NULL);

    /* Reset and verify the routed transaction. */
    memset(initiators, 0, sizeof(initiators));
    memset(targets, 0, sizeof(targets));
    CHECK(peripheral_evaluate(model, true, initiators, targets, preview_master, preview_target));
    CHECK(peripheral_tick(model, true, initiators, targets, master, target));
    CHECK(memcmp(master, preview_master, sizeof(master)) == 0);
    CHECK(memcmp(target, preview_target, sizeof(target)) == 0);
    memset(initiators, 0, sizeof(initiators));
    memset(targets, 0, sizeof(targets));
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
    CHECK(peripheral_evaluate(model, false, initiators, targets, preview_master, preview_target));
    CHECK(peripheral_tick(model, false, initiators, targets, master, target));
    CHECK(memcmp(master, preview_master, sizeof(master)) == 0);
    CHECK(memcmp(target, preview_target, sizeof(target)) == 0);
    CHECK(master[0].a_ready == UINT32_C(1));
    CHECK(peripheral_evaluate(model, false, initiators, targets, preview_master, preview_target));
    CHECK(peripheral_tick(model, false, initiators, targets, master, target));
    CHECK(memcmp(master, preview_master, sizeof(master)) == 0);
    CHECK(memcmp(target, preview_target, sizeof(target)) == 0);
    CHECK(target[1].a_valid == UINT32_C(1));
    CHECK(target[1].a_opcode == UINT32_C(4));
    CHECK(target[1].a_size == UINT32_C(2));
    CHECK(target[1].a_address == UINT32_C(516));
    CHECK(target[1].a_mask == UINT32_C(15));
    CHECK(peripheral_evaluate(model, false, initiators, targets, preview_master, preview_target));
    CHECK(peripheral_tick(model, false, initiators, targets, master, target));
    CHECK(memcmp(master, preview_master, sizeof(master)) == 0);
    CHECK(memcmp(target, preview_target, sizeof(target)) == 0);
    CHECK(master[0].d_valid == UINT32_C(1));
    CHECK(master[0].d_opcode == UINT32_C(1));
    CHECK(master[0].d_size == UINT32_C(2));
    CHECK(master[0].d_data == UINT32_C(4660));
    CHECK(target[1].d_ready == UINT32_C(1));
    CHECK(peripheral_evaluate(model, false, initiators, targets, preview_master, preview_target));
    CHECK(peripheral_tick(model, false, initiators, targets, master, target));
    CHECK(memcmp(master, preview_master, sizeof(master)) == 0);
    CHECK(memcmp(target, preview_target, sizeof(target)) == 0);
    CHECK(master[0].a_ready == UINT32_C(1));
    CHECK(peripheral_evaluate(model, false, initiators, targets, preview_master, preview_target));
    CHECK(peripheral_tick(model, false, initiators, targets, master, target));
    CHECK(memcmp(master, preview_master, sizeof(master)) == 0);
    CHECK(memcmp(target, preview_target, sizeof(target)) == 0);
    CHECK(target[1].a_valid == UINT32_C(1));
    CHECK(target[1].a_opcode == UINT32_C(4));
    CHECK(target[1].a_size == UINT32_C(2));
    CHECK(target[1].a_address == UINT32_C(516));
    CHECK(target[1].a_mask == UINT32_C(15));

    /* Reset and verify the response to an unmapped address. */
    memset(initiators, 0, sizeof(initiators));
    memset(targets, 0, sizeof(targets));
    CHECK(peripheral_evaluate(model, true, initiators, targets, preview_master, preview_target));
    CHECK(peripheral_tick(model, true, initiators, targets, master, target));
    CHECK(memcmp(master, preview_master, sizeof(master)) == 0);
    CHECK(memcmp(target, preview_target, sizeof(target)) == 0);
    memset(initiators, 0, sizeof(initiators));
    memset(targets, 0, sizeof(targets));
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
    CHECK(peripheral_evaluate(model, false, initiators, targets, preview_master, preview_target));
    CHECK(peripheral_tick(model, false, initiators, targets, master, target));
    CHECK(memcmp(master, preview_master, sizeof(master)) == 0);
    CHECK(memcmp(target, preview_target, sizeof(target)) == 0);
    CHECK(master[0].a_ready == UINT32_C(1));
    CHECK(peripheral_evaluate(model, false, initiators, targets, preview_master, preview_target));
    CHECK(peripheral_tick(model, false, initiators, targets, master, target));
    CHECK(memcmp(master, preview_master, sizeof(master)) == 0);
    CHECK(memcmp(target, preview_target, sizeof(target)) == 0);
    CHECK(master[0].d_valid == UINT32_C(1));
    CHECK(master[0].d_opcode == UINT32_C(1));
    CHECK(master[0].d_size == UINT32_C(2));
    CHECK(master[0].d_denied == UINT32_C(1));
    CHECK(master[0].d_corrupt == UINT32_C(1));
    CHECK(peripheral_evaluate(model, false, initiators, targets, preview_master, preview_target));
    CHECK(peripheral_tick(model, false, initiators, targets, master, target));
    CHECK(memcmp(master, preview_master, sizeof(master)) == 0);
    CHECK(memcmp(target, preview_target, sizeof(target)) == 0);
    CHECK(master[0].a_ready == UINT32_C(1));
    CHECK(peripheral_evaluate(model, false, initiators, targets, preview_master, preview_target));
    CHECK(peripheral_tick(model, false, initiators, targets, master, target));
    CHECK(memcmp(master, preview_master, sizeof(master)) == 0);
    CHECK(memcmp(target, preview_target, sizeof(target)) == 0);
    CHECK(master[0].d_valid == UINT32_C(1));
    CHECK(master[0].d_opcode == UINT32_C(1));
    CHECK(master[0].d_size == UINT32_C(2));
    CHECK(master[0].d_denied == UINT32_C(1));
    CHECK(master[0].d_corrupt == UINT32_C(1));
    CHECK(peripheral_evaluate(model, false, initiators, targets, preview_master, preview_target));
    CHECK(peripheral_tick(model, false, initiators, targets, master, target));
    CHECK(memcmp(master, preview_master, sizeof(master)) == 0);
    CHECK(memcmp(target, preview_target, sizeof(target)) == 0);
    CHECK(master[0].a_ready == UINT32_C(1));
    peripheral_destroy(model);
    puts("MSI / TL passed");
    return EXIT_SUCCESS;
}
