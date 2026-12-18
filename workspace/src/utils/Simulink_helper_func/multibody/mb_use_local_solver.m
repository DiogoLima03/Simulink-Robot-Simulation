function mb_use_local_solver(sys, Ts)
%MB_USE_LOCAL_SOLVER Run the Simscape network(s) in sys with a fixed-step local solver.
%   mb_use_local_solver(sys, 'config.sim.var.time_step')
%   Needed inside simulink_main (global fixed-step ode1, multitasking): the physical network then
%   runs as a discrete block with backward Euler at Ts.
blks = find_system(sys, 'LookUnderMasks', 'all', 'FollowLinks', 'on', 'Name', 'Solver Configuration');
blks = blks(~strcmp(blks, sys));
if isempty(blks), error('mb_use_local_solver: no Solver Configuration block in "%s".', sys); end
for k = 1:numel(blks)
    mb_setp(blks{k}, 'UseLocalSolver', 'on', 'LocalSolverChoice', 'NE_BACKWARD_EULER_ADVANCER', ...
        'LocalSolverSampleTime', char(Ts));
end
end
