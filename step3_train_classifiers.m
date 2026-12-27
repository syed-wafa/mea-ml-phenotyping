%% Step 3: Supervised machine learning
% Trains one classifier per day to tell disease wells from control wells,
% and scores how much each feature contributes. Run step 1 first.
% Then run step3_plot_classifiers.R to draw the results.
%
% Edit the settings below, then press Run.

clear; clc;

%% Settings

data_file     = fullfile('output', 'extracted_data.mat');
sample_sheet  = fullfile('sample_sheets', 'example.csv');   % lines and plates to use
feature_list  = fullfile('feature_lists', 'kcnq2_44_features.csv');   % features to use
output_folder = fullfile('output', 'classifiers');

algorithm       = 'bagged_trees';   % 'bagged_trees' or 'random_forest'
hold_out        = 'line';           % 'line'  = validate on a line not used in training
                                    % 'batch' = validate on a batch not used in training
wells_per_group = 6;                % wells per group per plate ([] = all wells)
n_settings      = 1000;             % random hyperparameter settings to try (10 for a quick test)
random_seed     = 1;                % makes the run repeatable
n_workers       = 0;                % 0 = one day at a time; >0 = parallel workers

%% Load and arrange the wells

addpath(fileparts(mfilename('fullpath')));
g = mea.load_groups(data_file, sample_sheet, feature_list, wells_per_group, random_seed);

X = cat(1, g.control, g.disease);   % wells x features x days
is_disease = [false(size(g.control, 1), 1); true(size(g.disease, 1), 1)];
if strcmp(hold_out, 'line')
    fold = [g.control_line; g.disease_line];
elseif strcmp(hold_out, 'batch')
    fold = [g.control_batch; g.disease_batch];
else
    error('hold_out must be ''line'' or ''batch''.');
end
n_folds = max(fold);
if n_folds < 2
    error('Only one %s in the sample sheet, so there is nothing to hold out.', hold_out);
end

%% Train and validate one classifier per day

n_days = numel(g.days);
n_features = numel(g.features);
settings = mea.random_settings(n_settings, numel(fold), n_folds, n_features, ...
    algorithm, random_seed);
fold_f1 = NaN(n_folds, n_days);
best = NaN(size(settings, 2), n_days);
importance = NaN(n_features, n_days);
days = g.days;

parfor (d = 1:n_days, n_workers)
    fprintf('Day %d\n', days(d));
    [fold_f1(:, d), best(:, d), importance(:, d)] = ...
        mea.train_day(X(:, :, d), is_disease, fold, settings, random_seed + d);
end

%% Save

if ~exist(output_folder, 'dir'); mkdir(output_folder); end
f1 = mean(fold_f1, 1);
f1_sem = std(fold_f1, 0, 1) / sqrt(n_folds);

header = [{'day', 'f1', 'f1_sem'}, ...
    arrayfun(@(k) sprintf('f1_fold_%d', k), 1:n_folds, 'UniformOutput', false), ...
    {'max_splits', 'n_trees', 'min_leaf_size', 'n_surrogates', 'n_features_sampled'}];
writecell([header; num2cell([days', f1', f1_sem', fold_f1', best'])], ...
    fullfile(output_folder, 'performance.csv'));

order = mea.cluster_rows(importance, g.feature_labels);
rows = cell(0, 4);
for i = 1:n_features
    for d = 1:n_days
        rows(end + 1, :) = {g.feature_labels{order(i)}, i, days(d), importance(order(i), d)}; %#ok<SAGROW>
    end
end
writecell([{'feature', 'order', 'day', 'importance'}; rows], ...
    fullfile(output_folder, 'importance_by_day.csv'));

[average, ranked] = sort(mean(importance, 2), 'descend');
writecell([{'rank', 'feature', 'mean_importance'}; ...
    num2cell((1:n_features)'), g.feature_labels(ranked), num2cell(average)], ...
    fullfile(output_folder, 'importance_ranking.csv'));
fprintf('Done. Results are in the folder: %s\n', output_folder);
