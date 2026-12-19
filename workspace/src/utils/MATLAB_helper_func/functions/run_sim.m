function out = run_sim(config, mdl)
%RUN_SIM Run the model in normal simulation mode, put 'out' in the base workspace and call plotting_results.
%   out = run_sim(config)                  runs simulink_main, returns the simulation output
%   out = run_sim(config, 'other_model')   runs another model with the same interface
%   run_sim(config)                        also fine: 'out' is in the base workspace as well
%   Stop time: config.sim.var.sim_time (10 s if it is not set).
    arguments
        config (1,1) struct
        mdl {mustBeTextScalar} = 'simulink_main'
    end
    mdl = char(mdl);

    assignin('base', 'config', config);

    % Stop time given explicitly, so the model setting does not matter
    stopTime = 10;
    if isfield(config.sim, 'var') && isfield(config.sim.var, 'sim_time'), stopTime = config.sim.var.sim_time; end
    args = {'SimulationMode', 'normal', 'StopTime', sprintf('%.17g', stopTime)};

    % Simscape Multibody variants open Mechanics Explorer during the run by default. Off unless
    % config.sim.multibodyLiveView = true: the 3D replay (Animate3D) shows the run afterwards,
    % and two 3D windows at once are heavy on the graphics card.
    live = isfield(config.sim, 'multibodyLiveView') && config.sim.multibodyLiveView;
    if has_param(mdl, 'SimMechanicsOpenEditorOnUpdate')
        args = [args, {'SimMechanicsOpenEditorOnUpdate', onoff(live)}];
    end
    simOut = sim(mdl, args{:});
    assignin('base', 'out', simOut);
    out = simOut;

    % Trigger plotting/saving via plotting_results (also puts 'plotData' in Base Workspace)
    if (isfield(config.sim, 'autoPlot') && config.sim.autoPlot) || ...
       (isfield(config.sim, 'saveLastSim') && config.sim.saveLastSim)
        plotData = plotting_results(simOut, config);
        assignin('base', 'plotData', plotData);
    end
end

function tf = has_param(mdl, name)
    tf = false;
    try
        load_system(mdl);
        tf = isfield(get_param(mdl, 'ObjectParameters'), name);
    catch
    end
end

function s = onoff(tf)
    if tf, s = 'on'; else, s = 'off'; end
end
