%% Experiment: Nominal Baseline Simulation (2-link SCARA, default_config)

clearvars; close all; clc;

% 1. Define experiment paths relative to this script's location
outFile = setup_results(mfilename('fullpath'));

% 2. Load default mode configuration and apply default_params.mlx (returns the full config)
config = default_config();
config.sim.mode.controller = ControllerType.NonLinearFL;
config.sim.mode.refGeneration = RefGeneration.Trajectory;
config = apply_sim_config(config, 'default_params');

% 3. Run simulation
run_sim(config);
out = evalin('base', 'out');

% 4. Save simulation results and exact configuration used
save(outFile, 'out', 'config');
log_saved_result(outFile);
