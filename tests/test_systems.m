function tests = test_systems()
%TEST_SYSTEMS  Linear systems, least squares, rank and null space, compared with the singular values.
%   The cases are those of the R package (tests/testthat/test-systems.R).
    tests = localfunctions();
end

% Random m x n matrix of rank r.
function A = low_rank(m, n, r)
    A = randn(m, r) * randn(r, n);
end

function A = random_complex(m, n)
    A = complex(randn(m, n), randn(m, n));
end

% Pseudoinverse from the singular values: the reference for minimum norm and least squares.
function P = pseudoinverse(A, r)
    [U, S, V] = svd(A, 'econ');
    s = diag(S);
    P = V(:, 1:r) * diag(1 ./ s(1:r)) * U(:, 1:r)';
end

function f = general_functions()
    f = {@absp.solve, @absp.minnorm, @absp.lstsq};
end

function test_full_rank_every_shape()
    for shape = [1 5 90 120 50 200 3; 1 5 90 50 120 3 200]
        m = shape(1);
        n = shape(2);
        A = randn(m, n);
        for k = 1:3
            b = A * randn(n, k);  % compatible by construction
            for f = general_functions()
                [x, info] = f{1}(A, b);
                check(info.rank == min(m, n) && info.status == 0 && isempty(info.message), 'full rank');
                check(isequal(size(x), [n k]), 'size of x');
                close_to(A * x, b, 1e-9);
            end
            best = pseudoinverse(A, min(m, n)) * b;
            close_to(absp.minnorm(A, b), best, 1e-8);
            close_to(absp.lstsq(A, b), best, 1e-8);
        end
    end
end

function test_basic_solution_has_zeros()
    [x, info] = absp.solve(randn(4, 10), randn(4, 1));
    check(info.rank == 4 && nnz(x) <= 4, 'a basic solution');
end

function test_deficient_rank()
    for shape = [30 60 20 150; 30 20 60 150; 7 12 12 100]
        m = shape(1);
        n = shape(2);
        r = shape(3);
        A = low_rank(m, n, r);
        b = A * randn(n, 1);
        for f = {@absp.solve, @absp.minnorm}
            [x, info] = f{1}(A, b);
            check(info.rank == r, 'rank');
            close_to(A * x, b, 1e-7);
        end
        close_to(absp.minnorm(A, b), pseudoinverse(A, r) * b, 1e-7);

        noisy = randn(m, 1);  % not in the range of A: only a best fit exists
        [x, info] = absp.lstsq(A, noisy);
        check(info.rank == r, 'rank of the least squares');
        close_to(x, pseudoinverse(A, r) * noisy, 1e-7);
        throws(@() absp.solve(A, noisy), 'absp:incompatible');
        throws(@() absp.minnorm(A, noisy), 'absp:incompatible');

        Z = absp.nullspace(A);
        check(absp.rank(A) == r, 'absp.rank');
        check(isequal(size(Z), [n, n - r]), 'size of the null space');
        close_to(A * Z, 0, 1e-8);
        check(sum(svd(Z) > 1e-8) == n - r, 'the basis is independent');
    end
end

function test_contradictions()
    A = [1 1 1; 2 2 2; 1 -1 0];
    for f = {@absp.solve, @absp.minnorm}
        throws(@() f{1}(A, [3; 7; 0]), 'absp:incompatible', 'incompatible');
        [x, info] = f{1}(A, [3; 7; 0]);  % with two results there is no error
        check(info.status == 1 && info.rank == 2, 'status');
        check(~isempty(strfind(info.message, 'incompatible')), 'message'); %#ok<STREMP>
        close_to(x(1), x(2), 1e-14);  % the independent equation x1 - x2 = 0 holds
    end
    % With several right-hand sides one that is incompatible is enough.
    throws(@() absp.solve(A, [3 3; 6 7; 0 0]), 'absp:incompatible');
end

function test_tolerances()
    A = [1 0; 1 1e-6];
    check(absp.rank(A) == 2, 'default');
    check(absp.rank(A, 'dep_tol', 1e-3) == 1, 'large dep_tol');
    check(absp.rank(A, 'dep_tol', []) == 2, '[] is the default');
    check(isequal(size(absp.nullspace(A, 'dep_tol', 1e-3)), [2 1]), 'null space');
    b = [1; 1.0001];
    [~, info] = absp.solve(A, b, 'dep_tol', 1e-3, 'res_tol', 1e-2);
    check(info.rank == 1 && info.status == 0, 'large res_tol');
    throws(@() absp.solve(A, b, 'dep_tol', 1e-3), 'absp:incompatible');
    [~, info] = absp.lstsq(A, b, 'dep_tol', 0);
    check(info.rank == 2, 'dep_tol = 0');
