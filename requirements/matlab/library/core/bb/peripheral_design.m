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
    % BackBone master/slave interconnect.
    % Each bus signal contains one value per initiator (s_*) or target (m_*).
    % Port zero is the first entry. Clock edges are represented by tick calls.
    % Use evaluate to observe outputs without committing a clock edge.
    % Supply one enabled power-of-two address window per mapped target.
    % Keep the address map stable for the duration of an outstanding transfer.
    % Bus signal widths and sidebands follow the UART interfaces.
    % BackBone has no native stall or error pins. A wrapper keeps PER_EN and
    % its payload asserted until s_per_ready, and samples s_per_error at that edge.
    % Targets use the original 14-bit word address and combinational read data.

    properties (SetAccess = private)
        masters
        targets
    end

    properties (Access = private)
        routing
        input_ports
    end

    properties (Constant, Access = private)
        reset_pin = 'puc_rst';
        reset_active = 1;
        address_width = 14;
        minimum_window = 1;
    end

    methods
        function obj = peripheral_design(masters, targets)
            if nargin < 1
                masters = 2;
            end
            if nargin < 2
                targets = 2;
            end

            validateattributes(masters, {'numeric','logical'}, {'scalar','integer','>=',1});
            obj.masters = double(masters);
            validateattributes(targets, {'numeric','logical'}, {'scalar','integer','>=',1});
            obj.targets = double(targets);

            % Group UART-derived bus signals by initiator or target.
            obj.input_ports = struct();
            obj.input_ports.s_per_en = [masters 1];
            obj.input_ports.s_per_addr = [masters 14];
            obj.input_ports.s_per_din = [masters 16];
            obj.input_ports.s_per_we = [masters 2];
            obj.input_ports.puc_rst = [1 1];
            obj.input_ports.m_per_dout = [targets 16];
            obj.input_ports.target_base = [targets 14];
            obj.input_ports.target_mask = [targets 14];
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
            current.rr = 0;
        end

        function out = blank_outputs(obj)
            out = struct();
            out.s_per_dout = zeros(1, obj.masters);
            out.m_per_addr = zeros(1, obj.targets);
            out.m_per_en = zeros(1, obj.targets);
            out.m_per_we = zeros(1, obj.targets);
            out.m_per_din = zeros(1, obj.targets);
            out.s_per_ready = zeros(1, obj.masters);
            out.s_per_error = zeros(1, obj.masters);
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
            % Search the initiators in round-robin order, starting at the next priority.
            winner = -1;
            for offset = 0:masters-1
                index = mod(current.rr + offset, masters);
                if signals.s_per_en(index + 1) == 1
                    winner = index;
                    break;
                end
            end
            if winner >= 0
                route = obj.decode_range(signals.s_per_addr(winner + 1), signals.s_per_addr(winner + 1), signals);
                out.s_per_ready(winner + 1) = 1;
                if route < 0
                    out.s_per_error(winner + 1) = 1;
                else
                    out.m_per_en(route + 1) = signals.s_per_en(winner + 1);
                    out.m_per_addr(route + 1) = signals.s_per_addr(winner + 1);
                    out.m_per_we(route + 1) = signals.s_per_we(winner + 1);
                    out.m_per_din(route + 1) = signals.s_per_din(winner + 1);
                    out.s_per_dout(winner + 1) = signals.m_per_dout(route + 1);
                end
                next_state.rr = mod(winner + 1, masters);
            end

            if commit
                obj.routing = next_state;
            end
        end

    end
end
