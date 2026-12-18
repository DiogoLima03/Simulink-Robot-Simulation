function fig = stop_window(mdl, title, signals, stopFcn)
%STOP_WINDOW Small window with a red Stop button (and live values of logged signals) for hardware runs.
%   fig = stop_window(mdl)                                Stop button only
%   fig = stop_window(mdl, 'My test', {'q1', 'q2'})       also shows the latest value of these logged signals
%   fig = stop_window(mdl, 'My test', {'q1'}, @(mdl) my_safe_stop(mdl))
%         stopFcn runs first (e.g. set a tunable parameter that switches the actuators off),
%         then the run is stopped.
%   Use it around run_hw:
%       fig  = stop_window(mdl, 'Test', {'q1'});
%       data = run_hw(config, mdl);
%       delete(fig);
if nargin < 2 || isempty(title), title = 'Experiment'; end
if nargin < 3 || isempty(signals), signals = {}; end
if nargin < 4, stopFcn = []; end
signals = cellstr(signals);

fig = uifigure('Name', title, 'Position', [100 100 360 170]);
lbl = uilabel(fig, 'Position', [20 110 320 40], 'Text', 'Running...', 'FontSize', 13, 'WordWrap', 'on');
uibutton(fig, 'Text', 'Stop', 'Position', [20 20 320 70], ...
    'BackgroundColor', [0.85 0.2 0.2], 'FontColor', [1 1 1], 'FontSize', 16, ...
    'ButtonPushedFcn', @(~, ~) stop_now(mdl, lbl, stopFcn));
if ~isempty(signals)
    lbl.Text = 'Waiting for data...';
    tmr = timer('ExecutionMode', 'fixedSpacing', 'Period', 0.5, ...
        'TimerFcn', @(~, ~) show_live(mdl, lbl, signals));
    fig.DeleteFcn = @(~, ~) delete_timer(tmr);
    start(tmr);
end
end

function show_live(mdl, lbl, signals)
if ~isvalid(lbl), return; end
parts = cell(1, numel(signals));
for k = 1:numel(signals)
    parts{k} = sprintf('%s %.4g', signals{k}, sdi_live_value(mdl, signals{k}));
end
lbl.Text = strjoin(parts, '   ');
end

function stop_now(mdl, lbl, stopFcn)
try, lbl.Text = 'Stopping...'; catch, end
if ~isempty(stopFcn)
    for k = 1:5                                          % safe action first (retry while busy), then stop
        try, stopFcn(mdl); break; catch, pause(0.1); end
    end
    pause(0.3);
end
try, set_param(mdl, 'SimulationCommand', 'stop'); catch, end
end

function delete_timer(tmr)
try, stop(tmr); delete(tmr); catch, end
end
