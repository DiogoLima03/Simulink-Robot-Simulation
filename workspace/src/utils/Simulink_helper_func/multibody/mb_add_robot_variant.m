function blk = mb_add_robot_variant(mdl, name, variantControl, buildFcn)
%MB_ADD_ROBOT_VARIANT New choice in the "Robot" variant subsystem, filled by buildFcn(blk).
%   blk = mb_add_robot_variant('simulink_main', 'SCARA 2-Link Multibody', ...
%           'SystemSymSel == SystemSym.SCARA2LinkMultibody', ...
%           @(b) mb_build_scara(b, 'torque', struct('localSolver', 'config.sim.var.time_step')));
%   A robot from CAD: use cad_add_robot_variant (it calls this with a Model block for the CAD plant).
%   buildFcn must create Inport 'Tau' and Outport 'States' (all Robot variants share them).
robot = [mdl '/Robot'];
blk = [robot '/' name];
if getSimulinkBlockHandle(blk) ~= -1
    error('mb_add_robot_variant: "%s" already exists. Delete it first to rebuild it.', blk);
end
add_block('built-in/Subsystem', blk);
set_param(blk, 'VariantControl', variantControl);
place_below(blk);
try
    buildFcn(blk);
catch err
    delete_block(blk);
    rethrow(err);
end
if getSimulinkBlockHandle([blk '/Tau']) == -1 || getSimulinkBlockHandle([blk '/States']) == -1
    error('mb_add_robot_variant: "%s" needs an Inport "Tau" and an Outport "States".', blk);
end
end

function place_below(blk)
try
    parent = get_param(blk, 'Parent');
    others = find_system(parent, 'SearchDepth', 1, 'LookUnderMasks', 'all', ...
        'MatchFilter', @Simulink.match.allVariants, 'Type', 'block');
    bottom = -inf; left = 100;
    for k = 1:numel(others)
        if strcmp(others{k}, parent) || strcmp(others{k}, getfullname(blk)), continue; end
        p = get_param(others{k}, 'Position');
        bottom = max(bottom, p(4)); left = p(1);
    end
    if isfinite(bottom), set_param(blk, 'Position', [left, bottom + 40, left + 150, bottom + 120]); end
catch
end
end
