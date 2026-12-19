function runs = plot_runs(varargin)
%PLOT_RUNS Standard plots of one run or a comparison of several runs, for ANY plant:
%   1. States   x, x_est, x_d        (positions and velocities)
%   2. Errors   e = x - x_d, e_dot, integral error (when the controller logs e_i)
%   3. Inputs   forces / torques u, actuator reference, saturation limits
%
%   plot_runs(S)                            S = sim_signals(out, config)
%   plot_runs(S1, S2, S3)                   compare runs (same number of states, max 8)
%   plot_runs('run_a.mat', 'run_b.mat')     saved results (with 'out' and 'config'), in workspace/results
%   plot_runs({out, config, 'label'}, ...)  straight from a simulation output
%   plot_runs(..., 'Figures', 'states')     only some figures: 'states', 'errors', 'inputs' (or a list)
%   runs = plot_runs(...)                   also returns the runs (cell of sim_signals structs)
%
%   Colours: one per joint / actuator; x full colour, x_est darker, x_d lighter (plot_style).
%   Runs: line style - , -- , : , -. , then the same with markers. Click a legend entry to hide it.
%   When comparing, the legend has a colour key (x, x_est, x_d of each state) and a line-style key per run.
%   Change a run's legend name with S.label = 'name' before plotting.
figs = {'states', 'errors', 'inputs'};
args = varargin;
if numel(args) >= 2 && (ischar(args{end-1}) || isstring(args{end-1})) && strcmpi(args{end-1}, 'Figures')
    figs = cellstr(args{end});
    args = args(1:end-2);
end
runs = collect(args);
st = plot_style();
if any(strcmpi(figs, 'states')), plot_states(runs, st); end
if any(strcmpi(figs, 'errors')), plot_errors(runs, st); end
if any(strcmpi(figs, 'inputs')), plot_inputs(runs, st); end
if nargout == 0, clear runs; end
end

% ============================================================================================
function runs = collect(args)
st = plot_style();
runs = {};
for k = 1:numel(args)
    a = args{k};
    if isstruct(a) && isfield(a, 'x') && isfield(a, 'names')          % sim_signals struct(s)
        for j = 1:numel(a), runs{end+1} = a(j); end %#ok<AGROW>
    elseif iscell(a)
        runs{end+1} = sim_signals(a{:}); %#ok<AGROW>
    elseif ischar(a) || isstring(a)
        f = resolve_file(char(a));
        d = load(f, 'out', 'config');
        [~, name] = fileparts(f);
        runs{end+1} = sim_signals(d.out, d.config, name); %#ok<AGROW>
    else
        error('plot_runs: argument %d is not a sim_signals struct, a cell {out, config} or a file.', k);
    end
end
if isempty(runs), error('plot_runs: no runs given.'); end
if numel(runs) > st.maxRuns
    error('plot_runs: at most %d runs in one plot (plot_style: runLine / runMarker).', st.maxRuns);
end
n = cellfun(@(S) S.n, runs);
if any(n ~= n(1))
    error('plot_runs: the runs have different numbers of states (%s).', mat2str(n));
end
end

function f = resolve_file(f)
if isfile(f), return; end
resultsDir = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'results');
[~, ~, ext] = fileparts(f);
if isempty(ext), f = [f '.mat']; end
if isfile(fullfile(resultsDir, f)), f = fullfile(resultsDir, f); return; end
error('plot_runs: file not found: %s', f);
end

% ============================================================================================
function plot_states(runs, st)
R = runs{1};
fig = get_fig('plot_runs_states', 'States: x, x_est, x_d');
groups = {1:R.np, R.np + (1:R.nv)};
nt = 1 + (R.nv > 0);
tl = tiledlayout(fig, nt, 1, 'TileSpacing', 'compact');
title(tl, 'States $x$, estimates $x_{est}$ and references $x_{d}$', 'Interpreter', 'latex');
ax = gobjects(nt, 1);
for g = 1:nt
    ax(g) = nexttile(tl);  hold(ax(g), 'on');  grid(ax(g), 'on');
    h = gobjects(0);  L = {};
    for r = 1:numel(runs)
        S = runs{r};
        [base, idx] = state_sym(S, g);
        for k = 1:numel(groups{g})
            i = groups{g}(k);  c = color_of(st, k);
            [h, L] = add_line(ax(g), S.t, S.x_d(:, i),   st.light(c), st.lw.des, st, r, runs, sym_name(base, idx{k}, 'd'),   h, L);
            [h, L] = add_line(ax(g), S.t, S.x(:, i),     c,           st.lw.x,   st, r, runs, sym_name(base, idx{k}, ''),    h, L);
            [h, L] = add_line(ax(g), S.t, S.x_est(:, i), st.dark(c),  st.lw.est, st, r, runs, sym_name(base, idx{k}, 'est'), h, L);
        end
    end
    if g == 1, yl = with_unit('Position', R.names.posUnit); else, yl = with_unit('Velocity', R.names.velUnit); end
    [h, L] = add_run_keys(ax(g), h, L, runs, st);
    finish_axes(ax(g), h, L, yl);
