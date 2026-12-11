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

% Drive the BackBone interconnect through its normal bus-cycle interface.
test_dir = fileparts(mfilename('fullpath'));
addpath(fullfile(test_dir, '..', '..', '..', 'library', 'core', 'bb'));
total = 0;

% Default port configuration.
model = peripheral_design(2, 2);
common = struct('target_mask', [16128 16128], 'target_enable', [1 1]);
steps = {

    % Reset the routing state and check idle outputs.
    struct('puc_rst', 1, 'target_base', [0 256]), ...
        struct('s_per_dout', [0 0], 'm_per_addr', [0 0], 'm_per_en', [0 0], 'm_per_we', [0 0], 'm_per_din', [0 ...
            0], 's_per_ready', [0 0], 's_per_error', [0 0]);
    struct('target_base', [0 256]), ...
        struct();

    % Rotate grants, return the selected read data, and reject invalid address windows.
    struct('target_base', [0 256], 'm_per_dout', [51966 48879], 's_per_en', [1 1], 's_per_addr', [0 260], ...
        's_per_we', [3 0], 's_per_din', [4660 0]), ...
        struct('s_per_ready', [1 0], 'm_per_en', [1 0], 's_per_dout', [51966 0], 'm_per_din', [4660 0], ...
            'm_per_we', [3 0]);
    struct('target_base', [0 256], 'm_per_dout', [51966 48879], 's_per_en', [1 1], 's_per_addr', [0 260], ...
        's_per_we', [3 0], 's_per_din', [4660 0]), ...
        struct('s_per_ready', [0 1], 'm_per_en', [0 1], 's_per_dout', [0 48879], 'm_per_din', [0 0], 'm_per_we', ...
            [0 0]);
    struct('target_base', [0 256], 'm_per_dout', [51966 48879], 's_per_en', [1 1], 's_per_addr', [0 260], ...
        's_per_we', [3 0], 's_per_din', [4660 0]), ...
        struct('s_per_ready', [1 0], 'm_per_en', [1 0], 's_per_dout', [51966 0], 'm_per_din', [4660 0], ...
            'm_per_we', [3 0]);
    struct('target_base', [0 256], 'm_per_dout', [51966 48879], 's_per_en', [0 1], 's_per_addr', [0 517]), ...
        struct('s_per_ready', [0 1], 's_per_error', [0 1], 'm_per_en', [0 0]);
    struct('m_per_dout', [51966 48879], 's_per_en', [1 0]), ...
        struct('s_per_ready', [1 0], 's_per_error', [1 0], 'm_per_en', [0 0]);
    struct('puc_rst', 1, 'target_base', [0 256], 'm_per_dout', [51966 48879]), ...
        struct('s_per_dout', [0 0], 'm_per_addr', [0 0], 'm_per_en', [0 0], 'm_per_we', [0 0], 'm_per_din', [0 ...
            0], 's_per_ready', [0 0], 's_per_error', [0 0]);
    struct('target_base', [0 256], 'm_per_dout', [51966 48879]), ...
        struct('s_per_ready', [0 0]);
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

% MASTERS = 3, TARGETS = 1
model = peripheral_design(3, 1);
common = struct('target_mask', [16128], 'target_enable', [1]);
steps = {

    % Reset the routing state and check idle outputs.
    struct('puc_rst', 1), ...
        struct('s_per_dout', [0 0 0], 'm_per_addr', [0], 'm_per_en', [0], 'm_per_we', [0], 'm_per_din', [0], ...
            's_per_ready', [0 0 0], 's_per_error', [0 0 0]);
    struct(), ...
        struct();

    % Rotate grants, return the selected read data, and reject invalid address windows.
    struct('m_per_dout', [51966], 's_per_en', [1 1 1], 's_per_we', [3 0 0], 's_per_din', [4660 0 0]), ...
        struct('s_per_ready', [1 0 0], 'm_per_en', [1], 's_per_dout', [51966 0 0], 'm_per_din', [4660], ...
            'm_per_we', [3]);
    struct('m_per_dout', [51966], 's_per_en', [1 1 1], 's_per_we', [3 0 0], 's_per_din', [4660 0 0]), ...
        struct('s_per_ready', [0 1 0], 'm_per_en', [1], 's_per_dout', [0 51966 0], 'm_per_din', [0], 'm_per_we', ...
            [0]);
    struct('m_per_dout', [51966], 's_per_en', [1 1 1], 's_per_we', [3 0 0], 's_per_din', [4660 0 0]), ...
        struct('s_per_ready', [0 0 1], 'm_per_en', [1], 's_per_dout', [0 0 51966], 'm_per_din', [0], 'm_per_we', ...
            [0]);
    struct('m_per_dout', [51966], 's_per_en', [1 1 1], 's_per_we', [3 0 0], 's_per_din', [4660 0 0]), ...
        struct('s_per_ready', [1 0 0], 'm_per_en', [1], 's_per_dout', [51966 0 0], 'm_per_din', [4660], ...
            'm_per_we', [3]);
    struct('m_per_dout', [51966], 's_per_en', [0 1 0], 's_per_addr', [0 517 0]), ...
        struct('s_per_ready', [0 1 0], 's_per_error', [0 1 0], 'm_per_en', [0]);
    struct('puc_rst', 1, 'm_per_dout', [51966]), ...
        struct('s_per_dout', [0 0 0], 'm_per_addr', [0], 'm_per_en', [0], 'm_per_we', [0], 'm_per_din', [0], ...
            's_per_ready', [0 0 0], 's_per_error', [0 0 0]);
    struct('m_per_dout', [51966]), ...
        struct('s_per_ready', [0 0 0]);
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

fprintf('BackBone MSI passed %d cycles.\n', total);
