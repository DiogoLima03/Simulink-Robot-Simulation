function Animate3D(src, config, robot, varargin)
%ANIMATE3D 3D replay of a run, for the robot that config.sim.mode.system belongs to.
%   Animate3D(plotData, config)    plotData with fields t, idx, q1 .. qn (extract_plot_data)
%   Animate3D(out, config)         simulation output: joint positions = first n states of out.x
%   Animate3D(..., robot)          a specific robot folder (src/models/robots/<robot>)
%   Animate3D(..., robot, cadSign, cadOffset)   test a CAD joint mapping (see set_cad_calibration)
%   The robot is found through the "systems" list in each robot.json (robot_for_system).
if nargin < 3 || isempty(robot)
    robot = robot_for_system(config.sim.mode.system);
    if isempty(robot)
        error('Animate3D: no robot folder lists SystemSym.%s in its robot.json "systems".', ...
            char(config.sim.mode.system));
    end
end
info = robot_info(robot);
n = info.n_joints;

if isstruct(src) && isfield(src, 'q1')                       % plotData
    t = src.t(src.idx);
    if isempty(n), n = sum(~cellfun(@isempty, regexp(fieldnames(src), '^q\d+$', 'once'))); end
    q = zeros(numel(t), n);
    for k = 1:n, q(:, k) = src.(sprintf('q%d', k))(:); end
else                                                        % Simulink output with To Workspace 'x'
    x = src.x;
    t = x.time;
    X = squeeze(x.signals.values);
    if size(X, 1) ~= numel(t), X = X.'; end
    if isempty(n), n = size(X, 2)/2; end
    q = X(:, 1:n);
end

if ~isempty(info.params_fcn)                                % extra numbers the replay model may use
    config = feval(info.params_fcn, config);
end
assignin('base', 'config', config);
animate3d(robot, t, q, varargin{:});
end
