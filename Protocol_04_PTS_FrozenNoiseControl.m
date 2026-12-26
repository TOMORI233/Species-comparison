%% Optional PTS control - Frozen-noise carrier with temporal pulse envelope
%
% This optional script adapts the control stimulus in TOMORI233/PTS/stiGen_control.m.
% Run Protocol_04_PTS.m first.
clearvars; clc; close all;

codeRoot = fileparts(mfilename('fullpath'));
projectRoot = fileparts(codeRoot);
addpath(genpath(fullfile(codeRoot,'dependency')));

fs = 97656;
noiseSeed = 2026;
nICI = 100;
pulseDurationMs = 0.5;
riseDurationMs = 0.1;
targetRMS = 0.1;
nRepeat = 1; % The source control script does not specify a repeat count.
restMs = 0;

ptsMat = fullfile(projectRoot,'Stimuli', ...
    'P04_PreferredTemporalStructure_PTS','generation_parameters.mat');
if ~exist(ptsMat,'file')
    error('PTSControl:MissingPTSFile', ...
        'Run Protocol_04_PTS.m before running this control script.');
end

S = load(ptsMat,'params');
ICIseq = S.params.sequences.S1(1:nICI);
ICIseqReverse = fliplr(ICIseq);

[waveForward,~,~,~] = generateFrozenNoiseICI(ICIseq,fs, ...
    pulseDuration=pulseDurationMs, ...
    riseDuration=riseDurationMs, ...
    preDuration=0,postDuration=0, ...
    noiseSeed=noiseSeed,targetRMS=targetRMS);
[waveReverse,~,~,~] = generateFrozenNoiseICI(ICIseqReverse,fs, ...
    pulseDuration=pulseDurationMs, ...
    riseDuration=riseDurationMs, ...
    preDuration=0,postDuration=0, ...
    noiseSeed=noiseSeed,targetRMS=targetRMS);

stimuli = [ ...
    makeStimulusRecord("FrozenNoise_S1","Frozen-noise carrier, S1 timing", ...
        waveForward,iciSeqMs=ICIseq(:)), ...
    makeStimulusRecord("FrozenNoise_flipS1","Frozen-noise carrier, reversed S1 timing", ...
        waveReverse,iciSeqMs=ICIseqReverse(:))];

params = struct();
params.protocol = "PTS frozen-noise temporal-envelope control";
params.sourceSequence = "S1 first 100 ICIs";
params.nICI = nICI;
params.pulseDurationMs = pulseDurationMs;
params.riseDurationMs = riseDurationMs;
params.noiseSeed = noiseSeed;
params.targetRMS = targetRMS;
params.note = "Optional control. Repeat count is not specified in the source PTS control script.";

outDir = fullfile(projectRoot,'Stimuli', ...
    'P04_PreferredTemporalStructure_PTS','FrozenNoiseControl');
writeStimulusSet(stimuli,string(outDir),fs, ...
    nRepeat=nRepeat,restMs=restMs,randomSeed=noiseSeed,params=params);
