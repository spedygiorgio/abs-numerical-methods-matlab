function run_tests(pattern)
%RUN_TESTS  Runs the tests, in MATLAB and in GNU Octave.
%   run_tests() runs every function test_... of the files test_*.m in this folder; run_tests('systems') only those of the files
%   whose name contains the text.  It stops with an error if a test fails.
%
%   Octave does not have the unit test classes of MATLAB: a test is here a function without arguments that stops with an
%   error if something is wrong.  The functions check, close_to and throws help to write it.

    if nargin < 1, pattern = ''; end
    here = fileparts(mfilename('fullpath'));
    addpath(here, fullfile(here, '..', 'toolbox'));
    files = dir(fullfile(here, 'test_*.m'));
    failed = 0;
    done = 0;
    for file = files'
        [~, name] = fileparts(file.name);
        if ~isempty(pattern) && isempty(strfind(name, pattern)), continue; end %#ok<STREMP>
        tests = feval(name);
        for i = 1:numel(tests)
            test = func2str(tests{i});
            if isempty(regexp(test, '^@?test_', 'once')), continue; end  % the tools of the file are not tests
            label = [name ': ' test];
            rng(1);  % every test starts from the same random numbers, so that a failure can be repeated
            try
                tests{i}();
                fprintf('ok      %s\n', label);
            catch e
                failed = failed + 1;
                fprintf('FAILED  %s\n        %s\n', label, e.message);
                for s = e.stack(:)', fprintf('        at %s, line %d\n', s.name, s.line); end
            end
            done = done + 1;
        end
    end
    fprintf('%d tests, %d failed\n', done, failed);
    if failed > 0, error('absp:tests', '%d tests of %d failed', failed, done); end
    if done == 0, error('absp:tests', 'no test found'); end
end
