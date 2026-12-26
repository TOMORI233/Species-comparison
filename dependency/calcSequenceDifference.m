function [distance, detail] = calcSequenceDifference(S1, S2, opts)
% calcSequenceDifference Quantify temporal-structure differences.
% Adapted from TOMORI233/PTS/dependency/calcSequenceDifference.m.
arguments
    S1 (1,:) double {mustBeFinite, mustBeReal}
    S2 (1,:) double {mustBeFinite, mustBeReal}
    opts.maxPatternLen (1,1) double ...
        {mustBeInteger, mustBePositive} = 4
end
if numel(S1) ~= numel(S2)
    error("S1 and S2 must have the same length.");
end
if numel(S1) < 2
    error("Sequences must contain at least two elements.");
end

valueSet = unique([S1,S2]);
valueRange = max(valueSet)-min(valueSet);
if valueRange == 0
    distance = 0;
    detail = struct('positionDifference',0,'transitionDifference',0, ...
        'patternDifference',0,'positionMismatchRate',0);
    return;
end

positionDifference = mean(abs(S1-S2))/valueRange;
transitionDifference = mean(abs(diff(S1)-diff(S2)))/(2*valueRange);

maxPatternLen = min(opts.maxPatternLen,numel(S1));
patternDifferenceByLength = zeros(1,maxPatternLen);
for patternLength = 1:maxPatternLen
    patternDifferenceByLength(patternLength) = ...
        localPatternDifference(S1,S2,valueSet,patternLength);
end
weights = 1:maxPatternLen;
patternDifference = sum(weights.*patternDifferenceByLength)/sum(weights);

distance = 0.45*positionDifference + ...
    0.25*transitionDifference + 0.30*patternDifference;

detail = struct();
detail.positionDifference = positionDifference;
detail.transitionDifference = transitionDifference;
detail.patternDifference = patternDifference;
detail.patternDifferenceByLength = patternDifferenceByLength;
detail.positionMismatchRate = mean(S1~=S2);
end

function distance = localPatternDifference(S1,S2,valueSet,patternLength)
[~,code1] = ismember(S1,valueSet);
[~,code2] = ismember(S2,valueSet);
nValue = numel(valueSet);
nPattern = nValue^patternLength;
patternCode1 = encodePatterns(code1,nValue,patternLength);
patternCode2 = encodePatterns(code2,nValue,patternLength);
count1 = accumarray(patternCode1(:),1,[nPattern,1],@sum,0);
count2 = accumarray(patternCode2(:),1,[nPattern,1],@sum,0);
probability1 = count1/sum(count1);
probability2 = count2/sum(count2);
distance = 0.5*sum(abs(probability1-probability2));
end

function patternCode = encodePatterns(sequenceCode,nValue,patternLength)
nOccurrence = numel(sequenceCode)-patternLength+1;
patternCode = ones(nOccurrence,1);
for offset = 1:patternLength
    digit = sequenceCode(offset:offset+nOccurrence-1)-1;
    patternCode = patternCode + digit(:)*nValue^(offset-1);
end
end
