function setup_scara_cad_animation(cadFile, joints)
%SETUP_SCARA_CAD_ANIMATION Old name, kept for compatibility: cad_add_replay('scara_2link', ...).
if nargin < 2, joints = {}; end
cad_add_replay('scara_2link', cadFile, joints);
end