end

function test_arguments_are_not_modified()
    A = randn(20, 30);
    b = randn(20, 1);
    A0 = A + 0;
    b0 = b + 0;
    for f = [general_functions(), {@absp.lstsq_refined}], f{1}(A, b); end
    absp.nullspace(A);
    check(isequal(A, A0) && isequal(b, b0), 'unchanged');
end

function test_integers_and_logicals()
    close_to(absp.solve(int32([2 1; 1 -1]), int8([5; 1])), [2; 1], 1e-15);
    close_to(absp.solve(int64([2 1; 1 -1]), uint64([5; 1])), [2; 1], 1e-15);
    close_to(absp.solve(eye(2) == 1, [1; 2]), [1; 2], 0);
    check(isa(absp.solve(int32(2), int32(3)), 'double'), 'the result is double');
    throws(@() absp.solve(intmax('int64'), 1), 'absp:argument', '2^53');
end

function test_empty_problems()
    for shape = [0 0 3; 0 3 0]
        m = shape(1);
        n = shape(2);
        A = zeros(m, n);
        for f = general_functions()
            [x, info] = f{1}(A, zeros(m, 1));
            check(isequal(x, zeros(n, 1)) && info.rank == 0, 'no equations or no unknowns');
            check(isequal(size(f{1}(A, zeros(m, 0))), [n 0]), 'no right-hand sides');
        end
        check(isequal(abs(absp.nullspace(A)), eye(n)) || n == 0, 'every x is in the null space');
        check(absp.rank(A) == 0, 'rank');
    end
end

