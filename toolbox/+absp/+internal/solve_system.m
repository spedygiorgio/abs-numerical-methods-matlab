function [x, info] = solve_system(method, A, b, given, info_wanted)
%SOLVE_SYSTEM  Common part of absp.solve (method 0), absp.minnorm (1) and absp.lstsq (2).
%   given is the cell array of the options.

    [A, b] = absp.internal.same_rows(A, b, true);
    if method == 2
        tolerances = [absp.internal.options(given, {'dep_tol'}), -1];
    else
        tolerances = absp.internal.options(given, {'dep_tol', 'res_tol'});
    end
    % As in MATLAB's own functions, one argument in single precision is enough to work in single precision.
    if isa(A, 'single') || isa(b, 'single')
        A = single(A);
        b = single(b);
        if ~all(isfinite(A(:))) || ~all(isfinite(b(:)))
            error('absp:argument', 'some numbers are too large for single precision');
        end
    end
    [status, message, x, rank] = absp.internal.absp_mex('dense', method, A, b, tolerances(1), tolerances(2));
    absp.internal.check_status(status, message, info_wanted);
    info = struct('rank', rank, 'status', status, 'message', message);
end
