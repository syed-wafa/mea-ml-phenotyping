function plate = extract_plate(folder, div, s)
%EXTRACT_PLATE Read one plate and calculate all features.
%   plate.features       wells x features x recording days
%   plate.feature_names  name of each feature
%   plate.spikes         electrodes x wells x recording days, spike times (s)

n_days = numel(div);
mat_files = mea.list_files(folder, '.mat', n_days);
csv_files = mea.list_files(folder, '.csv', n_days);
spk_files = mea.list_files(folder, '.spk', n_days);

% Files are matched to days by alphabetical order, so show the matches
fprintf('\nCheck that the files on each line are from the same day:\n');
for d = 1:n_days
    [~, a, ax] = fileparts(mat_files{d});
    [~, b, bx] = fileparts(csv_files{d});
    [~, c, cx] = fileparts(spk_files{d});
    fprintf('  DIV %-3g  %s  |  %s  |  %s\n', div(d), [a ax], [b bx], [c cx]);
end

[metrics, metric_names]       = mea.read_neural_metrics(mat_files, s);
[network, network_names, rec] = mea.read_network_bursts(csv_files, s);
spikes                        = mea.read_spike_times(spk_files, rec, s);
[bursts, burst_names]         = mea.burst_features(spikes, s);
[timing, timing_names]        = mea.spike_time_features(spikes, rec, s);

plate.features = cat(2, metrics, bursts, network, timing);
plate.feature_names = [metric_names; burst_names; network_names; timing_names];
plate.spikes = spikes;
[~, names, ext] = cellfun(@fileparts, spk_files, 'UniformOutput', false);
plate.spike_files = strcat(names, ext);

end
