function [features, names] = read_neural_metrics(files, s)
%READ_NEURAL_METRICS Read Neural Metrics Tool .mat files (one per day).
%   Each file holds a struct called wellMetrics with one value per well.

n_wells = s.n_well_rows * s.n_well_cols;
for d = 1:numel(files)
    contents = load(files{d}, 'wellMetrics');
    if ~isfield(contents, 'wellMetrics')
        error('%s does not contain wellMetrics.', files{d});
    end
    values = cell2mat(struct2cell(contents.wellMetrics))';   % wells x features
    if size(values, 1) ~= n_wells
        error('%s has %d wells; expected %d.', files{d}, size(values, 1), n_wells);
    end
    if d == 1
        features = NaN(n_wells, size(values, 2), numel(files));
        names = row_names(contents.wellMetrics);
    elseif size(values, 2) ~= size(features, 2)
        error('%s has a different number of features from the first file.', files{d});
    end
    features(:, :, d) = values;
end

end

function names = row_names(metrics)
% One name per feature; numbered if a field holds more than one feature
names = {};
fields = fieldnames(metrics);
for f = 1:numel(fields)
    n = size(metrics.(fields{f}), 1);
    if n == 1
        names{end + 1, 1} = fields{f}; %#ok<AGROW>
    else
        for k = 1:n
            names{end + 1, 1} = sprintf('%s_%d', fields{f}, k); %#ok<AGROW>
        end
    end
end
end
