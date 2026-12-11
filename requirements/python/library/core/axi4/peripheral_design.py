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

"""AXI4 master/slave interconnect.

Each bus signal contains one value per initiator (s_*) or target (m_*).
Port zero is the first entry. Clock edges are represented by tick calls.
Use evaluate to observe outputs without committing a clock edge.
Supply one enabled power-of-two address window per mapped target.
Keep the address map stable for the duration of an outstanding transfer.
Bus signal widths and sidebands follow the UART interfaces.
One burst is outstanding across all initiators. Read and write grants alternate
when both channels are pending at the same initiator.
Exclusive accesses and bursts outside one address window return DECERR.
W can arrive early and is backpressured until the AW route is known.
"""


class PeripheralDesign:
    """Model an interconnect with a configurable number of bus ports."""
    _reset_pin = "aresetn"
    _reset_active = 0
    _address_width = 32
    _minimum_window = 1

    def __init__(self, masters=2, targets=2, id_width=4):
        if not isinstance(masters, int) or not (masters >= 1):
            raise ValueError("Invalid masters")
        self.masters = masters
        if not isinstance(targets, int) or not (targets >= 1):
            raise ValueError("Invalid targets")
        self.targets = targets
        if not isinstance(id_width, int) or not (1 <= id_width <= 32):
            raise ValueError("Invalid id_width")
        self.id_width = id_width

        # The UART-derived bus signals are grouped by initiator or target.
        self._input_ports = {
            "s_awvalid": (masters, 1),
            "s_awaddr": (masters, 32),
            "s_awlen": (masters, 8),
            "s_awsize": (masters, 3),
            "s_awburst": (masters, 2),
            "s_awid": (masters, id_width),
            "s_awlock": (masters, 1),
            "s_wvalid": (masters, 1),
            "s_wdata": (masters, 32),
            "s_wstrb": (masters, 4),
            "s_wlast": (masters, 1),
            "s_bready": (masters, 1),
            "s_arvalid": (masters, 1),
            "s_araddr": (masters, 32),
            "s_arlen": (masters, 8),
            "s_arsize": (masters, 3),
            "s_arburst": (masters, 2),
            "s_arid": (masters, id_width),
            "s_arlock": (masters, 1),
            "s_rready": (masters, 1),
            "aresetn": (1, 1),
            "s_awcache": (masters, 4),
            "s_awprot": (masters, 3),
            "s_awqos": (masters, 4),
            "s_awregion": (masters, 4),
            "s_arcache": (masters, 4),
            "s_arprot": (masters, 3),
            "s_arqos": (masters, 4),
            "s_arregion": (masters, 4),
            "m_awready": (targets, 1),
            "m_wready": (targets, 1),
            "m_bid": (targets, id_width),
            "m_bresp": (targets, 2),
            "m_bvalid": (targets, 1),
            "m_arready": (targets, 1),
            "m_rid": (targets, id_width),
            "m_rdata": (targets, 32),
            "m_rresp": (targets, 2),
            "m_rlast": (targets, 1),
            "m_rvalid": (targets, 1),
            "target_base": (targets, 32),
            "target_mask": (targets, 32),
            "target_enable": (targets, 1),
        }
        self._output_ports = {
            "s_awready": masters,
            "s_wready": masters,
            "s_bid": masters,
            "s_bresp": masters,
            "s_bvalid": masters,
            "s_arready": masters,
            "s_rid": masters,
            "s_rdata": masters,
            "s_rresp": masters,
            "s_rlast": masters,
            "s_rvalid": masters,
            "m_awid": targets,
            "m_awaddr": targets,
            "m_awlen": targets,
            "m_awsize": targets,
            "m_awburst": targets,
            "m_awlock": targets,
            "m_awcache": targets,
            "m_awprot": targets,
            "m_awqos": targets,
            "m_awregion": targets,
            "m_awvalid": targets,
            "m_wdata": targets,
            "m_wstrb": targets,
            "m_wlast": targets,
            "m_wvalid": targets,
            "m_bready": targets,
            "m_arid": targets,
            "m_araddr": targets,
            "m_arlen": targets,
            "m_arsize": targets,
            "m_arburst": targets,
            "m_arlock": targets,
            "m_arcache": targets,
            "m_arprot": targets,
            "m_arqos": targets,
            "m_arregion": targets,
            "m_arvalid": targets,
            "m_rready": targets,
        }
        self._state = self._initial_state()

    def _initial_state(self):
        return {
            "state": "IDLE",
            "rr": 0,
            "owner": 0,
            "target": 0,
            "prefer_read": [0] * self.masters,
            "beats_left": 0,
            "saved_awid": 0,
            "saved_awaddr": 0,
            "saved_awlen": 0,
            "saved_awsize": 0,
            "saved_awburst": 0,
            "saved_awlock": 0,
            "saved_awcache": 0,
            "saved_awprot": 0,
            "saved_awqos": 0,
            "saved_awregion": 0,
            "saved_arid": 0,
            "saved_araddr": 0,
            "saved_arlen": 0,
            "saved_arsize": 0,
            "saved_arburst": 0,
            "saved_arlock": 0,
            "saved_arcache": 0,
            "saved_arprot": 0,
            "saved_arqos": 0,
            "saved_arregion": 0,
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
        beats_left = current["beats_left"]
        next_state["prefer_read"] = current["prefer_read"].copy()
        if current["state"] == "IDLE":
            # Search the initiators in round-robin order, starting at the next priority.
            winner = -1
            for offset in range(masters):
                index = (current["rr"] + offset) % masters
                if signals["s_awvalid"][index] == 1 or signals["s_arvalid"][index] == 1:
                    winner = index
                    break
            if winner >= 0:
                next_state["owner"] = winner
                next_state["rr"] = (winner + 1) % masters
                if (signals["s_arvalid"][winner] == 1 and
                    (current["prefer_read"][winner] == 1 or
                    signals["s_awvalid"][winner] == 0)):
                    out["s_arready"][winner] = 1
                    next_state["saved_arid"] = signals["s_arid"][winner]
                    next_state["saved_araddr"] = signals["s_araddr"][winner]
                    next_state["saved_arlen"] = signals["s_arlen"][winner]
                    next_state["saved_arsize"] = signals["s_arsize"][winner]
                    next_state["saved_arburst"] = signals["s_arburst"][winner]
                    next_state["saved_arlock"] = signals["s_arlock"][winner]
                    next_state["saved_arcache"] = signals["s_arcache"][winner]
                    next_state["saved_arprot"] = signals["s_arprot"][winner]
                    next_state["saved_arqos"] = signals["s_arqos"][winner]
                    next_state["saved_arregion"] = signals["s_arregion"][winner]
                    next_state["prefer_read"][winner] = 0
                    route = self.burst_target(signals["s_araddr"][winner],
                        signals["s_arlen"][winner],
                        signals["s_arsize"][winner],
                        signals["s_arburst"][winner],
                        signals["s_arlock"][winner],
                        signals)
                    next_state["beats_left"] = signals["s_arlen"][winner] + 1
                    if route < 0:
                        next_state["state"] = 'ERROR_R'
                    else:
                        next_state["target"] = route
                        next_state["state"] = 'SEND_AR'
                else:
                    out["s_awready"][winner] = 1
                    next_state["saved_awid"] = signals["s_awid"][winner]
                    next_state["saved_awaddr"] = signals["s_awaddr"][winner]
                    next_state["saved_awlen"] = signals["s_awlen"][winner]
                    next_state["saved_awsize"] = signals["s_awsize"][winner]
                    next_state["saved_awburst"] = signals["s_awburst"][winner]
                    next_state["saved_awlock"] = signals["s_awlock"][winner]
                    next_state["saved_awcache"] = signals["s_awcache"][winner]
                    next_state["saved_awprot"] = signals["s_awprot"][winner]
                    next_state["saved_awqos"] = signals["s_awqos"][winner]
                    next_state["saved_awregion"] = signals["s_awregion"][winner]
                    next_state["prefer_read"][winner] = 1
                    route = self.burst_target(signals["s_awaddr"][winner],
                        signals["s_awlen"][winner],
                        signals["s_awsize"][winner],
                        signals["s_awburst"][winner],
                        signals["s_awlock"][winner],
                        signals)
                    next_state["beats_left"] = signals["s_awlen"][winner] + 1
                    if route < 0:
                        next_state["state"] = 'DROP_W'
                    else:
                        next_state["target"] = route
                        next_state["state"] = 'SEND_AW'
        elif current["state"] == "SEND_AW":
            out["m_awvalid"][target] = 1
            out["m_awid"][target] = current["saved_awid"]
            out["m_awaddr"][target] = current["saved_awaddr"]
            out["m_awlen"][target] = current["saved_awlen"]
            out["m_awsize"][target] = current["saved_awsize"]
            out["m_awburst"][target] = current["saved_awburst"]
            out["m_awlock"][target] = current["saved_awlock"]
            out["m_awcache"][target] = current["saved_awcache"]
            out["m_awprot"][target] = current["saved_awprot"]
            out["m_awqos"][target] = current["saved_awqos"]
            out["m_awregion"][target] = current["saved_awregion"]
            if signals["m_awready"][target] == 1:
                next_state["state"] = 'SEND_W'
        elif current["state"] == "SEND_AR":
            out["m_arvalid"][target] = 1
            out["m_arid"][target] = current["saved_arid"]
            out["m_araddr"][target] = current["saved_araddr"]
            out["m_arlen"][target] = current["saved_arlen"]
            out["m_arsize"][target] = current["saved_arsize"]
            out["m_arburst"][target] = current["saved_arburst"]
            out["m_arlock"][target] = current["saved_arlock"]
            out["m_arcache"][target] = current["saved_arcache"]
            out["m_arprot"][target] = current["saved_arprot"]
            out["m_arqos"][target] = current["saved_arqos"]
            out["m_arregion"][target] = current["saved_arregion"]
            if signals["m_arready"][target] == 1:
                next_state["state"] = 'WAIT_R'
        elif current["state"] == "SEND_W":
            out["m_wvalid"][target] = signals["s_wvalid"][owner]
            out["m_wdata"][target] = signals["s_wdata"][owner]
            out["m_wstrb"][target] = signals["s_wstrb"][owner]
            out["m_wlast"][target] = signals["s_wlast"][owner]
            out["s_wready"][owner] = signals["m_wready"][target]
            if (signals["s_wvalid"][owner] == 1 and
                signals["m_wready"][target] == 1 and
                signals["s_wlast"][owner] == 1):
                next_state["state"] = 'WAIT_B'
        elif current["state"] == "WAIT_B":
            out["s_bvalid"][owner] = signals["m_bvalid"][target]
            out["s_bid"][owner] = signals["m_bid"][target]
            out["s_bresp"][owner] = signals["m_bresp"][target]
            out["m_bready"][target] = signals["s_bready"][owner]
            if signals["m_bvalid"][target] == 1 and signals["s_bready"][owner] == 1:
                next_state["state"] = 'IDLE'
        elif current["state"] == "WAIT_R":
            out["s_rvalid"][owner] = signals["m_rvalid"][target]
            out["s_rid"][owner] = signals["m_rid"][target]
            out["s_rdata"][owner] = signals["m_rdata"][target]
            out["s_rresp"][owner] = signals["m_rresp"][target]
            out["s_rlast"][owner] = signals["m_rlast"][target]
            out["m_rready"][target] = signals["s_rready"][owner]
            if (signals["m_rvalid"][target] == 1 and
                signals["s_rready"][owner] == 1 and
                signals["m_rlast"][target] == 1):
                next_state["state"] = 'IDLE'
        elif current["state"] == "DROP_W":
            # Consume every W beat for the rejected AW before issuing a single B response.
            out["s_wready"][owner] = 1
            if signals["s_wvalid"][owner] == 1:
                next_state["beats_left"] = beats_left - 1
                if beats_left == 1:
                    next_state["state"] = 'ERROR_B'
        elif current["state"] == "ERROR_B":
            out["s_bvalid"][owner] = 1
            out["s_bresp"][owner] = 3
            out["s_bid"][owner] = current["saved_awid"]
            if signals["s_bready"][owner] == 1:
                next_state["state"] = 'IDLE'
        elif current["state"] == "ERROR_R":
            # Return the requested number of error beats under normal R backpressure.
            out["s_rvalid"][owner] = 1
            out["s_rresp"][owner] = 3
            out["s_rid"][owner] = current["saved_arid"]
            if beats_left == 1:
                out["s_rlast"][owner] = 1
            if signals["s_rready"][owner] == 1:
                next_state["beats_left"] = beats_left - 1
                if beats_left == 1:
                    next_state["state"] = 'IDLE'

        if commit:
            self._state = next_state
        return {name: tuple(values) for name, values in out.items()}

    def burst_target(self, address, length, size, burst, lock, signals):
        """Compute the inclusive footprint for a FIXED, INCR, or WRAP burst."""
        if lock or size > 2 or burst == 3:
            return -1

        beats = length + 1
        beat_size = 1 << size
        aligned = address & ~(beat_size - 1)
        first_addr = address
        if burst == 0:
            if beats > 16:
                return -1
            last_addr = aligned + beat_size - 1
        elif burst == 1:
            last_addr = aligned + beats * beat_size - 1
        else:
            if address != aligned or beats not in (2, 4, 8, 16):
                return -1
            span = beats * beat_size
            first_addr = aligned & ~(span - 1)
            last_addr = first_addr + span - 1

        if last_addr > 0xFFFFFFFF or first_addr // 4096 != last_addr // 4096:
            return -1
        return self.decode_range(first_addr, last_addr, signals)
