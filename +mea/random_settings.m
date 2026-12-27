function settings = random_settings(n_settings, n_wells, n_folds, n_features, algorithm, seed)
%RANDOM_SETTINGS Random hyperparameter settings to try, one per row.
%   Columns: maximum splits, number of trees, minimum leaf size,
%   surrogate splits, features sampled at each split.

n_train = round(n_wells * (n_folds - 1) / n_folds);
switch algorithm
    case 'random_forest'; fewest_features = 1;
    case 'bagged_trees';  fewest_features = n_features;
    otherwise; error('algorithm must be ''bagged_trees'' or ''random_forest''.');
end

rng(seed);
settings = [ ...
    log_range(1, max(2, n_train - 1), n_settings), ...
    round(linspace(50, 150, n_settings))', ...
    log_range(1, max(2, floor(n_train / 2)), n_settings), ...
    log_range(3, 6, n_settings), ...
    log_range(fewest_features, n_features, n_settings)];
for c = 1:size(settings, 2)
    settings(:, c) = settings(randperm(n_settings), c);
end

end

function values = log_range(low, high, n)
values = round(logspace(log10(low), log10(high), n))';
end
