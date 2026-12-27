function r = rank(A, varargin)
%ABSP.RANK  Numerical rank of a matrix.
%   r = absp.rank(A) is the number of independent equations found by the implicit LX algorithm, the one of absp.solve.
%
%   r = absp.rank(A, 'dep_tol', t) The tolerance is that of absp.solve.  It is relative to the norm of each row, and not
%   to the largest singular value as in rank(A).
%
%   A may be complex or single.
%
%   Example
%       absp.rank([1 1 1; 1 -1 0; 2 0 1])            % 2
%
%   See also absp.nullspace, absp.solve.

    A = absp.internal.as_numbers(A, 'A');
    dep_tol = absp.internal.options(varargin, {'dep_tol'});
    [status, message, ~, r] = absp.internal.absp_mex('nullspace', A, dep_tol, 0);
    absp.internal.check_status(status, message, false);
end
