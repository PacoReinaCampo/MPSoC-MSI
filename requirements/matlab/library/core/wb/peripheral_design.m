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
    % Wishbone Classic master/slave interconnect.
    % Each bus signal contains one value per initiator (s_*) or target (m_*).
    % Port zero is the first entry. Clock edges are represented by tick calls.
    % Use evaluate to observe outputs without committing a clock edge.
    % Supply one enabled power-of-two address window per mapped target.
    % Keep the address map stable for the duration of an outstanding transfer.
    % Bus signal widths and sidebands follow the UART interfaces.
    % Each Classic transfer is arbitrated through ACK, ERR, or initiator abort.
    % With WB_WORD_ADDRESSING = 1, the window configuration still uses byte addresses.

    properties (SetAccess = private)
        masters
        targets
        wb_word_addressing
    end

    properties (Access = private)
        routing
        input_ports
    end

    properties (Constant, Access = private)
        reset_pin = 'rst_i';
        reset_active = 1;
        address_width = 32;
        minimum_window = 4;
    end

    methods
        function obj = peripheral_design(masters, targets, wb_word_addressing)
            if nargin < 1
                masters = 2;
            end
            if nargin < 2
                targets = 2;
            end
            if nargin < 3
                wb_word_addressing = 0;
            end

            validateattributes(masters, {'numeric','logical'}, {'scalar','integer','>=',1});
            obj.masters = double(masters);
            validateattributes(targets, {'numeric','logical'}, {'scalar','integer','>=',1});
            obj.targets = double(targets);
            validateattributes(wb_word_addressing, {'numeric','logical'}, {'scalar','integer','>=',0, '<=', 1});
            obj.wb_word_addressing = double(wb_word_addressing);

            % Group UART-derived bus signals by initiator or target.
            obj.input_ports = struct();
            obj.input_ports.s_cyc_i = [masters 1];
            obj.input_ports.s_stb_i = [masters 1];
            obj.input_ports.s_we_i = [masters 1];
            obj.input_ports.s_adr_i = [masters 32];
            obj.input_ports.s_dat_i = [masters 32];
            obj.input_ports.s_sel_i = [masters 4];
            obj.input_ports.rst_i = [1 1];
            obj.input_ports.m_dat_o = [targets 32];
            obj.input_ports.m_ack_o = [targets 1];
            obj.input_ports.m_err_o = [targets 1];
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
            out.s_dat_o = zeros(1, obj.masters);
            out.s_ack_o = zeros(1, obj.masters);
            out.s_err_o = zeros(1, obj.masters);
            out.m_adr_i = zeros(1, obj.targets);
            out.m_dat_i = zeros(1, obj.targets);
            out.m_sel_i = zeros(1, obj.targets);
            out.m_we_i = zeros(1, obj.targets);
            out.m_cyc_i = zeros(1, obj.targets);
            out.m_stb_i = zeros(1, obj.targets);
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
            wb_word_addressing = obj.wb_word_addressing;
            route = -1;
            owner = current.owner;
            target = current.target;
            switch current.state
                case 'IDLE'
                    % Search the initiators in round-robin order, starting at the next priority.
                    winner = -1;
                    for offset = 0:masters-1
                        index = mod(current.rr + offset, masters);
                        if signals.s_cyc_i(index + 1) == 1 && signals.s_stb_i(index + 1) == 1
                            winner = index;
                            break;
                        end
                    end
                    if winner >= 0
                        byte_addr = signals.s_adr_i(winner + 1);
                        if wb_word_addressing == 1
                            byte_addr = signals.s_adr_i(winner + 1) * 4;
                        end
                        if wb_word_addressing == 0 || (signals.s_adr_i(winner + 1) < 1073741824)
                            route = obj.decode_range(byte_addr, byte_addr, signals);
                        end
                        next_state.rr = mod(winner + 1, masters);
                        if route < 0
                            out.s_err_o(winner + 1) = 1;
                        else
                            out.m_adr_i(route + 1) = signals.s_adr_i(winner + 1);
                            out.m_dat_i(route + 1) = signals.s_dat_i(winner + 1);
                            out.m_sel_i(route + 1) = signals.s_sel_i(winner + 1);
                            out.m_we_i(route + 1) = signals.s_we_i(winner + 1);
                            out.m_cyc_i(route + 1) = signals.s_cyc_i(winner + 1);
                            out.m_stb_i(route + 1) = signals.s_stb_i(winner + 1);
                            out.s_dat_o(winner + 1) = signals.m_dat_o(route + 1);
                            out.s_ack_o(winner + 1) = signals.m_ack_o(route + 1);
                            out.s_err_o(winner + 1) = signals.m_err_o(route + 1);
                            if signals.m_ack_o(route + 1) == 0 && signals.m_err_o(route + 1) == 0
                                next_state.owner = winner;
                                next_state.target = route;
                                next_state.state = 'WAIT_TARGET';
                            end
                        end
                    end
                case 'WAIT_TARGET'
                    % Do not switch targets or initiators while the selected cycle is waiting.
                    if signals.s_cyc_i(owner + 1) == 1
                        out.m_adr_i(target + 1) = signals.s_adr_i(owner + 1);
                        out.m_dat_i(target + 1) = signals.s_dat_i(owner + 1);
                        out.m_sel_i(target + 1) = signals.s_sel_i(owner + 1);
                        out.m_we_i(target + 1) = signals.s_we_i(owner + 1);
                        out.m_cyc_i(target + 1) = signals.s_cyc_i(owner + 1);
                        out.m_stb_i(target + 1) = signals.s_stb_i(owner + 1);
                        if signals.s_stb_i(owner + 1) == 1
                            out.s_dat_o(owner + 1) = signals.m_dat_o(target + 1);
                            out.s_ack_o(owner + 1) = signals.m_ack_o(target + 1);
                            out.s_err_o(owner + 1) = signals.m_err_o(target + 1);
                            if signals.m_ack_o(target + 1) == 1 || signals.m_err_o(target + 1) == 1
                                next_state.state = 'IDLE';
                            end
                        end
                    else
                        next_state.state = 'IDLE';
                    end
            end

            if commit
                obj.routing = next_state;
            end
        end

    end
end
