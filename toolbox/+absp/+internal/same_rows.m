function [A, b] = same_rows(A, b, allow_complex)
%SAME_ROWS  Checks the matrix and the right-hand sides of a system.

    A = absp.internal.as_numbers(A, 'A', allow_complex);
    b = absp.internal.as_numbers(b, 'b', allow_complex);
    if size(b, 1) ~= size(A, 1)
        if isrow(b) && numel(b) == size(A, 1)
            error('absp:argument', 'b must be a column: use b(:)');
        end
        error('absp:argument', 'b must have %d rows, as A, not %d', size(A, 1), size(b, 1));
    end
end
