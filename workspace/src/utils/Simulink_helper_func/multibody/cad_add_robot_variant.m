function cad_add_robot_variant(robot, cadFile, joints, sysName, variantName)
%CAD_ADD_ROBOT_VARIANT A robot simulated by Simscape from its CAD, as a new Robot variant in simulink_main.
%   cad_add_robot_variant('scara_2link', cadFile, {'Revolute1', 'Revolute2'}, 'SCARA2LinkCAD')
%   cad_add_robot_variant(robot, cadFile, joints, sysName, variantName)   block name (default sysName)
%
%   1. Builds src/models/robots/<robot>/<robot>_plant.slx from the CAD (masses, inertias, joints from
%      the CAD): Inport Tau [n] (joint torques N*m / forces N) -> Outport States [q; dq], the same
%      interface as every Robot variant. Physical network on a local fixed-step solver; solver settings
%      copied from simulink_main (needed for a referenced model).
%   2. Adds SystemSym.<sysName> to SystemSym.m (if missing).
%   3. Adds the Robot variant "<variantName>" in simulink_main: a Model block that references the
%      plant model. The plant keeps its own CAD data, so several CAD robots never clash.
%   4. Records plant_model / plant_joints / systems in robot.json (Animate3D replays it too).
%   Then: bdclose all; clear all   (MATLAB has to reload SystemSym), and select it with
%         config.sim.mode.system = SystemSym.<sysName>  (before apply_sim_config).
%   SUBSTITUTE an older variant: make SystemSym.<sysName> the default in default_config.m; delete the old
%   variant block in simulink_main/Robot (and its SystemSym value) only if you no longer need it.
%   Rebuild: delete the variant block in simulink_main/Robot, then run this again.
%   From robot.json (set them BEFORE building): cad_sign / cad_offset (CAD joint direction and zero
%   pose vs your equations, check them with the replay first), plant_q0 / plant_dq0 (initial state in
%   your convention), plant_damping. They are built into the plant: after changing them, rebuild.
if nargin < 5 || isempty(variantName), variantName = sysName; end
joints = cellstr(joints);
n      = numel(joints);
mdl    = 'simulink_main';
d      = robot_dir(robot);
plant  = [char(robot) '_plant'];
file   = fullfile(d, [plant '.slx']);
if ~isvarname(sysName), error('cad_add_robot_variant: "%s" is not a valid enum name.', sysName); end
if bdIsLoaded(mdl) && strcmp(get_param(mdl, 'Dirty'), 'on')
    error('cad_add_robot_variant: %s has unsaved changes. Save or close it first.', mdl);
end
load_system(mdl);
if getSimulinkBlockHandle([mdl '/Robot/' variantName]) ~= -1
    error('cad_add_robot_variant: Robot/%s exists. Delete it in simulink_main first to rebuild it.', variantName);
end

% --- 1. plant model --------------------------------------------------------------------------
fprintf('1/4 Building %s\n', file);
if bdIsLoaded(plant), close_system(plant, 0); end
mb_smimport(cadFile, plant);
try
    mb_use_local_solver(plant, 'config.sim.var.time_step');
    info = robot_info(robot);
    opts = struct('sign', info.cad_sign, 'offset', info.cad_offset, ...
        'q0', {info.plant_q0}, 'dq0', {info.plant_dq0}, 'damping', {info.plant_damping});
    mb_connect_joints(plant, joints, 'torque', opts);
    set_param([plant '/Tau'], 'PortDimensions', num2str(n));      % root inport of a referenced model
    cs = attachConfigSetCopy(plant, getActiveConfigSet(mdl), true);
    setActiveConfigSet(plant, cs.Name);
    % a referenced model may not use Simscape logging; rebuild its target only when it changed
    try, set_param(plant, 'SimscapeLogType', 'none'); catch, end
    try, set_param(plant, 'ModelReferenceMinAlgLoopOccurrences', 'on'); catch, end   % no false algebraic loop Tau -> States
    try, set_param(plant, 'SimMechanicsOpenEditorOnUpdate', 'off'); catch, end   % no Explorer in a referenced model
    % MSVC with Windows SDK 10.0.26100: NAN is no longer a constant -> rt_nonfinite.c fails (C2099).
    % C89/C90 generated code avoids it (MathWorks workaround).
    try, set_param(plant, 'TargetLangStandard', 'C89/C90 (ANSI)'); catch, end
    try, set_param(mdl, 'UpdateModelReferenceTargets', 'IfOutOfDate'); catch, end
    if ~isfolder(d), mkdir(d); end
    save_system(plant, file);
catch err
    close_system(plant, 0);
    rethrow(err);
end
close_system(plant, 0);
addpath(d, fullfile(d, 'cad'));

% --- 2. enum value ----------------------------------------------------------------------------
fprintf('2/4 SystemSym.%s\n', sysName);
add_enum_value('SystemSym', sysName, sprintf('%s simulated by Simscape from its CAD (%s)', robot, plant));

% --- 3. Robot variant -------------------------------------------------------------------------
fprintf('3/4 Adding Robot/%s to %s\n', variantName, mdl);
mb_add_robot_variant(mdl, variantName, sprintf('SystemSymSel == SystemSym.%s', sysName), ...
    @(b) fill_model_reference(b, plant));
save_system(mdl);

% --- 4. robot.json ------------------------------------------------------------------------------
info = robot_info(robot);
info.plant_model  = plant;
info.plant_joints = joints;
if isempty(info.n_joints), info.n_joints = n; end
if ~any(strcmp(info.systems, sysName)), info.systems{end+1} = sysName; end
robot_info(robot, info);
fprintf('4/4 Done. Now: bdclose all; clear all; then use config.sim.mode.system = SystemSym.%s\n', sysName);
end

function fill_model_reference(b, plant)
add_block('built-in/Inport',  [b '/Tau'],    'Position', [ 20 53  50  67]);
add_block('built-in/ModelReference', [b '/' plant], 'ModelName', plant, 'Position', [110 30 260 90]);
% Normal mode: simulated like the rest of the model, no separate C build of the plant
% (Accelerator mode compiles it and needs a working C compiler setup).
set_param([b '/' plant], 'SimulationMode', 'Normal');
add_block('built-in/Outport', [b '/States'], 'Position', [320 53 350  67]);
add_line(b, 'Tau/1', [plant '/1'], 'autorouting', 'smart');
add_line(b, [plant '/1'], 'States/1', 'autorouting', 'smart');
end
