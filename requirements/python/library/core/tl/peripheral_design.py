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

"""TileLink UL master/slave interconnect.

Each bus signal contains one value per initiator (s_*) or target (m_*).
Port zero is the first entry. Clock edges are represented by tick calls.
Use evaluate to observe outputs without committing a clock edge.
Supply one enabled power-of-two address window per mapped target.
Keep the address map stable for the duration of an outstanding transfer.
Bus signal widths and sidebands follow the UART interfaces.
One A request is outstanding. The saved payload stays stable until A completes.
A local denial preserves the request source, size, and response type.
"""


class PeripheralDesign:
    """Model an interconnect with a configurable number of bus ports."""
    _reset_pin = "rst"
    _reset_active = 1
    _address_width = 32
    _minimum_window = 4

    def __init__(self, masters=2, targets=2, source_width=4):
        if not isinstance(masters, int) or not (masters >= 1):
            raise ValueError("Invalid masters")
        self.masters = masters
        if not isinstance(targets, int) or not (targets >= 1):
            raise ValueError("Invalid targets")
        self.targets = targets
        if not isinstance(source_width, int) or not (1 <= source_width <= 32):
            raise ValueError("Invalid source_width")
        self.source_width = source_width

        # The UART-derived bus signals are grouped by initiator or target.
        self._input_ports = {
            "s_a_valid": (masters, 1),
            "s_a_opcode": (masters, 3),
            "s_a_param": (masters, 3),
            "s_a_size": (masters, 3),
            "s_a_source": (masters, source_width),
            "s_a_address": (masters, 32),
            "s_a_mask": (masters, 4),
            "s_a_data": (masters, 32),
            "s_a_corrupt": (masters, 1),
            "s_d_ready": (masters, 1),
            "rst": (1, 1),
            "m_a_ready": (targets, 1),
            "m_d_valid": (targets, 1),
            "m_d_opcode": (targets, 3),
            "m_d_param": (targets, 2),
            "m_d_size": (targets, 3),
            "m_d_source": (targets, source_width),
            "m_d_sink": (targets, 1),
            "m_d_denied": (targets, 1),
            "m_d_data": (targets, 32),
            "m_d_corrupt": (targets, 1),
            "target_base": (targets, 32),
            "target_mask": (targets, 32),
            "target_enable": (targets, 1),
        }
        self._output_ports = {
            "s_a_ready": masters,
            "s_d_valid": masters,
            "s_d_opcode": masters,
            "s_d_param": masters,
            "s_d_size": masters,
            "s_d_source": masters,
            "s_d_sink": masters,
            "s_d_denied": masters,
            "s_d_data": masters,
            "s_d_corrupt": masters,
            "m_a_valid": targets,
            "m_a_opcode": targets,
            "m_a_param": targets,
            "m_a_size": targets,
            "m_a_source": targets,
            "m_a_address": targets,
            "m_a_mask": targets,
            "m_a_data": targets,
            "m_a_corrupt": targets,
            "m_d_ready": targets,
        }
        self._state = self._initial_state()

    def _initial_state(self):
        return {
            "state": "IDLE",
            "rr": 0,
            "owner": 0,
            "target": 0,
            "saved_a_opcode": 0,
            "saved_a_param": 0,
            "saved_a_size": 0,
            "saved_a_source": 0,
            "saved_a_address": 0,
            "saved_a_mask": 0,
            "saved_a_data": 0,
            "saved_a_corrupt": 0,
        }

    def evaluate(self, **signals):
        """Return the outputs for these inputs without advancing the model."""
        return self._cycle(False, signals)

    def tick(self, **signals):
        """Return the pre-edge outputs and commit the next state."""
        return self._cycle(True, signals)

    def _inputs(self, provided):
        unknown = provided.keys() - self._input_ports.keys()
        if unknown:
            raise TypeError(f"Unknown input signal: {', '.join(sorted(unknown))}")
        signals = {}
        for name, (count, width) in self._input_ports.items():
            if name == self._reset_pin:
                value = provided.get(name, 1 - self._reset_active)
                if value not in (0, 1) or not isinstance(value, int):
                    raise ValueError(f"{name} must be 0 or 1")
                signals[name] = value
                continue

            values = provided.get(name, (0,) * count)
            if isinstance(values, int):
                values = (values,)
            else:
                values = tuple(values)
            if len(values) != count or any(
                    not isinstance(value, int) or not 0 <= value < (1 << width) for value in values):
                raise ValueError(f"{name} requires {count} unsigned {width}-bit values")
            signals[name] = values
        return signals

    def decode_range(self, first_addr, last_addr, signals):
        """Require a whole byte or word interval to belong to exactly one target."""
        selected = -1
        for target, enabled in enumerate(signals["target_enable"]):
            if not enabled:
                continue
            mask = signals["target_mask"][target]
            span = ((1 << self._address_width) - 1) ^ mask
            low = signals["target_base"][target] & mask
            high = low | span
            if first_addr <= high and last_addr >= low:
                if (selected >= 0 or span & (span + 1) or span + 1 < self._minimum_window
                        or first_addr < low or last_addr > high):
                    return -1
                selected = target
        return selected

    def _cycle(self, commit, provided):
        signals = self._inputs(provided)
        out = {name: [0] * count for name, count in self._output_ports.items()}
        if signals[self._reset_pin] == self._reset_active:
            if commit:
                self._state = self._initial_state()
            return {name: tuple(values) for name, values in out.items()}

        current = self._state
        next_state = current.copy()

        masters = self.masters
        owner = current["owner"]
        target = current["target"]
        if current["state"] == "IDLE":
            # Search the initiators in round-robin order, starting at the next priority.
            winner = -1
            for offset in range(masters):
                index = (current["rr"] + offset) % masters
                if signals["s_a_valid"][index] == 1:
                    winner = index
                    break
            if winner >= 0:
                out["s_a_ready"][winner] = 1
                route = self.decode_range(signals["s_a_address"][winner], signals["s_a_address"][winner], signals)
                next_state["saved_a_opcode"] = signals["s_a_opcode"][winner]
                next_state["saved_a_param"] = signals["s_a_param"][winner]
                next_state["saved_a_size"] = signals["s_a_size"][winner]
                next_state["saved_a_source"] = signals["s_a_source"][winner]
                next_state["saved_a_address"] = signals["s_a_address"][winner]
                next_state["saved_a_mask"] = signals["s_a_mask"][winner]
                next_state["saved_a_data"] = signals["s_a_data"][winner]
                next_state["saved_a_corrupt"] = signals["s_a_corrupt"][winner]
                next_state["owner"] = winner
                next_state["rr"] = (winner + 1) % masters
                if route < 0 or signals["s_a_size"][winner] > 2:
                    next_state["state"] = 'DENIED_D'
                else:
                    next_state["target"] = route
                    next_state["state"] = 'SEND_A'
        elif current["state"] == "SEND_A":
            out["m_a_valid"][target] = 1
            out["m_a_opcode"][target] = current["saved_a_opcode"]
            out["m_a_param"][target] = current["saved_a_param"]
            out["m_a_size"][target] = current["saved_a_size"]
            out["m_a_source"][target] = current["saved_a_source"]
            out["m_a_address"][target] = current["saved_a_address"]
            out["m_a_mask"][target] = current["saved_a_mask"]
            out["m_a_data"][target] = current["saved_a_data"]
            out["m_a_corrupt"][target] = current["saved_a_corrupt"]
            if signals["m_a_ready"][target] == 1:
                next_state["state"] = 'WAIT_D'
        elif current["state"] == "WAIT_D":
            out["s_d_valid"][owner] = signals["m_d_valid"][target]
            out["s_d_opcode"][owner] = signals["m_d_opcode"][target]
            out["s_d_param"][owner] = signals["m_d_param"][target]
            out["s_d_size"][owner] = signals["m_d_size"][target]
            out["s_d_source"][owner] = signals["m_d_source"][target]
            out["s_d_sink"][owner] = signals["m_d_sink"][target]
            out["s_d_denied"][owner] = signals["m_d_denied"][target]
            out["s_d_data"][owner] = signals["m_d_data"][target]
            out["s_d_corrupt"][owner] = signals["m_d_corrupt"][target]
            out["m_d_ready"][target] = signals["s_d_ready"][owner]
            if signals["s_d_ready"][owner] == 1 and signals["m_d_valid"][target] == 1:
                next_state["state"] = 'IDLE'
        elif current["state"] == "DENIED_D":
            out["s_d_valid"][owner] = 1
            out["s_d_denied"][owner] = 1
            out["s_d_size"][owner] = current["saved_a_size"]
            out["s_d_source"][owner] = current["saved_a_source"]
            if current["saved_a_opcode"] == 4:
                out["s_d_opcode"][owner] = 1
                out["s_d_corrupt"][owner] = 1
            if signals["s_d_ready"][owner] == 1:
                next_state["state"] = 'IDLE'

        if commit:
            self._state = next_state
        return {name: tuple(values) for name, values in out.items()}
