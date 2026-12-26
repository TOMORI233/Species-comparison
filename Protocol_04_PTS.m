%% Protocol 04 - Preferred Temporal Structure (PTS)
clearvars; clc; close all;

codeRoot = fileparts(mfilename('fullpath'));
projectRoot = fileparts(codeRoot);
addpath(genpath(fullfile(codeRoot,'dependency')));

fs = 97656;
ICIpool = 2:20;
maxPatternLen = 3;
nRandomHead = 60;
nRandomTail = 60;
nCandidate = 1000;
randomSeed = 2026;
nRepeat = 10;
restMs = 3000;

rng(randomSeed,'twister');
coreSeedS1 = randi(intmax('uint32'));
S1Core = mu.shortest_k_subseq( ...
    ICIpool,maxPatternLen, ...
    randomizeEdges=true,randomizeStartNode=true, ...
    rngSeed=coreSeedS1,restoreRng=true,verify=true);

S1Head = ICIpool(randi(numel(ICIpool),1,nRandomHead));
S1Tail = ICIpool(randi(numel(ICIpool),1,nRandomTail));
S1 = [S1Head,S1Core,S1Tail];

bestDifference = -inf;
S2 = [];
bestCandidateIndex = NaN;
bestDifferenceDetail = struct();

for candidateIndex = 1:nCandidate
    coreSeedS2 = randi(intmax('uint32'));
    candidateCore = mu.shortest_k_subseq( ...
        ICIpool,maxPatternLen, ...
        randomizeEdges=true,randomizeStartNode=true, ...
        rngSeed=coreSeedS2,restoreRng=true,verify=false);
    candidateHead = ICIpool(randi(numel(ICIpool),1,nRandomHead));
    candidateTail = ICIpool(randi(numel(ICIpool),1,nRandomTail));
    candidateS2 = [candidateHead,candidateCore,candidateTail];

    [candidateDifference,candidateDetail] = calcSequenceDifference( ...
        S1,candidateS2,maxPatternLen=maxPatternLen);
    if candidateDifference>bestDifference
        bestDifference = candidateDifference;
        bestDifferenceDetail = candidateDetail;
        S2 = candidateS2;
        bestCandidateIndex = candidateIndex;
    end
end

S3 = fliplr(S1);
S4 = fliplr(S2);
sequences = struct('S1',S1,'S2',S2,'S3',S3,'S4',S4);

expectedCoreLength = numel(ICIpool)^maxPatternLen+maxPatternLen-1;
expectedTotalLength = nRandomHead+expectedCoreLength+nRandomTail;
assert(numel(S1)==expectedTotalLength && numel(S2)==expectedTotalLength);
assert(isequal(S3,fliplr(S1)) && isequal(S4,fliplr(S2)));

stimuli = repmat(makeStimulusRecord("placeholder","placeholder",0),0,1);
names = ["S1","S2","S3","S4"];
seqCell = {S1,S2,S3,S4};
for iStim = 1:4
    [wave,actualICI] = makeClickTrain(seqCell{iStim}(:),fs);
    meta = struct('sequenceName',names(iStim), ...
        'maxPatternLen',maxPatternLen, ...
        'nRandomHead',nRandomHead,'nRandomTail',nRandomTail);
    stimuli(end+1) = makeStimulusRecord(names(iStim), ...
        "PTS sequence "+names(iStim),wave,iciSeqMs=actualICI,meta=meta); %#ok<AGROW>
end

params = struct();
params.protocol = "Preferred Temporal Structure";
params.ICIpool_ms = ICIpool;
params.maxPatternLen = maxPatternLen;
params.nRandomHead = nRandomHead;
params.nRandomTail = nRandomTail;
params.nCandidateS2 = nCandidate;
params.bestCandidateIndex = bestCandidateIndex;
params.bestS1S2Difference = bestDifference;
params.bestDifferenceDetail = bestDifferenceDetail;
params.sequences = sequences;
params.repeatNumber = nRepeat;
params.restMs = restMs;
params.randomSeed = randomSeed;

outDir = fullfile(projectRoot,'Stimuli','P04_PreferredTemporalStructure_PTS');
writeStimulusSet(stimuli,string(outDir),fs, ...
    nRepeat=nRepeat,restMs=restMs,randomSeed=randomSeed,params=params);

fprintf('PTS alphabet size: %d; order: %d; De Bruijn core length: %d; total ICI count: %d\n', ...
    numel(ICIpool),maxPatternLen,expectedCoreLength,expectedTotalLength);
fprintf('Best S2 candidate: %d/%d; S1-S2 distance = %.6f\n', ...
    bestCandidateIndex,nCandidate,bestDifference);
