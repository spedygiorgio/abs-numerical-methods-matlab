function close_to(x, y, tol)
%CLOSE_TO  Error if x and y have different sizes, or an element that differs by more than tol.  y may be a scalar.
    if ~isscalar(y) && ~isequal(size(x), size(y))
        error('absp:test', 'sizes %s and %s', mat2str(size(x)), mat2str(size(y)));
    end
    difference = max([0; double(abs(x(:) - y(:)))]);
    % max skips NaN: they are looked for apart.
    if any(isnan(x(:))) || difference > tol
        error('absp:test', 'difference %g, above %g', difference, tol);
    end
end
