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
    % APB4 master/slave interconnect.
    % Each bus signal contains one value per initiator (s_*) or target (m_*).
    % Port zero is the first entry. Clock edges are represented by tick calls.
    % Use evaluate to observe outputs without committing a clock edge.
    % Supply one enabled power-of-two address window per mapped target.
    % Keep the address map stable for the duration of an outstanding transfer.
    % Bus signal widths and sidebands follow the UART interfaces.
    % Transfers wait for their turn in the access phase, with one active target at a time.

    properties (SetAccess = private)
        masters
        targets
    end

    properties (Access = private)
        routing
        input_ports
    end

    properties (Constant, Access = private)
        reset_pin = 'presetn';
        reset_active = 0;
        address_width = 32;
        minimum_window = 4;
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
            obj.input_ports.s_psel = [masters 1];
            obj.input_ports.s_penable = [masters 1];
            obj.input_ports.s_paddr = [masters 32];
            obj.input_ports.s_pwrite = [masters 1];
            obj.input_ports.s_pwdata = [masters 32];
            obj.input_ports.s_pstrb = [masters 4];
            obj.input_ports.s_pprot = [masters 3];
            obj.input_ports.presetn = [1 1];
            obj.input_ports.m_prdata = [targets 32];
            obj.input_ports.m_pready = [targets 1];
            obj.input_ports.m_pslverr = [targets 1];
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
        end

        function out = blank_outputs(obj)
            out = struct();
            out.s_prdata = zeros(1, obj.masters);
            out.s_pready = zeros(1, obj.masters);
            out.s_pslverr = zeros(1, obj.masters);
            out.m_psel = zeros(1, obj.targets);
            out.m_penable = zeros(1, obj.targets);
            out.m_paddr = zeros(1, obj.targets);
            out.m_pwrite = zeros(1, obj.targets);
            out.m_pprot = zeros(1, obj.targets);
            out.m_pwdata = zeros(1, obj.targets);
            out.m_pstrb = zeros(1, obj.targets);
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
                        if signals.s_psel(index + 1) == 1
                            winner = index;
                            break;
                        end
                    end
                    if winner >= 0
                        route = obj.decode_range(signals.s_paddr(winner + 1), signals.s_paddr(winner + 1), signals);
                        next_state.owner = winner;
                        next_state.target = route;
                        next_state.state = 'SETUP';
                        next_state.rr = mod(winner + 1, masters);
                    end
                case 'SETUP'
                    % Re-create a downstream setup cycle even if the initiator is already waiting in ACCESS.
                    if target >= 0
                        out.m_psel(target + 1) = 1;
                        out.m_paddr(target + 1) = signals.s_paddr(owner + 1);
                        out.m_pwrite(target + 1) = signals.s_pwrite(owner + 1);
                        out.m_pprot(target + 1) = signals.s_pprot(owner + 1);
                        out.m_pwdata(target + 1) = signals.s_pwdata(owner + 1);
                        out.m_pstrb(target + 1) = signals.s_pstrb(owner + 1);
                    end
                    next_state.state = 'ACCESS_PHASE';
                case 'ACCESS_PHASE'
                    if signals.s_psel(owner + 1) == 1 && signals.s_penable(owner + 1) == 1
                        if target < 0
                            out.s_pready(owner + 1) = 1;
                            out.s_pslverr(owner + 1) = 1;
                            next_state.state = 'IDLE';
                        else
                            out.m_psel(target + 1) = 1;
                            out.m_penable(target + 1) = 1;
                            out.m_paddr(target + 1) = signals.s_paddr(owner + 1);
                            out.m_pwrite(target + 1) = signals.s_pwrite(owner + 1);
                            out.m_pprot(target + 1) = signals.s_pprot(owner + 1);
                            out.m_pwdata(target + 1) = signals.s_pwdata(owner + 1);
                            out.m_pstrb(target + 1) = signals.s_pstrb(owner + 1);
                            out.s_pready(owner + 1) = signals.m_pready(target + 1);
                            out.s_pslverr(owner + 1) = signals.m_pslverr(target + 1);
                            out.s_prdata(owner + 1) = signals.m_prdata(target + 1);
                            if signals.m_pready(target + 1) == 1
                                next_state.state = 'IDLE';
                            end
                        end
                    end
            end

            if commit
                obj.routing = next_state;
            end
        end

    end
end
