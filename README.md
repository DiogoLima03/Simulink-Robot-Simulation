# PROJECT NAME
repo:

A reusable MATLAB/Simulink template for simulating, controlling and testing robots and other plants.
It comes with a **2-link SCARA** as the default robot (Euler-Lagrange equations, a Simscape Multibody version
and a version simulated from its CAD), a **linear mass-spring-damper** example, several controllers, observers,
references, standard plots, a **3D replay** of every run and a generic workflow for **hardware runs**
(External mode).

For a new project: copy the template, rename the project, then replace / add your own plant, controller and
parameters (see [Adapting the template](#adapting-the-template-to-a-new-project)).

---

## Contents
1. [Requirements](#requirements)
2. [First setup](#first-setup)
3. [Folder map](#folder-map)
4. [How a run works](#how-a-run-works)
5. [Running simulations](#running-simulations)
6. [Plots and 3D replay](#plots-and-3d-replay)
7. [Hardware runs](#hardware-runs)
8. [Adapting the template to a new project](#adapting-the-template-to-a-new-project)
9. [Robots folder: 3D replay and CAD plants](#robots-folder-3d-replay-and-cad-plants)
10. [Adding a robot from CAD, step by step](#adding-a-robot-from-cad-step-by-step)
11. [Troubleshooting](#troubleshooting)
12. [History](#history)

---

## Requirements
| Needed for | Toolboxes |
|---|---|
| Everything | MATLAB R2023b or newer, Simulink |
| Multibody / CAD variants, 3D replay | Simscape, Simscape Multibody |
| Hardware runs (`run_hw`) | Embedded Coder, Simulink Coder, the support package of your board (e.g. STM32) |
| CAD import from Onshape | an Onshape account (free plan is fine) |

`requirementsCheck` (run by `startup`) gives an **error** for missing core toolboxes and a **warning**
for the optional ones.

## First setup
1. Open `PROJECT NAME.prj` (or run `startup.m` from the repository root).
   `startup` routes the Simulink cache (`*.slxc`, `slprj`) to `.cache/` and generated code to `codegen/`,
   adds `workspace/src`, `workspace/experiments` and `workspace/analysis` to the path, checks the toolboxes,
   moves into `workspace/` and opens `simulink_main`.
2. Run an example, e.g. `run_sim_scara2Link_simulink` (see [Running simulations](#running-simulations)).

For a new project: rename the `.prj` and the repository folder. Messages are tagged with the project name
automatically (`project_tag`).

## Folder map
```
<repo>/
├─ startup.m                     paths, cache folders, opens simulink_main
├─ docs/                         history of template updates
├─ .cache/  codegen/             Simulink cache and generated code (not in git)
└─ workspace/
   ├─ experiments/               run scripts, one folder per simulated robot / plant
   │  └─ scara2Link/             run_sim_scara2Link_simulink / _multibody / _CAD
   ├─ analysis/                  scripts that load saved results and analyse them
   ├─ results/                   all saved runs: last_simulation_run.mat + setup_results files (not in git)
   └─ src/
      ├─ config/
      │  ├─ sim_config/default_config.m   MODES: which variant of each subsystem is active
      │  └─ params/default_params.mlx     PARAMETERS: plant, controller, observer, references, sim, hardware
      ├─ models/
      │  ├─ simulink_main.slx             the main model (variant subsystems)
      │  └─ robots/<robot>/               one folder per robot (robot.json, cad/, replay and plant models)
      ├─ plot/                            plotting_results, extract_plot_data, ploter_funcs/ (plots, animations)
      ├─ utils/
      │  ├─ MATLAB_helper_func/enums/     SystemSym, ControllerType, RefGeneration, ... (variant choices)
      │  ├─ MATLAB_helper_func/functions/ apply_sim_config, run_sim, run_hw, setup_results, ref_* ...
      │  └─ Simulink_helper_func/         robot equations, linear models, observers, trajectory, multibody/
      └─ Syst Analysis Contr Design/      design notes and the system analysis / controller design script
```

## How a run works
```
default_config()  ->  set modes  ->  apply_sim_config(config, 'default_params')  ->  set parameters  ->  run_sim(config)  ->  plotting_results
   (modes)                            (variant selectors + default_params.mlx)                             (or run_hw)
```
- **Modes** (`config.sim.mode.*`) choose the active variant of each subsystem in `simulink_main`
  (Robot, Controller, Reference Generation, observer, disturbances, saturation, payload).
  Their values are enums (`SystemSym`, `ControllerType`, `RefGeneration`, ...).
  **Set modes BEFORE `apply_sim_config`**: it creates the variant selectors (`SystemSymSel`, `ControllerSel`, ...)
  and the parameters depend on the modes.
- **Parameters** come from `default_params.mlx`. Change them **AFTER** `apply_sim_config`
  (e.g. `config.sim.var.sim_time = 10;`).
- `config` is passed to MATLAB Function blocks, so it may only hold numbers, logicals and structs
  (no text, no cell arrays).
- `run_sim(config)` puts `config` in the base workspace, runs `simulink_main` for `config.sim.var.sim_time`
  and calls `plotting_results` (when `config.sim.autoPlot` is true). The output is `out` in the base workspace.

Variant choices available now:

| Mode | Values |
|---|---|
| `system` (Robot) | `SCARA2Link` (equations, default), `SCARA2LinkMultibody` (parametric Simscape), `SCARA2LinkCAD` (Simscape from CAD), `LinMassSpring` |
| `controller` | `None`, `LinearSS`, `PDwithGravity`, `NonLinearFL`, `NonLinearAdaptiveDCALNonLinDamping`, `Feedthrough`, `PlantInverse` |
| `refGeneration` | SCARA: `Regulation`, `Trajectory`. Actuator references: `Constant`, `Sine`, `ExpSine`, `SineSequence`, `Ramp`, `Staircase` |
| `stateObservability` | full state, filtered derivatives, EKF, UKF, Luenberger, Kalman-Bucy, high-gain observers |
| others | `inputSaturation`, `payload`, `disturbances.external`, `disturbances.measurements` |

Every Robot variant has the same interface: **Inport `Tau`** (joint torques / forces) and
**Outport `States`** = `[q; dq]`.

## Running simulations
Every experiment script has the same four parts. **Template for a new experiment**: copy it into
`workspace/experiments/<robot>/run_sim_<robot>_<name>.m`, then fill in the modes and parameters.

```matlab
%% Experiment: <what this experiment does>
%% 1. Clear
clearvars; close all; clc;

%% 2. Config
config = default_config();

% custom modes:
% ...

config = apply_sim_config(config, 'default_params');
% custom parameters:
% ...

%% 3. Run
out = run_sim(config);

%% 4. Save
outFile = setup_results(mfilename('fullpath'));
save(outFile, 'out', 'config');
log_saved_result(outFile);
```

What each part does:
1. **Clear**: removes old variables, figures and Command Window text, so nothing from an earlier run is mixed in.
2. **Config**
   - `default_config()` sets every **mode** to its default (which variant of each block is active).
   - **custom modes** (before `apply_sim_config`): what this experiment changes, e.g.
     `config.sim.mode.system = SystemSym.SCARA2LinkCAD;`, `config.sim.mode.controller = ControllerType.NonLinearFL;`
   - `apply_sim_config` selects the variants in `simulink_main` and runs `default_params.mlx`, which fills in all
     the **parameters** (some depend on the modes, so the modes come first).
   - **custom parameters** (after `apply_sim_config`, otherwise `default_params` overwrites them), e.g.
     `config.sim.var.sim_time = 5;`
3. **Run**: `run_sim` runs `simulink_main` and returns the output `out` (also put in the base workspace for the
   model buttons). With `config.sim.autoPlot = true` (default) it opens the plots (states, errors, inputs) and,
   for a robot, the 2D / 3D animations by itself.
4. **Save**: `setup_results` only makes the file name, `workspace/results/<script name>.mat`
   (`setup_results(mfilename('fullpath'), true)` adds a date/time, so runs are not overwritten). `save` writes
   `out` and `config` (always keep the config: it says how the result was made; add other variables if needed).
   `log_saved_result` prints where it was saved. Later: `load(...)`, `newest_result('<script name>')` or
   `plot_runs('<file>.mat')`.

**Comparing runs** (several simulations in one script): set `config.sim.autoPlot = false;` in each run, keep
`S{k} = sim_signals(out, config, 'label');`, and call `plot_runs(S{:})` once at the end
(see `scara2Link/run_sim_scara2Link_compare.m`).

Examples in `experiments/`:
- `scara2Link/run_sim_scara2Link_simulink.m`: SCARA from its equations, feedback linearisation, trajectory.
- `scara2Link/run_sim_scara2Link_multibody.m`: same, plant simulated by the parametric Simscape Multibody model.
- `scara2Link/run_sim_scara2Link_CAD.m`: same, plant simulated from the CAD (masses and inertias from the CAD).
- `scara2Link/run_sim_scara2Link_compare.m`: the three SCARA plants in one comparison plot.
- `linMassSpring/run_sim_spring_example.m`: mass-spring-damper, open loop, sequence of force sines.
- `run_hw_nominal.m`: hardware run.

**Organisation:** one folder per robot or plant you simulate, `experiments/<robot>/`, with its run scripts
inside (`run_sim_<robot>_<variant>.m`, `run_hw_<robot>_<test>.m`). `startup` puts all subfolders of `experiments/`
on the path. New experiment: the template above, or copy a script from the folder of its robot.

Useful `config.sim` switches (`default_config.m`): `autoPlot`, `autoPlot3D`, `saveLastSim`
(`results/last_simulation_run.mat`), `multibodyLiveView` (Mechanics Explorer during the run; heavy, off by default).

## Plots and 3D replay
`plotting_results(out, config)` (called by `run_sim` when `config.sim.autoPlot` is true) opens, for **every** plant:

| Figure | Content |
|---|---|
| States | positions and velocities: `x`, `x_est`, `x_d` |
| Errors | `e = x - x_d`, `e_dot`, integral error (when the controller logs `e_i`) |
| Inputs | forces / torques `u`, the actuator reference, saturation limits (one tile per actuator) |

These come from the generic plotting system in `src/plot/`:
- `S = sim_signals(out, config, 'label')` puts any run in a common form (any number of states; missing signals,
  e.g. no observer or no state reference, become NaN and are not drawn).
- `plot_runs(S)` draws the three figures. `plot_runs(..., 'Figures', 'states')` draws only some of them.
- `signal_names.m`: symbols and units per system (`q` [rad] and `\tau` [N m] for the SCARA, `x` [m] and `F` [N] for
  the mass-spring). **Add a case for a new system**, otherwise it uses `x_1 ..`, `u_1 ..` without units.
- `plot_style.m`: one place for colours, tones, line widths and line styles.

**Colours and styles.** One colour per joint / actuator (the same for its position, velocity, error and input);
`x` full colour, `x_est` darker, `x_d` lighter. Click a legend entry to hide / show a line.

**Comparing runs** (same number of states; different systems, controllers, parameters...):
```matlab
plot_runs(S1, S2, S3)                          % S = sim_signals(out, config, 'label')
plot_runs('run_a.mat', 'run_b.mat')            % saved results (out + config) in workspace/results
```
Each run gets its own line style (`-`, `--`, `:`, `-.`, then the same with markers), so at most 8 runs per plot.
Example: `experiments/scara2Link/run_sim_scara2Link_compare.m` (equations vs Multibody vs CAD plant).

**SCARA extras:** `Animate2LinkSCARA` (planar animation) and `extract_plot_data` (`plotData`, used by the older
`PlotStatesEstDes` / `PlotError` / `PlotInput`, still available).

**3D replay** (`config.sim.autoPlot3D`): `Animate3D(plotData or out, config)` replays the joint positions on the
robot's 3D model (Mechanics Explorer, one window at a time), for every system listed in a `robot.json` (including
runs of the equation model and hardware runs).

**Buttons in `simulink_main`** (after a run): Plot x, x_est and x_d / Plot errors / Plot input (`plot_runs`),
2D animation, 3D animation (`Animate3D`), hardware view.

## Hardware runs
`run_hw(config)` builds the model (only when it changed), loads it on the board, connects in External mode and
runs for `config.hw.var.sim_time` (Inf = until Stop). It returns the logged signals.
- The board is set in Model Settings > Hardware Implementation.
- `stop_window` adds a Stop button (optional live values and a safe-stop callback).
- `setup_hw_view` arranges the Data Inspector after the run. The layout comes from `src/config/hw_view_layout.m`
  if you create one (it returns a cell list of signal groups), otherwise it is automatic.
- `get_hw_signal`, `sdi_live_value`: read signals of the run / live values.
See `experiments/run_hw_nominal.m`.

## Adapting the template to a new project
**New plant written as equations (a new Robot variant):**
1. Add a value to `src/utils/MATLAB_helper_func/enums/SystemSym.m`, e.g. `MyPlant(5)`
   (or `add_enum_value('SystemSym', 'MyPlant', 'comment')`), then `bdclose all; clear all`.
2. In `simulink_main/Robot`, add a subsystem with Inport `Tau` and Outport `States`, and set its
   Variant control to `SystemSymSel == SystemSym.MyPlant`.
3. Add its symbols and units to `src/plot/signal_names.m` (for the plots).
4. Add its parameters to `default_params.mlx` (a section under `if config.sim.mode.system == SystemSym.MyPlant`).
5. Select it with `config.sim.mode.system = SystemSym.MyPlant`.

**New controller / reference / observer:** same pattern: an enum value (`ControllerType`, `RefGeneration`,
`StateObservability`), a variant subsystem with the same ports as its siblings, its parameters in
`default_params.mlx`. Reference helpers (`ref_sine`, `ref_exp_sine`, `ref_ramp`, `ref_staircase`,
`ref_sine_sequence`, `ref_table`, `ref_sequence_segments`) can be reused.

**Replace the SCARA as the default:** change `config.sim.mode.system` in `default_config.m`. Remove the old
variants (and their enum values) only when you no longer need them.

## Robots folder: 3D replay and CAD plants
Each robot has its own folder `workspace/src/models/robots/<robot>/`:

| File | What it is |
|---|---|
| `robot.json` | settings of the robot (read and written by `robot_info`) |
| `cad/` | CAD export: `<name>.xml` + STEP files |
| `<robot>_replay.slx` | 3D replay model: the CAD mechanism, joints driven by q, **no dynamics** |
| `<robot>_plant.slx` | **CAD plant**: the robot simulated by Simscape from its CAD, `Tau` in, `[q; dq]` out |
| `<robot>_replay_boxes.slx` | (SCARA only) replay made of simple boxes (parametric model) |
| `solidworks/` | (optional) the source CAD files |

Important fields of `robot.json`:
- `systems`: the `SystemSym` values that simulate this robot. `Animate3D` and `plotting_results` find the robot
  through this list.
- `n_joints`, `replay_model`, `replay_joints`, `plant_model`, `plant_joints`: joint blocks in the order of q.
- `cad_sign`, `cad_offset`: how the CAD joints relate to your equations, `q_cad = cad_sign .* q + cad_offset`
  (the CAD mates decide the joint directions and the zero pose). Set them with `set_cad_calibration`.
- `plant_q0`, `plant_dq0`, `plant_damping`: initial state and joint damping of the CAD plant, as expressions
  in your convention (e.g. `"config.sim.var.init_cond.ang_pos(1)"`).
- `params_fcn`: optional function `config = f(config)` run before a replay.

The two uses of the CAD are independent:
- **CAD replay**: the 3D view of any simulation of the robot (equations, Multibody, CAD plant, hardware).
- **CAD plant**: a Robot variant whose dynamics come from the CAD (masses, inertias, joints). It is a Model block
  that references `<robot>_plant.slx`, so each robot keeps its own CAD data and several CAD robots never clash.
  You can keep it **next to** your equation model (to compare) or make it the default (to **substitute** it).

Helper functions are in `src/utils/Simulink_helper_func/multibody/` (`cad_add_replay`, `cad_add_robot_variant`,
`set_cad_calibration`, `robot_info`, `robot_dir`, `robot_for_system`, `animate3d`, `add_enum_value`; the `mb_*`
functions are the building blocks).

## Adding a robot from CAD, step by step
Example: a robot `my_arm` with joints `q = [q1; q2; q3]`.

### 1. Prepare the CAD
- Every moving part needs a **material** (mass and inertia come from it). Joints come from **mates**:
  a revolute mate for each revolute joint, slider for prismatic.
- Choose the assembly pose you want as zero, or note the angle between the CAD pose and your q = 0.

### 2. Export to a Simscape Multibody XML
**Onshape route (works with any SolidWorks version):**
1. SolidWorks: File > Pack and Go > save as a zip.
2. Onshape: Create > Import, upload the zip. Open the assembly.
3. Set the materials (Part Studio > Assign material) and add a **Revolute mate** per joint. Pick the mate
   connector of the **base-side part first** and the **moving part second**: the first one becomes the base of the
   joint. If a joint turns the wrong way, swap the order or use `cad_sign`.
4. Copy the URL of the assembly tab and run in MATLAB:
   ```matlab
   smexportonshape('<assembly URL>', FolderPath = fullfile(robot_dir('my_arm'), 'cad'));
   ```
   The first time it opens a browser to log in to Onshape. This writes `cad/<name>.xml` and the STEP files.

**SolidWorks route:** the Simscape Multibody Link add-in (Tools > Simscape Multibody Link > Export >
Simscape Multibody) gives the same XML. Check that the add-in supports your SolidWorks version first
(SolidWorks 2024 is not supported by the R2025b/R2026b add-in).

### 3. The 3D replay
```matlab
xml = fullfile(robot_dir('my_arm'), 'cad', 'MyArm.xml');
cad_add_replay('my_arm', xml)                                       % 1st call: lists the joint blocks
cad_add_replay('my_arm', xml, {'Revolute1', 'Revolute2', 'Revolute3'}) % 2nd call: in the order of q
```
Then edit `robot.json`: add the `SystemSym` values that simulate this robot to `systems`, and set `n_joints`.
Run one simulation and check the replay. If the CAD pose or a direction differs from your model, test and save
the mapping:
```matlab
Animate3D(plotData, config, 'my_arm', [1 -1 1], [0 pi/2 0])   % test
set_cad_calibration('my_arm', [1 -1 1], [0 pi/2 0])            % save in robot.json
```
To save a camera view: open the replay model, arrange the Mechanics Explorer (view, zoom, background) and save the
model.

### 4. The CAD plant (optional)
Set `plant_q0`, `plant_dq0`, `plant_damping` in `robot.json` first (they are built into the plant), then
```matlab
cad_add_robot_variant('my_arm', xml, {'Revolute1', 'Revolute2', 'Revolute3'}, 'MyArmCAD');
bdclose all; clear all                     % MATLAB has to reload SystemSym
```
This builds `my_arm_plant.slx`, adds `SystemSym.MyArmCAD`, adds the Robot variant in `simulink_main` and updates
`robot.json`. Select it with `config.sim.mode.system = SystemSym.MyArmCAD`.
- After changing `cad_sign` / `cad_offset` / `plant_*`: delete the variant block in `simulink_main/Robot` and run
  `cad_add_robot_variant` again.
- The plant runs in Normal mode with a local fixed-step solver (`config.sim.var.time_step`).
- Your controller still uses the parameters in `default_params.mlx`. If they differ from the CAD masses, that is
  a model mismatch (useful to test robustness; update the parameters if you want matching results).

## Troubleshooting
| Problem | Fix |
|---|---|
| Wrong variant runs / parameter missing | Set the modes **before** `apply_sim_config`, parameters after. |
| New enum value "not found" | `bdclose all; clear all` (MATLAB caches enum classes). |
| `rt_nonfinite.c` error C2099 when building | MSVC 2022 + Windows SDK 10.0.26100 bug. CAD plant: keep its Model block in **Normal** mode (set by `cad_add_robot_variant`). For hardware builds: use MinGW (`mex -setup C`). |
| Algebraic loop with the CAD plant | `ModelReferenceMinAlgLoopOccurrences = on` in the plant model (set by `cad_add_robot_variant`). |
| "Model reference is not supported for Simscape logging" | `SimscapeLogType = none` in the plant model (set by `cad_add_robot_variant`). |
| `*_DataFile` warnings after a CAD import | Harmless: the CAD data is stored inside the model. |
| Several Mechanics Explorer windows / slow runs | Keep `config.sim.multibodyLiveView = false`; the replay closes the previous window. |
| `*.slxc` or `slprj` in `workspace/` | Old cache from before `startup` routed it to `.cache/`; safe to delete. |
| SolidWorks add-in missing | Use the Onshape route. |

## History
Changes made to this template over time: [docs/template_update_v2.md](docs/template_update_v2.md).