end
xlabel(ax(end), 'Time [s]');
linkaxes(ax, 'x');
end

function plot_errors(runs, st)
R = runs{1};
fig = get_fig('plot_runs_errors', 'Errors: e, e_dot, integral error');
groups = {1:R.np, R.np + (1:R.nv)};
hasEi = any(cellfun(@(S) ~isempty(S.e_i) && any(isfinite(S.e_i(:))), runs));
hasRef = any(cellfun(@(S) any(isfinite(S.x_d(:))), runs));
nt = 1 + (R.nv > 0) + hasEi;
tl = tiledlayout(fig, nt, 1, 'TileSpacing', 'compact');
title(tl, 'Errors $e = x - x_{d}$ (darker: $x_{est} - x_{d}$)', 'Interpreter', 'latex');
ax = gobjects(nt, 1);
for g = 1:(1 + (R.nv > 0))
    ax(g) = nexttile(tl);  hold(ax(g), 'on');  grid(ax(g), 'on');
    h = gobjects(0);  L = {};
    if g == 1, base = 'e'; else, base = '\dot{e}'; end
    for r = 1:numel(runs)
        S = runs{r};
        idx = S.names.posIdx;
        for k = 1:numel(groups{g})
            i = groups{g}(k);  c = color_of(st, k);
            [h, L] = add_line(ax(g), S.t, S.x(:, i) - S.x_d(:, i),     c,          st.lw.x,   st, r, runs, sym_name(base, idx{min(k, end)}, ''),    h, L);
            [h, L] = add_line(ax(g), S.t, S.x_est(:, i) - S.x_d(:, i), st.dark(c), st.lw.est, st, r, runs, sym_name(base, idx{min(k, end)}, 'est'), h, L);
        end
    end
    if g == 1, yl = with_unit('Position error', R.names.posUnit); else, yl = with_unit('Velocity error', R.names.velUnit); end
    [h, L] = add_run_keys(ax(g), h, L, runs, st);
    finish_axes(ax(g), h, L, yl);
    if ~hasRef
        text(ax(g), 0.5, 0.5, 'no state reference in this run', 'Units', 'normalized', ...
            'HorizontalAlignment', 'center', 'Color', [0.5 0.5 0.5]);
    end
end
if hasEi
    g = nt;
    ax(g) = nexttile(tl);  hold(ax(g), 'on');  grid(ax(g), 'on');
    h = gobjects(0);  L = {};
    for r = 1:numel(runs)
        S = runs{r};
        if isempty(S.e_i), continue; end
        ne = size(S.e_i, 2);
        for k = 1:ne
            idx = '';  if ne > 1, idx = sprintf('%d', k); end
            [h, L] = add_line(ax(g), S.t, S.e_i(:, k), color_of(st, k), st.lw.x, st, r, runs, sym_name('e^{I}', idx, ''), h, L);
        end
    end
    pu = R.names.posUnit;  if ~isempty(pu), pu = [pu '$\cdot$s']; end
    [h, L] = add_run_keys(ax(g), h, L, runs, st);
    finish_axes(ax(g), h, L, with_unit('Integral error', pu));
end
xlabel(ax(end), 'Time [s]');
linkaxes(ax, 'x');
end

function plot_inputs(runs, st)
R = runs{1};
m = R.m;
fig = get_fig('plot_runs_inputs', 'Inputs: forces / torques');
if m <= 4, groups = num2cell(1:m); else, groups = {1:m}; end
nt = numel(groups);
tl = tiledlayout(fig, nt, 1, 'TileSpacing', 'compact');
title(tl, 'Inputs $u$ (lighter: reference, dotted: saturation limits)', 'Interpreter', 'latex');
ax = gobjects(nt, 1);
for g = 1:nt
    ax(g) = nexttile(tl);  hold(ax(g), 'on');  grid(ax(g), 'on');
    h = gobjects(0);  L = {};
    for r = 1:numel(runs)
        S = runs{r};
        for k = groups{g}
            if k > S.m, continue; end
            c = color_of(st, k);
            idx = S.names.uIdx{min(k, end)};
            if ~isempty(S.u_ref) && k <= size(S.u_ref, 2)      % reference first (behind u)
                [h, L] = add_line(ax(g), S.t, S.u_ref(:, k), st.light(c), st.lw.des + 1, st, r, runs, sym_name(S.names.uBase, idx, 'ref'), h, L);
            end
            [h, L] = add_line(ax(g), S.t, S.u(:, k), c, st.lw.x, st, r, runs, sym_name(S.names.uBase, idx, ''), h, L);
            if r == 1 && ~isempty(S.u_max) && k <= numel(S.u_max)
                yline(ax(g), [-1 1]*S.u_max(k), ':', 'Color', c, 'LineWidth', st.lw.lim, 'HandleVisibility', 'off');
            end
        end
    end
    [h, L] = add_run_keys(ax(g), h, L, runs, st);
    finish_axes(ax(g), h, L, with_unit('Input', R.names.uUnit));
