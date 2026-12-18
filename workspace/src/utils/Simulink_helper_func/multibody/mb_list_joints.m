function names = mb_list_joints(sys)
%MB_LIST_JOINTS Names of the Simscape Multibody joint blocks directly inside sys (e.g. after a CAD import).
%   Use the printed names, in the order of q, for mb_connect_joints / mb_import_cad.
f = find_system(sys, 'SearchDepth', 1, 'LookUnderMasks', 'all', 'FollowLinks', 'on', 'Type', 'block');
names = {};
for k = 1:numel(f)
    if strcmp(f{k}, sys), continue; end
    ref = '';
    try, ref = get_param(f{k}, 'ReferenceBlock'); catch, end
    if contains(ref, 'Joints/')
        names{end+1} = get_param(f{k}, 'Name'); %#ok<AGROW>
        fprintf('  %-25s %s\n', names{end}, ref);
    end
end
if isempty(names), fprintf('  no joints directly inside %s\n', sys); end
end
