function h = mb_port(blk, side, k)
%MB_PORT Handle of a physical (Simscape) port of a block.
%   h = mb_port(blk)              the only physical port (World Frame, solids, Solver Configuration, ...)
%   h = mb_port(blk, 'LConn', 1)  left port 1 (joints / transforms: base frame B)
%   h = mb_port(blk, 'RConn', 1)  right port 1 (joints / transforms: follower frame F)
ph = get_param(blk, 'PortHandles');
if nargin == 1
    all = [ph.LConn, ph.RConn];
    if isempty(all), error('mb_port: "%s" has no physical port.', getfullname(blk)); end
    h = all(1);
else
    if numel(ph.(side)) < k
        error('mb_port: "%s" has only %d %s ports (asked for %d).', getfullname(blk), numel(ph.(side)), side, k);
    end
    h = ph.(side)(k);
end
end
