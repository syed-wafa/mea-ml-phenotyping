function [features, names, recording_times] = read_network_bursts(files, s)
%READ_NETWORK_BURSTS Read network burst list .csv files (one per day).
%   Wells with fewer than 2 network bursts are left as NaN.
%   recording_times is days x 2: start and end of each recording (s).
%
%   Expected layout of each file:
%     row 3, column 2     recording start (s)
%     row 4, column 2     recording end (s)
%     row s.nb_first_row  first network burst, with columns:
%       1 well, 2 start time, 3 duration, 4 number of spikes,
%       5 number of electrodes

n_wells = s.n_well_rows * s.n_well_cols;
names = {'mean_inter_network_burst_interval'; ...
    'spike_frequency_per_network_burst'; ...
    'weighted_spike_frequency_per_network_burst'};
features = NaN(n_wells, 3, numel(files));
recording_times = NaN(numel(files), 2);

for d = 1:numel(files)
    sheet = readcell(files{d});
    recording_times(d, :) = [sheet{3, 2}, sheet{4, 2}];

    list = sheet(s.nb_first_row:end, 1:5);
    [found, first] = unique(list(:, 1), 'stable');
    if numel(found) ~= n_wells
        error(['%s: found %d wells from row %d down; expected %d. ' ...
            'Check s.nb_first_row.'], files{d}, numel(found), s.nb_first_row, n_wells);
    end
    last = [first(2:end) - 1; size(list, 1)];

    for w = 1:n_wells
        rows = first(w):last(w);
        if numel(rows) < 2; continue; end
        start_time  = cell2mat(list(rows, 2));
        duration    = cell2mat(list(rows, 3));
        n_spikes    = cell2mat(list(rows, 4));
        n_electrodes = cell2mat(list(rows, 5));

        frequency = n_spikes ./ duration;
        features(w, 1, d) = mean(diff(start_time), 'omitnan');
        features(w, 2, d) = mean(frequency, 'omitnan');
        features(w, 3, d) = mean(frequency ./ n_electrodes, 'omitnan');
    end
end

end
