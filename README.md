# ABSPACK for MATLAB and GNU Octave

The **ABS (Abaffy-Broyden-Spedicato) methods** for MATLAB and Octave: linear systems of any shape and rank, minimum norm, least
squares, null space and rank. The package calls the compiled library ABSPACK 2 through a MEX file and needs no toolbox.

> **In development, not yet released.** Today it covers dense linear systems. Quadratic and linear programming, sparse, nonlinear
> and integer problems, already in the [Python](https://github.com/spedygiorgio/abs-numerical-methods-python) and
> [R](https://github.com/spedygiorgio/abs-numerical-methods-rstat) packages, will follow
> ([plan](https://github.com/spedygiorgio/abs-numerical-methods-core/issues/112)).

```matlab
x = absp.solve([2 1; 1 -1], [5; 1])      % [2; 1]

% One equation in three unknowns: not an error, the rank tells that the solution is not unique
A = [1 1 1];
[x, info] = absp.solve(A, 3)             % x = [3; 0; 0], a basic solution, info.rank = 1
absp.minnorm(A, 3)                       % [1; 1; 1], the shortest solution
absp.nullspace(A)                        % the directions in which x can move
```

## Installation

It needs MATLAB R2021a or later, or Octave 7 or later, and a C++17 compiler. In MATLAB choose the compiler with
`mex -setup C++`: Visual Studio or [MinGW](https://www.mathworks.com/matlabcentral/fileexchange/52848) on Windows, Xcode on macOS,
gcc on Linux.

Download this repository, open its folder and run

```matlab
build_absp                               % compiles, about a minute
addpath(fullfile(pwd, 'toolbox'))        % then savepath, to keep it
```

## Functions

| Function | Problem |
|---|---|
| `x = absp.solve(A, b)` | `A*x = b`, any shape and rank, a basic solution |
| `x = absp.minnorm(A, b)` | the same, the solution of minimum norm |
| `x = absp.lstsq(A, b)` | least squares, any shape and rank, minimum norm |
| `x = absp.lstsq_refined(A, b)` | the same for full rank, also square systems, correct to about 15 digits |
| `Z = absp.nullspace(A)` | `A*Z = 0` |
| `r = absp.rank(A)` | numerical rank |

`help absp.solve` describes the tolerances, written as pairs: `absp.solve(A, b, 'dep_tol', 1e-14)`. `b` may have many columns. `A`
and `b` may be complex or single.

**When a problem has no solution** there are two ways to know it:

* `x = absp.solve(A, b)` stops with an error, whose identifier is `absp:incompatible`;
* `[x, info] = absp.solve(A, b)` does **not** stop: look at `info.status`, which is 0 on success, and `info.message`.

The identifiers are listed by `help absp`.

## When to use it

For one dense square system `A\b` is as accurate and faster. This package is convenient when the matrix is rectangular or
singular, when you need the rank or the null space together with the solution, or when the matrix is ill conditioned and its
numbers are exact (`absp.lstsq_refined`).

The matrix products are done by the library itself and not by the BLAS of MATLAB, which has 64-bit integers that the library does
not support yet. On a system of 2000 equations, on one processor core and in Octave, `absp.solve` took 0.87 s and `A\b` 0.16 s.

## Development

* `toolbox/+absp/`: the functions, with checks of the arguments, errors and help; `+internal/` is not for users.
* `src/absp_mex.cpp`: the only MEX file, which calls the C interface of the library.
* `src/core/`: a copy of the library, taken from
  [abs-numerical-methods-core](https://github.com/spedygiorgio/abs-numerical-methods-core) at the commit written in `src/core/COMMIT`. Do not
  change it by hand; to move to another version: `tools/update_core.sh ../abs-numerical-methods-core 2.3.0`.
* `tests/`: `addpath tests; run_tests`. The same files run in MATLAB and in Octave, hence no `arguments` blocks and no
  `matlab.unittest` classes, which Octave does not support.

To look for memory errors, on Linux:

```
valgrind octave-cli -q --eval "addpath tests; run_tests"
```

A release has the same version, and the same tag, as the library and the packages for Python and R.

## Licence

Apache 2.0, see [LICENSE](LICENSE).
