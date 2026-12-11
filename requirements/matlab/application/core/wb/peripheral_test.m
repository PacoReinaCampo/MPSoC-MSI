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

% Drive the Wishbone Classic interconnect through its normal bus-cycle interface.
test_dir = fileparts(mfilename('fullpath'));
addpath(fullfile(test_dir, '..', '..', '..', 'library', 'core', 'wb'));
total = 0;

% Default port configuration.
model = peripheral_design(2, 2, 0);
common = struct('target_base', [0 256], 'target_mask', [4294967040 4294967040], 'target_enable', [1 1]);
steps = {

    % Reset the routing state and check idle outputs.
    struct('rst_i', 1), ...
        struct('s_dat_o', [0 0], 's_ack_o', [0 0], 's_err_o', [0 0], 'm_adr_i', [0 0], 'm_dat_i', [0 0], ...
            'm_sel_i', [0 0], 'm_we_i', [0 0], 'm_cyc_i', [0 0], 'm_stb_i', [0 0]);
    struct(), ...
        struct();

    % Lock the Classic transfer until the selected target responds.
    struct('s_cyc_i', [1 1], 's_stb_i', [1 1], 's_we_i', [1 0], 's_adr_i', [16 288], 's_dat_i', [3735928559 0], ...
        's_sel_i', [15 15]), ...
        struct('m_cyc_i', [1 0], 'm_adr_i', [16 0], 'm_dat_i', [3735928559 0], 's_ack_o', [0 0]);
    struct('s_cyc_i', [1 1], 's_stb_i', [1 1], 's_we_i', [1 0], 's_adr_i', [16 288], 's_dat_i', [3735928559 0], ...
        's_sel_i', [15 15], 'm_ack_o', [0 1]), ...
        struct('m_cyc_i', [1 0], 's_ack_o', [0 0]);
    struct('s_cyc_i', [1 1], 's_stb_i', [1 1], 's_we_i', [1 0], 's_adr_i', [16 288], 's_dat_i', [3735928559 0], ...
        's_sel_i', [15 15], 'm_ack_o', [1 0]), ...
        struct('m_cyc_i', [1 0], 's_ack_o', [1 0]);
    struct('s_cyc_i', [0 1], 's_stb_i', [0 1], 's_we_i', [1 0], 's_adr_i', [16 288], 's_dat_i', [3735928559 0], ...
        's_sel_i', [15 15], 'm_ack_o', [0 1], 'm_dat_o', [0 153]), ...
        struct('m_cyc_i', [0 1], 'm_adr_i', [0 288], 's_ack_o', [0 1], 's_dat_o', [0 153]);
    struct('s_cyc_i', [1 0], 's_stb_i', [1 0], 's_adr_i', [768 0]), ...
        struct('s_err_o', [1 0], 'm_cyc_i', [0 0]);
    struct('s_cyc_i', [1 1], 's_stb_i', [1 1], 's_we_i', [1 0], 's_adr_i', [16 288], 's_dat_i', [3735928559 0], ...
        's_sel_i', [15 15]), ...
        struct();
    struct(), ...
        struct('m_cyc_i', [0 0], 's_err_o', [0 0]);

    % Reject word addresses that overflow the byte address space.
    struct('rst_i', 1), ...
        struct('s_dat_o', [0 0], 's_ack_o', [0 0], 's_err_o', [0 0], 'm_adr_i', [0 0], 'm_dat_i', [0 0], ...
            'm_sel_i', [0 0], 'm_we_i', [0 0], 'm_cyc_i', [0 0], 'm_stb_i', [0 0]);
    struct(), ...
        struct('s_ack_o', [0 0], 's_err_o', [0 0]);
};

for cycle = 1:size(steps, 1)
    signals = common;
    drive = steps{cycle, 1};
    names = fieldnames(drive);
    for k = 1:numel(names)
        signals.(names{k}) = drive.(names{k});
    end
    preview = model.evaluate(signals);
    actual = model.tick(signals);
    assert(isequal(preview, actual), 'Cycle %d: evaluate changed the routing state', cycle);
    expected = steps{cycle, 2};
    names = fieldnames(expected);
    for k = 1:numel(names)
        pin = names{k};
        assert(isequal(actual.(pin), expected.(pin)), 'Cycle %d: unexpected %s', cycle, pin);
    end