function test_wrong_arguments()
    I = eye(2);
    bad = 'absp:argument';
    for f = [general_functions(), {@absp.lstsq_refined}]
        g = f{1};
        throws(@() g(I, (1:3)'), bad, 'b must have 2 rows, as A, not 3');
        throws(@() g(I, 1:2), bad, 'use b(:)');
        throws(@() g([1 NaN; 0 1], [1; 2]), bad, 'A contains NaN');
        throws(@() g(I, [1; Inf]), bad, 'b contains NaN or infinity');
        throws(@() g(I, 'ab'''), bad, 'not char');
        throws(@() g({1}, 1), bad, 'not cell');
        throws(@() g(sparse(I), [1; 2]), bad, 'full(A)');
        throws(@() g(zeros(2, 2, 2), [1; 2]), bad, '3 dimensions');
        throws(@() g(I, [1; 2], 'dep_tol', -1), bad, 'dep_tol');
        throws(@() g(I, [1; 2], 'dep_tol', [1 2]), bad, 'dep_tol');
        throws(@() g(I, [1; 2], 'dep_tol', NaN), bad, 'dep_tol');
        throws(@() g(I, [1; 2], 'dep_tol'), bad, 'pairs');
        throws(@() g(I, [1; 2], 'tol', 1), bad, 'dep_tol');
    end
    throws(@() absp.lstsq(I, [1; 2], 'res_tol', 1), bad, 'unknown option');  % least squares have no such tolerance
    throws(@() absp.lstsq_refined(1i * I, [1; 2]), bad, 'complex');
end

function test_gateway_refuses_wrong_calls()
    % The function that calls C must not stop MATLAB, even when it is called by mistake.
    bad = 'absp:internal';
    throws(@() absp.internal.absp_mex(), bad);
    throws(@() absp.internal.absp_mex(1), bad);
    throws(@() absp.internal.absp_mex('something'), bad, 'unknown operation');
    throws(@() absp.internal.absp_mex('dense', 0, 1), bad, 'number of arguments');
    throws(@() absp.internal.absp_mex('dense', 0, eye(2), 1, -1, -1), bad, 'same rows');
    throws(@() absp.internal.absp_mex('dense', 0, 1, single(1), -1, -1), bad, 'type');
    throws(@() absp.internal.absp_mex('dense', 9, 1, 1, -1, -1), bad, 'method');
    throws(@() absp.internal.absp_mex('refined', 1i, 1, -1), bad, 'real');
end

function test_complex()
    for shape = [1 70 90 40 60; 1 70 40 90 50; 1 70 40 40 20]
        m = shape(1);
        n = shape(2);
        r = shape(3);
        A = random_complex(m, r) * random_complex(r, n);
        inverse = pseudoinverse(A, r);
        b = A * random_complex(n, 2);
        for f = general_functions()
            [x, info] = f{1}(A, b);
            check(info.rank == r && ~isreal(x), 'complex result');
            close_to(A * x, b, 1e-7);
        end
        close_to(absp.minnorm(A, b), inverse * b, 1e-7);
        noisy = random_complex(m, 1);
        close_to(absp.lstsq(A, noisy), inverse * noisy, 1e-7);
        if r < m, throws(@() absp.solve(A, noisy), 'absp:incompatible'); end
        Z = absp.nullspace(A);
        check(absp.rank(A) == r && isequal(size(Z), [n, n - r]), 'null space');
        close_to(A * Z, 0, 1e-8);  % nothing is conjugated
    end
    % One complex argument is enough.
    close_to(absp.solve(eye(2), [1i; 2]), [1i; 2], 0);
    close_to(absp.solve(1i * eye(2), [1; 2]), [-1i; -2i], 0);
    close_to(absp.solve(complex(eye(2)), [1; 2]), [1; 2], 0);
end

function test_single_precision()
    for scale = [1, 1i]
        A = randn(30, 20) + scale * randn(30, 20);
        b = A * ones(20, 1);
        for f = general_functions()
            % One argument in single precision is enough.
            for pair = {single(A), single(A), A; single(b), b, single(b)}
                [x, info] = f{1}(pair{1}, pair{2});
                check(isa(x, 'single') && info.rank == 20, 'single result');
                close_to(x, 1, 1e-4);
            end
        end
        S = single(low_rank(20, 30, 8) + scale * zeros(20, 30));
        Z = absp.nullspace(S);
        check(absp.rank(S) == 8 && isa(Z, 'single') && isequal(size(Z), [30 22]), 'null space');
        close_to(S * Z, 0, 1e-3);
    end
    throws(@() absp.solve(1e300, single(1)), 'absp:argument', 'too large');
    check(isa(absp.lstsq_refined(single(2), 1), 'double'), 'the refined solution is double');
end

function test_refined_to_the_last_digits()
    % Hilbert matrices multiplied by a common multiple of the denominators: integers, exact in a double.
    % Condition numbers 1.6e4, 1.5e10, 1.6e13.
    for pair = [4 8 10; 420 360360 232792560]
        n = pair(1);
        H = pair(2) ./ ((1:n)' + (1:n) - 1);
        x = randi(8, n, 2);
        noise = randi([-1000 1000], n, 2);
        % Square; least squares, with a residual orthogonal to the columns; minimum norm, with two equal halves.
        problems = {H, H * x, x; [H; H], [H * x + noise; H * x - noise], x; [H H], 2 * H * x, [x; x]};
        for i = 1:3
            [found, info] = absp.lstsq_refined(problems{i, 1}, problems{i, 2});
            check(info.status == 0, 'the refinement converges');
            close_to(found ./ problems{i, 3}, ones(size(found)), 1e-15);
            check(info.rank == n && isequal(size(info.change), [1 2]), 'info');
        end
    end
end

function test_refined_ordinary_and_singular()
    A = randn(30, 7);
    b = randn(30, 1);
    [x, info] = absp.lstsq_refined(A, b);
    check(info.change < 1e-13 && info.status == 0, 'a small correction');
    close_to(x, A \ b, 1e-13);
    S = low_rank(30, 7, 5);
    throws(@() absp.lstsq_refined(S, b), 'absp:not_converged');
    [x, info] = absp.lstsq_refined(S, b);
    check(info.status == 3 && info.rank == 5 && isnan(info.change), 'deficient rank');
    close_to(x, absp.lstsq(S, b), 1e-10);
end

function test_library_info()
    info = absp.library_info();
    check(strcmp(info.blas, 'built-in'), 'BLAS');
    check(~isempty(regexp(info.version, '^2\.\d+\.\d+$', 'once')), 'version');
end

function test_help()
    % Every public function is in the list of Contents.m.
    folder = fileparts(which('absp.solve'));
    list = fileread(fullfile(folder, 'Contents.m'));
    for file = dir(fullfile(folder, '*.m'))'
        [~, name] = fileparts(file.name);
        if strcmp(name, 'Contents'), continue; end
        check(~isempty(strfind(list, ['absp.' name ' '])), ['Contents.m has ' name]); %#ok<STREMP>
    end
end
