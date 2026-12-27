// absp_mex.cpp - calls the C interface of ABSPACK (core/include/abspack.h) from MATLAB and GNU Octave.
//
// Division of the work: the .m functions in toolbox/+absp check the arguments and turn the status into an error; here
// there are only the calls.  Nobody else should call this function: with other arguments it may stop MATLAB.
//
//     [status, message, results...] = absp_mex(operation, arguments...)
//
//     status    the integer returned by the library (0 = success)
//     message   the explanation of a status different from 0, otherwise ''
//
// The operations are in the table at the end of the file.
//
// MATLAB stores matrices by columns, as ABSPACK does: no copy is needed.  The file must be compiled with -R2018a: complex
// numbers are then pairs (real part, imaginary part) for both, and mxGetData gives the address of the first pair.
//
// mexErrMsgIdAndTxt leaves the function without running C++ destructors (in Octave it is a longjmp or an exception,
// according to the version).  Hence it is called only when no C++ object is alive, and the memory comes from mxMalloc or
// mxCreate..., which MATLAB releases by itself after an error.
#include "mex.h"

#include "abspack.h"

#include <cstring>

#if !MX_HAS_INTERLEAVED_COMPLEX
#error "compile with -R2018a: see build_absp.m"
#endif

namespace {

// ---- arguments and results ----------------------------------------------------------------------------------------

[[noreturn]] void internal_error(const char *what) {
    mexErrMsgIdAndTxt("absp:internal", "absp_mex: %s.  Call the functions of the package absp instead.", what);
    throw 0;  // never reached; mex.h does not say that the call above does not return
}

// Leading dimension of a matrix stored without gaps: at least 1, even for no rows.
absp_int leading(absp_int rows) { return rows > 1 ? rows : 1; }

absp_int rows(const mxArray *A) { return static_cast<absp_int>(mxGetM(A)); }
absp_int columns(const mxArray *A) { return static_cast<absp_int>(mxGetN(A)); }

// The four types of number of the library.
struct Type {
    bool single, complex;
};

// Address of the numbers of a full matrix, which must be of the given precision.  If the operation is complex and the
// matrix is not, a complex copy is made: MATLAB and Octave may drop an imaginary part that is zero.
const void *numbers(const mxArray *A, Type type) {
    if (mxIsSparse(A) || (type.single ? !mxIsSingle(A) : !mxIsDouble(A))) internal_error("a matrix of another type was expected");
    if (mxIsComplex(A) && !type.complex) internal_error("a real matrix was expected");
    const void *data = mxGetData(A);
    if (mxIsComplex(A) || !type.complex) return data;
    const mwSize size = mxGetNumberOfElements(A);
    // mxCalloc sets the imaginary parts to zero.  At least one element, so that the address is not NULL.
    void *copy = mxCalloc(size > 0 ? 2 * size : 1, type.single ? sizeof(float) : sizeof(double));
    for (mwSize i = 0; i < size; ++i) {
        if (type.single) static_cast<float *>(copy)[2 * i] = static_cast<const float *>(data)[i];
        else static_cast<double *>(copy)[2 * i] = static_cast<const double *>(data)[i];
    }
    return copy;
}

// Matrix for the results.  It starts from NaN: something never written cannot pass for a number.
mxArray *nan_matrix(absp_int m, absp_int n, Type type) {
    mxArray *X = mxCreateNumericMatrix(static_cast<mwSize>(m), static_cast<mwSize>(n), type.single ? mxSINGLE_CLASS : mxDOUBLE_CLASS,
                                       type.complex ? mxCOMPLEX : mxREAL);
    const mwSize size = mxGetNumberOfElements(X) * (type.complex ? 2 : 1);
    void *data = mxGetData(X);
    for (mwSize i = 0; i < size; ++i) {
        if (type.single) static_cast<float *>(data)[i] = static_cast<float>(mxGetNaN());
        else static_cast<double *>(data)[i] = mxGetNaN();
    }
    return X;
}

mxArray *number(double value) { return mxCreateDoubleScalar(value); }

// The first two results.  To be called right after the function of the library, whose message lasts until the next call.
void report(int status, mxArray *out[]) {
    out[0] = number(status);
    out[1] = mxCreateString(status == ABSP_OK ? "" : absp_last_error());
}

// ---- operations ------------------------------------------------------------------------------------------------------
// Every operation receives the arguments after its name (exactly as many as the table says) and writes `results`
// arrays in out[2], out[3]...

// version (10000 major + 100 minor + patch), who does the matrix products
void info(const mxArray *[], mxArray *out[]) {
    report(ABSP_OK, out);
    out[2] = number(absp_version());
    out[3] = mxCreateString(absp_blas());
}

// The signatures of the functions for linear systems, for any type of number T.
template <class T>
struct Systems {
    typedef int (*Solve)(absp_int, absp_int, absp_int, const T *, absp_int, const T *, absp_int, double, double, T *, absp_int,
                         absp_int *);
    typedef int (*Fit)(absp_int, absp_int, absp_int, const T *, absp_int, const T *, absp_int, double, T *, absp_int, absp_int *);
    typedef int (*Null)(absp_int, absp_int, const T *, absp_int, double, T *, absp_int, absp_int *);
    Solve solve, minnorm;
    Fit lstsq;
    Null nullspace;
};
const Systems<double> kReal = {absp_dsolve, absp_dminnorm, absp_dlstsq, absp_dnullspace};
const Systems<double> kComplex = {absp_zsolve, absp_zminnorm, absp_zlstsq, absp_znullspace};
const Systems<float> kSingle = {absp_ssolve, absp_sminnorm, absp_slstsq, absp_snullspace};
const Systems<float> kSingleComplex = {absp_csolve, absp_cminnorm, absp_clstsq, absp_cnullspace};

template <class T>
int solve_system(const Systems<T> &f, int method, const mxArray *A, const mxArray *B, Type type, double dep_tol, double res_tol,
                 mxArray *X, absp_int *rank) {
    const absp_int m = rows(A), n = columns(A), nrhs = columns(B);
    const T *a = static_cast<const T *>(numbers(A, type)), *b = static_cast<const T *>(numbers(B, type));
    T *x = static_cast<T *>(mxGetData(X));
    switch (method) {
    case 0: return f.solve(m, n, nrhs, a, leading(m), b, leading(m), dep_tol, res_tol, x, leading(n), rank);
    case 1: return f.minnorm(m, n, nrhs, a, leading(m), b, leading(m), dep_tol, res_tol, x, leading(n), rank);
    case 2: return f.lstsq(m, n, nrhs, a, leading(m), b, leading(m), dep_tol, x, leading(n), rank);
    }
    internal_error("unknown method");
}

// arguments  method (0 solve, 1 minnorm, 2 lstsq), A, B, dep_tol, res_tol.  A and B of the same precision
// results    X, rank
void dense(const mxArray *in[], mxArray *out[]) {
    const int method = static_cast<int>(mxGetScalar(in[0]));
    const mxArray *A = in[1], *B = in[2];
    if (rows(A) != rows(B)) internal_error("A and B must have the same rows");
    const Type type = {mxIsSingle(A), mxIsComplex(A) || mxIsComplex(B)};
    const double dep_tol = mxGetScalar(in[3]), res_tol = mxGetScalar(in[4]);
    mxArray *X = nan_matrix(columns(A), columns(B), type);
    absp_int rank = 0;
    const int status = type.single ? solve_system(type.complex ? kSingleComplex : kSingle, method, A, B, type, dep_tol, res_tol, X, &rank)
                                   : solve_system(type.complex ? kComplex : kReal, method, A, B, type, dep_tol, res_tol, X, &rank);
    report(status, out);
    out[2] = X;
    out[3] = number(static_cast<double>(rank));
}

// arguments  A, B (real, double), dep_tol
// results    X, rank, change (one number per column of B)
void refined(const mxArray *in[], mxArray *out[]) {
    const mxArray *A = in[0], *B = in[1];
    if (rows(A) != rows(B)) internal_error("A and B must have the same rows");
    const Type type = {false, false};
    const absp_int m = rows(A), n = columns(A), nrhs = columns(B);
    const double *a = static_cast<const double *>(numbers(A, type)), *b = static_cast<const double *>(numbers(B, type));
    mxArray *X = nan_matrix(n, nrhs, type), *change = nan_matrix(1, nrhs, type);
    absp_int rank = 0;
    const int status = absp_dlstsq_refined(m, n, nrhs, a, leading(m), b, leading(m), mxGetScalar(in[2]), mxGetDoubles(X), leading(n),
                                           &rank, mxGetDoubles(change));
    report(status, out);
    out[2] = X;
    out[3] = number(static_cast<double>(rank));
    out[4] = change;
}

template <class T>
int null_space(const Systems<T> &f, const mxArray *A, Type type, double dep_tol, mxArray *Z, absp_int *rank) {
    const absp_int m = rows(A), n = columns(A);
    return f.nullspace(m, n, static_cast<const T *>(numbers(A, type)), leading(m), dep_tol,
                       Z ? static_cast<T *>(mxGetData(Z)) : nullptr, leading(n), rank);
}

// arguments  A, dep_tol, basis (0: only the rank)
// results    Z (n x n: only the first n - rank columns are the basis; empty if basis = 0), rank
void nullspace(const mxArray *in[], mxArray *out[]) {
    const mxArray *A = in[0];
    const Type type = {mxIsSingle(A), mxIsComplex(A)};
    const double dep_tol = mxGetScalar(in[1]);
    mxArray *Z = mxGetScalar(in[2]) != 0 ? nan_matrix(columns(A), columns(A), type) : nullptr;
    absp_int rank = 0;
    const int status = type.single ? null_space(type.complex ? kSingleComplex : kSingle, A, type, dep_tol, Z, &rank)
                                   : null_space(type.complex ? kComplex : kReal, A, type, dep_tol, Z, &rank);
    report(status, out);
    out[2] = Z ? Z : mxCreateDoubleMatrix(0, 0, mxREAL);
    out[3] = number(static_cast<double>(rank));
}

// ---- table --------------------------------------------------------------------------------------------------------------

struct Operation {
    const char *name;
    int arguments, results;  // without the name; without status and message
    void (*run)(const mxArray *in[], mxArray *out[]);
};
const Operation kOperations[] = {
    {"info", 0, 2, info},
    {"dense", 5, 2, dense},
    {"refined", 3, 3, refined},
    {"nullspace", 3, 2, nullspace},
};
constexpr int kMostResults = 8;

}  // namespace

void mexFunction(int nlhs, mxArray *plhs[], int nrhs, const mxArray *prhs[]) {
    char name[32];
    if (nrhs < 1 || !mxIsChar(prhs[0]) || mxGetString(prhs[0], name, sizeof name) != 0) internal_error("the first argument is an operation");
    for (const Operation &operation : kOperations) {
        if (std::strcmp(operation.name, name) != 0) continue;
        if (nrhs - 1 != operation.arguments) internal_error("wrong number of arguments");
        if (nlhs > operation.results + 2) internal_error("too many results");
        // All the results are made, and those not asked for are released.
        mxArray *out[kMostResults + 2] = {};
        operation.run(prhs + 1, out);
        for (int i = 0; i < operation.results + 2; ++i) {
            if (i == 0 || i < nlhs) plhs[i] = out[i];
            else mxDestroyArray(out[i]);
        }
        return;
    }
    internal_error("unknown operation");
}
