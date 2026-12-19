%% Simulation: 2-link SCARA model simulated imported from CAD and simulated using Simscape Multibody, then 3D replay
% Robot variant "SCARA 2-Link CAD" 

%% 1. Clear
clearvars; close all; clc;

%% 2. Config
config = default_config();

% custom modes:
config.sim.mode.system     = SystemSym.SCARA2LinkCAD;
config.sim.mode.controller = ControllerType.NonLinearFL;    % reference: default_config (Trajectory)
config.sim.autoPlot        = true;                         % 2D plots / 3D replay done below
config.sim.saveLastSim     = false;

config = apply_sim_config(config, 'default_params');

% custom params:
% ...

%% 3. Run 
run_sim(config);
out = evalin('base', 'out');
plotData = extract_plot_data(out, config);
assignin('base', 'plotData', plotData);       % for the model buttons (Plot x, Plot Errors, 3D Animation)

%% 4. Save
outFile = setup_results(mfilename('fullpath'), true);
save(outFile, 'out', 'config');
log_saved_result(outFile);

% question do we need to close an open animation window at the start and do
% we need this lines after the run?:
% plotData = extract_plot_data(out, config);
% assignin('base', 'plotData', plotData);       % for the model buttons (Plot x, Plot Errors, 3D Animation)
% also can we make this simpler?:
% run_sim(config);
% out = evalin('base', 'out');
% like this:
% out = run_sim(config); ??? (same for run_hw if needed)