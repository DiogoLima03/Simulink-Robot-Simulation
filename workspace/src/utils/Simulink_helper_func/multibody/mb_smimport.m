function mb_smimport(cadFile, mdl)
%MB_SMIMPORT smimport a CAD export (Simscape Multibody .xml, or .urdf) into a new model mdl (in memory).
%   The CAD numbers are stored inside the model (model workspace), so no *_DataFile.m is left behind,
%   and the CAD folder is put on the path (the model finds its STEP files by name).
cadFile = char(java.io.File(char(cadFile)).getCanonicalPath());
if ~isfile(cadFile), error('mb_smimport: %s not found.', cadFile); end
if bdIsLoaded(mdl), close_system(mdl, 0); end
addpath(fileparts(cadFile));
old = cd(tempdir);                                   % smimport writes its data file here
back = onCleanup(@() cd(old));
smimport(cadFile, 'ModelName', mdl);
try
    ws = get_param(mdl, 'ModelWorkspace');
    if ~strcmp(ws.DataSource, 'Model File'), ws.DataSource = 'Model File'; end
catch
    % no model workspace data (e.g. URDF)
end
end
