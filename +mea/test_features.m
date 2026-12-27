function s = test_features(control, disease, days, alpha)
%TEST_FEATURES Repeated measures ANOVA for each feature.
%   control and disease are wells x features x recorded days.
%
%   Tests the effect of group and the group x time interaction. If Mauchly's
%   test shows that sphericity is violated (p <= 0.05), the interaction uses
%   the Greenhouse-Geisser corrected p-value.
%
%   A feature is significant if either effect passes both a Bonferroni
%   threshold, alpha / (2 x number of features), and a Benjamini-Hochberg
%   q-value <= alpha.

n_features = size(control, 2);
s.p_group = NaN(n_features, 1);
s.p_interaction = NaN(n_features, 1);
s.p_interaction_uncorrected = NaN(n_features, 1);
s.p_sphericity = NaN(n_features, 1);

group = [repmat({'Control'}, size(control, 1), 1); repmat({'Disease'}, size(disease, 1), 1)];
day_names = arrayfun(@(d) sprintf('day%d', d), days, 'UniformOutput', false);
formula = sprintf('%s-%s ~ group', day_names{1}, day_names{end});

for f = 1:n_features
    values = [reshape(control(:, f, :), [], numel(days)); ...
        reshape(disease(:, f, :), [], numel(days))];
    t = array2table(values, 'VariableNames', day_names);
    t.group = group;

    model = fitrm(t, formula, 'WithinDesign', days(:));
    between = anova(model);
    within = ranova(model);
    sphericity = mauchly(model);

    s.p_group(f) = between.pValue(2);
    s.p_sphericity(f) = sphericity.pValue(1);
    s.p_interaction_uncorrected(f) = within.pValue(2);
    if s.p_sphericity(f) > 0.05
        s.p_interaction(f) = within.pValue(2);
    else
        s.p_interaction(f) = within.pValueGG(2);
    end
end

q = benjamini_hochberg([s.p_group; s.p_interaction]);
s.q_group = q(1:n_features);
s.q_interaction = q(n_features + 1:end);
limit = alpha / (2 * n_features);
s.significant = (s.p_group <= limit & s.q_group <= alpha) | ...
    (s.p_interaction <= limit & s.q_interaction <= alpha);

end

function q = benjamini_hochberg(p)
[sorted, order] = sort(p);
n = sum(~isnan(p));
q = NaN(size(p));
lowest = 1;
for k = n:-1:1
    lowest = min(lowest, sorted(k) * n / k);
    q(order(k)) = lowest;
end
end
