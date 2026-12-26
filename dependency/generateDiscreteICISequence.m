function ICIseqMs = generateDiscreteICISequence(meanICI, ICIpoolMs, durationMs)
%GENERATEDISCRETEICISEQUENCE Discrete ICI sequence with exact total duration.
%
% The first N-1 intervals are constructed from complementary pairs whose
% sums equal 2*meanICI. The final interval is selected from ICIpoolMs so
% that the complete sequence sums exactly to durationMs.
arguments
    meanICI (1,1) double {mustBePositive, mustBeFinite}
    ICIpoolMs (1,:) double {mustBePositive, mustBeFinite}
    durationMs (1,1) double {mustBePositive, mustBeFinite}
end
pool = unique(ICIpoolMs(:).');
if ~ismembertol(meanICI,pool,1e-10)
    error('generateDiscreteICISequence:MeanNotInPool', ...
        'meanICI must be an element of ICIpoolMs.');
end
nIdeal = round(durationMs/meanICI);
candidateN = unique(max(2,nIdeal+(-20:20)));
validN = [];
for n = candidateN
    finalICI = durationMs-(n-1)*meanICI;
    if any(abs(pool-finalICI)<1e-9)
        validN(end+1) = n; %#ok<AGROW>
    end
end
if isempty(validN)
    error('generateDiscreteICISequence:NoExactSolution', ...
        'Could not form an exact-duration sequence from the supplied pool.');
end
[~,idx] = min(abs(validN-nIdeal));
nInterval = validN(idx);
finalICI = durationMs-(nInterval-1)*meanICI;
finalICI = pool(find(abs(pool-finalICI)<1e-9,1,'first'));
pairPool = pool( ...
    pool >= max(min(pool),2*meanICI-max(pool)) & ...
    pool <= min(max(pool),2*meanICI-min(pool)));
nBase = nInterval-1;
nPair = floor(nBase/2);
x = pairPool(randi(numel(pairPool),nPair,1));
base = reshape([x,2*meanICI-x].',[],1);
if mod(nBase,2)==1
    base(end+1,1) = meanICI;
end
ICIseqMs = [base;finalICI];
ICIseqMs = ICIseqMs(randperm(numel(ICIseqMs)));
assert(abs(sum(ICIseqMs)-durationMs)<1e-8);
assert(all(ismembertol(ICIseqMs,pool,1e-9)));
end
