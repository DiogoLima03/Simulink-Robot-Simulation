function config = default_config()
    % Modes of operation (which variant of each subsystem is active), not parameters (see default_params.mlx)
    config.sim.mode.system                               = SystemSym.SCARA2Link;       % SCARA2Link / SCARA2LinkMultibody / SCARA2LinkCAD / LinMassSpring
    config.sim.mode.controller                           = ControllerType.None;
    config.sim.mode.controllerConfig.action              = ControllerAction.PID_zeta_omega;
    config.sim.mode.controllerConfig.payloadCompensation = ControllerPayloadCompensation.NotActive;
    config.sim.mode.payload                              = Payload.None;
    config.sim.mode.inputSaturation                      = InputSaturation.NotActive;
    config.sim.mode.refGeneration                        = RefGeneration.Trajectory;   % SCARA: Regulation / Trajectory, torque: Constant / Sine / ExpSine / SineSequence / Ramp / Staircase
    config.sim.mode.stateObservability                   = StateObservability.FullStateMeasurement;
    config.sim.mode.disturbances.external                = ExtDisturbances.None;
    config.sim.mode.disturbances.measurements            = MeasDisturbances.None;
    config.sim.reloadFunc                                = false;
    config.sim.autoPlot                                  = true; % plots each simulation run
    config.sim.multibodyLiveView                         = false; % Multibody variants: Mechanics Explorer during the run (heavy; the 3D replay is enough)
    config.sim.autoPlot3D                                = true; % with autoPlot: also the 3D replay (Animate3D) if the system belongs to a robot folder
    config.sim.saveLastSim                               = true; % saves last simulation in results/last_simulation_run.mat

    config.hw.autoPlot                                   = true; % Data Inspector layout (setup_hw_view) after each hardware run
end
