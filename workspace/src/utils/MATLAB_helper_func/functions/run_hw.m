function data = run_hw(config, mdl)
    %RUN_HW Build, flash and run the model on the STM32 in External mode; return logged signals.
    if nargin < 2, mdl = 'capstan_main'; end
    
    assignin('base', 'config', config);   % the model reads 'config' from the base workspace
    
    load_system(mdl);
    restore = onCleanup(@() set_param(mdl, ...
        'SimulationMode', 'normal', 'ReturnWorkspaceOutputs', 'on'));   % always restore, even on error
    
    set_param(mdl, 'SimulationMode', 'external');
    set_param(mdl, 'ReturnWorkspaceOutputs', 'off');
    
    fprintf('[capstanDrive][hw] Building and flashing %s...\n', mdl);
    slbuild(mdl);
    
    fprintf('[capstanDrive][hw] Started (stop time %g s)\n', config.exp.var.sim_time);
    t0 = tic;
    set_param(mdl, 'SimulationCommand', 'connect');
    set_param(mdl, 'SimulationCommand', 'start');
    
    while ~strcmp(get_param(mdl, 'SimulationStatus'), 'stopped')
        pause(0.5);
    end
    fprintf('[capstanDrive][hw] Ended after %.1f s\n', toc(t0));
    
    sdiRun = Simulink.sdi.getCurrentSimulationRun(mdl);
    data   = sdiRun.export;
end