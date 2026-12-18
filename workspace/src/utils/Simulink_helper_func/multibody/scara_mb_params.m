function config = scara_mb_params(config)
%SCARA_MB_PARAMS Extra numbers for the 3D (Simscape Multibody) SCARA, from config.robot_plant.
%   config.robot_plant.mb.inertia  [2x3] principal inertias [Ixx Iyy Izz] of link 1 / 2 about their
%                                  CoM (link along y). Izz = config.robot_plant.dyn.I1 / I2 exactly
%                                  (the planar models only use Izz); Ixx, Iyy from the hollow
%                                  cross-section, scaled the same way.
%   config.robot_plant.mb.gravity  [3x1] gravity vector, same as G_vec_plant (gravity.alpha)
%   config.anim3d.filter_time      [s] input filter of the parametric replay model (scara_2link_replay_boxes)
%   Called at the end of the plant section of default_params, and before a replay (robot.json params_fcn).
P  = config.robot_plant;
cs = P.cs;
b1 = cs.b_outer - 2*cs.t;
h1 = cs.h - 2*cs.t;
Ao = cs.b_outer*cs.h;
Ai = b1*h1;
inertia = zeros(2, 3);
for k = 1:2
    L   = P.geom.(sprintf('l%d', k));
    Ixx = cs.rho*L/12*(Ao*(L^2 + cs.h^2)       - Ai*(L^2 + h1^2));
    Iyy = cs.rho*L/12*(Ao*(cs.b_outer^2 + cs.h^2) - Ai*(b1^2 + h1^2));
    Izz = cs.rho*L/12*(Ao*(L^2 + cs.b_outer^2) - Ai*(L^2 + b1^2));
    s   = P.dyn.(sprintf('I%d', k)) / Izz;
    inertia(k, :) = s*[Ixx, Iyy, Izz];
end
config.robot_plant.mb.inertia = inertia;
alpha = P.gravity.alpha;
config.robot_plant.mb.gravity = 9.81*[sin(alpha); -cos(alpha); 0];
if ~isfield(config, 'anim3d') || ~isfield(config.anim3d, 'filter_time')
    config.anim3d.filter_time = 0.01;
end
end
