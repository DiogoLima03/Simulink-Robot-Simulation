function mb_setp(blk, varargin)
%MB_SETP set_param for Simscape blocks with a useful error message.
%   mb_setp(blk, 'Param1', value1, 'Param2', value2, ...)   (values as char)
%   All pairs are set in one call (so dependent settings are checked together). If that fails,
%   the error lists the dialog parameters with a similar name, to find the right name for your release.
try
    set_param(blk, varargin{:});
catch err
    p = fieldnames(get_param(blk, 'DialogParameters'));
    names = varargin(1:2:end);
    near = {};
    for k = 1:numel(names)
        key = regexprep(names{k}, '(Units|Specify|Priority|Value|Mode)$', '');
        near = [near; p(contains(lower(p), lower(key)))]; %#ok<AGROW>
    end
    near = unique(near);
    if isempty(near), near = p; end
    error('mb_setp:param', 'Could not set %s on "%s":\n  %s\nParameters with a similar name: %s', ...
        strjoin(names, ', '), getfullname(blk), err.message, strjoin(near', ', '));
end
end
