%% Simulation: 2-link SCARA simulated by Simscape Multibody, then 3D replay
% Robot variant "SCARA 2-Link Multibody" (SystemSym.SCARA2LinkMultibody): the dynamics come from the
% 3D bodies (same parameters as the math model). After the run the motion is replayed in 3D
% (Mechanics Explorer, Animate3D) and saved in results/run_sim_scara_multibody_yyyyMMdd_HHmmss.mat.

%% 1. Clear
clearvars; close all; clc;

%% 2. Config 
config = default_config();

% custom modes:
config.sim.mode.system     = SystemSym.SCARA2LinkMultibody;
config.sim.mode.controller = ControllerType.NonLinearFL;    % reference: default_config (Trajectory)
config.sim.autoPlot        = true;                          % 2D plots / 3D replay done below
config.sim.saveLastSim     = false;

config = apply_sim_config(config, 'default_params');

% custom params:
% ...

%% 3. Run
run_sim(config);
out = evalin('base', 'out');

%% 4. Save
outFile = setup_results(mfilename('fullpath'), true);
save(outFile, 'out', 'config');
log_saved_result(outFile);