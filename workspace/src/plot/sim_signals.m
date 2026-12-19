function S = sim_signals(out, config, label)
%SIM_SIGNALS Signals of one simulation run in a common form, for ANY plant (used by plot_runs).
%   S = sim_signals(out, config)              label = '<system> / <controller>'
%   S = sim_signals(out, config, 'my label')  label shown in the legends when comparing runs
%
%   Reads the logged signals of simulink_main: x, x_est, x_d, u, e_i. Convention of every Robot
%   variant: x = [positions; velocities] -> n states, np positions, nv velocities.
%   Fields
%     label, system, t [N x 1], n, np, nv, m (number of inputs)
%     x, x_est, x_d   [N x n]  (NaN where not available, e.g. no observer or no state reference)
%     u               [N x m]  forces / torques sent to the plant
%     u_ref           [N x k]  actuator reference (torque / force references), [] if none
%     e_i             [N x k]  integral error of the controller, [] if not logged
%     u_max           [1 x m]  saturation limits, [] when InputSaturation is not active
%     names           symbols and units (signal_names)
if nargin < 3 || isempty(label)
    label = sprintf('%s / %s', char(config.sim.mode.system), char(config.sim.mode.controller));
end

xs = get_sig(out, 'x');
if isempty(xs), error('sim_signals: the run has no logged signal ''x''.'); end
[x, t] = to_rows(xs, []);
N  = numel(t);
n  = size(x, 2);
np = ceil(n/2);
nv = n - np;

S.label  = char(label);
S.system = char(config.sim.mode.system);
S.t  = t;
S.n  = n;  S.np = np;  S.nv = nv;
S.x  = x;

% estimated states
S.x_est = NaN(N, n);
v = to_rows(get_sig(out, 'x_est'), t);
if size(v, 2) == n, S.x_est = v; end

% inputs
S.u = to_rows(get_sig(out, 'u'), t);
if isempty(S.u), S.u = NaN(N, 1); end
S.m = size(S.u, 2);

% reference: desired states or an actuator reference
S.x_d   = NaN(N, n);
S.u_ref = [];
v = to_rows(get_sig(out, 'x_d'), t);
if ~isempty(v)
    w = size(v, 2);
    stateRef = any(config.sim.mode.refGeneration == [RefGeneration.Regulation, RefGeneration.Trajectory]);
    if stateRef && w >= n                         % [q_d; dq_d] (a trajectory may add ddq_d: ignored)
        S.x_d = v(:, 1:n);
    elseif config.sim.mode.controller == ControllerType.PlantInverse   % reference = desired positions
        k = min(w, np);
        S.x_d(:, 1:k) = v(:, 1:k);
    elseif w == n && w ~= S.m
        S.x_d = v;
    else
        S.u_ref = v;
    end
end

% integral error (only some controllers log it)
S.e_i = to_rows(get_sig(out, 'e_i'), t);

% saturation limits
S.u_max = [];
try
    if config.sim.mode.inputSaturation == InputSaturation.Active
        um = config.robot.motor.saturation.tau_max(:).';
        if isscalar(um), um = repmat(um, 1, S.m); end
        S.u_max = um;
    end
catch
end

S.names = signal_names(config, np, nv, S.m);
end

% ---------------------------------------------------------------------------------------------
function s = get_sig(out, name)
s = [];
try
    if isstruct(out)
        if isfield(out, name), s = out.(name); end
    else
        s = out.get(name);
    end
catch
end
end

function [M, ts] = to_rows(sig, t)
% logged signal -> [N x channels] on the time vector t (t = [] : keep its own time)
M = [];  ts = [];
if isempty(sig), return; end
if isstruct(sig) && isfield(sig, 'signals')
    v = sig.signals.values;
    if isfield(sig, 'time'), ts = sig.time(:); end
elseif isa(sig, 'timeseries')
    v = sig.Data;  ts = sig.Time(:);
else
    return
end
v = double(v);
if ndims(v) == 3
    M = reshape(v, [], size(v, 3)).';                 % [a x b x N] -> [N x a*b]
else
    M = v;
    if ~isempty(ts) && size(M, 1) ~= numel(ts) && size(M, 2) == numel(ts), M = M.'; end
end
if isempty(t)                                         % this signal defines the time vector
    t = ts;
    if isempty(t), t = (0:size(M, 1)-1).'; end
    ts = t;
    return
end
N = numel(t);
if size(M, 1) == N, return; end
if size(M, 1) == 1                                    % constant signal logged once
    M = repmat(M, N, 1);
elseif numel(ts) == size(M, 1) && numel(ts) > 1       % other rate: hold last value
    [tu, ia] = unique(ts, 'last');
    M = interp1(tu, M(ia, :), t, 'previous', 'extrap');
else
    M = [];                                           % unknown layout: leave it out
end
end
