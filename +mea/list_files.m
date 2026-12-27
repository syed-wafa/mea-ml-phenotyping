function files = list_files(folder, extension, n_expected)
%LIST_FILES Full paths of the files of one type, in alphabetical order.
%   Stops with an error if the number of files differs from the number of days.

listing = dir(fullfile(folder, ['*' extension]));
names = {listing.name};
names = names(~strncmp(names, '.', 1));   % skip hidden files made by macOS

if numel(names) ~= n_expected
    error('%s: found %d %s files but the plate map lists %d days.', ...
        folder, numel(names), extension, n_expected);
end
files = cellfun(@(name) fullfile(folder, name), names(:), 'UniformOutput', false);

end
