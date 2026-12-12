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

#ifndef MPSOC_MSI_AXI4_PERIPHERAL_DESIGN_HPP
#define MPSOC_MSI_AXI4_PERIPHERAL_DESIGN_HPP
#include <cstddef>
#include <cstdint>
#include <memory>
#include <vector>

namespace mpsoc
{
namespace msi
{
namespace axi4
{

struct InitiatorInput {
    std::uint32_t awvalid{};
    std::uint32_t awaddr{};
    std::uint32_t awlen{};
    std::uint32_t awsize{};
    std::uint32_t awburst{};
    std::uint32_t awid{};
    std::uint32_t awlock{};
    std::uint32_t wvalid{};
    std::uint32_t wdata{};
    std::uint32_t wstrb{};
    std::uint32_t wlast{};
    std::uint32_t bready{};
    std::uint32_t arvalid{};
    std::uint32_t araddr{};
    std::uint32_t arlen{};
    std::uint32_t arsize{};
    std::uint32_t arburst{};
    std::uint32_t arid{};
    std::uint32_t arlock{};
    std::uint32_t rready{};
    std::uint32_t awcache{};
    std::uint32_t awprot{};
    std::uint32_t awqos{};
    std::uint32_t awregion{};
    std::uint32_t arcache{};
    std::uint32_t arprot{};
    std::uint32_t arqos{};
    std::uint32_t arregion{};
};

struct TargetInput {
    std::uint32_t awready{};
    std::uint32_t wready{};
    std::uint32_t bid{};
    std::uint32_t bresp{};
    std::uint32_t bvalid{};
    std::uint32_t arready{};
    std::uint32_t rid{};
    std::uint32_t rdata{};
    std::uint32_t rresp{};
    std::uint32_t rlast{};
    std::uint32_t rvalid{};
    std::uint32_t base{};
    std::uint32_t mask{};
    std::uint32_t enable{};
};

struct InitiatorOutput {
    std::uint32_t awready{};
    std::uint32_t wready{};
    std::uint32_t bid{};
    std::uint32_t bresp{};
    std::uint32_t bvalid{};
    std::uint32_t arready{};
    std::uint32_t rid{};
    std::uint32_t rdata{};
    std::uint32_t rresp{};
    std::uint32_t rlast{};
    std::uint32_t rvalid{};
};

struct TargetOutput {
    std::uint32_t awid{};
    std::uint32_t awaddr{};
    std::uint32_t awlen{};
    std::uint32_t awsize{};
    std::uint32_t awburst{};
    std::uint32_t awlock{};
    std::uint32_t awcache{};
    std::uint32_t awprot{};
    std::uint32_t awqos{};
    std::uint32_t awregion{};
    std::uint32_t awvalid{};
    std::uint32_t wdata{};
    std::uint32_t wstrb{};
    std::uint32_t wlast{};
    std::uint32_t wvalid{};
    std::uint32_t bready{};
    std::uint32_t arid{};
    std::uint32_t araddr{};
    std::uint32_t arlen{};
    std::uint32_t arsize{};
    std::uint32_t arburst{};
    std::uint32_t arlock{};
    std::uint32_t arcache{};
    std::uint32_t arprot{};
    std::uint32_t arqos{};
    std::uint32_t arregion{};
    std::uint32_t arvalid{};
    std::uint32_t rready{};
};

namespace detail
{
struct ModelState;
}

/* A cycle-based interconnect with configurable initiator and target counts. */
class PeripheralDesign
{
  public:
    // The ID width applies to AXI4 and TileLink. Word addressing applies to Wishbone.
    explicit PeripheralDesign(int masters = 2, int targets = 2, unsigned id_width = 4,
                              bool word_addressed = false);
    ~PeripheralDesign();

    // Drive one entry per configured port. Output vectors are sized by the model.
    // Reset is active high. A false return reports a port count or signal width error.
    bool tick(bool reset, const std::vector<InitiatorInput> &initiators,
              const std::vector<TargetInput> &targets, std::vector<InitiatorOutput> &initiator_out,
              std::vector<TargetOutput> &target_out);

    // Sample the same outputs without advancing arbitration or channel state.
    bool evaluate(bool reset, const std::vector<InitiatorInput> &initiators,
                  const std::vector<TargetInput> &targets,
                  std::vector<InitiatorOutput> &initiator_out,
                  std::vector<TargetOutput> &target_out) const;

  private:
    std::unique_ptr<detail::ModelState> state_;
};

} // namespace axi4
} // namespace msi
} // namespace mpsoc

#endif // MPSOC_MSI_AXI4_PERIPHERAL_DESIGN_HPP
