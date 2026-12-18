function info = robot_info(robot, newInfo)
%ROBOT_INFO Read or write the settings of a robot (src/models/robots/<robot>/robot.json).
%   info = robot_info('scara_2link')         read (missing fields get defaults)
%   robot_info('scara_2link', info)          write
%   Fields
%     name           folder name
%     description    free text
%     n_joints       number of joints (= number of joint positions in the states)
%     systems        SystemSym values that simulate this robot (Animate3D picks the robot by these)
%     params_fcn     optional function config = f(config) run before a replay (extra parameters)
%     replay_model   replay model in the folder (without .slx), used by Animate3D
%     replay_joints  joint blocks of the replay model, in the order of q
%     cad_xml        CAD export used (relative to the robot folder)
%     cad_sign       replay only: q_cad = cad_sign .* q + cad_offset (wrong direction / zero pose in CAD)
%     cad_offset     [rad or m]
%     plant_model    Simscape plant from the CAD (cad_add_robot_variant), without .slx
%     plant_joints   joint blocks of the plant model, in the order of q
%     plant_q0       {1 x n} initial joint positions of the CAD plant, as expressions in YOUR convention
%                    (e.g. "config.sim.var.init_cond.ang_pos(1)"); empty = CAD assembly pose
%     plant_dq0      {1 x n} initial joint velocities (expressions), empty = 0
%     plant_damping  {1 x n} joint damping (expressions), empty = none
%   cad_sign / cad_offset are used by the replay AND baked into the CAD plant when it is built.
d = robot_dir(robot);
f = fullfile(d, 'robot.json');
if nargin > 1
    if ~isfolder(d), mkdir(d); end
    fid = fopen(f, 'w');
    if fid < 0, error('robot_info: cannot write %s', f); end
    fwrite(fid, jsonencode(newInfo, 'PrettyPrint', true));
    fclose(fid);
    info = newInfo;
    return
end
info = struct();
if isfile(f), info = jsondecode(fileread(f)); end
def = struct('name', char(robot), 'description', '', 'n_joints', [], 'systems', {{}}, ...
    'params_fcn', '', 'replay_model', '', 'replay_joints', {{}}, 'cad_xml', '', ...
    'cad_sign', [], 'cad_offset', [], 'plant_model', '', 'plant_joints', {{}}, 'plant_q0', {{}}, 'plant_dq0', {{}}, 'plant_damping', {{}});
fn = fieldnames(def);
for k = 1:numel(fn)
    if ~isfield(info, fn{k}), info.(fn{k}) = def.(fn{k}); end
end
for c = {'systems', 'replay_joints', 'plant_joints', 'plant_q0', 'plant_dq0', 'plant_damping'}   % row cell of char
    v = info.(c{1});
    if isempty(v), v = {}; elseif ischar(v) || isstring(v), v = cellstr(v); end
    info.(c{1}) = reshape(cellstr(v), 1, []);
end
for c = {'cad_sign', 'cad_offset'}
    info.(c{1}) = double(info.(c{1})(:).');
end
end
