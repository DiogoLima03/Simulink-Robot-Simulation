function setup_hw_view(mdl, force, layout)
%SETUP_HW_VIEW Data Inspector layout (tabs, rows, colours, units) for the logged signals of a run.
%   setup_hw_view(mdl)                 layout from hw_view_layout() (src/config); if that is empty,
%                                      every logged signal of the run gets its own plot on one tab
%   setup_hw_view(mdl, true)           always rebuild (after changing the layout)
%   setup_hw_view(mdl, force, layout)  use this layout
%   layout: cell array, one row per signal (see hw_view_layout.m):
%     tab name, signal name, row, column, colour [r g b], line style, stored unit, display unit
%   Called by the model StopFcn after a hardware run (config.hw.autoPlot) and by the
%   "Plot Hardware Signals" button.

if nargin < 2 || isempty(force), force = false; end
if nargin < 3
    layout = {};
    if exist('hw_view_layout', 'file'), layout = hw_view_layout(); end
end

run = Simulink.sdi.getCurrentSimulationRun(mdl);
if isempty(run)
    try, run = Simulink.sdi.Run.getLatest; catch, run = []; end
end
if isempty(run) || run.SignalCount == 0
    Simulink.sdi.view;
    fprintf('[setup_hw_view] No run with signals yet - layout will be set after the first run.\n');
    return
end

if isempty(layout)
    layout = auto_layout(run);               % every logged signal in its own plot
    if isempty(layout), Simulink.sdi.view; return; end
end

if ~force && all_tabs_exist(unique(layout(:,1), 'stable'))
    Simulink.sdi.view;
    return                                   % every tab already set up -> skip
end

Simulink.sdi.view;

tabNames = unique(layout(:,1), 'stable');
useTabs = true;
try
    tg = Simulink.sdi.TabGroup;
catch err
    fprintf('[setup_hw_view] Tabs not available (%s) - using one tab.\n', err.message);
    useTabs = false;
end
try
    Simulink.sdi.clearAllSubPlots;           % clears ALL tabs, so only once
catch
    fprintf('[setup_hw_view] Data Inspector busy (streaming) - try again after the run.\n');
    return
end
for t = 1:numel(tabNames)
    rows = strcmp(layout(:,1), tabNames{t});
    L = layout(rows, :);

    if useTabs
        try
            tab = get_or_add_tab(tg, tabNames{t}, t);
            setActiveTab(tab);
        catch err
            fprintf('[setup_hw_view] Could not set up tab "%s" (%s) - using one tab.\n', tabNames{t}, err.message);
            useTabs = false;
            L = layout;                      % fall back: everything on the current tab
        end
    end

    try
        Simulink.sdi.setSubPlotLayout(max([L{:,3}]), max([L{:,4}]));
    catch
        fprintf('[setup_hw_view] Data Inspector busy (streaming) - try again after the run.\n');
        return
    end

    for k = 1:size(L, 1)
        sig = find_signal(run, L{k,2});
        if isempty(sig), continue; end
        try
            if ~isempty(L{k,5}), sig.LineColor = L{k,5}; end
            if ~isempty(L{k,6}), sig.LineDashed = L{k,6}; end
            if ~isempty(L{k,7})
                try
                    if isempty(sig.Units), sig.Units = L{k,7}; end
                    sig.DisplayUnits = L{k,8};
                catch
                end
            end
            plotOnSubPlot(sig, L{k,3}, L{k,4}, true);
        catch
            fprintf('[setup_hw_view] Could not set "%s" now (streaming) - skipped.\n', L{k,2});
        end
    end
    if ~useTabs, break; end
end

if useTabs                                    % show the first tab at the end
    try, setActiveTab(get_or_add_tab(tg, tabNames{1}, 1)); catch, end
end
end

function layout = auto_layout(run)
% One plot per logged signal, up to 8 rows per column (Data Inspector limit 8 x 8).
layout = {};
names = {};
for i = 1:run.SignalCount
    try
        s = getSignalByIndex(run, i);
        isChild = isprop(s, 'ParentID') && ~isempty(s.ParentID) && s.ParentID ~= 0;
        if ~isChild                          % top-level signals only (not bus/matrix children)
            names{end+1} = char(s.Name); %#ok<AGROW>
        end
    catch
    end
end
names = unique(names(~cellfun(@isempty, names)), 'stable');
names = names(1:min(end, 64));
for k = 1:numel(names)
    r = mod(k-1, 8) + 1;
    c = floor((k-1)/8) + 1;
    layout(end+1, :) = {'Signals', names{k}, r, c, [], '', '', ''}; %#ok<AGROW>
end
end

function tab = get_or_add_tab(tg, name, idx)
tab = [];
try, tab = getTabByName(tg, name); catch, end
if isempty(tab)
    allTabs = getAllTabs(tg);
    if numel(allTabs) >= idx
        tab = allTabs(idx);                  % reuse an existing tab (e.g. "Tab1")
    else
        tab = addTab(tg);
    end
    tab.Name = name;
end
end

function ok = all_tabs_exist(names)
ok = false;
try
    tg = Simulink.sdi.TabGroup;
    for i = 1:numel(names)
        if isempty(getTabByName(tg, names{i})), return; end
    end
    ok = true;
catch
    % a tab is missing (getTabByName errors) or no tabs at all
end
end

function sig = find_signal(run, name)
sig = getSignalsByName(run, name);          % one lookup instead of looping over all signals
if numel(sig) > 1, sig = sig(1); end
end
