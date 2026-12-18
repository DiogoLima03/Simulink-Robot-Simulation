function mdl = mb_create_viz_model(file, buildFcn)
%MB_CREATE_VIZ_MODEL New model for 3D replay of a motion (no dynamics).
%   mb_create_viz_model('.../<robot>_replay_boxes.slx', @(m) mb_build_scara(m, 'motion', ...
%       struct('fromWorkspace', 'viz_q', 'filterTime', 'config.anim3d.filter_time')))
%   buildFcn(mdl) builds the mechanism in 'motion' mode fed by From Workspace 'viz_q' = [t q1 .. qn].
%   Stop time: viz_tEnd (base workspace). Variable-step solver, Mechanics Explorer shows the result.
[folder, mdl] = fileparts(file);
if ~isfolder(folder), mkdir(folder); end
if bdIsLoaded(mdl), close_system(mdl, 0); end
new_system(mdl);
try
    buildFcn(mdl);
    set_param(mdl, 'StopTime', 'viz_tEnd', 'SolverType', 'Variable-step', 'MaxStep', '0.01');
    try
        set_param(mdl, 'Solver', 'daessc');
    catch
        set_param(mdl, 'Solver', 'ode23t');
    end
    save_system(mdl, file);
catch err
    close_system(mdl, 0);
    rethrow(err);
end
addpath(folder);
end
