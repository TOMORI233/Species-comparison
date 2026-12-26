%% Protocol 01 - Local vs Global (Temporal + Frequency)
clearvars; clc; close all;

codeRoot = fileparts(mfilename('fullpath'));
projectRoot = fileparts(codeRoot);
addpath(genpath(fullfile(codeRoot,'dependency')));

fs = 97656;
insertN = [0 1 2 4 8 12 16 24 32 500];
baseDurationMs = 2000;
restMs = 4000;
nRepeat = 30;
randomSeed = 2026;

%% 1.1 Temporal click-train module
ICI1 = 3;
ICI2 = 3.75;
baseSeq1 = repmat(ICI1,round(baseDurationMs/ICI1),1);
baseSeq2 = repmat(ICI2,round(baseDurationMs/ICI2),1);

seq12 = baseSeq1;
for n = insertN
    seq12 = [seq12;repmat(ICI2,n,1);baseSeq1]; %#ok<AGROW>
end
seq21 = baseSeq2;
for n = insertN
    seq21 = [seq21;repmat(ICI1,n,1);baseSeq2]; %#ok<AGROW>
end

[wave12,actual12] = makeClickTrain(seq12,fs);
[wave21,actual21] = makeClickTrain(seq21,fs);
temporalStimuli = [ ...
    makeStimulusRecord("Reg3_3p75n_3", ...
        "Reg ICI 3 ms with inserted 3.75-ms intervals",wave12,iciSeqMs=actual12), ...
    makeStimulusRecord("Reg3p75_3n_3p75", ...
        "Reg ICI 3.75 ms with inserted 3-ms intervals",wave21,iciSeqMs=actual21)];

paramsTemporal = struct();
paramsTemporal.protocol = "Local vs Global - Temporal";
paramsTemporal.ICI1_ms = ICI1;
paramsTemporal.ICI2_ms = ICI2;
paramsTemporal.insertN = insertN;
paramsTemporal.baseDurationMs = baseDurationMs;
paramsTemporal.sourceReportedDuration_s = 20.2545;
paramsTemporal.restMs = restMs;
paramsTemporal.note = [ ...
    "Long-sweep interpretation: initial 2-s carrier, then each listed insert ", ...
    "block followed by a 2-s carrier return. Actual WAV duration is derived ", ...
    "from the explicit ICI sequence; the source's reported duration estimate ", ...
    "does not arithmetically reconcile with the listed insert counts."];

outTemporal = fullfile(projectRoot,'Stimuli','P01_LocalVsGlobal','1.1_Temporal');
writeStimulusSet(temporalStimuli,string(outTemporal),fs, ...
    nRepeat=nRepeat,restMs=restMs,randomSeed=randomSeed,params=paramsTemporal);

%% 1.2 Frequency tone-burst module
F1 = 2000;
F2 = 2025;
harmonics = 2.^(0:4);
ICI = 5;
pulseDurationMs = 3;
riseFallMs = 1;
nBase = round(baseDurationMs/ICI);
baseF1 = repmat(F1,nBase,1);
baseF2 = repmat(F2,nBase,1);

freq12 = baseF1;
freq21 = baseF2;
for n = insertN
    freq12 = [freq12;repmat(F2,n,1);baseF1]; %#ok<AGROW>
    freq21 = [freq21;repmat(F1,n,1);baseF2]; %#ok<AGROW>
end

iciSeq12 = repmat(ICI,numel(freq12),1);
iciSeq21 = repmat(ICI,numel(freq21),1);
[waveF12,timing12] = makeToneBurstTrain(iciSeq12,freq12,fs, ...
    pulseLenMs=pulseDurationMs,rfTimeMs=riseFallMs,harmonics=harmonics);
[waveF21,timing21] = makeToneBurstTrain(iciSeq21,freq21,fs, ...
    pulseLenMs=pulseDurationMs,rfTimeMs=riseFallMs,harmonics=harmonics);

frequencyStimuli = [ ...
    makeStimulusRecord("TB2000_2025n_2000", ...
        "2000-Hz train with inserted 2025-Hz tone bursts",waveF12, ...
        timingSeqMs=timing12), ...
    makeStimulusRecord("TB2025_2000n_2025", ...
        "2025-Hz train with inserted 2000-Hz tone bursts",waveF21, ...
        timingSeqMs=timing21)];

paramsFrequency = struct();
paramsFrequency.protocol = "Local vs Global - Frequency";
paramsFrequency.F1_Hz = F1;
paramsFrequency.F2_Hz = F2;
paramsFrequency.harmonics = harmonics;
paramsFrequency.insertN = insertN;
paramsFrequency.baseDurationMs = baseDurationMs;
paramsFrequency.toneBurstDurationMs = pulseDurationMs;
paramsFrequency.riseFallMs = riseFallMs;
paramsFrequency.onsetIntervalMs = ICI;
paramsFrequency.sourceReportedDuration_s = 20.345;
paramsFrequency.restMs = restMs;
paramsFrequency.note = [ ...
    "Long-sweep interpretation parallels the temporal module. Actual WAV ", ...
    "duration is derived from the number of generated tone bursts."];

outFrequency = fullfile(projectRoot,'Stimuli','P01_LocalVsGlobal','1.2_Frequency');
writeStimulusSet(frequencyStimuli,string(outFrequency),fs, ...
    nRepeat=nRepeat,restMs=restMs,randomSeed=randomSeed+1,params=paramsFrequency);
