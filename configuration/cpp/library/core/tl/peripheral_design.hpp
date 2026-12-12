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

#ifndef MPSOC_MSI_TL_PERIPHERAL_DESIGN_HPP
#define MPSOC_MSI_TL_PERIPHERAL_DESIGN_HPP
#include <cstddef>
#include <cstdint>
#include <memory>
#include <vector>

namespace mpsoc
{
namespace msi
{
namespace tl
{

struct InitiatorInput {
    std::uint32_t a_valid{};
    std::uint32_t a_opcode{};
    std::uint32_t a_param{};
    std::uint32_t a_size{};
    std::uint32_t a_source{};
    std::uint32_t a_address{};
    std::uint32_t a_mask{};
    std::uint32_t a_data{};
    std::uint32_t a_corrupt{};
    std::uint32_t d_ready{};
};

struct TargetInput {
    std::uint32_t a_ready{};
    std::uint32_t d_valid{};
    std::uint32_t d_opcode{};
    std::uint32_t d_param{};
    std::uint32_t d_size{};
    std::uint32_t d_source{};
    std::uint32_t d_sink{};
    std::uint32_t d_denied{};
    std::uint32_t d_data{};
    std::uint32_t d_corrupt{};
    std::uint32_t base{};
    std::uint32_t mask{};
    std::uint32_t enable{};
};

struct InitiatorOutput {
    std::uint32_t a_ready{};
    std::uint32_t d_valid{};
    std::uint32_t d_opcode{};
    std::uint32_t d_param{};
    std::uint32_t d_size{};
    std::uint32_t d_source{};
    std::uint32_t d_sink{};
    std::uint32_t d_denied{};
    std::uint32_t d_data{};
    std::uint32_t d_corrupt{};
};

struct TargetOutput {
    std::uint32_t a_valid{};
    std::uint32_t a_opcode{};
    std::uint32_t a_param{};
    std::uint32_t a_size{};
    std::uint32_t a_source{};
    std::uint32_t a_address{};
    std::uint32_t a_mask{};
    std::uint32_t a_data{};
    std::uint32_t a_corrupt{};
    std::uint32_t d_ready{};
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

} // namespace tl
} // namespace msi
} // namespace mpsoc

#endif // MPSOC_MSI_TL_PERIPHERAL_DESIGN_HPP
