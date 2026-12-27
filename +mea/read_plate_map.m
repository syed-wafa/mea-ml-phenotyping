function map = read_plate_map(file, s)
%READ_PLATE_MAP Read the .csv that says what is in each plate.
%   map = mea.read_plate_map(file, s) returns one struct per row with fields
%   line, genotype_id, plate, folder, div, control_wells, disease_wells.
%   Wells are converted to numbers that count along rows (A1 = 1, A2 = 2 ...).

columns = {'line', 'genotype_id', 'plate', 'folder', 'div', ...
    'control_wells', 'disease_wells'};

if ~exist(file, 'file'); error('Plate map not found: %s', file); end
text = strrep(strrep(fileread(file), char(13), ''), '"', '');
rows = strsplit(strtrim(text), char(10));

% The header may start with an invisible byte-order mark if saved from Excel
header = strtrim(strsplit(rows{1}, ','));
header{1} = regexprep(header{1}, '^[^a-zA-Z]+', '');
if ~isequal(header, columns)
    error('The plate map columns must be: %s', strjoin(columns, ', '));
end

map = struct([]);
for r = 2:numel(rows)
    cells = strtrim(strsplit(rows{r}, ',', 'CollapseDelimiters', false));
    if all(cellfun(@isempty, cells)); continue; end
    if numel(cells) ~= numel(columns) || any(cellfun(@isempty, cells))
        error('Plate map row %d must have a value in all %d columns.', ...
            r, numel(columns));
    end

    entry.line          = cells{1};
    entry.genotype_id   = str2double(cells{2});
    entry.plate         = cells{3};
    entry.folder        = cells{4};
    entry.div           = str2double(strsplit(cells{5}, ' '));
    entry.control_wells = well_numbers(cells{6}, s, r);
    entry.disease_wells = well_numbers(cells{7}, s, r);

    if ~isvarname(entry.line)
        error('Row %d: "%s" must start with a letter and use only letters, numbers and _.', ...
            r, entry.line);
    end
    if isnan(entry.genotype_id) || isnan(str2double(entry.plate))
        error('Row %d: genotype_id and plate must be numbers.', r);
    end
    if any(isnan(entry.div)) || any(diff(entry.div) <= 0)
        error('Row %d: div must be increasing days separated by spaces.', r);
    end
    if ~isempty(intersect(entry.control_wells, entry.disease_wells))
        error('Row %d: a well is listed as both control and disease.', r);
    end
    for k = 1:numel(map)
        if strcmp(map(k).folder, entry.folder) && ~isequal(map(k).div, entry.div)
            error('Rows %d and %d use the same folder but different days.', k + 1, r);
        end
        if strcmp(map(k).line, entry.line) && strcmp(map(k).plate, entry.plate)
            error('Row %d repeats line %s, plate %s.', r, entry.line, entry.plate);
        end
    end
    map = [map, entry]; %#ok<AGROW>
end
if isempty(map); error('The plate map has no plates in it.'); end

end

function wells = well_numbers(text, s, r)
names = mea.well_names(s);
[found, wells] = ismember(strsplit(text, ' '), names);
if ~all(found)
    error('Row %d: "%s" contains a well that is not on this plate.', r, text);
end
end
