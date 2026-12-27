function filled = fill_days(values, div)
%FILL_DAYS Linear interpolation to one value per day, first to last DIV.
%   NaN and Inf are set to 0 before interpolating.

values(~isfinite(values)) = 0;
days = div(1):div(end);
[n_wells, n_features, ~] = size(values);
filled = NaN(n_wells, n_features, numel(days));
for f = 1:n_features
    for w = 1:n_wells
        filled(w, f, :) = interp1(div, reshape(values(w, f, :), 1, []), days, 'linear');
    end
end

end
