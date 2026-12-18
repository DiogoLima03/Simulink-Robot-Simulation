function mb_connect_joints(sys, joints, mode, opts)
%MB_CONNECT_JOINTS Connect the joints of a Simscape Multibody mechanism to Simulink signals.
%   Works for any mechanism: the parametric SCARA (mb_build_scara) or a SolidWorks import
%   (mb_import_cad). The joints must be directly inside sys.
%
%   mb_connect_joints(sys, {'Joint 1', 'Joint 2'}, 'torque')
%       Inport 'Tau' [n x 1] -> joint torques (revolute, N*m) / forces (prismatic, N),
%       motion computed by Simscape, joints sense position and velocity
%       -> Outport 'States' = [q1..qn, dq1..dqn]  (same interface as the Robot variants)
%   mb_connect_joints(sys, joints, 'motion')
%       Inport 'q' [n x 1] -> joint positions (rad / m), filtered to get velocity and acceleration,
%       torques computed. For animating a given motion (no dynamics).
%   opts (optional struct):
%       .fromWorkspace  variable name: a From Workspace block ([t q1 .. qn]) instead of the Inport
%       .filterTime     time constant of the motion input filter [s] (char or number), default 0.01
%       torque mode only (a CAD whose joint direction / zero pose differs from your equations):
%       .sign, .offset  [1 x n] q = sign.*(q_cad - offset), dq = sign.*dq_cad, tau_cad = sign.*tau
%       .q0, .dq0       {1 x n} initial joint position / velocity expressions in YOUR convention
%                       (e.g. 'config.sim.var.init_cond.ang_pos(1)'); converted to the CAD joints
%       .damping        {1 x n} joint damping expressions (N*m/(rad/s) or N/(m/s))
if nargin < 4, opts = struct(); end
joints = cellstr(joints);
n = numel(joints);
torque = strcmpi(mode, 'torque');
if ~torque && ~strcmpi(mode, 'motion')
    error('mb_connect_joints: mode must be ''torque'' or ''motion''.');
