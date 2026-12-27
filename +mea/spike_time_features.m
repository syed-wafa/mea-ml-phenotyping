function [features, names] = spike_time_features(spikes, recording_times, s)
%SPIKE_TIME_FEATURES Mean inter-spike interval and mean STTC, for each well.
%   Mean ISI is the average of the electrode means. Mean STTC is the average
%   over all electrode pairs; pairs below the threshold count as 0.

names = {'mean_isi'; 'mean_sttc'};
[n_elecs, n_wells, n_days] = size(spikes);
features = NaN(n_wells, 2, n_days);

for d = 1:n_days
    for w = 1:n_wells
        times = spikes(:, w, d);
        silent = cellfun(@(t) any(isnan(t)), times);

        electrode_isi = NaN(n_elecs, 1);
        for e = find(~silent)'
            if numel(times{e}) > 1
                electrode_isi(e) = mean(diff(times{e}), 'omitnan');
            end
        end
        features(w, 1, d) = mean(electrode_isi, 'omitnan');

        pair_sttc = [];
        for i = 1:n_elecs - 1
            for j = i + 1:n_elecs
                if silent(i) || silent(j)
                    pair_sttc(end + 1) = 0; %#ok<AGROW>
                else
                    pair_sttc(end + 1) = thresholded_sttc(times{i}', times{j}', ...
                        recording_times(d, :)', s); %#ok<AGROW>
                end
            end
        end
        features(w, 2, d) = mean(pair_sttc, 'omitnan');
    end
end

end

function value = thresholded_sttc(a, b, recording, s)
% STTC of two electrodes, or 0 if it is not above the 95th percentile of
% values obtained after rotating the order of the second list of spike times
rotated = zeros(s.sttc_n_shifts, 1);
for k = 1:s.sttc_n_shifts
    rotated(k) = mea.sttc(numel(a), numel(b), s.sttc_window, recording, a, circshift(b, k));
end
value = mea.sttc(numel(a), numel(b), s.sttc_window, recording, a, b);
if ~(abs(value) > abs(prctile(rotated, 95)))
    value = 0;
end
end
