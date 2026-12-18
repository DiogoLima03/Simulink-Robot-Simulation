function d = robot_dir(robot)
%ROBOT_DIR Folder of a robot: workspace/src/models/robots/<robot>.
%   Each robot folder holds robot.json (its settings), cad/ (CAD export: .xml + STEP files),
%   <robot>_replay.slx (3D replay model) and <robot>_plant.slx (Simscape plant from the CAD).
here = fileparts(mfilename('fullpath'));                  % src/utils/Simulink_helper_func/multibody
d = fullfile(fileparts(fileparts(fileparts(here))), 'models', 'robots', char(robot));
end
