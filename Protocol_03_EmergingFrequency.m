%% Protocol 03 - Emerging (Frequency)
clearvars; clc; close all;

codeRoot = fileparts(mfilename('fullpath'));
projectRoot = fileparts(codeRoot);
addpath(genpath(fullfile(codeRoot,'dependency')));

fs = 97656;
baseFrequency = 2000;
frequencyRange = [1000 3000];
harmonics = [1 2 4 8 16];
ICI = 5;
pulseDurationMs = 3;
riseFallMs = 1;
insertN = [0 4 8 12 16 24 32 48 64 128 256 400];
baseDurationMs = 2000;
restMs = 3000;
nRepeat = 30;
randomSeed = 2026;

rng(randomSeed,'twister');
nBase = round(baseDurationMs/ICI);
baseFrequencySeq = repmat(baseFrequency,nBase,1);

freqRegIrregReg = baseFrequencySeq;
freqIrregRegIrreg = frequencyRange(1) + ...
    diff(frequencyRange)*rand(nBase,1);

for n = insertN
    randomInsert = frequencyRange(1) + diff(frequencyRange)*rand(n,1);
    randomReturn = frequencyRange(1) + diff(frequencyRange)*rand(nBase,1);
    freqRegIrregReg = [freqRegIrregReg;randomInsert;baseFrequencySeq]; %#ok<AGROW>
    freqIrregRegIrreg = [freqIrregRegIrreg; ...
        repmat(baseFrequency,n,1);randomReturn]; %#ok<AGROW>
end

iciSeq1 = repmat(ICI,numel(freqRegIrregReg),1);
iciSeq2 = repmat(ICI,numel(freqIrregRegIrreg),1);

[wave1,actualICI1] = makeToneBurstTrain(iciSeq1,freqRegIrregReg,fs, ...
    pulseLenMs=pulseDurationMs,rfTimeMs=riseFallMs,harmonics=harmonics);
[wave2,actualICI2] = makeToneBurstTrain(iciSeq2,freqIrregRegIrreg,fs, ...
    pulseLenMs=pulseDurationMs,rfTimeMs=riseFallMs,harmonics=harmonics);

stimuli = [ ...
    makeStimulusRecord("TBf_TBirreg_TBf", ...
        "2000-Hz regular tone bursts with random-frequency inserts",wave1, ...
        timingSeqMs=actualICI1), ...
    makeStimulusRecord("TBirreg_TBf_TBirreg", ...
        "Random-frequency tone-burst carrier with 2000-Hz inserts",wave2, ...
        timingSeqMs=actualICI2)];

params = struct();
params.protocol = "Emerging - Frequency";
params.baseFrequencyHz = baseFrequency;
params.randomFrequencyRangeHz = frequencyRange;
params.harmonics = harmonics;
params.ICI_ms = ICI;
params.pulseDurationMs = pulseDurationMs;
params.riseFallMs = riseFallMs;
params.insertN = insertN;
params.baseDurationMs = baseDurationMs;
params.restMs = restMs;
params.sourceReportedDuration_s = 22.5732;
params.note = "Actual WAV duration is derived from the explicit frequency sequence; the source-reported duration estimate is retained for comparison.";
params.randomSeed = randomSeed;

outDir = fullfile(projectRoot,'Stimuli','P03_EmergingFrequency');
writeStimulusSet(stimuli,string(outDir),fs, ...
    nRepeat=nRepeat,restMs=restMs,randomSeed=randomSeed,params=params);
