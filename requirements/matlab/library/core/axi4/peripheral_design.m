%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Copyright (c) 2020-2024 by the author(s)                                      ##
%%                                                                               ##
%% Permission is hereby granted, free of charge, to any person obtaining a copy  ##
%% of this software and associated documentation files (the "Software"), to deal ##
%% in the Software without restriction, including without limitation the rights  ##
%% to use, copy, modify, merge, publish, distribute, sublicense, and/or sell     ##
%% copies of the Software, and to permit persons to whom the Software is         ##
%% furnished to do so, subject to the following conditions:                      ##
%%                                                                               ##
%% The above copyright notice and this permission notice shall be included in    ##
%% all copies or substantial portions of the Software.                           ##
%%                                                                               ##
%% THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR    ##
%% IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,      ##
%% FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE   ##
%% AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER        ##
%% LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, ##
%% OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN     ##
%% THE SOFTWARE.                                                                 ##
%%                                                                               ##
%% ============================================================================= ##
%% Author(s):                                                                    ##
%%   Paco Reina Campo <pacoreinacampo@queenfield.tech>                           ##
%%                                                                               ##
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

classdef peripheral_design < handle
    % AXI4 master/slave interconnect.
    % Each bus signal contains one value per initiator (s_*) or target (m_*).
    % Port zero is the first entry. Clock edges are represented by tick calls.
    % Use evaluate to observe outputs without committing a clock edge.
    % Supply one enabled power-of-two address window per mapped target.
    % Keep the address map stable for the duration of an outstanding transfer.
    % Bus signal widths and sidebands follow the UART interfaces.
    % One burst is outstanding across all initiators. Read and write grants alternate
    % when both channels are pending at the same initiator.
    % Exclusive accesses and bursts outside one address window return DECERR.
    % W can arrive early and is backpressured until the AW route is known.

    properties (SetAccess = private)
        masters
        targets
        id_width
    end

    properties (Access = private)
        routing
        input_ports
    end

    properties (Constant, Access = private)
        reset_pin = 'aresetn';
        reset_active = 0;
        address_width = 32;
        minimum_window = 1;
    end

    methods
        function obj = peripheral_design(masters, targets, id_width)
            if nargin < 1
                masters = 2;
            end
            if nargin < 2
                targets = 2;
            end
            if nargin < 3
                id_width = 4;
            end

            validateattributes(masters, {'numeric','logical'}, {'scalar','integer','>=',1});
            obj.masters = double(masters);
            validateattributes(targets, {'numeric','logical'}, {'scalar','integer','>=',1});
            obj.targets = double(targets);
            validateattributes(id_width, {'numeric','logical'}, {'scalar','integer','>=',1, '<=', 32});
            obj.id_width = double(id_width);

            % Group UART-derived bus signals by initiator or target.
            obj.input_ports = struct();
            obj.input_ports.s_awvalid = [masters 1];
            obj.input_ports.s_awaddr = [masters 32];
            obj.input_ports.s_awlen = [masters 8];
            obj.input_ports.s_awsize = [masters 3];
            obj.input_ports.s_awburst = [masters 2];
            obj.input_ports.s_awid = [masters id_width];
            obj.input_ports.s_awlock = [masters 1];
            obj.input_ports.s_awcache = [masters 4];
            obj.input_ports.s_awprot = [masters 3];
            obj.input_ports.s_awqos = [masters 4];
            obj.input_ports.s_awregion = [masters 4];
            obj.input_ports.s_wvalid = [masters 1];
            obj.input_ports.s_wdata = [masters 32];
            obj.input_ports.s_wstrb = [masters 4];
            obj.input_ports.s_wlast = [masters 1];
            obj.input_ports.s_bready = [masters 1];
            obj.input_ports.s_arvalid = [masters 1];
            obj.input_ports.s_araddr = [masters 32];
            obj.input_ports.s_arlen = [masters 8];
            obj.input_ports.s_arsize = [masters 3];
            obj.input_ports.s_arburst = [masters 2];
            obj.input_ports.s_arid = [masters id_width];
            obj.input_ports.s_arlock = [masters 1];
            obj.input_ports.s_arcache = [masters 4];
            obj.input_ports.s_arprot = [masters 3];
            obj.input_ports.s_arqos = [masters 4];
            obj.input_ports.s_arregion = [masters 4];
            obj.input_ports.s_rready = [masters 1];
            obj.input_ports.aresetn = [1 1];
            obj.input_ports.m_awready = [targets 1];
            obj.input_ports.m_wready = [targets 1];
            obj.input_ports.m_bid = [targets id_width];
            obj.input_ports.m_bresp = [targets 2];
            obj.input_ports.m_bvalid = [targets 1];
            obj.input_ports.m_arready = [targets 1];
            obj.input_ports.m_rid = [targets id_width];
            obj.input_ports.m_rdata = [targets 32];
            obj.input_ports.m_rresp = [targets 2];
            obj.input_ports.m_rlast = [targets 1];
            obj.input_ports.m_rvalid = [targets 1];
            obj.input_ports.target_base = [targets 32];
            obj.input_ports.target_mask = [targets 32];
            obj.input_ports.target_enable = [targets 1];
            obj.routing = obj.initial_state();
        end

        function out = evaluate(obj, varargin)
            % Observe routed outputs without advancing the simulated clock.
            out = obj.cycle(false, varargin{:});
        end

        function out = tick(obj, varargin)
            % Return the pre-edge outputs and commit the next state.
            out = obj.cycle(true, varargin{:});
        end
    end

    methods (Access = private)
        function current = initial_state(obj)
            current = struct();
            current.state = 'IDLE';
            current.rr = 0;
            current.owner = 0;
            current.target = 0;
            current.prefer_read = zeros(1, obj.masters);
            current.beats_left = 0;
            current.saved_awid = 0;
            current.saved_awaddr = 0;
            current.saved_awlen = 0;
            current.saved_awsize = 0;
            current.saved_awburst = 0;
            current.saved_awlock = 0;
            current.saved_awcache = 0;
            current.saved_awprot = 0;
            current.saved_awqos = 0;
            current.saved_awregion = 0;
            current.saved_arid = 0;
            current.saved_araddr = 0;
            current.saved_arlen = 0;
            current.saved_arsize = 0;
            current.saved_arburst = 0;
            current.saved_arlock = 0;
            current.saved_arcache = 0;
            current.saved_arprot = 0;
            current.saved_arqos = 0;
            current.saved_arregion = 0;
        end

        function out = blank_outputs(obj)
            out = struct();
            out.s_awready = zeros(1, obj.masters);
            out.s_wready = zeros(1, obj.masters);
            out.s_bid = zeros(1, obj.masters);
            out.s_bresp = zeros(1, obj.masters);
            out.s_bvalid = zeros(1, obj.masters);
            out.s_arready = zeros(1, obj.masters);
            out.s_rid = zeros(1, obj.masters);
            out.s_rdata = zeros(1, obj.masters);
            out.s_rresp = zeros(1, obj.masters);
            out.s_rlast = zeros(1, obj.masters);
            out.s_rvalid = zeros(1, obj.masters);
            out.m_awid = zeros(1, obj.targets);
            out.m_awaddr = zeros(1, obj.targets);
            out.m_awlen = zeros(1, obj.targets);
            out.m_awsize = zeros(1, obj.targets);
            out.m_awburst = zeros(1, obj.targets);
            out.m_awlock = zeros(1, obj.targets);
            out.m_awcache = zeros(1, obj.targets);
            out.m_awprot = zeros(1, obj.targets);
            out.m_awqos = zeros(1, obj.targets);
            out.m_awregion = zeros(1, obj.targets);
            out.m_awvalid = zeros(1, obj.targets);
            out.m_wdata = zeros(1, obj.targets);
            out.m_wstrb = zeros(1, obj.targets);
            out.m_wlast = zeros(1, obj.targets);
            out.m_wvalid = zeros(1, obj.targets);
            out.m_bready = zeros(1, obj.targets);
            out.m_arid = zeros(1, obj.targets);
            out.m_araddr = zeros(1, obj.targets);
            out.m_arlen = zeros(1, obj.targets);
            out.m_arsize = zeros(1, obj.targets);
            out.m_arburst = zeros(1, obj.targets);
            out.m_arlock = zeros(1, obj.targets);
            out.m_arcache = zeros(1, obj.targets);
            out.m_arprot = zeros(1, obj.targets);
            out.m_arqos = zeros(1, obj.targets);
            out.m_arregion = zeros(1, obj.targets);
            out.m_arvalid = zeros(1, obj.targets);
            out.m_rready = zeros(1, obj.targets);
        end

        function signals = inputs(obj, varargin)
            if numel(varargin) == 1 && isstruct(varargin{1}) && isscalar(varargin{1})
                provided = varargin{1};
            else
                assert(mod(numel(varargin), 2) == 0, 'MSI:Input', ...
                    'Expected a scalar structure or signal/value pairs');
                provided = struct();
                for i = 1:2:numel(varargin)
                    provided.(char(varargin{i})) = varargin{i+1};
                end
            end

            ports = obj.input_ports;
            names = fieldnames(provided);
            for i = 1:numel(names)
                assert(isfield(ports, names{i}), 'MSI:Input', 'Unknown input signal: %s', names{i});
            end
            names = fieldnames(ports);
            signals = struct();
            for i = 1:numel(names)
                pin = names{i};
                shape = ports.(pin);
                if isfield(provided, pin)
                    value = provided.(pin);
                elseif strcmp(pin, obj.reset_pin)
                    value = 1 - obj.reset_active;
                else
                    value = zeros(1, shape(1));
                end
                validateattributes(value, {'numeric', 'logical'}, ...
                    {'vector', 'real', 'finite', 'integer', 'nonnegative', ...
                     'numel', shape(1), '<=', 2^shape(2) - 1}, 'tick', pin);
                signals.(pin) = reshape(double(value), 1, []);
            end
        end

        function chosen = decode_range(obj, first_addr, last_addr, signals)
            % Require a whole byte or word interval to belong to exactly one target.
            chosen = -1;
            for t = 1:obj.targets
                if ~signals.target_enable(t)
                    continue;
                end
                mask = signals.target_mask(t);
                span = bitxor(2^obj.address_width - 1, mask);
                low = bitand(signals.target_base(t), mask);
                high = bitor(low, span);
                if first_addr <= high && last_addr >= low
                    if chosen >= 0 || bitand(span, span + 1) ~= 0 || ...
                            span + 1 < obj.minimum_window || first_addr < low || last_addr > high
                        chosen = -1;
                        return;
                    end
                    chosen = t - 1;
                end
            end
        end

        function out = cycle(obj, commit, varargin)
            signals = obj.inputs(varargin{:});
            out = obj.blank_outputs();
            if signals.(obj.reset_pin) == obj.reset_active
                if commit
                    obj.routing = obj.initial_state();
                end
                return;
            end
            current = obj.routing;
            next_state = current;

            masters = obj.masters;
            owner = current.owner;
            target = current.target;
            beats_left = current.beats_left;
            switch current.state
                case 'IDLE'
                    % Search the initiators in round-robin order, starting at the next priority.
                    winner = -1;
                    for offset = 0:masters-1
                        index = mod(current.rr + offset, masters);
                        if signals.s_awvalid(index + 1) == 1 || signals.s_arvalid(index + 1) == 1
                            winner = index;
                            break;
                        end
                    end
                    if winner >= 0
                        next_state.owner = winner;
                        next_state.rr = mod(winner + 1, masters);
                        if (signals.s_arvalid(winner + 1) == 1 && ...
                            (current.prefer_read(winner + 1) == 1 || ...
                            signals.s_awvalid(winner + 1) == 0))
                            out.s_arready(winner + 1) = 1;
                            next_state.saved_arid = signals.s_arid(winner + 1);
                            next_state.saved_araddr = signals.s_araddr(winner + 1);
                            next_state.saved_arlen = signals.s_arlen(winner + 1);
                            next_state.saved_arsize = signals.s_arsize(winner + 1);
                            next_state.saved_arburst = signals.s_arburst(winner + 1);
                            next_state.saved_arlock = signals.s_arlock(winner + 1);
                            next_state.saved_arcache = signals.s_arcache(winner + 1);
                            next_state.saved_arprot = signals.s_arprot(winner + 1);
                            next_state.saved_arqos = signals.s_arqos(winner + 1);
                            next_state.saved_arregion = signals.s_arregion(winner + 1);
                            next_state.prefer_read(winner + 1) = 0;
                            route = obj.burst_target(signals.s_araddr(winner + 1), ...
                                signals.s_arlen(winner + 1), ...
                                signals.s_arsize(winner + 1), ...
                                signals.s_arburst(winner + 1), ...
                                signals.s_arlock(winner + 1), ...
                                signals);
                            next_state.beats_left = signals.s_arlen(winner + 1) + 1;
                            if route < 0
                                next_state.state = 'ERROR_R';
                            else
                                next_state.target = route;
                                next_state.state = 'SEND_AR';
                            end
                        else
                            out.s_awready(winner + 1) = 1;
                            next_state.saved_awid = signals.s_awid(winner + 1);
                            next_state.saved_awaddr = signals.s_awaddr(winner + 1);
                            next_state.saved_awlen = signals.s_awlen(winner + 1);
                            next_state.saved_awsize = signals.s_awsize(winner + 1);
                            next_state.saved_awburst = signals.s_awburst(winner + 1);
                            next_state.saved_awlock = signals.s_awlock(winner + 1);
                            next_state.saved_awcache = signals.s_awcache(winner + 1);
                            next_state.saved_awprot = signals.s_awprot(winner + 1);
                            next_state.saved_awqos = signals.s_awqos(winner + 1);
                            next_state.saved_awregion = signals.s_awregion(winner + 1);
                            next_state.prefer_read(winner + 1) = 1;
                            route = obj.burst_target(signals.s_awaddr(winner + 1), ...
                                signals.s_awlen(winner + 1), ...
                                signals.s_awsize(winner + 1), ...
                                signals.s_awburst(winner + 1), ...
                                signals.s_awlock(winner + 1), ...
                                signals);
                            next_state.beats_left = signals.s_awlen(winner + 1) + 1;
                            if route < 0
                                next_state.state = 'DROP_W';
                            else
                                next_state.target = route;
                                next_state.state = 'SEND_AW';
                            end
                        end
                    end
                case 'SEND_AW'
                    out.m_awvalid(target + 1) = 1;
                    out.m_awid(target + 1) = current.saved_awid;
                    out.m_awaddr(target + 1) = current.saved_awaddr;
                    out.m_awlen(target + 1) = current.saved_awlen;
                    out.m_awsize(target + 1) = current.saved_awsize;
                    out.m_awburst(target + 1) = current.saved_awburst;
                    out.m_awlock(target + 1) = current.saved_awlock;
                    out.m_awcache(target + 1) = current.saved_awcache;
                    out.m_awprot(target + 1) = current.saved_awprot;
                    out.m_awqos(target + 1) = current.saved_awqos;
                    out.m_awregion(target + 1) = current.saved_awregion;
                    if signals.m_awready(target + 1) == 1
                        next_state.state = 'SEND_W';
                    end
                case 'SEND_AR'
                    out.m_arvalid(target + 1) = 1;
                    out.m_arid(target + 1) = current.saved_arid;
                    out.m_araddr(target + 1) = current.saved_araddr;
                    out.m_arlen(target + 1) = current.saved_arlen;
                    out.m_arsize(target + 1) = current.saved_arsize;
                    out.m_arburst(target + 1) = current.saved_arburst;
                    out.m_arlock(target + 1) = current.saved_arlock;
                    out.m_arcache(target + 1) = current.saved_arcache;
                    out.m_arprot(target + 1) = current.saved_arprot;
                    out.m_arqos(target + 1) = current.saved_arqos;
                    out.m_arregion(target + 1) = current.saved_arregion;
                    if signals.m_arready(target + 1) == 1
                        next_state.state = 'WAIT_R';
                    end
                case 'SEND_W'
                    out.m_wvalid(target + 1) = signals.s_wvalid(owner + 1);
                    out.m_wdata(target + 1) = signals.s_wdata(owner + 1);
                    out.m_wstrb(target + 1) = signals.s_wstrb(owner + 1);
                    out.m_wlast(target + 1) = signals.s_wlast(owner + 1);
                    out.s_wready(owner + 1) = signals.m_wready(target + 1);
                    if (signals.s_wvalid(owner + 1) == 1 && ...
                        signals.m_wready(target + 1) == 1 && ...
                        signals.s_wlast(owner + 1) == 1)
                        next_state.state = 'WAIT_B';
                    end
                case 'WAIT_B'
                    out.s_bvalid(owner + 1) = signals.m_bvalid(target + 1);
                    out.s_bid(owner + 1) = signals.m_bid(target + 1);
                    out.s_bresp(owner + 1) = signals.m_bresp(target + 1);
                    out.m_bready(target + 1) = signals.s_bready(owner + 1);
                    if signals.m_bvalid(target + 1) == 1 && signals.s_bready(owner + 1) == 1
                        next_state.state = 'IDLE';
                    end
                case 'WAIT_R'
                    out.s_rvalid(owner + 1) = signals.m_rvalid(target + 1);
                    out.s_rid(owner + 1) = signals.m_rid(target + 1);
                    out.s_rdata(owner + 1) = signals.m_rdata(target + 1);
                    out.s_rresp(owner + 1) = signals.m_rresp(target + 1);
                    out.s_rlast(owner + 1) = signals.m_rlast(target + 1);
                    out.m_rready(target + 1) = signals.s_rready(owner + 1);
                    if (signals.m_rvalid(target + 1) == 1 && ...
                        signals.s_rready(owner + 1) == 1 && ...
                        signals.m_rlast(target + 1) == 1)
                        next_state.state = 'IDLE';
                    end
                case 'DROP_W'
                    % Consume every W beat for the rejected AW before issuing a single B response.
                    out.s_wready(owner + 1) = 1;
                    if signals.s_wvalid(owner + 1) == 1
                        next_state.beats_left = beats_left - 1;
                        if beats_left == 1
                            next_state.state = 'ERROR_B';
                        end
                    end
                case 'ERROR_B'
                    out.s_bvalid(owner + 1) = 1;
                    out.s_bresp(owner + 1) = 3;
                    out.s_bid(owner + 1) = current.saved_awid;
                    if signals.s_bready(owner + 1) == 1
                        next_state.state = 'IDLE';
                    end
                case 'ERROR_R'
                    % Return the requested number of error beats under normal R backpressure.
                    out.s_rvalid(owner + 1) = 1;
                    out.s_rresp(owner + 1) = 3;
                    out.s_rid(owner + 1) = current.saved_arid;
                    if beats_left == 1
                        out.s_rlast(owner + 1) = 1;
                    end
                    if signals.s_rready(owner + 1) == 1
                        next_state.beats_left = beats_left - 1;
                        if beats_left == 1
                            next_state.state = 'IDLE';
                        end
                    end
            end

            if commit
                obj.routing = next_state;
            end
        end

        function chosen = burst_target(obj, address, len, size_code, burst, lock, signals)
            % Compute the inclusive footprint for a FIXED, INCR, or WRAP burst.
            chosen = -1;
            if lock || size_code > 2 || burst == 3
                return;
            end

            beats = len + 1;
            beat_size = 2^size_code;
            aligned = floor(address / beat_size) * beat_size;
            first_addr = address;
            switch burst
                case 0
                    if beats > 16
                        return;
                    end
                    last_addr = aligned + beat_size - 1;
                case 1
                    last_addr = aligned + beats * beat_size - 1;
                case 2
                    if address ~= aligned || ~any(beats == [2 4 8 16])
                        return;
                    end
                    span = beats * beat_size;
                    first_addr = floor(aligned / span) * span;
                    last_addr = first_addr + span - 1;
            end
            if last_addr > 4294967295 || floor(first_addr / 4096) ~= floor(last_addr / 4096)
                return;
            end
            chosen = obj.decode_range(first_addr, last_addr, signals);
        end
    end
end
