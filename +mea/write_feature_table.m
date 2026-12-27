function write_feature_table(file, plates, plate_index, plate_map, s)
%WRITE_FEATURE_TABLE Save recorded feature values as a .csv.
%   One row per well per recording day. Values are not interpolated or scaled,
%   and blank cells are values that could not be calculated. The "included"
%   column is 0 for wells with too few active electrodes on the last day.

names = mea.well_names(s);
id = fopen(file, 'w');
if id < 0; error('Could not write %s. Is it open in Excel?', file); end
cleanup = onCleanup(@() fclose(id));

fprintf(id, 'line,plate,well,group,included,div');
fprintf(id, ',%s', plates{1}.feature_names{:});
fprintf(id, '\n');

groups = {'control', 'disease'};
for r = 1:numel(plate_map)
    row = plate_map(r);
    features = plates{plate_index(r)}.features;
    for g = 1:2
        wells = row.([groups{g} '_wells']);
        for w = wells
            included = features(w, s.active_elec_feature, end) >= s.min_active_elecs;
            for d = 1:numel(row.div)
                fprintf(id, '%s,%s,%s,%s,%d,%g', row.line, row.plate, names{w}, ...
                    groups{g}, included, row.div(d));
                values = strsplit(sprintf('%.10g\n', features(w, :, d)), char(10));
                values = strrep(values(1:end - 1), 'NaN', '');
                fprintf(id, ',%s', strjoin(values, ','));
                fprintf(id, '\n');
            end
        end
    end
end

end
