function shortPath = log_saved_result(outFile, callerName)
%LOG_SAVED_RESULT Prints a clean project-relative path after saving results.
%
% Usage:
%   log_saved_result(outFile);              % Auto-detects calling script name
%   log_saved_result(outFile, mfilename);   % Explicit script/function name

    if nargin < 2 || isempty(callerName)
        st = dbstack;
        if numel(st) >= 2
            callerName = st(2).name;
        else
            callerName = 'Experiment';
        end
    end

    % Resolve '..' into a canonical path
    canonicalFile = char(java.io.File(outFile).getCanonicalPath());

    % Trim everything before the repository folder (any copy of the template)
    % this file is in <repo>/workspace/src/utils/MATLAB_helper_func/functions
    repoRoot = char(java.io.File(fullfile(fileparts(mfilename('fullpath')), '..', '..', '..', '..', '..')).getCanonicalPath());
    [~, anchor] = fileparts(repoRoot);
    idx = strfind(canonicalFile, anchor);
    if ~isempty(idx)
        shortPath = canonicalFile(idx(1):end);
    else
        shortPath = canonicalFile;
    end

    fprintf('[%s] Simulation complete. Results saved to:\n  %s\n', callerName, shortPath);
end