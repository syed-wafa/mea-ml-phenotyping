function g = load_groups(data_file, sample_sheet, feature_list, wells_per_group, seed)
%LOAD_GROUPS Collect the scaled differences of the chosen lines and features.
%   g.control, g.disease            wells x features x days
%   g.control_line, g.disease_line  line number of each well (sample sheet order)
%   g.control_batch, ...            batch number of each well within its line
%   g.line_labels, g.features, g.feature_labels, g.days, g.recorded_days

if ~exist(data_file, 'file'); error('Run step 1 first. Not found: %s', data_file); end
data = load(data_file);
sheet = read_sheet(sample_sheet, {'line', 'plate', 'label'});
list = read_sheet(feature_list, {'feature', 'label'});

% Features can be given by name or by position in data.feature_names
position = str2double(list(:, 1));
by_position = ~isnan(position);
[found, columns] = ismember(list(:, 1), data.feature_names);
valid = ismember(position, 1:numel(data.feature_names));
found(valid) = true;
columns(valid) = position(valid);
if ~all(found)
    error('These features are not in the data: %s', strjoin(list(~found, 1)', ', '));
end
g.features = data.feature_names(columns);
g.features = g.features(:);
g.feature_labels = list(:, 2);
if any(by_position)
    fprintf('Check that each position has the right feature:\n');
    for k = find(by_position)'
        fprintf('  %3d  %s  ->  %s\n', columns(k), g.features{k}, g.feature_labels{k});
    end
end
if numel(unique(columns)) < numel(columns)
    error('%s lists the same feature twice.', feature_list);
end
if numel(unique(g.feature_labels)) < numel(g.feature_labels)
    error('Every feature in %s needs a different label.', feature_list);
end

[lines, first] = unique(sheet(:, 1), 'stable');
[~, line_number] = ismember(sheet(:, 1), lines);
g.line_labels = sheet(first, 3)';
g.control = []; g.disease = [];
g.control_line = []; g.disease_line = [];
g.control_batch = []; g.disease_batch = [];
batch = zeros(numel(lines), 1);

rng(seed);
for r = 1:size(sheet, 1)
    line = sheet{r, 1};
    plate = ['p' sheet{r, 2}];
    if ~isfield(data, line) || ~isfield(data.(line), plate)
        error('Line %s, plate %s is not in %s.', line, sheet{r, 2}, data_file);
    end
    p = data.(line).(plate);
    if r == 1
        g.days = p.days;
        g.recorded_days = p.recorded_days;
    elseif ~isequal(g.recorded_days, p.recorded_days)
        error('Line %s, plate %s was recorded on different days from the first plate.', ...
            line, sheet{r, 2});
    end

    n = line_number(r);
    batch(n) = batch(n) + 1;
    where = sprintf('line %s, plate %s', line, sheet{r, 2});
    control = pick(p.control_norm_diff(:, columns, :), wells_per_group, ['control wells in ' where]);
    disease = pick(p.disease_norm_diff(:, columns, :), wells_per_group, ['disease wells in ' where]);
    g.control = cat(1, g.control, control);
    g.disease = cat(1, g.disease, disease);
    g.control_line = [g.control_line; repmat(n, size(control, 1), 1)];
    g.disease_line = [g.disease_line; repmat(n, size(disease, 1), 1)];
    g.control_batch = [g.control_batch; repmat(batch(n), size(control, 1), 1)];
    g.disease_batch = [g.disease_batch; repmat(batch(n), size(disease, 1), 1)];
end

all_wells = cat(1, g.control, g.disease);
bad = squeeze(any(any(~isfinite(all_wells), 1), 3));
if any(bad)
    error(['These features could not be scaled in at least one plate. ' ...
        'Remove them from the feature list: %s'], strjoin(g.features(bad)', ', '));
end

end

function wells = pick(wells, n, name)
% Keep all wells, or draw n of them at random
if isempty(n); return; end
if size(wells, 1) < n
    error('Only %d %s, but wells_per_group is %d.', size(wells, 1), name, n);
end
if size(wells, 1) > n
    chosen = randperm(size(wells, 1));
    wells = wells(sort(chosen(1:n)), :, :);
end
end

function rows = read_sheet(file, columns)
% Read a .csv as text, allowing commas inside double quotes
if ~exist(file, 'file'); error('File not found: %s', file); end
text = strtrim(strrep(fileread(file), char(13), ''));
lines = strsplit(text, char(10));
rows = cell(0, numel(columns));
for k = 1:numel(lines)
    if isempty(strrep(strtrim(lines{k}), ',', '')); continue; end
    parts = regexp([lines{k} ','], '("[^"]*"|[^,]*),', 'tokens');
    parts = strtrim(strrep(cellfun(@(c) c{1}, parts, 'UniformOutput', false), '"', ''));
    if numel(parts) ~= numel(columns)
        error('%s, row %d: expected %d columns.', file, k, numel(columns));
    end
    rows(end + 1, :) = parts; %#ok<AGROW>
end
header = rows(1, :);
header{1} = regexprep(header{1}, '^[^a-zA-Z]+', '');   % byte-order mark from Excel
if ~isequal(header, columns)
    error('%s: the columns must be: %s', file, strjoin(columns, ', '));
end
rows(1, :) = [];
end
