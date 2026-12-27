function Z = nullspace(A, varargin)
%ABSP.NULLSPACE  Basis of the null space of a matrix.
%   Z = absp.nullspace(A) has n - rank columns, possibly none, such that A*Z = 0.  All the solutions of A*x = b are
%   absp.solve(A, b) + Z*t, for any vector t.  The basis is not orthogonal, unlike that of null(A): it contains an
%   identity matrix in the rows of the unknowns that can be chosen freely.
%
%   Z = absp.nullspace(A, 'dep_tol', t) The tolerance is that of absp.solve.
%
%   A may be complex (nothing is conjugated in A*Z = 0) or single.
%
%   Example
%       Z = absp.nullspace([1 1 1; 1 -1 0])
%
%   See also absp.rank, absp.solve.

    A = absp.internal.as_numbers(A, 'A');
    dep_tol = absp.internal.options(varargin, {'dep_tol'});
    [status, message, Z, rank] = absp.internal.absp_mex('nullspace', A, dep_tol, 1);
    absp.internal.check_status(status, message, false);
    % The library wants room for n columns, although it writes only n - rank of them.
    Z = Z(:, 1:size(A, 2) - rank);
end
