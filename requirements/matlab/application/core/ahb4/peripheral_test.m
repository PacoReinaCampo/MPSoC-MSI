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

% Drive the AHB4 interconnect through its normal bus-cycle interface.
test_dir = fileparts(mfilename('fullpath'));
addpath(fullfile(test_dir, '..', '..', '..', 'library', 'core', 'ahb4'));
total = 0;

% Default port configuration.
model = peripheral_design(2, 2);
common = struct('target_base', [0 256], 'target_mask', [4294967040 4294967040], 'target_enable', [1 1]);
steps = {

    % Reset the routing state and check idle outputs.
    struct('hresetn', 0), ...
        struct('s_hrdata', [0 0], 's_hreadyout', [0 0], 's_hresp', [0 0], 'm_hsel', [0 0], 'm_haddr', [0 0], ...
            'm_htrans', [0 0], 'm_hwrite', [0 0], 'm_hsize', [0 0], 'm_hburst', [0 0], 'm_hprot', [0 0], ...
            'm_hmastlock', [0 0], 'm_hwdata', [0 0], 'm_hready', [0 0]);
    struct(), ...
        struct();

    % Queue concurrent addresses and hold write data through a target stall.
    struct('s_hready', [1 1], 'm_hreadyout', [1 1], 's_hsel', [1 1], 's_htrans', [2 2], 's_haddr', [16 288], ...
        's_hsize', [2 2], 's_hwrite', [1 0]), ...
        struct('s_hreadyout', [1 1]);
    struct('s_hready', [1 1], 'm_hreadyout', [1 1], 's_hwdata', [270544960 0]), ...
        struct('s_hreadyout', [0 0], 'm_hsel', [0 0]);
    struct('s_hready', [1 1], 'm_hreadyout', [1 1], 's_hwdata', [270544960 0]), ...
        struct('m_hsel', [1 0], 'm_hready', [1 0], 'm_haddr', [16 0], 'm_hwrite', [1 0], 's_hreadyout', [0 0]);
    struct('s_hready', [1 1], 'm_hreadyout', [0 1], 's_hwdata', [270544960 0]), ...
        struct('m_hwdata', [270544960 0], 's_hreadyout', [0 0], 'm_hready', [0 0]);

    % Accept a pipelined address while completing its preceding transfer.
    struct('s_hready', [1 1], 'm_hreadyout', [1 1], 's_hwdata', [270544960 0], 's_hsel', [1 0], 's_htrans', [2 ...
        0], 's_haddr', [528 0], 's_hsize', [2 0]), ...
        struct('m_hwdata', [270544960 0], 's_hreadyout', [1 0], 'm_hready', [1 0]);
    struct('s_hready', [1 1], 'm_hreadyout', [1 1]), ...
        struct('s_hreadyout', [0 0], 'm_hsel', [0 0]);
    struct('s_hready', [1 1], 'm_hreadyout', [1 1]), ...
        struct('s_hreadyout', [0 0], 'm_hsel', [0 1], 'm_hready', [0 1], 'm_haddr', [0 288]);
    struct('s_hready', [1 1], 'm_hreadyout', [1 1], 'm_hrdata', [0 2882400085]), ...
        struct('s_hreadyout', [0 1], 's_hrdata', [0 2882400085], 'm_hready', [0 1]);
    struct('s_hready', [1 1], 'm_hreadyout', [1 1]), ...
        struct('s_hreadyout', [0 1], 'm_hsel', [0 0]);
    struct('s_hready', [1 1], 'm_hreadyout', [1 1]), ...
        struct('s_hreadyout', [0 1], 's_hresp', [1 0], 'm_hsel', [0 0]);
    struct('s_hready', [1 1], 'm_hreadyout', [1 1]), ...
        struct('s_hreadyout', [1 1], 's_hresp', [1 0], 'm_hsel', [0 0]);
    struct('s_hready', [1 1], 'm_hreadyout', [1 1]), ...
        struct('s_hreadyout', [1 1], 's_hresp', [0 0]);

    % Reject a burst with the standard two-cycle ERROR response.
    struct('s_hready', [1 1], 'm_hreadyout', [1 1], 's_hsel', [0 1], 's_htrans', [0 2], 's_haddr', [0 32], ...
        's_hburst', [0 2], 's_hsize', [0 2]), ...
        struct();
    struct('s_hready', [1 1], 'm_hreadyout', [1 1]), ...
        struct();
    struct('s_hready', [1 1], 'm_hreadyout', [1 1]), ...
        struct('s_hresp', [0 1], 's_hreadyout', [1 0], 'm_hsel', [0 0]);
    struct('s_hready', [1 1], 'm_hreadyout', [1 1]), ...
        struct('s_hresp', [0 1], 's_hreadyout', [1 1], 'm_hsel', [0 0]);
    struct('hresetn', 0, 's_hready', [1 1], 'm_hreadyout', [1 1]), ...
        struct('s_hrdata', [0 0], 's_hreadyout', [0 0], 's_hresp', [0 0], 'm_hsel', [0 0], 'm_haddr', [0 0], ...
            'm_htrans', [0 0], 'm_hwrite', [0 0], 'm_hsize', [0 0], 'm_hburst', [0 0], 'm_hprot', [0 0], ...
            'm_hmastlock', [0 0], 'm_hwdata', [0 0], 'm_hready', [0 0]);
    struct('s_hready', [1 1], 'm_hreadyout', [1 1]), ...
        struct('s_hresp', [0 0]);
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

fprintf('AHB4 MSI passed %d cycles.\n', total);
