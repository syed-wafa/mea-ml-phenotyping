function bursts = detect_bursts(times, threshold)
%DETECT_BURSTS Find bursts on one electrode with the Poisson surprise method.
%   bursts = mea.detect_bursts(times, threshold) returns one row per burst:
%   [index of first spike, index of last spike].
%
%   Surprise is -log10 of the probability that a Poisson process with the
%   electrode's mean rate would fire this many spikes in the same time.
%   A burst needs at least 4 spikes and a surprise >= threshold.

bursts = zeros(0, 2);
n = numel(times);
if n < 2; return; end

rate = n / (times(end) - times(1));
mean_interval = 1 / rate;
surprise = zeros(size(times));

k = 1;
while k <= n - 3
    starts_burst = times(k + 1) - times(k)     <= mean_interval / 2 && ...
                   times(k + 2) - times(k + 1) <= mean_interval / 2;
    if ~starts_burst
        k = k + 1;
        continue
    end

    % Extend forwards while intervals stay below the mean interval
    surprise(k + 2) = point_surprise(3, rate * (times(k + 2) - times(k)));
    next = k + 3;
    while next < n && times(next) - times(next - 1) <= mean_interval
        surprise(next) = point_surprise(next - k + 1, rate * (times(next) - times(k)));
        next = next + 1;
    end
    [~, i] = max(surprise(k + 2:next - 1));
    last = k + 1 + i;

    % Trim spikes from the start if that raises the surprise
    for j = k:last - 2
        surprise(j) = point_surprise(last - j + 1, rate * (times(last) - times(j)));
    end
    [~, i] = max(surprise(k:last - 1));
    first = k + i - 1;

    value = tail_surprise(last - first + 1, rate * (times(last) - times(first)));
    if value >= threshold && last - first >= 3
        bursts(end + 1, :) = [first, last]; %#ok<AGROW>
    end
    k = next;
end

end

function value = point_surprise(k, lambda)
% Probability of exactly k spikes
value = -log10(exp(-lambda) * (lambda^k) / factorial(k));
end

function value = tail_surprise(k, lambda)
% Probability of k or more spikes
p = 0;
for i = 0:k - 1
    p = p + exp(-lambda) * (lambda^i) / factorial(i);
end
value = -log10(1 - p);
end
