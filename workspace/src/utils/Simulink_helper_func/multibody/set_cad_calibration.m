function set_cad_calibration(robot, cadSign, cadOffset)
%SET_CAD_CALIBRATION Joint mapping of a robot's CAD replay:  q_cad = cadSign .* q + cadOffset.
%   set_cad_calibration('scara_2link', [1 -1], [0 pi])   joint 2 reversed, arm 2 folded back at zero
%   set_cad_calibration('scara_2link', [1 1], [0 0])     CAD joints match the model
%   Stored in src/models/robots/<robot>/robot.json, so it belongs to that robot / CAD export.
%   Test first:  Animate3D(plotData, config, robot, cadSign, cadOffset)
%   Also used when a CAD plant is built (cad_add_robot_variant): rebuild the plant after changing it.
info = robot_info(robot);
info.cad_sign   = double(cadSign(:).');
info.cad_offset = double(cadOffset(:).');
robot_info(robot, info);
fprintf('%s: cad_sign = %s, cad_offset = %s saved in robot.json.\n', robot, ...
    mat2str(info.cad_sign), mat2str(info.cad_offset, 4));
end
