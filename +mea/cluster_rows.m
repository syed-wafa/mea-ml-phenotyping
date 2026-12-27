function order = cluster_rows(values, labels)
%CLUSTER_ROWS Order rows by hierarchical clustering.
%   Euclidean distance, complete linkage, optimal leaf order.
%   Returns a row vector of row numbers, top to bottom.

if size(values, 1) < 3
    order = 1:numel(labels);
    return
end
tree = linkage(values, 'complete');
order = optimalleaforder(tree, pdist(values, 'euclidean'));
order = order(:)';

end
