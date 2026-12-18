function path = mb_lib(name)
%MB_LIB Full library path of a Simscape / Simscape Multibody block, found by its name.
%   p = mb_lib('Revolute Joint')   e.g. 'sm_lib/Joints/Revolute Joint'
%   Searching by name keeps the helpers working when MathWorks moves blocks between releases.
persistent cache
if isempty(cache), cache = containers.Map(); end
if isKey(cache, name), path = cache(name); return; end
libs = {'nesl_utility', 'sm_lib'};
path = '';
for k = 1:numel(libs)
    try
        load_system(libs{k});
    catch
        continue
    end
    f = find_system(libs{k}, 'LookUnderMasks', 'all', 'FollowLinks', 'on', 'Name', name);
    f = f(~strcmp(f, libs{k}));
    if ~isempty(f)
        [~, i] = min(cellfun(@numel, f));      % shortest path = the library block itself
        path = f{i};
        break
    end
end
if isempty(path)
    error('mb_lib:notFound', ['Library block "%s" not found. Install Simscape and ' ...
        'Simscape Multibody (Home > Add-Ons).'], name);
end
cache(name) = path;
end
