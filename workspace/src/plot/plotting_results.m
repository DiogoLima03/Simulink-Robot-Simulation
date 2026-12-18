function plotData = plotting_results(out, config)
    arguments
        out
        config (1,1) struct
    end

    % The standard plots (PlotStatesEstDes, PlotError, PlotInput, Animate2LinkSCARA) are written
    % for the 2-link SCARA (2 joints, 4 states). They run for every system that belongs to the
    % scara_2link robot folder (robot.json "systems": equations, Multibody, CAD plant, ...).
    % Other plants: only the save step below.
    isScara = ~isfield(config.sim.mode, 'system') || ...
        strcmp(robot_for_system(config.sim.mode.system), 'scara_2link');

    % 1. Extract normalized signals into plotData struct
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
        if isScara
            PlotStatesEstDes(plotData);
            PlotError(plotData, config);
            PlotInput(plotData, config);
            Animate2LinkSCARA(plotData, config);
        else
            fprintf('%s autoPlot: the standard plots are for the scara_2link robot, skipped for SystemSym.%s.\n', ...
                project_tag(), char(config.sim.mode.system));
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
