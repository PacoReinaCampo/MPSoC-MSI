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

#ifndef MPSOC_MSI_AHB4_PERIPHERAL_DESIGN_HPP
#define MPSOC_MSI_AHB4_PERIPHERAL_DESIGN_HPP
#include <cstddef>
#include <cstdint>
#include <memory>
#include <vector>

namespace mpsoc
{
namespace msi
{
namespace ahb4
{

struct InitiatorInput {
    std::uint32_t hsel{};
    std::uint32_t haddr{};
    std::uint32_t htrans{};
    std::uint32_t hwrite{};
    std::uint32_t hsize{};
    std::uint32_t hburst{};
    std::uint32_t hprot{};
    std::uint32_t hmastlock{};
    std::uint32_t hwdata{};
    std::uint32_t hready{};
};

struct TargetInput {
    std::uint32_t hrdata{};
    std::uint32_t hreadyout{};
    std::uint32_t hresp{};
    std::uint32_t base{};
    std::uint32_t mask{};
    std::uint32_t enable{};
};

struct InitiatorOutput {
    std::uint32_t hrdata{};
    std::uint32_t hreadyout{};
    std::uint32_t hresp{};
};

struct TargetOutput {
    std::uint32_t hsel{};
    std::uint32_t haddr{};
    std::uint32_t htrans{};
    std::uint32_t hwrite{};
    std::uint32_t hsize{};
    std::uint32_t hburst{};
    std::uint32_t hprot{};
    std::uint32_t hmastlock{};
    std::uint32_t hwdata{};
    std::uint32_t hready{};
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

} // namespace ahb4
} // namespace msi
} // namespace mpsoc

#endif // MPSOC_MSI_AHB4_PERIPHERAL_DESIGN_HPP
