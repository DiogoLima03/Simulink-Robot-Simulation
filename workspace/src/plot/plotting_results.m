function plotData = plotting_results(out, config)
    arguments
        out
        config (1,1) struct
    end

    % plot_runs (states, errors, inputs) works for every plant. The SCARA also gets plotData
    % (extract_plot_data) for its 2D animation, the 3D replay and the model buttons.
    isScara = ~isfield(config.sim.mode, 'system') || ...
        strcmp(robot_for_system(config.sim.mode.system), 'scara_2link');

    % 1. Extract normalized signals into plotData struct (SCARA)
    plotData = struct();
    if isScara
        plotData = extract_plot_data(out, config);
    end

    % 2. Optionally save latest run in workspace/results/
    if isfield(config.sim, 'saveLastSim') && config.sim.saveLastSim
        workspaceDir = fileparts(fileparts(fileparts(mfilename('fullpath'))));   % this file is in workspace/src/plot
        resultsDir   = fullfile(workspaceDir, 'results');
        if ~exist(resultsDir, 'dir')
            mkdir(resultsDir);
        end
        save(fullfile(resultsDir, 'last_simulation_run.mat'), 'out', 'config');
    end

    % 3. Automatically open plots if autoPlot is enabled
    if isfield(config.sim, 'autoPlot') && config.sim.autoPlot
        try
            plot_runs(sim_signals(out, config));
        catch err
            fprintf(2, '%s plots skipped: %s\n', project_tag(), err.message);
        end
        if isScara
            Animate2LinkSCARA(plotData, config);
        end
        % 3D replay for any system that belongs to a robot folder (robot.json "systems")
        if isfield(config.sim, 'autoPlot3D') && config.sim.autoPlot3D && ...
                ~isempty(robot_for_system(config.sim.mode.system))
            try
                if isScara, Animate3D(plotData, config); else, Animate3D(out, config); end
            catch err
                fprintf(2, '%s 3D animation skipped: %s\n', project_tag(), err.message);
            end
        end
    end
end
