function outFile = setup_results(scriptPath)
%SETUP_RESULTS Make ../results next to the experiment script and return the .mat file path.
[expDir, expName] = fileparts(scriptPath);
resultsDir = fullfile(expDir, '..', 'results');
if ~isfolder(resultsDir)
    mkdir(resultsDir);
end
outFile = fullfile(resultsDir, expName + ".mat");
end