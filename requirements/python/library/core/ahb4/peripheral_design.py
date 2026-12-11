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

"""AHB4 master/slave interconnect.

Each bus signal contains one value per initiator (s_*) or target (m_*).
Port zero is the first entry. Clock edges are represented by tick calls.
Use evaluate to observe outputs without committing a clock edge.
Supply one enabled power-of-two address window per mapped target.
Keep the address map stable for the duration of an outstanding transfer.
Bus signal widths and sidebands follow the UART interfaces.
Each initiator has a one-entry address buffer. Connect its HREADY to its HREADYOUT
through the upstream response mux. HWDATA remains with the initiator until completion.
Supports unlocked single NONSEQ transfers. Other transfer types receive a two-cycle ERROR.
"""


class PeripheralDesign:
    """Model an interconnect with a configurable number of bus ports."""
    _reset_pin = "hresetn"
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
            "s_hsel": (masters, 1),
            "s_haddr": (masters, 32),
            "s_htrans": (masters, 2),
            "s_hwrite": (masters, 1),
            "s_hsize": (masters, 3),
            "s_hburst": (masters, 3),
            "s_hprot": (masters, 4),
            "s_hmastlock": (masters, 1),
            "s_hwdata": (masters, 32),
            "s_hready": (masters, 1),
            "hresetn": (1, 1),
            "m_hrdata": (targets, 32),
            "m_hreadyout": (targets, 1),
            "m_hresp": (targets, 1),
            "target_base": (targets, 32),
            "target_mask": (targets, 32),
            "target_enable": (targets, 1),
        }
        self._output_ports = {
            "s_hrdata": masters,
            "s_hreadyout": masters,
            "s_hresp": masters,
            "m_hsel": targets,
            "m_haddr": targets,
            "m_htrans": targets,
            "m_hwrite": targets,
            "m_hsize": targets,
            "m_hburst": targets,
            "m_hprot": targets,
            "m_hmastlock": targets,
            "m_hwdata": targets,
            "m_hready": targets,
        }
        self._state = self._initial_state()

    def _initial_state(self):
        return {
            "state": "IDLE",
            "rr": 0,
            "owner": 0,
            "target": 0,
            "saved_haddr": [0] * self.masters,
            "saved_htrans": [0] * self.masters,
            "saved_hwrite": [0] * self.masters,
            "saved_hsize": [0] * self.masters,
            "saved_hburst": [0] * self.masters,
            "saved_hprot": [0] * self.masters,
            "saved_hmastlock": [0] * self.masters,
            "pending": [0] * self.masters,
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
        completed = -1
        next_state["saved_haddr"] = current["saved_haddr"].copy()
        next_state["saved_htrans"] = current["saved_htrans"].copy()
        next_state["saved_hwrite"] = current["saved_hwrite"].copy()
        next_state["saved_hsize"] = current["saved_hsize"].copy()
        next_state["saved_hburst"] = current["saved_hburst"].copy()
        next_state["saved_hprot"] = current["saved_hprot"].copy()
        next_state["saved_hmastlock"] = current["saved_hmastlock"].copy()
        next_state["pending"] = current["pending"].copy()
        if current["state"] == "IDLE":
            # Search the initiators in round-robin order, starting at the next priority.
            winner = -1
            for offset in range(masters):
                index = (current["rr"] + offset) % masters
                if current["pending"][index] == 1:
                    winner = index
                    break
            if winner >= 0:
                route = self.decode_range(current["saved_haddr"][winner], current["saved_haddr"][winner], signals)
                next_state["owner"] = winner
                next_state["rr"] = (winner + 1) % masters
                if (route < 0 or
                    current["saved_hsize"][winner] > 2 or
                    current["saved_hburst"][winner] != 0 or
                    current["saved_htrans"][winner] != 2 or
                    current["saved_hmastlock"][winner] == 1):
                    next_state["state"] = 'ERROR_FIRST'
                else:
                    next_state["target"] = route
                    next_state["state"] = 'ADDRESS_PHASE'
        elif current["state"] == "ADDRESS_PHASE":
            # Launch the selected address. The downstream port has no older transfer.
            out["m_hready"][target] = 1
            out["m_hsel"][target] = 1
            out["m_haddr"][target] = current["saved_haddr"][owner]
            out["m_htrans"][target] = current["saved_htrans"][owner]
            out["m_hwrite"][target] = current["saved_hwrite"][owner]
            out["m_hsize"][target] = current["saved_hsize"][owner]
            out["m_hburst"][target] = current["saved_hburst"][owner]
            out["m_hprot"][target] = current["saved_hprot"][owner]
            out["m_hmastlock"][target] = current["saved_hmastlock"][owner]
            next_state["state"] = 'DATA_PHASE'
        elif current["state"] == "DATA_PHASE":
            out["m_hwdata"][target] = signals["s_hwdata"][owner]
            out["s_hrdata"][owner] = signals["m_hrdata"][target]
            out["s_hresp"][owner] = signals["m_hresp"][target]
            if signals["m_hreadyout"][target] == 1:
                completed = owner
                if signals["s_hready"][owner] == 1:
                    out["m_hready"][target] = 1
                    next_state["state"] = 'IDLE'
        elif current["state"] == "ERROR_FIRST":
            out["s_hresp"][owner] = 1
            next_state["state"] = 'ERROR_LAST'
        elif current["state"] == "ERROR_LAST":
            out["s_hresp"][owner] = 1
            completed = owner
            if signals["s_hready"][owner] == 1:
                next_state["state"] = 'IDLE'

        # Accept a new address when the buffer is free or the preceding data phase completes.
        for i in range(masters):
            if current["pending"][i] == 0 or completed == i:
                out["s_hreadyout"][i] = 1
                if signals["s_hready"][i] == 1:
                    next_state["pending"][i] = 0
                    if signals["s_hsel"][i] == 1 and ((signals["s_htrans"][i] >> 1) & 1) == 1:
                        next_state["saved_haddr"][i] = signals["s_haddr"][i]
                        next_state["saved_htrans"][i] = signals["s_htrans"][i]
                        next_state["saved_hwrite"][i] = signals["s_hwrite"][i]
                        next_state["saved_hsize"][i] = signals["s_hsize"][i]
                        next_state["saved_hburst"][i] = signals["s_hburst"][i]
                        next_state["saved_hprot"][i] = signals["s_hprot"][i]
                        next_state["saved_hmastlock"][i] = signals["s_hmastlock"][i]
                        next_state["pending"][i] = 1

        if commit:
            self._state = next_state
        return {name: tuple(values) for name, values in out.items()}