end
filterTime = '0.01';
if isfield(opts, 'filterTime'), filterTime = num2str_if(opts.filterTime); end
sgn = ones(1, n);  off = zeros(1, n);
if isfield(opts, 'sign')   && numel(opts.sign)   == n, sgn = double(opts.sign(:).');   end
if isfield(opts, 'offset') && numel(opts.offset) == n, off = double(opts.offset(:).'); end

% --- input: Inport or From Workspace, then Demux ------------------------------------
if torque, inName = 'Tau'; else, inName = 'q'; end
inBlk = [sys '/' inName];
if getSimulinkBlockHandle(inBlk) == -1
    if isfield(opts, 'fromWorkspace')
        add_block('built-in/FromWorkspace', inBlk, 'Position', [-330 92 -260 118], ...
            'VariableName', opts.fromWorkspace, 'Interpolate', 'on', ...
            'OutputAfterFinalValue', 'Holding final value');
    else
        add_block('built-in/Inport', inBlk, 'Position', [-300 98 -270 112]);
    end
end
dmxName = ['Demux ' inName];
add_block('built-in/Demux', [sys '/' dmxName], 'Outputs', num2str(n), ...
    'Position', [-220 60 -215 60 + 120*n]);
if torque
    % Tau + zeros(n,1): gives Simulink the size n of Tau, also when every torque source upstream is
    % a Ground (controller "None", no disturbances), the same way the SCARA equations do.
    add_block('built-in/Constant', [sys '/zeros n'], 'Value', sprintf('zeros(%d,1)', n), ...
        'Position', [-330 160 -270 190]);
    add_block('built-in/Sum', [sys '/Size n'], 'Inputs', '++', 'IconShape', 'rectangular', ...
        'Position', [-255 90 -240 130]);
    add_line(sys, [inName '/1'], 'Size n/1', 'autorouting', 'smart');
    add_line(sys, 'zeros n/1', 'Size n/2', 'autorouting', 'smart');
    add_line(sys, 'Size n/1', [dmxName '/1'], 'autorouting', 'smart');
else
    add_line(sys, [inName '/1'], [dmxName '/1'], 'autorouting', 'smart');
end

% --- output: Mux -> States (torque mode) -------------------------------------------------
if torque
    add_block('built-in/Mux', [sys '/Mux States'], 'Inputs', num2str(2*n), ...
        'Position', [900 60 905 60 + 120*n]);
    if getSimulinkBlockHandle([sys '/States']) == -1
        add_block('built-in/Outport', [sys '/States'], 'Position', [960 98 990 112]);
    end
    add_line(sys, 'Mux States/1', 'States/1', 'autorouting', 'smart');
end

% --- joints ------------------------------------------------------------------------------
for k = 1:n
    j = [sys '/' joints{k}];
    if getSimulinkBlockHandle(j) == -1
        error('mb_connect_joints: joint "%s" not found directly inside "%s".', joints{k}, sys);
    end
    prism = is_prismatic(j);
    if prism
        uPos = 'm';   uVel = 'm/s';   uAct = 'N';
        actParam = 'ForceActuationMode';  actIn = 'InputForce';  actComp = 'ComputedForce';
    else
        uPos = 'rad'; uVel = 'rad/s'; uAct = 'N*m';
        actParam = 'TorqueActuationMode'; actIn = 'InputTorque'; actComp = 'ComputedTorque';
    end
    if torque
        mb_setp(j, actParam, actIn, 'MotionActuationMode', 'ComputedMotion');
        mb_setp(j, 'SensePosition', 'on', 'SenseVelocity', 'on');
        if isfield(opts, 'damping') && numel(opts.damping) >= k && ~isempty(opts.damping{k})
            if prism, uD = 'N/(m/s)'; else, uD = 'N*m/(rad/s)'; end
            mb_setp(j, 'DampingCoefficient', char(opts.damping{k}), 'DampingCoefficientUnits', uD);
        end
        if isfield(opts, 'q0') && numel(opts.q0) >= k && ~isempty(opts.q0{k})
            mb_setp(j, 'PositionTargetSpecify', 'on', 'PositionTargetPriority', 'High', ...
                'PositionTargetValue', sprintf('%.17g*(%s) + %.17g', sgn(k), opts.q0{k}, off(k)), ...
                'PositionTargetValueUnits', uPos);
        end
        if isfield(opts, 'dq0') && numel(opts.dq0) >= k && ~isempty(opts.dq0{k})
            mb_setp(j, 'VelocityTargetSpecify', 'on', 'VelocityTargetPriority', 'High', ...
                'VelocityTargetValue', sprintf('%.17g*(%s)', sgn(k), opts.dq0{k}), ...
                'VelocityTargetValueUnits', uVel);
        end
    else
        mb_setp(j, 'MotionActuationMode', 'InputMotion', actParam, actComp);
    end

    y = 60 + 120*(k-1);
    spsName = sprintf('S-PS %d', k);
    sps = [sys '/' spsName];
    add_block(mb_lib('Simulink-PS Converter'), sps, 'Position', [-150 y -110 y+30]);
    if torque
        mb_setp(sps, 'Unit', uAct);
    else
        mb_setp(sps, 'Unit', uPos, 'FilteringAndDerivatives', 'filter', ...
            'SimscapeFilterOrder', '2', 'InputFilterTimeConstant', filterTime);
    end
    src = sprintf('%s/%d', dmxName, k);
    if torque && sgn(k) ~= 1                                           % tau_cad = sign*tau
        gName = sprintf('sign tau%d', k);
        add_block('built-in/Gain', [sys '/' gName], 'Gain', sprintf('%.17g', sgn(k)), ...
            'Position', [-190 y -165 y+30]);
        add_line(sys, src, [gName '/1'], 'autorouting', 'smart');
        src = [gName '/1'];
    end
    add_line(sys, src, [spsName '/1'], 'autorouting', 'smart');
    add_line(sys, mb_port(sps, 'RConn', 1), mb_port(j, 'LConn', 2));   % actuation input of the joint

    if torque
        names = {'q', 'dq'};
        units = {uPos, uVel};
        for s = 1:2                                                     % RConn 2 = position, 3 = velocity
            pssName = sprintf('PS-S %s%d', names{s}, k);
            pss = [sys '/' pssName];
            add_block(mb_lib('PS-Simulink Converter'), pss, 'Position', [780 y+40*(s-1) 820 y+40*(s-1)+30]);
            mb_setp(pss, 'Unit', units{s});
            add_line(sys, mb_port(j, 'RConn', 1+s), mb_port(pss, 'LConn', 1));
            src = [pssName '/1'];
            if s == 1 && off(k) ~= 0                                    % q = sign*(q_cad - offset)
                bName = sprintf('offset q%d', k);
                add_block('built-in/Bias', [sys '/' bName], 'Bias', sprintf('%.17g', -off(k)), ...
                    'Position', [835 y 860 y+30]);
                add_line(sys, src, [bName '/1'], 'autorouting', 'smart');
                src = [bName '/1'];
            end
            if sgn(k) ~= 1
                gName = sprintf('sign %s%d', names{s}, k);
                add_block('built-in/Gain', [sys '/' gName], 'Gain', sprintf('%.17g', sgn(k)), ...
                    'Position', [868 y+40*(s-1) 890 y+40*(s-1)+30]);
                add_line(sys, src, [gName '/1'], 'autorouting', 'smart');
                src = [gName '/1'];
            end
            h = add_line(sys, src, sprintf('Mux States/%d', (s-1)*n + k), 'autorouting', 'smart');
            set_param(h, 'Name', sprintf('%s%d', names{s}, k));
        end
    end
end
end

function tf = is_prismatic(j)
tf = false;
try, tf = contains(get_param(j, 'ReferenceBlock'), 'Prismatic'); catch, end
if ~tf
    try, tf = contains(get_param(j, 'MaskType'), 'Prismatic'); catch, end
end
end

function s = num2str_if(v)
if ischar(v) || isstring(v), s = char(v); else, s = sprintf('%.17g', v); end
end
