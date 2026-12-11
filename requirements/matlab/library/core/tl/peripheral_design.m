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
    % TileLink UL master/slave interconnect.
    % Each bus signal contains one value per initiator (s_*) or target (m_*).
    % Port zero is the first entry. Clock edges are represented by tick calls.
    % Use evaluate to observe outputs without committing a clock edge.
    % Supply one enabled power-of-two address window per mapped target.
    % Keep the address map stable for the duration of an outstanding transfer.
    % Bus signal widths and sidebands follow the UART interfaces.
    % One A request is outstanding. The saved payload stays stable until A completes.
    % A local denial preserves the request source, size, and response type.

    properties (SetAccess = private)
        masters
        targets
        source_width
    end

    properties (Access = private)
        routing
        input_ports
    end

    properties (Constant, Access = private)
        reset_pin = 'rst';
        reset_active = 1;
        address_width = 32;
        minimum_window = 4;
    end

    methods
        function obj = peripheral_design(masters, targets, source_width)
            if nargin < 1
                masters = 2;
            end
            if nargin < 2
                targets = 2;
            end
            if nargin < 3
                source_width = 4;
            end

            validateattributes(masters, {'numeric','logical'}, {'scalar','integer','>=',1});
            obj.masters = double(masters);
            validateattributes(targets, {'numeric','logical'}, {'scalar','integer','>=',1});
            obj.targets = double(targets);
            validateattributes(source_width, {'numeric','logical'}, {'scalar','integer','>=',1, '<=', 32});
            obj.source_width = double(source_width);

            % Group UART-derived bus signals by initiator or target.
            obj.input_ports = struct();
            obj.input_ports.s_a_valid = [masters 1];
            obj.input_ports.s_a_opcode = [masters 3];
            obj.input_ports.s_a_param = [masters 3];
            obj.input_ports.s_a_size = [masters 3];
            obj.input_ports.s_a_source = [masters source_width];
            obj.input_ports.s_a_address = [masters 32];
            obj.input_ports.s_a_mask = [masters 4];
            obj.input_ports.s_a_data = [masters 32];
            obj.input_ports.s_a_corrupt = [masters 1];
            obj.input_ports.s_d_ready = [masters 1];
            obj.input_ports.rst = [1 1];
            obj.input_ports.m_a_ready = [targets 1];
            obj.input_ports.m_d_valid = [targets 1];
            obj.input_ports.m_d_opcode = [targets 3];
            obj.input_ports.m_d_param = [targets 2];
            obj.input_ports.m_d_size = [targets 3];
            obj.input_ports.m_d_source = [targets source_width];
            obj.input_ports.m_d_sink = [targets 1];
            obj.input_ports.m_d_denied = [targets 1];
            obj.input_ports.m_d_data = [targets 32];
            obj.input_ports.m_d_corrupt = [targets 1];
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
            current.saved_a_opcode = 0;
            current.saved_a_param = 0;
            current.saved_a_size = 0;
            current.saved_a_source = 0;
            current.saved_a_address = 0;
            current.saved_a_mask = 0;
            current.saved_a_data = 0;
            current.saved_a_corrupt = 0;
        end

        function out = blank_outputs(obj)
            out = struct();
            out.s_a_ready = zeros(1, obj.masters);
            out.s_d_valid = zeros(1, obj.masters);
            out.s_d_opcode = zeros(1, obj.masters);
            out.s_d_param = zeros(1, obj.masters);
            out.s_d_size = zeros(1, obj.masters);
            out.s_d_source = zeros(1, obj.masters);
            out.s_d_sink = zeros(1, obj.masters);
            out.s_d_denied = zeros(1, obj.masters);
            out.s_d_data = zeros(1, obj.masters);
            out.s_d_corrupt = zeros(1, obj.masters);
            out.m_a_valid = zeros(1, obj.targets);
            out.m_a_opcode = zeros(1, obj.targets);
            out.m_a_param = zeros(1, obj.targets);
            out.m_a_size = zeros(1, obj.targets);
            out.m_a_source = zeros(1, obj.targets);
            out.m_a_address = zeros(1, obj.targets);
            out.m_a_mask = zeros(1, obj.targets);
            out.m_a_data = zeros(1, obj.targets);
            out.m_a_corrupt = zeros(1, obj.targets);
            out.m_d_ready = zeros(1, obj.targets);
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
            switch current.state
                case 'IDLE'
                    % Search the initiators in round-robin order, starting at the next priority.
                    winner = -1;
                    for offset = 0:masters-1
                        index = mod(current.rr + offset, masters);
                        if signals.s_a_valid(index + 1) == 1
                            winner = index;
                            break;
                        end
                    end
                    if winner >= 0
                        out.s_a_ready(winner + 1) = 1;
                        route = obj.decode_range(signals.s_a_address(winner + 1), ...
                            signals.s_a_address(winner + 1), ...
                            signals);
                        next_state.saved_a_opcode = signals.s_a_opcode(winner + 1);
                        next_state.saved_a_param = signals.s_a_param(winner + 1);
                        next_state.saved_a_size = signals.s_a_size(winner + 1);
                        next_state.saved_a_source = signals.s_a_source(winner + 1);
                        next_state.saved_a_address = signals.s_a_address(winner + 1);
                        next_state.saved_a_mask = signals.s_a_mask(winner + 1);
                        next_state.saved_a_data = signals.s_a_data(winner + 1);
                        next_state.saved_a_corrupt = signals.s_a_corrupt(winner + 1);
                        next_state.owner = winner;
                        next_state.rr = mod(winner + 1, masters);
                        if route < 0 || signals.s_a_size(winner + 1) > 2
                            next_state.state = 'DENIED_D';
                        else
                            next_state.target = route;
                            next_state.state = 'SEND_A';
                        end
                    end
                case 'SEND_A'
                    out.m_a_valid(target + 1) = 1;
                    out.m_a_opcode(target + 1) = current.saved_a_opcode;
                    out.m_a_param(target + 1) = current.saved_a_param;
                    out.m_a_size(target + 1) = current.saved_a_size;
                    out.m_a_source(target + 1) = current.saved_a_source;
                    out.m_a_address(target + 1) = current.saved_a_address;
                    out.m_a_mask(target + 1) = current.saved_a_mask;
                    out.m_a_data(target + 1) = current.saved_a_data;
                    out.m_a_corrupt(target + 1) = current.saved_a_corrupt;
                    if signals.m_a_ready(target + 1) == 1
                        next_state.state = 'WAIT_D';
                    end
                case 'WAIT_D'
                    out.s_d_valid(owner + 1) = signals.m_d_valid(target + 1);
                    out.s_d_opcode(owner + 1) = signals.m_d_opcode(target + 1);
                    out.s_d_param(owner + 1) = signals.m_d_param(target + 1);
                    out.s_d_size(owner + 1) = signals.m_d_size(target + 1);
                    out.s_d_source(owner + 1) = signals.m_d_source(target + 1);
                    out.s_d_sink(owner + 1) = signals.m_d_sink(target + 1);
                    out.s_d_denied(owner + 1) = signals.m_d_denied(target + 1);
                    out.s_d_data(owner + 1) = signals.m_d_data(target + 1);
                    out.s_d_corrupt(owner + 1) = signals.m_d_corrupt(target + 1);
                    out.m_d_ready(target + 1) = signals.s_d_ready(owner + 1);
                    if signals.s_d_ready(owner + 1) == 1 && signals.m_d_valid(target + 1) == 1
                        next_state.state = 'IDLE';
                    end
                case 'DENIED_D'
                    out.s_d_valid(owner + 1) = 1;
                    out.s_d_denied(owner + 1) = 1;
                    out.s_d_size(owner + 1) = current.saved_a_size;
                    out.s_d_source(owner + 1) = current.saved_a_source;
                    if current.saved_a_opcode == 4
                        out.s_d_opcode(owner + 1) = 1;
                        out.s_d_corrupt(owner + 1) = 1;
                    end
                    if signals.s_d_ready(owner + 1) == 1
                        next_state.state = 'IDLE';
                    end
            end

            if commit
                obj.routing = next_state;
            end
        end

    end
end
