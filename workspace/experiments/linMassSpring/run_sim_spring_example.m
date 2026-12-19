%% Experiment: linear mass-spring-damper driven by a sequence of force sines (open loop)
% Plant SystemSym.LinMassSpring: m*ddot_x + c*dot_x + k*x = F, params config.plant (m, c, k, x0, v0),
% states [x; dot_x]. With ControllerType.Feedthrough the reference is the force F [N] on the mass.
% Plots (plot_runs, automatic): x / x_est, the force F with its reference. Saves 'out', 'config', 'seg'.

%% 1. Clear
clearvars; close all; clc;

%% 2. Config
config = default_config();

% custom modes:
config.sim.mode.system        = SystemSym.LinMassSpring;
config.sim.mode.controller    = ControllerType.Feedthrough;     % reference -> force
config.sim.mode.refGeneration = RefGeneration.SineSequence;

config = apply_sim_config(config, 'default_params');
% custom parameters:
config.ref.seq.table    = ref_table([5 10], [0.5 1 2 5], 4);    % force amplitudes [N] x frequencies [Hz], 4 cycles each
seg = ref_sequence_segments(config.ref.seq.table, config.ref.t_start, config.ref.seq.t_pause);
config.sim.var.sim_time = seg(end).t1 + 2;                      % [s] whole sequence + 2 s

%% 3. Run
out = run_sim(config);

%% 4. Save
outFile = setup_results(mfilename('fullpath'), true);
save(outFile, 'out', 'config', 'seg');
log_saved_result(outFile);