end
total = total + size(steps, 1);

% WB_WORD_ADDRESSING = 1
model = peripheral_design(2, 2, 1);
common = struct('target_base', [0 256], 'target_mask', [4294967040 4294967040], 'target_enable', [1 1]);
steps = {

    % Reset the routing state and check idle outputs.
    struct('rst_i', 1), ...
        struct('s_dat_o', [0 0], 's_ack_o', [0 0], 's_err_o', [0 0], 'm_adr_i', [0 0], 'm_dat_i', [0 0], ...
            'm_sel_i', [0 0], 'm_we_i', [0 0], 'm_cyc_i', [0 0], 'm_stb_i', [0 0]);
    struct(), ...
        struct();

    % Lock the Classic transfer until the selected target responds.
    struct('s_cyc_i', [1 1], 's_stb_i', [1 1], 's_we_i', [1 0], 's_adr_i', [4 72], 's_dat_i', [3735928559 0], ...
        's_sel_i', [15 15]), ...
        struct('m_cyc_i', [1 0], 'm_adr_i', [4 0], 'm_dat_i', [3735928559 0], 's_ack_o', [0 0]);
    struct('s_cyc_i', [1 1], 's_stb_i', [1 1], 's_we_i', [1 0], 's_adr_i', [4 72], 's_dat_i', [3735928559 0], ...
        's_sel_i', [15 15], 'm_ack_o', [0 1]), ...
        struct('m_cyc_i', [1 0], 's_ack_o', [0 0]);
    struct('s_cyc_i', [1 1], 's_stb_i', [1 1], 's_we_i', [1 0], 's_adr_i', [4 72], 's_dat_i', [3735928559 0], ...
        's_sel_i', [15 15], 'm_ack_o', [1 0]), ...
        struct('m_cyc_i', [1 0], 's_ack_o', [1 0]);
    struct('s_cyc_i', [0 1], 's_stb_i', [0 1], 's_we_i', [1 0], 's_adr_i', [4 72], 's_dat_i', [3735928559 0], ...
        's_sel_i', [15 15], 'm_ack_o', [0 1], 'm_dat_o', [0 153]), ...
        struct('m_cyc_i', [0 1], 'm_adr_i', [0 72], 's_ack_o', [0 1], 's_dat_o', [0 153]);
    struct('s_cyc_i', [1 0], 's_stb_i', [1 0], 's_adr_i', [192 0]), ...
        struct('s_err_o', [1 0], 'm_cyc_i', [0 0]);
    struct('s_cyc_i', [1 1], 's_stb_i', [1 1], 's_we_i', [1 0], 's_adr_i', [4 72], 's_dat_i', [3735928559 0], ...
        's_sel_i', [15 15]), ...
        struct();
    struct(), ...
        struct('m_cyc_i', [0 0], 's_err_o', [0 0]);

    % Reject word addresses that overflow the byte address space.
    struct('s_cyc_i', [0 1], 's_stb_i', [0 1], 's_adr_i', [0 1073741824]), ...
        struct('s_err_o', [0 1], 'm_cyc_i', [0 0]);
    struct('rst_i', 1), ...
        struct('s_dat_o', [0 0], 's_ack_o', [0 0], 's_err_o', [0 0], 'm_adr_i', [0 0], 'm_dat_i', [0 0], ...
            'm_sel_i', [0 0], 'm_we_i', [0 0], 'm_cyc_i', [0 0], 'm_stb_i', [0 0]);
    struct(), ...
        struct('s_ack_o', [0 0], 's_err_o', [0 0]);
};

for cycle = 1:size(steps, 1)
    signals = common;
    drive = steps{cycle, 1};
    names = fieldnames(drive);
    for k = 1:numel(names)
        signals.(names{k}) = drive.(names{k});
    end
    preview = model.evaluate(signals);
    actual = model.tick(signals);
    assert(isequal(preview, actual), 'Cycle %d: evaluate changed the routing state', cycle);
    expected = steps{cycle, 2};
    names = fieldnames(expected);
    for k = 1:numel(names)
        pin = names{k};
        assert(isequal(actual.(pin), expected.(pin)), 'Cycle %d: unexpected %s', cycle, pin);
    end
end
total = total + size(steps, 1);

fprintf('Wishbone Classic MSI passed %d cycles.\n', total);
