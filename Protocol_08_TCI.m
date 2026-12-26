%% Protocol 08 - Temporal Context Invariance (TCI)
clearvars; clc; close all;

codeRoot = fileparts(mfilename('fullpath'));
projectRoot = fileparts(codeRoot);
addpath(genpath(fullfile(codeRoot,'dependency')));

fs = 97656;
sourceDir = fullfile(projectRoot,'Stimuli','TCI_SourceSounds');
segmentDurationsMs = [31.25 62.5 125 250 500];
sequenceDurationS = 20;
nRepeat = 3;
restMs = 0;
rampDurationMs = 31.25;
targetSourceRMS = 0.025;
randomSeed = 2026;

if ~exist(sourceDir,'dir')
    mkdir(sourceDir);
    error('Protocol08:MissingSourceSounds', ...
        'Place exactly 10 natural-sound WAV files (each at least 2 s) in %s, then rerun.', ...
        sourceDir);
end

[stimuli,tciParams] = buildTCIStimuli( ...
    string(sourceDir),fs,segmentDurationsMs, ...
    sequenceDurationS=sequenceDurationS, ...
    rampDurationMs=rampDurationMs, ...
    targetSourceRMS=targetSourceRMS, ...
    randomSeed=randomSeed);

params = tciParams;
params.protocol = "Temporal Context Invariance";
params.sequenceDurationS = sequenceDurationS;
params.nRepeatPerOrder = nRepeat;
params.restMs = restMs;
params.paperReference = ...
    "Norman-Haignere et al., Nature Human Behaviour, 2022, DOI:10.1038/s41562-021-01261-y";
params.note = [ ...
    "The local protocol uses five segment durations (31.25-500 ms), two orders, ", ...
    "20-s sequences and 3 repeats. Boundary smoothing uses length-preserving ", ...
    "raised-cosine edge ramps; see README for the implementation note."];

outDir = fullfile(projectRoot,'Stimuli','P08_TemporalContextInvariance_TCI');
writeStimulusSet(stimuli,string(outDir),fs, ...
    nRepeat=nRepeat,restMs=restMs,randomSeed=randomSeed,params=params);
