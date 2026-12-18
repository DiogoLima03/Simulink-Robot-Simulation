function data = run_hw(config, mdl)
%RUN_HW Build (if needed), flash, connect and run the model on the target board in External mode.
%   data = run_hw(config)                  runs simulink_main
%   data = run_hw(config, 'other_model')
%   Run time: config.hw.var.sim_time [s] (Inf = until you press Stop).
%   Returns the logged signals of the run (Data Inspector run exported as a Dataset).
%   The board is set in Model Settings > Hardware Implementation.
    arguments
        config (1,1) struct
        mdl {mustBeTextScalar} = 'simulink_main'
    end
    mdl = char(mdl);
    tag = project_tag();

    % The model reads 'config' from the base workspace. Its StopTime is config.sim.var.sim_time,
    % so the hardware run time goes there (the expression stays the same: no extra rebuild).
    % Your own 'config' is not changed.
    cfg = config;
    cfg.sim.var.sim_time = config.hw.var.sim_time;
    assignin('base', 'config', cfg);

    open_system(mdl);
    restore = onCleanup(@() restore_outputs(mdl));   % restore setting afterwards, never errors

    set_param(mdl, 'SimulationMode', 'external');
    set_param(mdl, 'ReturnWorkspaceOutputs', 'off');

    fprintf('%s[hw] Building (if needed), flashing and connecting %s...\n', tag, mdl);
    set_param(mdl, 'SimulationCommand', 'connect');    % builds + flashes only when the model changed

    fprintf('%s[hw] Started (stop time %g s)\n', tag, config.hw.var.sim_time);
    t0 = tic;
    set_param(mdl, 'SimulationCommand', 'start');

    while ~strcmp(get_param(mdl, 'SimulationStatus'), 'stopped')
        pause(0.5);
    end
    fprintf('%s[hw] Ended after %.1f s\n', tag, toc(t0));

    sdiRun = Simulink.sdi.getCurrentSimulationRun(mdl);
    data   = sdiRun.export;
end

function restore_outputs(mdl)
    try
        set_param(mdl, 'ReturnWorkspaceOutputs', 'on');
    catch
        % model still running or closed - nothing to restore now
    end
end
