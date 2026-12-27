function [fold_f1, best, importance] = train_day(X, is_disease, fold, settings, seed)
%TRAIN_DAY Find the best classifier settings for one day and score features.
%   fold_f1     F1-score (%) of the best settings on each held-out fold
%   best        the best settings (highest mean F1-score over the folds)
%   importance  feature importance, scaled so the top feature equals the mean F1-score

rng(seed);
n_folds = max(fold);
scores = NaN(size(settings, 1), n_folds);
for k = 1:n_folds
    train = fold ~= k;
    for i = 1:size(settings, 1)
        model = fit_trees(X(train, :), is_disease(train), settings(i, :));
        predicted = strcmp(predict(model, X(~train, :)), 'Disease');
        scores(i, k) = f1_score(is_disease(~train), predicted);
    end
end

[mean_f1, i] = max(mean(scores, 2));
fold_f1 = scores(i, :)';
best = settings(i, :)';

% Train on all wells with the best settings. predictorImportance adds up how
% much the splits on each feature reduce Gini impurity.
model = fit_trees(X, is_disease, settings(i, :));
importance = abs(predictorImportance(model))';
importance = importance / max(importance) * mean_f1;

end

function model = fit_trees(X, is_disease, setting)
names = {'Disease'; 'Control'};
tree = templateTree( ...
    'MaxNumSplits', setting(1), ...
    'MinLeafSize', setting(3), ...
    'Surrogate', setting(4), ...
    'NumPredictorsToSample', setting(5), ...
    'PredictorSelection', 'allsplits', ...
    'SplitCriterion', 'gdi', ...
    'MergeLeaves', 'on', ...
    'Prune', 'on', ...
    'PruneCriterion', 'impurity', ...
    'Reproducible', true);
model = fitcensemble(X, names(2 - is_disease), ...
    'Method', 'Bag', ...
    'NumLearningCycles', setting(2), ...
    'Learners', tree, ...
    'Prior', 'uniform', ...
    'ClassNames', names);
end

function f1 = f1_score(actual, predicted)
% F1-score in %, with disease as the positive class
true_positive = sum(actual & predicted);
f1 = 100 * 2 * true_positive / (sum(actual) + sum(predicted));
end
