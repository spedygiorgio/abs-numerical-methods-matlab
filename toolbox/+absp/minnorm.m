function [x, info] = minnorm(A, b, varargin)
%ABSP.MINNORM  Solution of minimum norm of a linear system of any shape and rank.
%   x = absp.minnorm(A, b) solves A*x = b with the modified Huang algorithm.  When there are many solutions x is the one
%   with the smallest Euclidean norm.  When the solution is unique it is that of absp.solve, which is faster.
%
%   Arguments, options, errors and the result info are those of absp.solve.  In single precision the default dep_tol
%   is 3e-5.
%
%   Example
%       x = absp.minnorm([1 1 1], 3)                 % [1; 1; 1]
%
%   See also absp.solve, absp.lstsq.

    [x, info] = absp.internal.solve_system(1, A, b, varargin, nargout > 1);
end
