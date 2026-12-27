function spikes = read_spike_times(files, recording_times, s)
%READ_SPIKE_TIMES Read spike times from Axion .spk files (one per day).
%   Returns electrodes x wells x days; each cell is a row of times in seconds,
%   or NaN if the electrode had no spikes. Needs AxionFileLoader (AxisFile).

n_wells = s.n_well_rows * s.n_well_cols;
n_elecs = s.n_elec_rows * s.n_elec_cols;
spikes = num2cell(NaN(n_elecs, n_wells, numel(files)));

for d = 1:numel(files)
    file = AxisFile(files{d});
    found = file.SpikeData.LoadData(recording_times(d, :));
    found = [found{:, :, :, :}];

    % Work out which well and electrode each spike came from
    n = numel(found);
    well = zeros(n, 1);
    elec = zeros(n, 1);
    for k = 1:n
        channel = found(k).Channel;
        well(k) = (double(channel.WellRow) - 1) * s.n_well_cols + double(channel.WellColumn);
        elec(k) = (double(channel.ElectrodeColumn) - 1) * s.n_elec_rows + double(channel.ElectrodeRow);
    end

    for w = 1:n_wells
        for e = 1:n_elecs
            match = find(well == w & elec == e);
            if isempty(match); continue; end
            times = horzcat(found(match).GetTimeVector);
            spikes{e, w, d} = times(1, :);   % first sample of each waveform
        end
    end
end

end
