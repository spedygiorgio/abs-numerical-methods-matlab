function x = as_numbers(x, name, allow_complex)
%AS_NUMBERS  Checks that x is a full matrix of finite numbers, and converts it to double unless it is single.
%   name is the argument in the messages.  allow_complex (default true) says if complex numbers are accepted.

    if nargin < 3, allow_complex = true; end
    if ~(isnumeric(x) || islogical(x))
        error('absp:argument', '%s must contain numbers, not %s', name, class(x));
    end
    if ndims(x) ~= 2 %#ok<ISMAT>
        error('absp:argument', '%s must be a matrix, not an array with %d dimensions', name, ndims(x));
    end
    if issparse(x)
        error('absp:argument', '%s is sparse: use full(%s)', name, name);
    end
    if ~allow_complex && ~isreal(x)
        error('absp:argument', '%s must contain real numbers, not complex ones', name);
    end
    if isa(x, 'int64') || isa(x, 'uint64')
        x = double(x);
        % Below 2^53 every integer is exact in a double.
        if any(abs(x(:)) > 2^53)
            error('absp:argument', '%s has integers above 2^53, which are not exact in double precision', name);
        end
    elseif ~isa(x, 'single')
        x = double(x);
    end
    % The library checks this as well, but it does not know the name that the argument has here.
    if ~all(isfinite(x(:)))
        error('absp:argument', '%s contains NaN or infinity', name);
    end
end