end
xlabel(ax(end), 'Time [s]');
linkaxes(ax, 'x');
end

% ============================================================================================
function fig = get_fig(tag, name)
fig = findall(groot, 'Type', 'figure', 'Tag', tag);
if isempty(fig)
    fig = figure('Name', name, 'NumberTitle', 'off', 'Tag', tag);
else
    fig = fig(1);
    figure(fig);
end
clf(fig);
end

function c = color_of(st, k)
c = st.colors(mod(k - 1, size(st.colors, 1)) + 1, :);
end

function [base, idx] = state_sym(S, g)
if g == 1
    base = S.names.posBase;  idx = S.names.posIdx;
else
    base = S.names.velBase;  idx = S.names.velIdx;
end
end

function s = sym_name(base, idx, sfx)
% q, '1', 'est' -> q_{1,est}
parts = {idx, sfx};
parts = parts(~cellfun(@isempty, parts));
if isempty(parts)
    s = base;
else
    s = sprintf('%s_{%s}', base, strjoin(parts, ','));
end
end

function [h, L] = add_line(ax, t, y, c, lw, st, r, runs, symbol, h, L)
if isempty(y) || all(~isfinite(y)), return; end
args = {'Color', c, 'LineWidth', lw, 'LineStyle', st.runLine{r}};
if ~strcmp(st.runMarker{r}, 'none')
    args = [args, {'Marker', st.runMarker{r}, ...
        'MarkerIndices', unique(round(linspace(1, numel(t), st.nMarkers)))}];
end
if numel(runs) == 1
    h(end+1) = plot(ax, t, y, args{:});
    L{end+1} = ['$' symbol '$'];
    return
end
% comparing runs: the legend has a colour key (one entry per signal, solid line, no run name)
% and a line-style key per run (add_run_keys), instead of one entry per signal and run
hl = plot(ax, t, y, args{:}, 'HandleVisibility', 'off', 'Tag', sprintf('plot_runs_run%d', r));
lab = ['$' symbol '$'];
k = find(strcmp(L, lab), 1);
if isempty(k)
    h(end+1) = plot(ax, NaN, NaN, 'Color', c, 'LineWidth', lw, 'LineStyle', '-');
    L{end+1} = lab;
    k = numel(h);
end
h(k).UserData = [h(k).UserData, hl];      % clicking the key entry hides / shows these lines
end

function [h, L] = add_run_keys(ax, h, L, runs, st)
% one grey entry per run showing its line style / marker
if numel(runs) < 2 || isempty(h), return; end
for r = 1:numel(runs)
    h(end+1) = plot(ax, NaN, NaN, 'Color', [0.35 0.35 0.35], 'LineWidth', 1.4, ...
        'LineStyle', st.runLine{r}, 'Marker', st.runMarker{r}); %#ok<AGROW>
    h(end).UserData = findall(ax, 'Tag', sprintf('plot_runs_run%d', r)).';   % findall: the lines have HandleVisibility off
    L{end+1} = tex_text(runs{r}.label); %#ok<AGROW>
end
end

function finish_axes(ax, h, L, yl)
ylabel(ax, yl, 'Interpreter', 'latex');
if ~isempty(h)
    lg = legend(ax, h, L, 'Interpreter', 'latex', 'Location', 'eastoutside');
    lg.ItemHitFcn = @toggle_line;
end
end

function s = with_unit(txt, unit)
if isempty(unit), s = txt; else, s = sprintf('%s [%s]', txt, unit); end
end

function s = tex_text(s)
% plain text (run label) for a LaTeX legend
s = regexprep(char(s), '([_%&#${}])', '\\$1');
end

function toggle_line(~, ev)
% hide / show the clicked entry; a key entry (comparison) also hides / shows the lines it stands for
if strcmp(ev.Peer.Visible, 'on'), v = 'off'; else, v = 'on'; end
ev.Peer.Visible = v;
linked = ev.Peer.UserData;
if ~isempty(linked) && all(isgraphics(linked)), set(linked, 'Visible', v); end
end
