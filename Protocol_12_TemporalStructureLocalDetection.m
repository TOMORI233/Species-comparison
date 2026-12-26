%% Protocol 12 - H2: Relationship Between Temporal Structure and Local Detection
clearvars; clc; close all;

codeRoot = fileparts(mfilename('fullpath'));
projectRoot = fileparts(codeRoot);
addpath(genpath(fullfile(codeRoot,'dependency')));

fs = 97656;
f1 = 2000;
f2Pool = [2000 2025 2050 2075 2100 2125];
ICIvalues = [5 25 125];
stimulusDurationMs = 12000;
f2IntervalMs = 2000;
f2OnsetTimesMs = f2IntervalMs:f2IntervalMs:(stimulusDurationMs-f2IntervalMs);
pulseDurationMs = 3;
riseFallMs = 0.5;
harmonics = [1 2 4 8 16];
nRepeatPerF2 = 5; % 6 F2 values x 5 repeats = 30 trials per ICI.
restMs = 0;
randomSeed = 2026;

stimuli = repmat(makeStimulusRecord("placeholder","placeholder",0),0,1);
for ici = ICIvalues
    nBurst = round(stimulusDurationMs/ici);
    iciSeq = repmat(ici,nBurst,1);
    f2ClickIndex = round(f2OnsetTimesMs/ici)+1;

    for f2 = f2Pool
        frequencySeq = repmat(f1,nBurst,1);
        frequencySeq(f2ClickIndex) = f2;
        [wave,actualICI] = makeToneBurstTrain( ...
            iciSeq,frequencySeq,fs, ...
            pulseLenMs=pulseDurationMs, ...
            rfTimeMs=riseFallMs, ...
            harmonics=harmonics);

        id = sprintf('H2_ICI%03d_F2%04d',ici,f2);
        meta = struct('ICI_ms',ici,'f1_Hz',f1,'f2_Hz',f2, ...
            'f2Pool_Hz',f2Pool,'f2OnsetTimes_ms',f2OnsetTimesMs, ...
            'pulseDurationMs',pulseDurationMs,'riseFallMs',riseFallMs, ...
            'harmonics',harmonics);
        stimuli(end+1) = makeStimulusRecord(string(id), ...
            sprintf('H2 ICI %d ms, F2 %d Hz',ici,f2), ...
            wave,timingSeqMs=actualICI,meta=meta); %#ok<AGROW>
    end
end

params = struct();
params.protocol = "Temporal Structure and Local Detection";
params.f1_Hz = f1;
params.f2Pool_Hz = f2Pool;
params.ICI_ms = ICIvalues;
params.stimulusDurationMs = stimulusDurationMs;
params.f2OnsetTimes_ms = f2OnsetTimesMs;
params.pulseDurationMs = pulseDurationMs;
params.riseFallMs = riseFallMs;
params.harmonics = harmonics;
params.nRepeatPerF2 = nRepeatPerF2;
params.totalRepeatsPerICI = numel(f2Pool)*nRepeatPerF2;
params.f2Selection = "Balanced randomization across the six F2 levels";
params.f2TimingNote = "F2 events are placed at 2, 4, 6, 8 and 10 s; the source does not specify a separate event at the 12-s offset.";
params.note = "The source says F2 is randomly selected from the six-frequency pool. This implementation balances the six levels (5 repeats each) within each ICI.";

outDir = fullfile(projectRoot,'Stimuli','P12_H2_TemporalStructureLocalDetection');
writeStimulusSet(stimuli,string(outDir),fs, ...
    nRepeat=nRepeatPerF2,restMs=restMs,randomSeed=randomSeed,params=params);
