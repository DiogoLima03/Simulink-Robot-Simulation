%% Experiment: run the model on the board (External mode) and save the logged signals
% Board: Model Settings > Hardware Implementation. Log the signals you need in the model
% (select a signal > Log Selected Signals); run_hw returns them as a Dataset.

clearvars; close all; clc;

% 1. Config (modes BEFORE apply_sim_config: it creates the variant selectors)
config = default_config();
config = apply_sim_config(config, 'default_params');
config.hw.var.sim_time = 60;          % [s] finite, so the script ends by itself, or Inf and press Stop

% 2. Run on the board, with a Stop button
mdl  = 'simulink_main';
fig  = stop_window(mdl, 'Hardware run');
data = run_hw(config, mdl);
if isvalid(fig), delete(fig); end

% 3. Save results and the exact configuration used (results/run_hw_nominal_yyyyMMdd_HHmmss.mat)
outFile = setup_results(mfilename('fullpath'), true);
save(outFile, 'data', 'config');
log_saved_result(outFile);
