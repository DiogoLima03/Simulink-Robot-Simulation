function st = plot_style()
%PLOT_STYLE Colours and line styles of plot_runs. Change them here for all plots.
%   One colour per joint / actuator (the same colour for q_j, its velocity, its error and its input).
%   Tone: x full colour, x_est darker, x_d lighter.
%   Runs (comparison): line style - , -- , : , -. , then the same with markers (max 8 runs).
st.colors = [0.000 0.447 0.741     % blue
             0.850 0.325 0.098     % orange
             0.466 0.674 0.188     % green
             0.494 0.184 0.556     % purple
             0.929 0.694 0.125     % yellow
             0.301 0.745 0.933     % light blue
             0.635 0.078 0.184     % dark red
             0.300 0.300 0.300];   % grey
st.dark  = @(c) 0.55*c;               % estimate
st.light = @(c) c + 0.55*(1 - c);     % reference / desired
st.lw = struct('x', 1.8, 'est', 1.2, 'des', 1.5, 'lim', 0.8);
st.runLine   = {'-', '--', ':', '-.', '-', '--', ':', '-.'};
st.runMarker = {'none', 'none', 'none', 'none', 'o', 's', '^', 'd'};
st.nMarkers  = 12;                    % markers per line (runs 5 to 8)
st.maxRuns   = numel(st.runLine);
end
