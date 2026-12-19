%% Experiment: Nominal Baseline Simulation (2-link SCARA, default_config)

%% 1. Clear
clearvars; close all; clc;

%% 2. Config
config = default_config();

% custom modes:
config.sim.mode.controller = ControllerType.NonLinearFL;
config.sim.mode.refGeneration = RefGeneration.Trajectory;

config = apply_sim_config(config, 'default_params');

% custom parameters:
% ...

%% 3. Run 
run_sim(config);
out = evalin('base', 'out');

%% 4. Save
outFile = setup_results(mfilename('fullpath'));
save(outFile, 'out', 'config');
log_saved_result(outFile);
