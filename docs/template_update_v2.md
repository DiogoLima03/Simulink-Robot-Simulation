# Template update v2 (16-18 Dec 2026): features from the Capstan Drive project

> **History only.** This file records what changed and why. For how to use the template today, see the
> [README](../README.md). Scripts and folders named below may have been renamed since
> (e.g. `template_update_v2/` was removed after the migration, the experiments are now in `experiments/<robot>/`).

## What is new

### Model (after the migration)
- **Robot**: `SCARA 2-Link` (default) and `LinMassSpringSystem`: generic linear mass-spring-damper
  `m*ddot_x + c*dot_x + k*x = F`, input force F [N], states `[x; dot_x]`, params `config.plant` (m, c, k, x0, v0).
  (Built by `template_update_v2/update_lin_mass_spring.m`; the Capstan spring variants are gone.)
- **Reference Generation**: `Regulation`, `Trajectory` (SCARA) plus the torque references
  `Constant`, `Ramp`, `Sine`, `ExpSine` (sweep for system identification), `SineSequence`, `Staircase` (`config.ref.*`).
- **Controller**: `Feedthrough` (reference straight to the actuators) and `Plant Inverse` (feedforward for `LinMassSpringSystem`, reference = desired position).
- **InputSaturation**: one vectorised `sat` block, limits `config.robot.motor.saturation.tau_max` (vector or scalar).
- **Plot Hardware Signals** button and StopFcn: Data Inspector layout (`setup_hw_view`) after a hardware run.
- **Model settings** from the Capstan model: STM32H7xx board, Embedded Coder, External mode (XCP), multitasking.
  For another board change Model Settings > Hardware Implementation. The EtherCAT custom code is removed.

### MATLAB code
- Enums: `SystemSym` (`SCARA2Link`, `LinMassSpring`), `RefGeneration` (8 references),
  `ControllerType` (+ `Feedthrough`, `PlantInverse`).
- `default_params.mlx`: spring plant section, `config.robot.motor.saturation.tau_max`, torque references
  (`config.ref.*`), hardware section (`config.hw.var.*`); the SCARA gain/initial-condition blocks no longer
  error for non-SCARA references.
- `config = apply_sim_config(config, 'default_params')` now returns the full config.
- `run_sim(config, mdl)` / `run_hw(config, mdl)`: model name optional (default `simulink_main`), explicit run
  times (`config.sim.var.sim_time` / `config.hw.var.sim_time`); `run_hw` only rebuilds when the model changed.
- `setup_results(mfilename('fullpath'), true)`: timestamped result files, also works from the Live Editor.
- New helpers: `ref_*` (reference functions used by the model), `newest_result`, `get_hw_signal`,
  `sdi_live_value`, `stop_window` (Stop button, optional live values and safe-stop callback),
  `setup_hw_view` + `src/config/hw_view_layout.m` (per-project Data Inspector layout), `project_tag`.
- Messages use the project name (`project_tag`) instead of `[SCARARobot]` / `[CapstanDrive]`;
  `log_saved_result` no longer hard-codes a folder name.
- `requirementsCheck`: the Coder / STM32 toolboxes only give a warning (needed for `run_hw` only).
- `plotting_results`: results folder fixed (it used `which('main')`); the SCARA plots only run for `SCARA2Link`.
- Experiments: `run_hw_nomimal` renamed to `run_hw_nominal` and updated, `run_sim_nominal` saves the full
  config, new `run_sim_spring_example`.

## Left in the Capstan project on purpose
EtherCAT / C5-E code (`src/ecat`, CiA402/EtherCAT enums, start-up sequence, `decode_ecat_status`),
the encoder and load-cell blocks, the Capstan experiments and analyses (hysteresis, delay check,
plant identification), `read_run_signals`, `signal_delay`, `analyse_hysteresis`, `hw_view.mldatx` and the results.

## Changes for scripts written for the old template
- `SystemSym.Nominal` -> `SystemSym.SCARA2Link`
- `RefGeneration` numbers: `Regulation` 1 -> 5, `Trajectory` 2 -> 6 (names unchanged)
- `config.exp.var.sim_time` -> `config.hw.var.sim_time`
- Saturation limits: `config.robot.motor.saturation.tau_max` (built from `joint_1` / `joint_2`)

## 3D replay, Simscape Multibody and CAD (17-18 Dec 2026)
- **Robots folder** `src/models/robots/<robot>/`: `robot.json`, `cad/`, `<robot>_replay.slx` (3D replay),
  `<robot>_plant.slx` (plant simulated from the CAD). Replaces the earlier `src/models/3D_body_animation/`
  and `src/models/cad/` folders.
- **Robot variant `SCARA 2-Link Multibody`** (`SystemSym.SCARA2LinkMultibody`): parametric Simscape Multibody
  SCARA with the same parameters as the equations (`mb_build_scara`, `scara_mb_params`).
- **Robot variant `SCARA2LinkCAD`** (`SystemSym.SCARA2LinkCAD`): the SCARA simulated from its CAD
  (Onshape export of the SolidWorks model, `cad_add_robot_variant`). Model block in Normal mode,
  `SimscapeLogType = none`, `ModelReferenceMinAlgLoopOccurrences = on`.
- **3D replay** of every run (`Animate3D`, `config.sim.autoPlot3D`, "3D Animation" button), CAD calibration
  `cad_sign` / `cad_offset` (`set_cad_calibration`); for the SCARA CAD: `[1 1]`, `[0 -pi/2]`.
- `plotting_results`: the SCARA 2D plots run for every system in the `systems` list of `scara_2link/robot.json`.
- The SolidWorks Multibody Link add-in does not support SolidWorks 2024, so the CAD went through Onshape
  (`smexportonshape`).
- Generic helpers in `src/utils/Simulink_helper_func/multibody/` (`cad_add_replay`, `cad_add_robot_variant`,
  `robot_info`, `animate3d`, `add_enum_value`, `mb_*`). `mb_import_cad` and `setup_scara_cad_animation` are the
  older, low-level / compatibility versions.
