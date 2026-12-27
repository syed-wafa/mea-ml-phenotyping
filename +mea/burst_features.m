function [features, names] = burst_features(spikes, s)
%BURST_FEATURES Variability inside single-electrode bursts, for each well.
%   Bursts from all electrodes in a well are pooled.

names = {'isi_cv_within_bursts'; 'spike_count_fano_factor_within_bursts'};
[n_elecs, n_wells, n_days] = size(spikes);
features = NaN(n_wells, 2, n_days);

for d = 1:n_days
    for w = 1:n_wells
        intervals = [];
        counts = [];
        for e = 1:n_elecs
            times = spikes{e, w, d};
            if any(isnan(times)) || numel(times) < 2; continue; end
            bursts = mea.detect_bursts(times, s.burst_threshold);
            for b = 1:size(bursts, 1)
                intervals = [intervals; diff(times(bursts(b, 1):bursts(b, 2))')]; %#ok<AGROW>
                counts = [counts; bursts(b, 2) - bursts(b, 1) + 1]; %#ok<AGROW>
            end
        end
        if numel(intervals) > 1
            features(w, 1, d) = std(intervals) / mean(intervals);
        end
        if numel(counts) > 1
            features(w, 2, d) = var(counts) / mean(counts);
        end
    end
end

end
