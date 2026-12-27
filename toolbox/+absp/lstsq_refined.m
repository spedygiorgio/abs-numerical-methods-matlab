function [x, info] = lstsq_refined(A, b, varargin)
%ABSP.LSTSQ_REFINED  Least squares and linear systems correct to about 15 digits.
%   x = absp.lstsq_refined(A, b) does the work of absp.lstsq for a matrix of FULL rank.  The error of the other functions,
%   like that of A\b, grows with the condition number of A.  Here the solution is corrected with residuals computed in
%   twice the working precision (iterative refinement), and stays accurate up to a condition number of about 1e14.
%   A square matrix gives the solution of A*x = b; with fewer rows than columns x has minimum norm.
%
%   The digits are correct FOR THE NUMBERS STORED IN A AND b.  If these are measurements, or were rounded, the error that
%   this causes in x remains.
%
%   x = absp.lstsq_refined(..., 'dep_tol', t) As in absp.lstsq, but the default is about 1e-14, because the matrix is
%   supposed to have full rank.
%
%   If A does not have full rank, or is too ill conditioned, the function stops with the error absp:not_converged.
%
%   [x, info] = absp.lstsq_refined(...) DOES NOT STOP in that case, and says in info how it went:
%       info.rank      numerical rank of A
%       info.change    size of the first correction relative to x, one number per column of b: an estimate of the error
%                      that absp.lstsq makes.  NaN if the rank is deficient
%       info.status    0: success.  3: not converged, x has the accuracy of absp.lstsq
%       info.message   explanation of a status different from 0
%
%   Real numbers only.  Those in single precision are converted to double, and so is x.
%
%   Example: the Hilbert matrix of order 8 times 360360 has integer entries, and condition number 1.5e10
%       A = 360360 ./ ((1:8)' + (1:8) - 1);  b = A*ones(8, 1);
%       max(abs(A\b - 1))                            % about 1e-7
%       max(abs(absp.lstsq_refined(A, b) - 1))       % 0
%
%   See also absp.lstsq.

    [A, b] = absp.internal.same_rows(A, b, false);
    dep_tol = absp.internal.options(varargin, {'dep_tol'});
    [status, message, x, rank, change] = absp.internal.absp_mex('refined', double(A), double(b), dep_tol);
    absp.internal.check_status(status, message, nargout > 1);
    info = struct('rank', rank, 'change', change, 'status', status, 'message', message);
end
