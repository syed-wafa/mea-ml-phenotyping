function names = well_names(s)
%WELL_NAMES Names of all wells, counting along rows (A1, A2, ... F8).

names = cell(s.n_well_rows * s.n_well_cols, 1);
for row = 1:s.n_well_rows
    for col = 1:s.n_well_cols
        names{(row - 1) * s.n_well_cols + col} = sprintf('%s%d', char('A' + row - 1), col);
    end
end

end
