function ICIseqMs = generatePairBalancedICISequence(nIntervals, meanICI, rangeMs)
%GENERATEPAIRBALANCEDICISEQUENCE Generate pairs whose sum is 2*meanICI.
arguments
    nIntervals (1,1) double {mustBeInteger, mustBeNonnegative}
    meanICI (1,1) double {mustBePositive}
    rangeMs (1,2) double {mustBePositive}
end
if rangeMs(2) <= rangeMs(1)
    error('generatePairBalancedICISequence:InvalidRange', ...
        'rangeMs must be strictly increasing.');
end
if mod(nIntervals,2) ~= 0
    error('generatePairBalancedICISequence:OddLength', ...
        'nIntervals must be even so every interval belongs to a balanced pair.');
end
nPairs = nIntervals/2;
lo = max(rangeMs(1), 2*meanICI-rangeMs(2));
hi = min(rangeMs(2), 2*meanICI-rangeMs(1));
if hi < lo
    error('generatePairBalancedICISequence:InvalidMean', ...
        'The requested mean ICI is incompatible with rangeMs.');
end
x = lo + (hi-lo)*rand(nPairs,1);
ICIseqMs = reshape([x, 2*meanICI-x].', [], 1);
end
