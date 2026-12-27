%% Step 2: Functional profiles and statistics
% Averages the scaled differences of each line and tests each feature.
% Run step 1 first.
% Then run step2_plot_heatmap.R to draw the heatmap.
%
% Edit the settings below, then press Run.

clear; clc;

%% Settings

data_file     = fullfile('output', 'extracted_data.mat');
sample_sheet  = fullfile('sample_sheets', 'example.csv');   % lines and plates to use
feature_list  = fullfile('feature_lists', 'kcnq2_44_features.csv');   % features to use
output_folder = fullfile('output', 'profiles');

wells_per_group = [];     % [] = all wells; a number = draw that many at random
random_seed     = 1;      % makes the random draw repeatable
alpha           = 0.05;   % significance level before correction

%% Load

addpath(fileparts(mfilename('fullpath')));
g = mea.load_groups(data_file, sample_sheet, feature_list, wells_per_group, random_seed);
n_features = numel(g.features);
n_lines = numel(g.line_labels);

%% Average each line, then all lines together

names = [g.line_labels, {'Pooled'}];
profiles = NaN(n_features, numel(g.days), n_lines + 1);
for k = 1:n_lines + 1
    wells = (g.disease_line == k) | (k > n_lines);
    profiles(:, :, k) = reshape(mean(g.disease(wells, :, :), 1), n_features, []);
end

%% Test each feature, using recorded days only (no interpolated values)

recorded = ismember(g.days, g.recorded_days);
stats = cell(1, n_lines + 1);
for k = 1:n_lines + 1
    fprintf('Testing %s\n', names{k});
    stats{k} = mea.test_features( ...
        g.control((g.control_line == k) | (k > n_lines), :, recorded), ...
        g.disease((g.disease_line == k) | (k > n_lines), :, recorded), ...
        g.recorded_days, alpha);
end

%% Save

if ~exist(output_folder, 'dir'); mkdir(output_folder); end

rows = cell(0, 4);
for k = 1:n_lines + 1
    for f = 1:n_features
        for d = 1:numel(g.days)
            rows(end + 1, :) = {names{k}, g.feature_labels{f}, g.days(d), profiles(f, d, k)}; %#ok<SAGROW>
        end
    end
end
writecell([{'line', 'feature', 'day', 'scaled_difference'}; rows], ...
    fullfile(output_folder, 'profiles.csv'));

rows = cell(0, 9);
for k = 1:n_lines + 1
    for f = 1:n_features
        s = stats{k};
        rows(end + 1, :) = {names{k}, g.feature_labels{f}, s.p_group(f), s.q_group(f), ...
            s.p_interaction(f), s.q_interaction(f), s.p_sphericity(f), ...
            s.p_interaction_uncorrected(f), double(s.significant(f))}; %#ok<SAGROW>
    end
end
writecell([{'line', 'feature', 'p_group', 'q_group', 'p_interaction', 'q_interaction', ...
    'p_sphericity', 'p_interaction_uncorrected', 'significant'}; rows], ...
    fullfile(output_folder, 'statistics.csv'));
fprintf('Done. Results are in the folder: %s\n', output_folder);
