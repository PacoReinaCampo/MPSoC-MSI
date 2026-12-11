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

% Drive the APB4 interconnect through its normal bus-cycle interface.
test_dir = fileparts(mfilename('fullpath'));
addpath(fullfile(test_dir, '..', '..', '..', 'library', 'core', 'apb4'));
total = 0;

% Default port configuration.
model = peripheral_design(2, 2);
common = struct('target_base', [0 256], 'target_mask', [4294967040 4294967040], 'target_enable', [1 1]);
steps = {

    % Reset the routing state and check idle outputs.
    struct('presetn', 0), ...
        struct('s_prdata', [0 0], 's_pready', [0 0], 's_pslverr', [0 0], 'm_psel', [0 0], 'm_penable', [0 0], ...
            'm_paddr', [0 0], 'm_pwrite', [0 0], 'm_pprot', [0 0], 'm_pwdata', [0 0], 'm_pstrb', [0 0]);
    struct(), ...
        struct();

    % Reconstruct SETUP for each waiting initiator and hold ACCESS while stalled.
    struct('s_psel', [1 1], 's_paddr', [16 288], 's_pwrite', [0 1], 's_pwdata', [0 305419896], 's_pstrb', [0 ...
        15], 's_pprot', [0 5]), ...
        struct('m_psel', [0 0], 's_pready', [0 0]);
    struct('s_psel', [1 1], 's_paddr', [16 288], 's_pwrite', [0 1], 's_pwdata', [0 305419896], 's_pstrb', [0 ...
        15], 's_pprot', [0 5], 's_penable', [1 1]), ...
        struct('m_psel', [1 0], 'm_penable', [0 0], 'm_paddr', [16 0], 's_pready', [0 0]);
    struct('s_psel', [1 1], 's_paddr', [16 288], 's_pwrite', [0 1], 's_pwdata', [0 305419896], 's_pstrb', [0 ...
        15], 's_pprot', [0 5], 's_penable', [1 1]), ...
        struct('m_psel', [1 0], 'm_penable', [1 0], 's_pready', [0 0]);
    struct('s_psel', [1 1], 's_paddr', [16 288], 's_pwrite', [0 1], 's_pwdata', [0 305419896], 's_pstrb', [0 ...
        15], 's_pprot', [0 5], 's_penable', [1 1], 'm_pready', [1 1], 'm_prdata', [287454020 0]), ...
        struct('s_pready', [1 0], 's_prdata', [287454020 0]);
    struct('s_psel', [0 1], 's_paddr', [16 288], 's_pwrite', [0 1], 's_pwdata', [0 305419896], 's_pstrb', [0 ...
        15], 's_pprot', [0 5], 's_penable', [0 1]), ...
        struct('m_psel', [0 0]);
    struct('s_psel', [0 1], 's_paddr', [16 288], 's_pwrite', [0 1], 's_pwdata', [0 305419896], 's_pstrb', [0 ...
        15], 's_pprot', [0 5], 's_penable', [0 1]), ...
        struct('m_paddr', [0 288], 'm_pwdata', [0 305419896], 'm_pstrb', [0 15], 'm_pprot', [0 5], 'm_psel', [0 ...
            1], 'm_penable', [0 0]);
    struct('s_psel', [0 1], 's_paddr', [16 288], 's_pwrite', [0 1], 's_pwdata', [0 305419896], 's_pstrb', [0 ...
        15], 's_pprot', [0 5], 's_penable', [0 1], 'm_pready', [0 1], 'm_pslverr', [0 1]), ...
        struct('m_paddr', [0 288], 'm_pwdata', [0 305419896], 'm_pstrb', [0 15], 'm_pprot', [0 5], 'm_psel', [0 ...
            1], 'm_penable', [0 1], 's_pready', [0 1], 's_pslverr', [0 1]);

    % Finish an unmapped access with PSLVERR and no target selection.
    struct('s_psel', [1 0], 's_paddr', [512 0]), ...
        struct();
    struct('s_psel', [1 0], 's_paddr', [512 0], 's_penable', [1 0]), ...
        struct('m_psel', [0 0], 's_pready', [0 0]);
    struct('s_psel', [1 0], 's_paddr', [512 0], 's_penable', [1 0]), ...
        struct('m_psel', [0 0], 's_pready', [1 0], 's_pslverr', [1 0]);
    struct('presetn', 0), ...
        struct('s_prdata', [0 0], 's_pready', [0 0], 's_pslverr', [0 0], 'm_psel', [0 0], 'm_penable', [0 0], ...
            'm_paddr', [0 0], 'm_pwrite', [0 0], 'm_pprot', [0 0], 'm_pwdata', [0 0], 'm_pstrb', [0 0]);
    struct(), ...
        struct('s_pready', [0 0]);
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

fprintf('APB4 MSI passed %d cycles.\n', total);
