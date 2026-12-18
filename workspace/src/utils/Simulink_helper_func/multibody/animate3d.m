function animate3d(robot, t, q, cadSign, cadOffset)
%ANIMATE3D Replay joint positions q(t) of a robot in 3D (Simscape Multibody, Mechanics Explorer).
%   animate3d('scara_2link', t, q)                 t [N x 1] in s, q [N x n] in rad (revolute) / m (prismatic)
%   animate3d(robot, t, q, cadSign, cadOffset)     test a joint mapping without saving it
%   Uses src/models/robots/<robot>/<replay_model>.slx (robot.json). The replay model has no dynamics:
%   q drives its joints. Joint mapping q_cad = cad_sign .* q + cad_offset from robot.json
%   (set_cad_calibration). Most of the time call Animate3D(plotData or out, config) instead.
info = robot_info(robot);
if isempty(info.replay_model)
    error('animate3d: robot "%s" has no replay model yet: run cad_add_replay.', robot);
end
file = fullfile(robot_dir(robot), [info.replay_model '.slx']);
if ~isfile(file), error('animate3d: %s not found.', file); end
mdl = info.replay_model;

t = t(:);
ok = all(isfinite(q), 2) & isfinite(t);
t = t(ok); q = q(ok, :);
[t, iu] = unique(t);
q = q(iu, :);
if numel(t) < 2, error('animate3d: not enough samples.'); end
n = size(q, 2);

if nargin < 4 || isempty(cadSign),   cadSign   = info.cad_sign;   end
if nargin < 5 || isempty(cadOffset), cadOffset = info.cad_offset; end
if numel(cadSign)   ~= n, cadSign   = ones(1, n);  end
if numel(cadOffset) ~= n, cadOffset = zeros(1, n); end
q = q .* cadSign(:).' + cadOffset(:).';

addpath(robot_dir(robot), fullfile(robot_dir(robot), 'cad'));
assignin('base', 'viz_q', [t - t(1), q]);
assignin('base', 'viz_tEnd', t(end) - t(1));

% one replay window at a time: closing the replay model also closes its Mechanics Explorer
if bdIsLoaded(mdl), close_system(mdl, 0); end
load_system(file);
try, set_param(mdl, 'SimMechanicsOpenEditorOnUpdate', 'on'); catch, end
fprintf('%s 3D replay: %s (%s), %.1f s\n', project_tag(), robot, mdl, t(end) - t(1));
sim(mdl);
end
