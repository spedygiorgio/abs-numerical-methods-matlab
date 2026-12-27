function e = throws(f, identifier, text)
%THROWS  Error if f() does not stop with the given identifier and with a message that contains the text.
    if nargin < 3, text = ''; end
    e = [];
    try
        f();
    catch e
    end
    if isempty(e), error('absp:test', 'no error: %s', func2str(f)); end
    if ~strcmp(e.identifier, identifier) || (~isempty(text) && isempty(strfind(e.message, text))) %#ok<STREMP>
        error('absp:test', 'another error, %s: %s', e.identifier, e.message);
    end
end
