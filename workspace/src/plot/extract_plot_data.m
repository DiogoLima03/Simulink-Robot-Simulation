function plotData = extract_plot_data(out, config)
%EXTRACT_PLOT_DATA Normalised signals of a 2-link SCARA simulation for the Plot* functions.
%   Missing channels (e.g. a scalar torque reference) are filled with NaN, so the plots still open.
    plotData.t   = out.x.time;
    plotData.N   = numel(plotData.t);
    plotData.step = 1;
    plotData.idx = 1:plotData.step:plotData.N;
    idx = plotData.idx;

    % --- 1. Plant States ---
    x = extract_4ch(out.x.signals.values);
    plotData.q1     = x(idx, 1);
    plotData.q2     = x(idx, 2);
    plotData.dot_q1 = x(idx, 3);
    plotData.dot_q2 = x(idx, 4);

    % --- 2. Estimated States ---
    x_est = fit_rows(extract_4ch(out.x_est.signals.values), out.x_est, plotData.t);
    plotData.q1_est     = x_est(idx, 1);
    plotData.q2_est     = x_est(idx, 2);
    plotData.dot_q1_est = x_est(idx, 3);
    plotData.dot_q2_est = x_est(idx, 4);

    % --- 3. Desired / Reference States ---
    raw_xd = out.x_d.signals.values;
    plotData.ref_d = [];
    if config.sim.mode.refGeneration == RefGeneration.Trajectory
        x_d = fit_rows(extract_4ch(raw_xd), out.x_d, plotData.t);
        plotData.q1_d     = x_d(idx, 1);
        plotData.q2_d     = x_d(idx, 2);
        plotData.dot_q1_d = x_d(idx, 3);
        plotData.dot_q2_d = x_d(idx, 4);
    elseif config.sim.mode.refGeneration == RefGeneration.Regulation
        plotData.q1_d     = raw_xd(1, 1);
        plotData.q2_d     = raw_xd(1, 2);
        plotData.dot_q1_d = raw_xd(1, 3);
        plotData.dot_q2_d = raw_xd(1, 4);
    else
        % torque references (Constant, Sine, ...): no desired joint states, keep the reference itself
        r = squeeze(raw_xd);
        if isvector(r), r = r(:); end
        plotData.ref_d    = r;
        plotData.q1_d     = NaN(numel(idx), 1);
        plotData.q2_d     = NaN(numel(idx), 1);
        plotData.dot_q1_d = NaN(numel(idx), 1);
        plotData.dot_q2_d = NaN(numel(idx), 1);
    end

    % --- 4. Integral Controller States (optional signal) ---
    plotData.has_ei = false;
    plotData.e_i    = [];
    plotData.e_i_t  = [];
    plotData.e_int_q_1 = NaN(numel(idx), 1);   % NaN (empty plot) when the controller logs no e_i
    plotData.e_int_q_2 = NaN(numel(idx), 1);

    try
        ei_sig = out.get('e_i');
        if ~isempty(ei_sig)
            plotData.has_ei = true;
            plotData.e_i    = ei_sig.signals.values;
            if isfield(ei_sig, 'time'), plotData.e_i_t = ei_sig.time; end
            ei_mat = fit_rows(extract_nch(plotData.e_i, 2), ei_sig, plotData.t);
            plotData.e_int_q_1 = ei_mat(idx, 1);
            plotData.e_int_q_2 = ei_mat(idx, 2);
        end
    catch
        % e_i not logged in this controller mode
    end

    % --- 5. Input Torque ---
    u = fit_rows(extract_nch(out.u.signals.values, 2), out.u, plotData.t);
    plotData.u1 = u(idx, 1);
    plotData.u2 = u(idx, 2);
end

% Local helper: normalizes 3D [Nch x 1 x N] or 2D [Nch x N] / [N x Nch] to [N x Nch];
% columns that are missing (fewer channels than nCh) are filled with NaN
function M = extract_nch(raw, nCh)
    if ndims(raw) == 3
        M = squeeze(raw).';
    elseif size(raw, 1) == nCh && size(raw, 2) ~= nCh
        M = raw.';
    else
        M = raw;
    end
    if isrow(M) && numel(M) > nCh, M = M(:); end   % scalar signal logged as a row
    if size(M, 2) < nCh
        M(:, end+1:nCh) = NaN;
    end
end

function M = extract_4ch(raw)
    M = extract_nch(raw, 4);
end

% Local helper: put a logged signal on the time vector of x. A signal with constant sample time
% (e.g. controller "None" -> Ground) is logged only once: repeat it; other rates: hold last value.
function M = fit_rows(M, sig, t)
    N = numel(t);
    if size(M, 1) == N, return; end
    if size(M, 1) == 1
        M = repmat(M, N, 1);
    elseif isfield(sig, 'time') && numel(sig.time) == size(M, 1)
        M = interp1(sig.time(:), M, t(:), 'previous', 'extrap');
    else
        error('extract_plot_data: signal has %d samples, x has %d.', size(M, 1), N);
    end
end
