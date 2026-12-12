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


#ifndef MPSOC_MSI_AHB4_PERIPHERAL_DESIGN_H
#define MPSOC_MSI_AHB4_PERIPHERAL_DESIGN_H
#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct peripheral_design peripheral_design;

typedef struct {
    uint32_t hsel;
    uint32_t haddr;
    uint32_t htrans;
    uint32_t hwrite;
    uint32_t hsize;
    uint32_t hburst;
    uint32_t hprot;
    uint32_t hmastlock;
    uint32_t hwdata;
    uint32_t hready;
} peripheral_initiator_input;

typedef struct {
    uint32_t hrdata;
    uint32_t hreadyout;
    uint32_t hresp;
    uint32_t base;
    uint32_t mask;
    uint32_t enable;
} peripheral_target_input;

typedef struct {
    uint32_t hrdata;
    uint32_t hreadyout;
    uint32_t hresp;
} peripheral_initiator_output;

typedef struct {
    uint32_t hsel;
    uint32_t haddr;
    uint32_t htrans;
    uint32_t hwrite;
    uint32_t hsize;
    uint32_t hburst;
    uint32_t hprot;
    uint32_t hmastlock;
    uint32_t hwdata;
    uint32_t hready;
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
#endif /* MPSOC_MSI_AHB4_PERIPHERAL_DESIGN_H */
