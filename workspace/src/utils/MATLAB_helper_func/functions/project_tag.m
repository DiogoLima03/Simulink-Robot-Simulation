function tag = project_tag()
%PROJECT_TAG '[<project name>]' prefix for Command Window messages.
%   Uses the name of the open MATLAB project, else the name of the repository folder,
%   so a copy of this template prints its own name without editing any file.
name = '';
try
    name = char(matlab.project.currentProject().Name);
catch
    % no MATLAB project open
end
if isempty(name)
    % this file is in <repo>/workspace/src/utils/MATLAB_helper_func/functions
    repoRoot = fileparts(fileparts(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))))));
    [~, name] = fileparts(repoRoot);
end
tag = ['[' name ']'];
end
