classdef RefGeneration < Simulink.IntEnumType
    % Reference of the "Reference Generation" variant subsystem (config.sim.mode.refGeneration).
    %   Joint-space references (2-link SCARA): Regulation, Trajectory -> x_d = [q1; q2; dq1; dq2; ...]
    %   Actuator torque references (open loop, normally with ControllerType.Feedthrough):
    %   Constant, Sine, ExpSine, SineSequence, Ramp, Staircase -> torque [Nm], 0 until config.ref.t_start.
    enumeration
        Constant(1)      % constant torque config.ref.constant.tau (step at config.ref.t_start)
        Sine(2)          % one sine: amplitude, frequency, number of cycles (config.ref.sine)
        ExpSine(3)       % exponential (logarithmic) sine sweep f0 -> f1, for system identification (config.ref.expSine)
        SineSequence(4)  % several sines one after the other (rows of config.ref.seq.table)
        Regulation(5)    % SCARA: constant joint set-point (config.refGeneration.regulation)
        Trajectory(6)    % SCARA: Cartesian spline through waypoints + inverse kinematics (config.refGeneration.trajectory)
        Ramp(7)          % linear torque ramp 0 -> dir*tau_max over T seconds, then hold (config.ref.ramp)
        Staircase(8)     % torque steps 0 -> +tau_max -> -tau_max -> 0, hold t_hold per level (config.ref.stair)
    end
    methods (Static)
        function v = getDefaultValue(), v = RefGeneration.Constant; end
        function b = addClassNameToEnumNames(), b = true; end
    end
end
