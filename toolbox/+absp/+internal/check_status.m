function check_status(status, message, info_wanted)
%CHECK_STATUS  Turns the status returned by the library into an error.
%   A positive status says that the arguments are fine and the PROBLEM has a peculiarity.  If info_wanted is true (the
%   caller was asked for its second result) it is not an error: the user reads it in info.status.
%   The identifiers are listed in the help of the package, Contents.m.

    if status == 0 || (status > 0 && info_wanted), return; end
    % In the order of the enum in abspack.h, from 1.
    problems = {'incompatible', 'singular', 'not_converged', 'not_positive_definite', 'no_integer_solution', ...
                'too_large', 'stopped', 'unbounded', 'dependent_rows'};
    if status > 0 && status <= numel(problems)
        error(['absp:' problems{status}], '%s', message);
    elseif status == -1000
        error('absp:no_memory', '%s', message);
    end
    error('absp:internal', 'abspack, status %d: %s', status, message);
end
