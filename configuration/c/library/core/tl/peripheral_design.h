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


#ifndef MPSOC_MSI_TL_PERIPHERAL_DESIGN_H
#define MPSOC_MSI_TL_PERIPHERAL_DESIGN_H
#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct peripheral_design peripheral_design;

typedef struct {
    uint32_t a_valid;
    uint32_t a_opcode;
    uint32_t a_param;
    uint32_t a_size;
    uint32_t a_source;
    uint32_t a_address;
    uint32_t a_mask;
    uint32_t a_data;
    uint32_t a_corrupt;
    uint32_t d_ready;
} peripheral_initiator_input;

typedef struct {
    uint32_t a_ready;
    uint32_t d_valid;
    uint32_t d_opcode;
    uint32_t d_param;
    uint32_t d_size;
    uint32_t d_source;
    uint32_t d_sink;
    uint32_t d_denied;
    uint32_t d_data;
    uint32_t d_corrupt;
    uint32_t base;
    uint32_t mask;
    uint32_t enable;
} peripheral_target_input;

typedef struct {
    uint32_t a_ready;
    uint32_t d_valid;
    uint32_t d_opcode;
    uint32_t d_param;
    uint32_t d_size;
    uint32_t d_source;
    uint32_t d_sink;
    uint32_t d_denied;
    uint32_t d_data;
    uint32_t d_corrupt;
} peripheral_initiator_output;

typedef struct {
    uint32_t a_valid;
    uint32_t a_opcode;
    uint32_t a_param;
    uint32_t a_size;
    uint32_t a_source;
    uint32_t a_address;
    uint32_t a_mask;
    uint32_t a_data;
    uint32_t a_corrupt;
    uint32_t d_ready;
} peripheral_target_output;

/* Allocate a configurable interconnect. ID width is used for AXI4 and TileLink. */
peripheral_design *peripheral_create(int masters, int targets, unsigned id_width,
                                     bool word_addressed);
void peripheral_destroy(peripheral_design *model);

/* Supply one input and output entry per configured initiator and target.
 * The reset argument is active high. Evaluate leaves arbitration and channel state unchanged.
 * False reports an invalid signal width or missing input/output storage. */
bool peripheral_evaluate(peripheral_design *model, bool reset,
                         const peripheral_initiator_input *initiators,
                         const peripheral_target_input *targets,
                         peripheral_initiator_output *initiator_out,
                         peripheral_target_output *target_out);
bool peripheral_tick(peripheral_design *model, bool reset,
                     const peripheral_initiator_input *initiators,
                     const peripheral_target_input *targets,
                     peripheral_initiator_output *initiator_out,
                     peripheral_target_output *target_out);

#ifdef __cplusplus
}
#endif
#endif /* MPSOC_MSI_TL_PERIPHERAL_DESIGN_H */
