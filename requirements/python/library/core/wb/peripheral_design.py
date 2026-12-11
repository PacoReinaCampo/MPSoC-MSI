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

"""Wishbone Classic master/slave interconnect.

Each bus signal contains one value per initiator (s_*) or target (m_*).
Port zero is the first entry. Clock edges are represented by tick calls.
Use evaluate to observe outputs without committing a clock edge.
Supply one enabled power-of-two address window per mapped target.
Keep the address map stable for the duration of an outstanding transfer.
Bus signal widths and sidebands follow the UART interfaces.
Each Classic transfer is arbitrated through ACK, ERR, or initiator abort.
With WB_WORD_ADDRESSING = 1, the window configuration still uses byte addresses.
"""


class PeripheralDesign:
    """Model an interconnect with a configurable number of bus ports."""
    _reset_pin = "rst_i"
    _reset_active = 1
    _address_width = 32
    _minimum_window = 4

    def __init__(self, masters=2, targets=2, wb_word_addressing=0):
        if not isinstance(masters, int) or not (masters >= 1):
            raise ValueError("Invalid masters")
        self.masters = masters
        if not isinstance(targets, int) or not (targets >= 1):
            raise ValueError("Invalid targets")
        self.targets = targets
        if not isinstance(wb_word_addressing, int) or not (0 <= wb_word_addressing <= 1):
            raise ValueError("Invalid wb_word_addressing")
        self.wb_word_addressing = wb_word_addressing

        # The UART-derived bus signals are grouped by initiator or target.
        self._input_ports = {
            "s_cyc_i": (masters, 1),
            "s_stb_i": (masters, 1),
            "s_we_i": (masters, 1),
            "s_adr_i": (masters, 32),
            "s_dat_i": (masters, 32),
            "s_sel_i": (masters, 4),
            "rst_i": (1, 1),
            "m_dat_o": (targets, 32),
            "m_ack_o": (targets, 1),
            "m_err_o": (targets, 1),
            "target_base": (targets, 32),
            "target_mask": (targets, 32),
            "target_enable": (targets, 1),
        }
        self._output_ports = {
            "s_dat_o": masters,
            "s_ack_o": masters,
            "s_err_o": masters,
            "m_adr_i": targets,
            "m_dat_i": targets,
            "m_sel_i": targets,
            "m_we_i": targets,
            "m_cyc_i": targets,
            "m_stb_i": targets,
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
        wb_word_addressing = self.wb_word_addressing
        route = -1
        owner = current["owner"]
        target = current["target"]
        if current["state"] == "IDLE":
            # Search the initiators in round-robin order, starting at the next priority.
            winner = -1
            for offset in range(masters):
                index = (current["rr"] + offset) % masters
                if signals["s_cyc_i"][index] == 1 and signals["s_stb_i"][index] == 1:
                    winner = index
                    break
            if winner >= 0:
                byte_addr = signals["s_adr_i"][winner]
                if wb_word_addressing == 1:
                    byte_addr = signals["s_adr_i"][winner] << 2
                if wb_word_addressing == 0 or (signals["s_adr_i"][winner] < 1073741824):
                    route = self.decode_range(byte_addr, byte_addr, signals)
                next_state["rr"] = (winner + 1) % masters
                if route < 0:
                    out["s_err_o"][winner] = 1
                else:
                    out["m_adr_i"][route] = signals["s_adr_i"][winner]
                    out["m_dat_i"][route] = signals["s_dat_i"][winner]
                    out["m_sel_i"][route] = signals["s_sel_i"][winner]
                    out["m_we_i"][route] = signals["s_we_i"][winner]
                    out["m_cyc_i"][route] = signals["s_cyc_i"][winner]
                    out["m_stb_i"][route] = signals["s_stb_i"][winner]
                    out["s_dat_o"][winner] = signals["m_dat_o"][route]
                    out["s_ack_o"][winner] = signals["m_ack_o"][route]
                    out["s_err_o"][winner] = signals["m_err_o"][route]
                    if signals["m_ack_o"][route] == 0 and signals["m_err_o"][route] == 0:
                        next_state["owner"] = winner
                        next_state["target"] = route
                        next_state["state"] = 'WAIT_TARGET'
        elif current["state"] == "WAIT_TARGET":
            # Do not switch targets or initiators while the selected cycle is waiting.
            if signals["s_cyc_i"][owner] == 1:
                out["m_adr_i"][target] = signals["s_adr_i"][owner]
                out["m_dat_i"][target] = signals["s_dat_i"][owner]
                out["m_sel_i"][target] = signals["s_sel_i"][owner]
                out["m_we_i"][target] = signals["s_we_i"][owner]
                out["m_cyc_i"][target] = signals["s_cyc_i"][owner]
                out["m_stb_i"][target] = signals["s_stb_i"][owner]
                if signals["s_stb_i"][owner] == 1:
                    out["s_dat_o"][owner] = signals["m_dat_o"][target]
                    out["s_ack_o"][owner] = signals["m_ack_o"][target]
                    out["s_err_o"][owner] = signals["m_err_o"][target]
                    if signals["m_ack_o"][target] == 1 or signals["m_err_o"][target] == 1:
                        next_state["state"] = 'IDLE'
            else:
                next_state["state"] = 'IDLE'

        if commit:
            self._state = next_state
        return {name: tuple(values) for name, values in out.items()}
