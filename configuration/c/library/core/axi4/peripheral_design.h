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


#ifndef MPSOC_MSI_AXI4_PERIPHERAL_DESIGN_H
#define MPSOC_MSI_AXI4_PERIPHERAL_DESIGN_H
#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct peripheral_design peripheral_design;

typedef struct {
    uint32_t awvalid;
    uint32_t awaddr;
    uint32_t awlen;
    uint32_t awsize;
    uint32_t awburst;
    uint32_t awid;
    uint32_t awlock;
    uint32_t wvalid;
    uint32_t wdata;
    uint32_t wstrb;
    uint32_t wlast;
    uint32_t bready;
    uint32_t arvalid;
    uint32_t araddr;
    uint32_t arlen;
    uint32_t arsize;
    uint32_t arburst;
    uint32_t arid;
    uint32_t arlock;
    uint32_t rready;
    uint32_t awcache;
    uint32_t awprot;
    uint32_t awqos;
    uint32_t awregion;
    uint32_t arcache;
    uint32_t arprot;
    uint32_t arqos;
    uint32_t arregion;
} peripheral_initiator_input;

typedef struct {
    uint32_t awready;
    uint32_t wready;
    uint32_t bid;
    uint32_t bresp;
    uint32_t bvalid;
    uint32_t arready;
    uint32_t rid;
    uint32_t rdata;
    uint32_t rresp;
    uint32_t rlast;
    uint32_t rvalid;
    uint32_t base;
    uint32_t mask;
    uint32_t enable;
} peripheral_target_input;

typedef struct {
    uint32_t awready;
    uint32_t wready;
    uint32_t bid;
    uint32_t bresp;
    uint32_t bvalid;
    uint32_t arready;
    uint32_t rid;
    uint32_t rdata;
    uint32_t rresp;
    uint32_t rlast;
    uint32_t rvalid;
} peripheral_initiator_output;

typedef struct {
    uint32_t awid;
    uint32_t awaddr;
    uint32_t awlen;
    uint32_t awsize;
    uint32_t awburst;
    uint32_t awlock;
    uint32_t awcache;
    uint32_t awprot;
    uint32_t awqos;
    uint32_t awregion;
    uint32_t awvalid;
    uint32_t wdata;
    uint32_t wstrb;
    uint32_t wlast;
    uint32_t wvalid;
    uint32_t bready;
    uint32_t arid;
    uint32_t araddr;
    uint32_t arlen;
    uint32_t arsize;
    uint32_t arburst;
    uint32_t arlock;
    uint32_t arcache;
    uint32_t arprot;
    uint32_t arqos;
    uint32_t arregion;
    uint32_t arvalid;
    uint32_t rready;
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
#endif /* MPSOC_MSI_AXI4_PERIPHERAL_DESIGN_H */
