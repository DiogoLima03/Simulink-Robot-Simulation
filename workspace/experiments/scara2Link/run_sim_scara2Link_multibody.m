%% Simulation: 2-link SCARA simulated by Simscape Multibody, then 3D replay
% Robot variant "SCARA 2-Link Multibody" (SystemSym.SCARA2LinkMultibody): the dynamics come from the
% 3D bodies (same parameters as the math model). After the run the motion is replayed in 3D
% (Mechanics Explorer, Animate3D) and saved in results/run_sim_scara_multibody_yyyyMMdd_HHmmss.mat.

clearvars; close all; clc;
bdclose('scara_2link_replay');               % close an old 3D replay window

% 1. Config (modes BEFORE apply_sim_config: it creates the variant selectors)
config = default_config();
config.sim.mode.system     = SystemSym.SCARA2LinkMultibody;
config.sim.mode.controller = ControllerType.NonLinearFL;    % reference: default_config (Trajectory)
config.sim.autoPlot        = true;                         % 2D plots / 3D replay done below
config.sim.saveLastSim     = false;
config = apply_sim_config(config, 'default_params');

% 2. Run simulation (no live 3D view: config.sim.multibodyLiveView = false)
run_sim(config);
out = evalin('base', 'out');
plotData = extract_plot_data(out, config);
assignin('base', 'plotData', plotData);       % for the model buttons (Plot x, Plot Errors, 3D Animation)

% 3. Save
outFile = setup_results(mfilename('fullpath'), true);
save(outFile, 'out', 'config');
log_saved_result(outFile);