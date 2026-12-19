%% Simulation example: linear mass-spring-damper driven by a force reference (open loop)
% Plant SystemSym.LinMassSpring (Robot/LinMassSpringSystem): m*ddot_x + c*dot_x + k*x = F
% params config.plant (m, c, k, x0, v0), states [x; dot_x].
% The reference blocks (RefGeneration.Sine / ExpSine / SineSequence / Ramp / Staircase) give the
% actuator command; with ControllerType.Feedthrough it is the force F [N] on the mass.
% Saves results/run_sim_spring_example_yyyyMMdd_HHmmss.mat with 'out', 'config' and 'seg'.

clearvars; close all; clc;

% 1. Config (modes BEFORE apply_sim_config: it creates the variant selectors)
config = default_config();
config.sim.mode.system        = SystemSym.LinMassSpring;
config.sim.mode.controller    = ControllerType.Feedthrough;     % reference -> force
config.sim.mode.refGeneration = RefGeneration.SineSequence;
config.sim.autoPlot           = true;                           % plot_runs: x / x_est / x_d, errors, force
config.sim.saveLastSim        = false;
config = apply_sim_config(config, 'default_params');

% 2. What this example changes
config.ref.seq.table    = ref_table([5 10], [0.5 1 2 5], 4);    % force amplitudes [N] x frequencies [Hz], 4 cycles each
seg = ref_sequence_segments(config.ref.seq.table, config.ref.t_start, config.ref.seq.t_pause);
config.sim.var.sim_time = seg(end).t1 + 2;                      % [s] whole sequence + 2 s

% 3. Run simulation
run_sim(config);
out = evalin('base', 'out');

% 4. Force, position and velocity
t = out.x.time;
X = squeeze(out.x.signals.values);                 % states [x, dot_x]
if size(X, 1) ~= numel(t), X = X.'; end
F = squeeze(out.u.signals.values);  F = F(:);
tF = out.u.time;
if numel(F) == 1, F = repmat(F, numel(t), 1); tF = t; end

figure('Name', 'Linear mass-spring-damper');
tiledlayout(3, 1, 'TileSpacing', 'compact');
ax1 = nexttile; plot(tF, F, 'LineWidth', 1.2); ylabel('F [N]'); legend('F (force input)'); grid on
title(sprintf('m = %g kg, c = %g N s/m, k = %g N/m', config.plant.m, config.plant.c, config.plant.k));
ax2 = nexttile; plot(t, 1000*X(:,1), 'LineWidth', 1.2); ylabel('x [mm]'); legend('x (position)'); grid on
ax3 = nexttile; plot(t, X(:,2), 'LineWidth', 1.2); ylabel('dx/dt [m/s]'); legend('dot\_x (velocity)'); grid on
xlabel('t [s]');
linkaxes([ax1 ax2 ax3], 'x');

% 5. Save
outFile = setup_results(mfilename('fullpath'), true);
save(outFile, 'out', 'config', 'seg');
log_saved_result(outFile);
