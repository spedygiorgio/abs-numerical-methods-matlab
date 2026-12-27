% ABSP  The ABS (Abaffy-Broyden-Spedicato) methods, with the library ABSPACK 2.
%
%   absp.solve          A*x = b for a matrix of any shape and rank
%   absp.minnorm        the same, choosing the solution of minimum norm
%   absp.lstsq          least squares
%   absp.lstsq_refined  the same, or a square system, correct to about 15 digits
%   absp.nullspace      basis of the null space
%   absp.rank           numerical rank
%   absp.library_info   version of the library
%
% Errors
%   absp:argument        wrong arguments
%   absp:incompatible    the equations contradict each other (status 1)
%   absp:not_converged   the iteration stopped before reaching the tolerance (status 3)
%   absp:no_memory       the library could not allocate its memory
%   absp:internal        unexpected failure: please report it
%
% The errors with a status concern the problem, not the arguments.  When the second result is asked for, as in
% [x, info] = absp.solve(A, b), they do not stop the program: look at info.status, which is 0 on success.
