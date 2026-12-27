function info = library_info()
%ABSP.LIBRARY_INFO  Version of the library ABSPACK in use.
%   info = absp.library_info() has the fields
%       version   such as '2.3.0'
%       blas      what performs the matrix products: 'built-in' or 'external BLAS'

    [~, ~, version, blas] = absp.internal.absp_mex('info');
    info = struct('version', sprintf('%d.%d.%d', floor(version / 10000), mod(floor(version / 100), 100), mod(version, 100)), ...
                  'blas', blas);
end
