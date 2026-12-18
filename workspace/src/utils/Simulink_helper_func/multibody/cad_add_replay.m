function cad_add_replay(robot, cadFile, joints)
%CAD_ADD_REPLAY Use a CAD export as the 3D replay of a robot (for ANY simulation of it, e.g. your equations).
%   cad_add_replay('scara_2link', cadFile)                            import and list the joints only
%   cad_add_replay('scara_2link', cadFile, {'Revolute1', 'Revolute2'})  build the replay model
%
%   cadFile: Simscape Multibody .xml (Onshape: smexportonshape, or the Multibody Link plugin) or .urdf,
%            normally in src/models/robots/<robot>/cad/ with its STEP / mesh files.
%   joints : joint blocks in the order of q (base joint first), names as listed by the first call.
%   Builds src/models/robots/<robot>/<robot>_replay.slx (CAD mechanism, joints driven by q, no dynamics)
%   and records it in robot.json. Animate3D (button, autoPlot3D, scripts) then shows this CAD.
%   Afterwards: add the SystemSym values that simulate this robot to "systems" in robot.json, and if
%   the CAD pose / directions differ from your model, set_cad_calibration(robot, sign, offset).
d    = robot_dir(robot);
mdl  = [char(robot) '_replay'];
file = fullfile(d, [mdl '.slx']);
mb_smimport(cadFile, mdl);
if nargin < 3 || isempty(joints)
    fprintf('Joints in %s (give them in the order of q, base joint first):\n', cadFile);
    mb_list_joints(mdl);
    close_system(mdl, 0);
    return
end
joints = cellstr(joints);
try
    mb_connect_joints(mdl, joints, 'motion', struct('fromWorkspace', 'viz_q', 'filterTime', '0.01'));
    set_param(mdl, 'StopTime', 'viz_tEnd', 'SolverType', 'Variable-step', 'MaxStep', '0.01');
    try, set_param(mdl, 'Solver', 'daessc'); catch, set_param(mdl, 'Solver', 'ode23t'); end
    if ~isfolder(d), mkdir(d); end
    save_system(mdl, file);
catch err
    close_system(mdl, 0);
    rethrow(err);
end
close_system(mdl, 0);

info = robot_info(robot);
info.replay_model  = mdl;
info.replay_joints = joints;
info.n_joints      = numel(joints);
info.cad_xml       = relpath(cadFile, d);
robot_info(robot, info);
fprintf('Saved %s and %s.\n', file, fullfile(d, 'robot.json'));
if isempty(info.systems)
    fprintf('Next: put the SystemSym values of this robot in "systems" in robot.json.\n');
end
end

function r = relpath(f, d)
f = char(java.io.File(char(f)).getCanonicalPath());
d = char(java.io.File(d).getCanonicalPath());
if startsWith(lower(f), lower([d filesep])), r = strrep(f(numel(d)+2:end), '\', '/'); else, r = f; end
end
