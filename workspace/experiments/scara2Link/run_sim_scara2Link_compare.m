%% Compare: the 2-link SCARA simulated three ways (equations, parametric Multibody, CAD plant)
% Same controller and reference for all three; one set of comparison plots (plot_runs):
% same colour per joint, line style per run ( - equations, -- Multibody, : CAD ).
% Saves results/run_sim_scara2Link_compare_yyyyMMdd_HHmmss.mat with 'runs' (sim_signals structs).
% To compare controllers instead: loop over ControllerType values with one system.

%% 1. Clear
clearvars; close all; clc;

%% 2. Config
% systems to simulate:
systems = [SystemSym.SCARA2Link, SystemSym.SCARA2LinkMultibody, SystemSym.SCARA2LinkCAD];

runs = cell(1, numel(systems));
for k = 1:numel(systems)
    config = default_config();

    % custom modes:
    config.sim.mode.system     = systems(k);
    config.sim.mode.controller = ControllerType.NonLinearFL;
    config.sim.autoPlot        = false;                      % one comparison plot at the end
    config.sim.saveLastSim     = false;

    config = apply_sim_config(config, 'default_params');
    
    % custom params:
    if systems(k) == SystemSym.SCARA2LinkMultibody
        % SCARA2LinkMultibody that is the same as SCARA2Link, now with double of the material density
        config.robot.cs.rho = config.robot.cs.rho*2;
        [config.robot.dyn.m1, config.robot.dyn.I1] = RectangleHollowLink( ...
            config.robot.cs.b_outer, ...
            config.robot.cs.h, ...
            config.robot.cs.t, ...
            config.robot.cs.t, ...
            config.robot.cs.L, ...
            config.robot.cs.rho );
    end

    % 3. Run
    run_sim(config);
    out = evalin('base', 'out');
    runs{k} = sim_signals(out, config, char(systems(k)));
end

%% 3.5 Plot
plot_runs(runs{:});

%% 4. Save
outFile = setup_results(mfilename('fullpath'), true);
save(outFile, 'runs');
log_saved_result(outFile);
