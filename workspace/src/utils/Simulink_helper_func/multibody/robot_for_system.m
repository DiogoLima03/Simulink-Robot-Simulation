function robot = robot_for_system(sys)
%ROBOT_FOR_SYSTEM Robot folder whose robot.json lists this SystemSym value ('' if none).
%   robot = robot_for_system(config.sim.mode.system)
robot = '';
root = fileparts(robot_dir('x'));
d = dir(root);
d = d([d.isdir] & ~startsWith({d.name}, '.'));
for k = 1:numel(d)
    info = robot_info(d(k).name);
    if any(strcmp(info.systems, char(sys)))
        robot = d(k).name;
        return
    end
end
end
