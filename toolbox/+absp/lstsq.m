function [x, info] = lstsq(A, b, varargin)
%ABSP.LSTSQ  Least squares, for a matrix of any shape and rank.
%   x = absp.lstsq(A, b) minimises norm(A*x - b) for every column of b.  When the minimiser is not unique, x is the one
%   of minimum norm.
%
%   x = absp.lstsq(..., 'dep_tol', t) As in absp.solve, but it refers to the COLUMNS of A.  They are examined in the
%   given order, without pivoting: when the rank is not clear-cut, the singular values (svd) are a safer judge.
%
%   [x, info] = absp.lstsq(...) gives also info.rank, the numerical rank of A.  info.status is always 0.
%
%   A and b may be complex or single, as in absp.solve.  In single precision the default dep_tol is 3e-5.
%
%   Example: a straight line through three points
%       x = absp.lstsq([1 1; 1 2; 1 3], [1; 2; 2])   % [0.6667; 0.5]
%
%   See also absp.lstsq_refined, absp.solve.

    [x, info] = absp.internal.solve_system(2, A, b, varargin, nargout > 1);
end
