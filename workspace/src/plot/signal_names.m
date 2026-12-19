function nm = signal_names(config, np, nv, m)
%SIGNAL_NAMES Symbols (LaTeX) and units of the states and inputs, for plot_runs.
%   nm = signal_names(config, np, nv, m)    np positions, nv velocities, m inputs
%   ADD A CASE HERE for a new system (symbol of the position, units, symbol of the input).
%   Default: x_1 .. x_n and u_1 .. u_m without units.
sys = char(config.sim.mode.system);
if startsWith(sys, 'SCARA')
    p = 'q';  pu = 'rad';  vu = 'rad/s';  u = '\tau';  uu = 'N$\cdot$m';
elseif strcmp(sys, 'LinMassSpring')
    p = 'x';  pu = 'm';    vu = 'm/s';    u = 'F';     uu = 'N';
else
    p = 'x';  pu = '';     vu = '';       u = 'u';     uu = '';
end
nm.posBase = p;              nm.velBase = ['\dot{' p '}'];
nm.posUnit = pu;             nm.velUnit = vu;
nm.uBase   = u;              nm.uUnit   = uu;
nm.posIdx  = idx_list(np);   nm.velIdx  = idx_list(nv);
nm.uIdx    = idx_list(m);
end

function c = idx_list(k)
% '1', '2', ... or '' when there is only one
if k == 1
    c = {''};
else
    c = arrayfun(@(j) sprintf('%d', j), 1:k, 'UniformOutput', false);
end
end
