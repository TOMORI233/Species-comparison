%% Protocol 11 - Temporal and Frequency Domains (Tuning)
clearvars; clc; close all;

codeRoot = fileparts(mfilename('fullpath'));
projectRoot = fileparts(codeRoot);
addpath(genpath(fullfile(codeRoot,'dependency')));

fs = 97656;
frequenciesHz = [2000 2010 2020 2040 2100 2600 2800];
harmonics = 2.^(0:4);
toneBurstDurationMs = 3;
riseFallMs = 1;
onsetIntervalMs = 4;
stimulusDurationMs = 200;
restMs = 300;
nRepeat = 30;
randomSeed = 2026;

nBurst = round(stimulusDurationMs/onsetIntervalMs);
iciSeq = repmat(onsetIntervalMs,nBurst,1);
stimuli = repmat(makeStimulusRecord("placeholder","placeholder",0),0,1);

for frequency = frequenciesHz
    fSeq = repmat(frequency,nBurst,1);
    [wave,actualICI] = makeToneBurstTrain(iciSeq,fSeq,fs, ...
        pulseLenMs=toneBurstDurationMs,rfTimeMs=riseFallMs, ...
        harmonics=harmonics);
    id = sprintf('TB_F%04d',frequency);
    meta = struct('stimulusType',"ToneBurstTrain",'frequencyHz',frequency, ...
        'harmonics',harmonics,'toneBurstDurationMs',toneBurstDurationMs, ...
        'riseFallMs',riseFallMs,'onsetIntervalMs',onsetIntervalMs);
    stimuli(end+1) = makeStimulusRecord(string(id), ...
        sprintf('Tone-burst train, f0=%d Hz',frequency),wave, ...
        timingSeqMs=actualICI,meta=meta); %#ok<AGROW>

    [waveCT,actualDurations] = makeComplexTone(frequency,stimulusDurationMs,fs, ...
        harmonics=harmonics,rfTimeMs=riseFallMs);
    idCT = sprintf('CT_F%04d',frequency);
    metaCT = struct('stimulusType',"ContinuousComplexTone",'frequencyHz',frequency, ...
        'harmonics',harmonics,'durationMs',actualDurations);
    stimuli(end+1) = makeStimulusRecord(string(idCT), ...
        sprintf('Continuous complex tone, f0=%d Hz',frequency), ...
        waveCT,meta=metaCT); %#ok<AGROW>
end

params = struct();
params.protocol = "Temporal and Frequency Domains - Tuning";
params.frequenciesHz = frequenciesHz;
params.harmonics = harmonics;
params.toneBurstDurationMs = toneBurstDurationMs;
params.riseFallMs = riseFallMs;
params.onsetIntervalMs = onsetIntervalMs;
params.stimulusDurationMs = stimulusDurationMs;
params.restMs = restMs;

outDir = fullfile(projectRoot,'Stimuli','P11_TemporalFrequencyTuning');
writeStimulusSet(stimuli,string(outDir),fs, ...
    nRepeat=nRepeat,restMs=restMs,randomSeed=randomSeed,params=params);
