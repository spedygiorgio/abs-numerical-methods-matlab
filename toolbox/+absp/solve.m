function [x, info] = solve(A, b, varargin)
%ABSP.SOLVE  Linear systems of any shape and rank.
%   x = absp.solve(A, b) solves A*x = b with the implicit LX algorithm, for a matrix A with m rows (equations) and n
%   columns (unknowns).  b is a column of m elements, or a matrix with one right-hand side per column.
%
%   Unlike with A\b, a rectangular or singular matrix gives no warning.  When there are many solutions x is a BASIC one,
%   with at least n - rank zeros; absp.minnorm gives the shortest one, absp.nullspace all the others.
%
%   x = absp.solve(..., 'dep_tol', t) An equation counts as dependent on the previous ones when its new part is
%   smaller than t times its norm.  Default 1e-11: a matrix with a condition number above about 1e12 may then be
%   declared rank deficient.  If you know that it has full rank, use a smaller value, such as 1e-14.
%
%   x = absp.solve(..., 'res_tol', t) A dependent equation a*x = beta counts as satisfied when
%   abs(a*x - beta) <= t*(abs(beta) + norm(a)*norm(x)).  Default 1e-8.
%
%   If the equations contradict each other there is no solution, and the function stops with the error
%   absp:incompatible.  For a best fit use absp.lstsq.
%
%   [x, info] = absp.solve(...) DOES NOT STOP in that case, and says in info how it went:
%       info.rank      numerical rank of A; the solution is unique only if it equals n
%       info.status    0: x is a solution.  1: incompatible, x satisfies only the independent equations
%       info.message   explanation of a status different from 0
%
%   A and b may be complex or single.  If one of them is single, so is x, and the default tolerances are larger: dep_tol
%   is at least 2e-5 and grows with the size of A, res_tol is 1e-3.
%
%   Example
%       x = absp.solve([2 1; 1 -1], [5; 1])          % [2; 1]
%       [x, info] = absp.solve([1 1 1], 3)           % a basic solution, info.rank = 1
%
%   See also absp.minnorm, absp.lstsq, absp.nullspace, absp.rank.

    [x, info] = absp.internal.solve_system(0, A, b, varargin, nargout > 1);
end
