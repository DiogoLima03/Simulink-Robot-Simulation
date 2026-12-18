function mb_build_scara(sys, mode, opts)
%MB_BUILD_SCARA Parametric 3D 2-link SCARA (Simscape Multibody) inside sys, from config.robot_plant.
%   mb_build_scara(sys, 'torque')   dynamics: Inport 'Tau' [2x1] -> Outport 'States' [q1 q2 dq1 dq2]
%   mb_build_scara(sys, 'motion')   animation: joint angles in, no dynamics (see mb_connect_joints)
%   opts: passed to mb_connect_joints (.fromWorkspace, .filterTime); .localSolver = Ts expression
%         (char) to run the physical network with a local fixed-step solver (needed in simulink_main).
%
%   Same convention as M_plant / G_vec_plant / foward_kin: links along +y at q = 0, joint axes
%   along +z, q2 relative to link 1, gravity config.robot_plant.mb.gravity (from gravity.alpha).
%   Masses, CoM and inertias: config.robot_plant.dyn / geom, extra inertias config.robot_plant.mb.
%   To use a SolidWorks model instead, see mb_import_cad.
if nargin < 3, opts = struct(); end
R  = 'config.robot_plant';

% --- environment ----------------------------------------------------------------------
add_block(mb_lib('World Frame'),             [sys '/World'],           'Position', [ 20 300  60 340]);
add_block(mb_lib('Mechanism Configuration'), [sys '/Mechanism Configuration'], 'Position', [ 20 380  60 420]);
add_block(mb_lib('Solver Configuration'),    [sys '/Solver Configuration'],    'Position', [ 20 460  60 500]);
mb_setp([sys '/Mechanism Configuration'], 'GravityVector', [R '.mb.gravity''']);
if isfield(opts, 'localSolver')
    mb_use_local_solver(sys, opts.localSolver);
end

% --- joints, transforms, links -----------------------------------------------------------
add_block(mb_lib('Revolute Joint'),  [sys '/Joint 1'],       'Position', [150 300 200 350]);
add_block(mb_lib('Rigid Transform'), [sys '/To link 1 centre'], 'Position', [300 220 340 260]);
add_block(mb_lib('Brick Solid'),     [sys '/Link 1'],        'Position', [420 220 460 260]);
add_block(mb_lib('Rigid Transform'), [sys '/To joint 2'],    'Position', [300 300 340 340]);
add_block(mb_lib('Revolute Joint'),  [sys '/Joint 2'],       'Position', [420 300 470 350]);
add_block(mb_lib('Rigid Transform'), [sys '/To link 2 centre'], 'Position', [560 300 600 340]);
add_block(mb_lib('Brick Solid'),     [sys '/Link 2'],        'Position', [680 300 720 340]);

translate([sys '/To link 1 centre'], sprintf('[0, %s.geom.l1/2, 0]', R));
translate([sys '/To joint 2'],       sprintf('[0, %s.geom.l1, 0]',   R));
translate([sys '/To link 2 centre'], sprintf('[0, %s.geom.l2/2, 0]', R));
link([sys '/Link 1'], 1, R, [0.20 0.45 0.80]);
link([sys '/Link 2'], 2, R, [0.85 0.45 0.15]);

c = @(a, b) add_line(sys, a, b);
W = mb_port([sys '/World']);
c(W, mb_port([sys '/Mechanism Configuration']));
c(W, mb_port([sys '/Solver Configuration']));
c(W, mb_port([sys '/Joint 1'], 'LConn', 1));
F1 = mb_port([sys '/Joint 1'], 'RConn', 1);
c(F1, mb_port([sys '/To link 1 centre'], 'LConn', 1));
c(mb_port([sys '/To link 1 centre'], 'RConn', 1), mb_port([sys '/Link 1']));
c(F1, mb_port([sys '/To joint 2'], 'LConn', 1));
c(mb_port([sys '/To joint 2'], 'RConn', 1), mb_port([sys '/Joint 2'], 'LConn', 1));
c(mb_port([sys '/Joint 2'], 'RConn', 1), mb_port([sys '/To link 2 centre'], 'LConn', 1));
c(mb_port([sys '/To link 2 centre'], 'RConn', 1), mb_port([sys '/Link 2']));

% --- joint damping and initial state (dynamics only) -------------------------------------------
if strcmpi(mode, 'torque')
    for k = 1:2
        j = sprintf('%s/Joint %d', sys, k);
        mb_setp(j, 'DampingCoefficient', sprintf('%s.dyn.D%d', R, k), ...
                   'DampingCoefficientUnits', 'N*m/(rad/s)');
        mb_setp(j, 'PositionTargetSpecify', 'on', 'PositionTargetPriority', 'High', ...
                   'PositionTargetValue', sprintf('config.sim.var.init_cond.ang_pos(%d)', k), ...
                   'PositionTargetValueUnits', 'rad');
        mb_setp(j, 'VelocityTargetSpecify', 'on', 'VelocityTargetPriority', 'High', ...
                   'VelocityTargetValue', sprintf('config.sim.var.init_cond.ang_vel(%d)', k), ...
                   'VelocityTargetValueUnits', 'rad/s');
    end
end

% --- Simulink interface ------------------------------------------------------------------------
mb_connect_joints(sys, {'Joint 1', 'Joint 2'}, mode, opts);
end

function translate(blk, offset)
mb_setp(blk, 'TranslationMethod', 'Cartesian', 'TranslationCartesianOffset', offset, ...
             'TranslationCartesianOffsetUnits', 'm');
end

function link(blk, k, R, colour)
mb_setp(blk, 'BrickDimensions', sprintf('[%s.cs.b_outer, %s.geom.l%d, %s.cs.h]', R, R, k, R), ...
             'BrickDimensionsUnits', 'm');
mb_setp(blk, 'InertiaType', 'Custom', ...
             'Mass', sprintf('%s.dyn.m%d', R, k), 'MassUnits', 'kg', ...
             'CenterOfMass', sprintf('[0, %s.geom.lc%d - %s.geom.l%d/2, 0]', R, k, R, k), 'CenterOfMassUnits', 'm', ...
             'MomentsOfInertia', sprintf('%s.mb.inertia(%d,:)', R, k), 'MomentsOfInertiaUnits', 'kg*m^2', ...
             'ProductsOfInertia', '[0 0 0]', 'ProductsOfInertiaUnits', 'kg*m^2');
try
    set_param(blk, 'GraphicDiffuseColor', mat2str(colour));   % colour only, never fail on it
catch
end
end
