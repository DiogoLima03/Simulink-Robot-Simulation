%% Experiment: Read Sensors from MCU

clearvars; close all; clc;

% 1. Define experiment paths relative to this script's location
outFile = setup_results(mfilename('fullpath'));

% 2. Load config (same as simulation)
config = default_config();
apply_sim_config(config, 'default_params');
config.exp.var.sim_time = 60;                 % finite, so the script ends by itself or "inf", click STOP to finish

% 3. Run in Hardware
data = run_hw(config);                              

% 4. Save simulation results and exact configuration used
save(outFile, 'data', 'config');
log_saved_result(outFile);