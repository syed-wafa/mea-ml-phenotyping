function out = process_group(plate, row, s)
%PROCESS_GROUP Compare the control and disease wells of one line on one plate.
%   1. Fill in the days between recordings (missing values become 0).
%   2. Exclude wells with too few active electrodes on the last day.
%   3. Scale: (value - c) / c, where c is the control mean on the last day.
%   4. Subtract the control mean on each day.
%   All feature arrays are wells x features x days (first to last DIV).

[control, out.control_well_labels] = prepare(plate, row.control_wells, row.div, s);
[disease, out.disease_well_labels] = prepare(plate, row.disease_wells, row.div, s);
if isempty(control)
    error('Line %s, plate %s: no control wells passed the active electrode limit.', ...
        row.line, row.plate);
end

reference = mean(control(:, :, end), 1);
if any(reference == 0)
    warning('mea:zeroReference', ...
        'Line %s, plate %s: %d features are 0 in controls on the last day and cannot be scaled.', ...
        row.line, row.plate, sum(reference == 0));
end

out.days = row.div(1):row.div(end);
out.recorded_days = row.div;
out.control_raw = control;
out.disease_raw = disease;
out.control_scaled = bsxfun(@rdivide, bsxfun(@minus, control, reference), reference);
out.disease_scaled = bsxfun(@rdivide, bsxfun(@minus, disease, reference), reference);

daily_mean = mean(out.control_scaled, 1);
out.control_norm_diff = bsxfun(@minus, out.control_scaled, daily_mean);
out.disease_norm_diff = bsxfun(@minus, out.disease_scaled, daily_mean);

n_control = size(control, 1);
n_disease = size(disease, 1);
out.control_genotype = repmat(row.genotype_id, n_control, 1);
out.disease_genotype = repmat(row.genotype_id, n_disease, 1);
out.control_diffid = repmat(str2double(row.plate), n_control, 1);
out.disease_diffid = repmat(str2double(row.plate), n_disease, 1);
out.control_nae = control(:, s.active_elec_feature, :);   % active electrodes
out.disease_nae = disease(:, s.active_elec_feature, :);

out.spk.df = plate.spikes;
out.spk.filenames = plate.spike_files;

end

function [values, labels] = prepare(plate, wells, div, s)
values = mea.fill_days(plate.features(wells, :, :), div);
labels = mea.well_names(s);
labels = labels(wells);
keep = values(:, s.active_elec_feature, end) >= s.min_active_elecs;
values = values(keep, :, :);
labels = labels(keep);
end
