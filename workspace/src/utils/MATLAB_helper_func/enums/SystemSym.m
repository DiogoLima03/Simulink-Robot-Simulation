classdef SystemSym < Simulink.IntEnumType
    % Plant simulated in the "Robot" variant subsystem (config.sim.mode.system).
    enumeration
        SCARA2Link(1)          % 2-link SCARA arm, Euler-Lagrange model (default), params config.robot_plant
        LinMassSpring(2)       % 1-DOF linear mass-spring-damper, input force F [N], states [x; dot_x], params config.plant
        SCARA2LinkMultibody(3) % 2-link SCARA in Simscape Multibody (same params as SCARA2Link), see mb_build_scara
        SCARA2LinkCAD(4) % scara_2link simulated by Simscape from its CAD (scara_2link_plant)
    end
end
