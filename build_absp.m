function build_absp()
%BUILD_ABSP  Compiles the library ABSPACK and its MEX file, in MATLAB or in GNU Octave.
%   build_absp() writes toolbox/+absp/+internal/absp_mex.<extension of this system>.  It needs a C++17 compiler: in
%   MATLAB the one chosen with "mex -setup C++", in Octave the one that Octave was built with.
%
%   Then add the folder toolbox to the path: addpath('<this folder>/toolbox').

    root = fileparts(mfilename('fullpath'));
    target = fullfile(root, 'toolbox', '+absp', '+internal');
    core = fullfile(root, 'src', 'core');
    % The core without an external BLAS: that of MATLAB has 64-bit integers, and the core calls the 32-bit one.
    sources = {fullfile(root, 'src', 'absp_mex.cpp')};
    for name = {'abspack', 'abspack_iterative', 'kernels', 'blas'}
        sources{end + 1} = fullfile(core, 'src', [name{1} '.cpp']); %#ok<AGROW>
    end
    % ABSP_STATIC: the library is compiled inside the MEX file and is not a DLL.
    common = {'-R2018a', '-DABSP_STATIC', ['-I' fullfile(core, 'include')]};

    clear mex  % Windows does not replace a file in use
    if exist('OCTAVE_VERSION', 'builtin')
        in_octave(common, sources, fullfile(target, 'absp_mex.mex'));
    else
        mex(common{:}, standard_flag(), '-outdir', target, '-output', 'absp_mex', sources{:});
    end
    rehash
    fprintf('absp_mex compiled in %s\n', target);
end

% The option that asks for C++17.
function flag = standard_flag()
    compiler = mex.getCompilerConfigurations('C++', 'Selected');
    if ~isempty(compiler) && strncmpi(compiler.ShortName, 'MSVC', 4)
        flag = 'COMPFLAGS=$COMPFLAGS /std:c++17';
    else
        flag = 'CXXFLAGS=$CXXFLAGS -std=c++17';
    end
end

% mkoctfile leaves the object files in the current folder: hence a temporary one.  The options of the C++ compiler are
% taken from the environment.
function in_octave(common, sources, output)
    here = pwd();
    flags = getenv('CXXFLAGS');
    work = tempname();
    mkdir(work);
    cleanup = onCleanup(@() leave(here, work, flags));
    cd(work);
    setenv('CXXFLAGS', [strtrim(mkoctfile('-p', 'CXXFLAGS')) ' -std=gnu++17']);
    [~, status] = mkoctfile('--mex', common{:}, '-o', output, sources{:});
    if status ~= 0
        error('absp:build', 'mkoctfile could not compile the library: see the messages above');
    end
end

function leave(here, work, flags)
    cd(here);
    if isempty(flags), unsetenv('CXXFLAGS'); else, setenv('CXXFLAGS', flags); end
    if numel(dir(work)) > 2, delete(fullfile(work, '*')); end  % 2: the folders . and ..
    rmdir(work);
end
