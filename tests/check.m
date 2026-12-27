function check(condition, what)
%CHECK  Error if the condition is not true.
    if ~(islogical(condition) && isscalar(condition) && condition)
        error('absp:test', 'not true: %s', what);
    end
end
