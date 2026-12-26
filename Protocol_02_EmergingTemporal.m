%% Protocol 02 - Emerging (Temporal)
clearvars; clc; close all;

codeRoot = fileparts(mfilename('fullpath'));
projectRoot = fileparts(codeRoot);
addpath(genpath(fullfile(codeRoot,'dependency')));

fs = 97656;
meanICI = 3;
insertN = [0 4 8 12 16 24 32 48 64 128 256 500];
baseDurationMs = 2000;
restMs = 5000;
nRepeat = 30;
randomSeed = 2026;

nBase = 2*floor(baseDurationMs/(2*meanICI));
baseRegular = repmat(meanICI,nBase,1);
baseIrregular = generatePairBalancedICISequence(nBase,meanICI,[1.5 4.5]);

% Regular carrier -> irregular insert blocks -> regular carrier.
seqRegIrregReg = baseRegular;
for n = insertN
    insertSeq = generatePairBalancedICISequence(n,meanICI,[1.5 4.5]);
    seqRegIrregReg = [seqRegIrregReg;insertSeq;baseRegular]; %#ok<AGROW>
end

% Irregular carrier -> regular insert blocks -> irregular carrier.
seqIrregRegIrreg = baseIrregular;
for n = insertN
    nextIrregular = generatePairBalancedICISequence(nBase,meanICI,[1.5 4.5]);
    seqIrregRegIrreg = [seqIrregRegIrreg; ...
        repmat(meanICI,n,1);nextIrregular]; %#ok<AGROW>
end

[wave1,actual1] = makeClickTrain(seqRegIrregReg,fs);
[wave2,actual2] = makeClickTrain(seqIrregRegIrreg,fs);

stimuli = [ ...
    makeStimulusRecord("Reg_Irreg_Reg", ...
        "Regular carrier with pair-balanced irregular inserts",wave1,iciSeqMs=actual1), ...
    makeStimulusRecord("Irreg_Reg_Irreg", ...
        "Pair-balanced irregular carrier with regular inserts",wave2,iciSeqMs=actual2)];

params = struct();
params.protocol = "Emerging - Temporal";
params.meanICI_ms = meanICI;
params.insertN = insertN;
params.irregularRange_ms = [1.5 4.5];
params.pairSum_ms = 2*meanICI;
params.baseDurationMs = baseDurationMs;
params.restMs = restMs;
params.sourceReportedDuration_s = 21.0913;
params.note = [ ...
    "Each adjacent pair in the irregular sections sums to 6 ms. Actual WAV ", ...
    "duration is derived from the explicit sequence; the source's reported ", ...
    "duration estimate does not reconcile with all listed insert counts and ", ...
    "the 2-s segment specification."];

outDir = fullfile(projectRoot,'Stimuli','P02_EmergingTemporal');
writeStimulusSet(stimuli,string(outDir),fs, ...
    nRepeat=nRepeat,restMs=restMs,randomSeed=randomSeed,params=params);
