function values = options(given, names)
%OPTIONS  Reads the tolerances written as pairs name, value.
%   given is the varargin of the caller, names the cell array of the options that it accepts.  values has one number per
%   name; -1, for those not given, asks the library for its default.  [] means "not given" too.

    values = -ones(1, numel(names));
    if mod(numel(given), 2) ~= 0
        error('absp:argument', 'the options must be pairs: name, value');
    end
    for i = 1:2:numel(given)
        name = given{i};
        % A string "..." of MATLAB; in Octave the two kinds of quotes give the same thing.
        if isa(name, 'string') && isscalar(name), name = char(name); end
        if ~ischar(name) || ~any(strcmp(name, names))
            error('absp:argument', 'unknown option; those of this function are: %s', strjoin(names, ', '));
        end
        value = given{i + 1};
        if isempty(value) && isnumeric(value), continue; end
        if ~(isnumeric(value) && isreal(value) && isscalar(value) && value >= 0 && value < Inf)  % false for NaN
            error('absp:argument', '%s must be a finite number >= 0, or [] for the default', name);
        end
        values(strcmp(name, names)) = double(value);
    end
end
