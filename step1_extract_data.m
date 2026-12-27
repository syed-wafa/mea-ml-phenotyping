%% Step 1: Extract MEA features
% Reads Axion MEA exports for every plate in a plate map, calculates the
% extra features, scales the data to controls, and saves the result.
% See README.md for how to prepare the input files.
%
% Edit the settings below, then press Run.

clear; clc;

%% Settings: files

data_folder    = 'data';                          % contains one sub-folder per plate
plate_map_file = fullfile('plate_maps', 'example.csv');
output_folder  = 'output';

%% Settings: plate and analysis

s.n_well_rows = 6;             % 48-well plate: 6 rows (A-F)
s.n_well_cols = 8;             % 48-well plate: 8 columns (1-8)
s.n_elec_rows = 4;             % 16 electrodes per well: 4 x 4
s.n_elec_cols = 4;

s.active_elec_feature = 7;     % row of "active electrodes" in the Neural Metrics export
s.min_active_elecs    = 8;     % wells below this on the last day are excluded
s.nb_first_row        = 25;    % first data row in the network burst list .csv files

s.burst_threshold     = 3;     % minimum Poisson surprise for a burst
s.sttc_window         = 0.05;  % spike time tiling coefficient window (seconds)
s.sttc_n_shifts       = 100;   % shifts used for the STTC threshold

n_workers = 0;                 % 0 = one plate at a time; >0 = parallel workers

%% Extract each plate once

addpath(fileparts(mfilename('fullpath')));
if exist('AxisFile', 'file') == 0
    error(['AxisFile was not found. Download AxionFileLoader and add it to ' ...
        'the MATLAB path (see README.md).']);
end

plate_map = mea.read_plate_map(plate_map_file, s);
[folders, first_row, plate_index] = unique({plate_map.folder});
n_plates = numel(folders);
plates = cell(n_plates, 1);

parfor (p = 1:n_plates, n_workers)
    fprintf('Extracting %s (%d of %d)\n', folders{p}, p, n_plates);
    plates{p} = mea.extract_plate(fullfile(data_folder, folders{p}), ...
        plate_map(first_row(p)).div, s);
end

%% Split plates into control/disease groups and scale to controls

data = struct();
for r = 1:numel(plate_map)
    row = plate_map(r);
    data.(row.line).(['p' row.plate]) = ...
        mea.process_group(plates{plate_index(r)}, row, s);
end
data.feature_names = plates{1}.feature_names;

%% Save

if ~exist(output_folder, 'dir'); mkdir(output_folder); end
save(fullfile(output_folder, 'extracted_data.mat'), '-struct', 'data', '-v7.3');
mea.write_feature_table(fullfile(output_folder, 'features_by_well.csv'), ...
    plates, plate_index, plate_map, s);
fprintf('Done. Results are in the folder: %s\n', output_folder);
