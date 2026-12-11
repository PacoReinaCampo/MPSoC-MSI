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

"""APB4 master/slave interconnect.

Each bus signal contains one value per initiator (s_*) or target (m_*).
Port zero is the first entry. Clock edges are represented by tick calls.
Use evaluate to observe outputs without committing a clock edge.
Supply one enabled power-of-two address window per mapped target.
Keep the address map stable for the duration of an outstanding transfer.
Bus signal widths and sidebands follow the UART interfaces.
Transfers wait for their turn in the access phase, with one active target at a time.
"""


class PeripheralDesign:
    """Model an interconnect with a configurable number of bus ports."""
    _reset_pin = "presetn"
    _reset_active = 0
    _address_width = 32
    _minimum_window = 4

    def __init__(self, masters=2, targets=2):
        if not isinstance(masters, int) or not (masters >= 1):
            raise ValueError("Invalid masters")
        self.masters = masters
        if not isinstance(targets, int) or not (targets >= 1):
            raise ValueError("Invalid targets")
        self.targets = targets

        # The UART-derived bus signals are grouped by initiator or target.
        self._input_ports = {
            "s_psel": (masters, 1),
            "s_penable": (masters, 1),
            "s_paddr": (masters, 32),
            "s_pwrite": (masters, 1),
            "s_pwdata": (masters, 32),
            "s_pstrb": (masters, 4),
            "s_pprot": (masters, 3),
            "presetn": (1, 1),
            "m_prdata": (targets, 32),
            "m_pready": (targets, 1),
            "m_pslverr": (targets, 1),
            "target_base": (targets, 32),
            "target_mask": (targets, 32),
            "target_enable": (targets, 1),
        }
        self._output_ports = {
            "s_prdata": masters,
            "s_pready": masters,
            "s_pslverr": masters,
            "m_psel": targets,
            "m_penable": targets,
            "m_paddr": targets,
            "m_pwrite": targets,
            "m_pprot": targets,
            "m_pwdata": targets,
            "m_pstrb": targets,
        }
        self._state = self._initial_state()

    def _initial_state(self):
        return {
            "state": "IDLE",
            "rr": 0,
            "owner": 0,
            "target": 0,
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
                if signals["s_psel"][index] == 1:
                    winner = index
                    break
            if winner >= 0:
                route = self.decode_range(signals["s_paddr"][winner], signals["s_paddr"][winner], signals)
                next_state["owner"] = winner
                next_state["target"] = route
                next_state["state"] = 'SETUP'
                next_state["rr"] = (winner + 1) % masters
        elif current["state"] == "SETUP":
            # Re-create a downstream setup cycle even if the initiator is already waiting in ACCESS.
            if target >= 0:
                out["m_psel"][target] = 1
                out["m_paddr"][target] = signals["s_paddr"][owner]
                out["m_pwrite"][target] = signals["s_pwrite"][owner]
                out["m_pprot"][target] = signals["s_pprot"][owner]
                out["m_pwdata"][target] = signals["s_pwdata"][owner]
                out["m_pstrb"][target] = signals["s_pstrb"][owner]
            next_state["state"] = 'ACCESS_PHASE'
        elif current["state"] == "ACCESS_PHASE":
            if signals["s_psel"][owner] == 1 and signals["s_penable"][owner] == 1:
                if target < 0:
                    out["s_pready"][owner] = 1
                    out["s_pslverr"][owner] = 1
                    next_state["state"] = 'IDLE'
                else:
                    out["m_psel"][target] = 1
                    out["m_penable"][target] = 1
                    out["m_paddr"][target] = signals["s_paddr"][owner]
                    out["m_pwrite"][target] = signals["s_pwrite"][owner]
                    out["m_pprot"][target] = signals["s_pprot"][owner]
                    out["m_pwdata"][target] = signals["s_pwdata"][owner]
                    out["m_pstrb"][target] = signals["s_pstrb"][owner]
                    out["s_pready"][owner] = signals["m_pready"][target]
                    out["s_pslverr"][owner] = signals["m_pslverr"][target]
                    out["s_prdata"][owner] = signals["m_prdata"][target]
                    if signals["m_pready"][target] == 1:
                        next_state["state"] = 'IDLE'

        if commit:
            self._state = next_state
        return {name: tuple(values) for name, values in out.items()}
