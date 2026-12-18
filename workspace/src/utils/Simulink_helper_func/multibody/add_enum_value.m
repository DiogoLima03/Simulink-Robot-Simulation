function added = add_enum_value(enumName, valueName, comment)
%ADD_ENUM_VALUE Add a value to an enumeration file (e.g. SystemSym.m) with the next free number.
%   add_enum_value('SystemSym', 'SCARA2LinkCAD', 'scara_2link simulated from its CAD')
%   Does nothing if the value exists. MATLAB uses it after  bdclose all; clear all.
f = which(enumName);
if isempty(f), error('add_enum_value: %s.m not found.', enumName); end
txt = fileread(f);
added = false;
if ~isempty(regexp(txt, ['\<' valueName '\s*\('], 'once')), return; end
nums = regexp(txt, '\<\w+\s*\((\d+)\)', 'tokens');
k = max([0, cellfun(@(c) str2double(c{1}), nums)]) + 1;
i = regexp(txt, '\<enumeration\>', 'once');
j = regexp(txt(i:end), '\n\s*end\>', 'once') + i - 1;          % end of the enumeration block
line = sprintf('\n        %s(%d)', valueName, k);
if nargin > 2 && ~isempty(comment), line = sprintf('%s %% %s', line, comment); end
txt = [txt(1:j-1) line txt(j:end)];
fid = fopen(f, 'w'); fwrite(fid, txt); fclose(fid);
added = true;
fprintf('    %s.m: added %s(%d)\n', enumName, valueName, k);
end
