function setup_scara_multibody()
%SETUP_SCARA_MULTIBODY One-off: add the 3D SCARA parts to the template.
%   1. src/models/robots/scara_2link/scara_2link_replay_boxes.slx   parametric 3D replay model
%   2. simulink_main: Robot variant "SCARA 2-Link Multibody"  (SystemSym.SCARA2LinkMultibody),
%      dynamics from Simscape Multibody with the same parameters as the math model
%   3. simulink_main: "3D Animation" button
%   4. Saves, then checks both SCARA variants with an Update Diagram.
%   Needs Simscape and Simscape Multibody. From the workspace folder:
%       bdclose all; clear all; addpath(genpath('src')); setup_scara_multibody
mdl    = 'simulink_main';
here   = fileparts(mfilename('fullpath'));            % src/utils/Simulink_helper_func/multibody
srcDir = fileparts(fileparts(fileparts(here)));
modelFile = fullfile(srcDir, 'models', 'simulink_main.slx');
vizFile   = fullfile(srcDir, 'models', 'robots', 'scara_2link', 'scara_2link_replay_boxes.slx');

v = ver;
missing = setdiff({'Simscape', 'Simscape Multibody'}, {v.Name});
if ~isempty(missing)
    error('setup_scara_multibody: install %s first (Home > Add-Ons > Get Add-Ons).', strjoin(missing, ' and '));
end
if ~ismember('SCARA2LinkMultibody', cellstr(string(enumeration('SystemSym'))))
    error('setup_scara_multibody: MATLAB still uses the old SystemSym enum. Run  bdclose all; clear all  first.');
end
if bdIsLoaded(mdl) && strcmp(get_param(mdl, 'Dirty'), 'on')
    error('setup_scara_multibody: %s has unsaved changes. Save or close it first.', mdl);
end

% --- 1. 3D replay model ----------------------------------------------------------------------
if isfile(vizFile)
    fprintf('1/4 %s exists, kept (delete it to rebuild).\n', vizFile);
else
    fprintf('1/4 Building %s\n', vizFile);
    mb_create_viz_model(vizFile, @(m) mb_build_scara(m, 'motion', ...
        struct('fromWorkspace', 'viz_q', 'filterTime', 'config.anim3d.filter_time')));
end

% --- 2. Robot variant -------------------------------------------------------------------------
load_system(modelFile);
name = 'SCARA 2-Link Multibody';
if getSimulinkBlockHandle([mdl '/Robot/' name]) ~= -1
    fprintf('2/4 Robot/%s exists, kept (delete it to rebuild).\n', name);
else
    fprintf('2/4 Adding Robot/%s\n', name);
    mb_add_robot_variant(mdl, name, 'SystemSymSel == SystemSym.SCARA2LinkMultibody', ...
        @(b) mb_build_scara(b, 'torque', struct('localSolver', 'config.sim.var.time_step')));
end

% --- 3. Button ------------------------------------------------------------------------------
btn = [mdl '/Callback Button 3D'];
if getSimulinkBlockHandle(btn) == -1
    fprintf('3/4 Adding the "3D Animation" button\n');
    try
        src = [mdl '/Callback Button2'];                       % the 2D "Animation" button
        p = get_param(src, 'Position');
        add_block(src, btn, 'Position', p + [0 75 0 75]);
        set_param(btn, 'ClickFcn', 'Animate3DSCARA(plotData, config);', 'ButtonText', '3D Animation');
    catch err
        if getSimulinkBlockHandle(btn) ~= -1, delete_block(btn); end
        fprintf(2, ['    Button not added (%s). Copy the "Animation" button by hand and set its ' ...
            'click function to  Animate3DSCARA(plotData, config);\n'], err.message);
    end
end
save_system(mdl);

% --- 4. Check -----------------------------------------------------------------------------------
fprintf('4/4 Checking (Update Diagram)\n');
open_system(mdl);
for s = [SystemSym.SCARA2LinkMultibody, SystemSym.SCARA2Link]
    try
        c = default_config();
        c.sim.mode.system = s;
        apply_sim_config(c, 'default_params');
        set_param(mdl, 'SimulationCommand', 'update');
        fprintf('    %s: OK\n', char(s));
    catch err
        fprintf(2, '    %s: Update Diagram failed: %s\n', char(s), err.message);
    end
end
apply_sim_config(default_config(), 'default_params');
fprintf('Done. Try run_sim_scara_compare (math model vs Multibody + 3D replay).\n');
end
