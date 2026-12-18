function mb_import_cad(xmlFile, sys, joints, mode, opts)
%MB_IMPORT_CAD Put a CAD export into a subsystem and wire its joints (low level).
%   Prefer cad_add_replay / cad_add_robot_variant: they build separate models per robot. With this
%   function the copied blocks still need the CAD data (smiData) in the workspace of the target model.
%   mb_import_cad(xmlFile, sys)                      imports, lists the joints, stops (choose the order)
%   mb_import_cad(xmlFile, sys, {'Revolute','Revolute1'}, 'torque')
%   mb_import_cad(xmlFile, sys, joints, 'motion', opts)
%
%   1. In SolidWorks (Simscape Multibody Link add-in): Tools > Simscape Multibody Link > Export >
%      Simscape Multibody. Mates between the parts become joints. Gives <name>.xml + part files
%      (keep them together, e.g. in workspace/src/models/robots/<robot>/cad/).
%   2. sys must be an EMPTY subsystem (e.g. a new Robot variant from mb_add_robot_variant, or a
%      block in a new animation model). The import (smimport) goes into a temporary model, its
%      contents are copied into sys, then mb_connect_joints adds the Tau -> [q; dq] interface.
%   3. Joints must be directly inside sys (smimport puts them at the top level). Joint frames,
%      directions and zero angles come from the CAD mates: check them against your math model.
%   opts: as mb_connect_joints, plus .localSolver (e.g. 'config.sim.var.time_step') for simulink_main.
if nargin < 4 || isempty(mode), mode = 'torque'; end
if nargin < 5, opts = struct(); end
tmp = 'mb_cad_import_tmp';
if bdIsLoaded(tmp), close_system(tmp, 0); end
smimport(xmlFile, 'ModelName', tmp);
cleanup = onCleanup(@() close_tmp(tmp));

if nargin < 3 || isempty(joints)
    fprintf('Joints in %s (give them in the order of q):\n', xmlFile);
    mb_list_joints(tmp);
    return
end
Simulink.BlockDiagram.copyContentsToSubsystem(tmp, sys);   % errors if sys is not empty
if isfield(opts, 'localSolver')
    mb_use_local_solver(sys, opts.localSolver);
end
mb_connect_joints(sys, joints, mode, opts);
end

function close_tmp(tmp)
try, if bdIsLoaded(tmp), close_system(tmp, 0); end, catch, end
end
