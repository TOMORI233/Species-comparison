%% Protocol 07 - Two Types of Pitch Along the Auditory Pathway (TEMPLATE)
%
% The current protocol source only specifies the concept:
%   - temporal pitch: click train
%   - frequency pitch: tone-burst / frequency-based control
%   - screening variables: ITI and F2 change
%
% Numeric ICI/ITI values, durations, F2 values, repeat number and rest time
% are not specified in the source. Populate cfg.conditions before running.
clearvars; clc; close all;

codeRoot = fileparts(mfilename('fullpath'));
projectRoot = fileparts(codeRoot);
addpath(genpath(fullfile(codeRoot,'dependency')));

fs = 97656;
randomSeed = 2026;
nRepeat = []; % TODO: set from the finalized protocol.
restMs = [];  % TODO: set from the finalized protocol.

% Fields:
% id, label, kind ("click" or "toneburst"), iciMs, durationMs,
% frequencyHz, harmonics, pulseLenMs, rfTimeMs.
cfg.conditions = struct( ...
    'id',{},'label',{},'kind',{},'iciMs',{},'durationMs',{}, ...
    'frequencyHz',{},'harmonics',{},'pulseLenMs',{},'rfTimeMs',{});

if isempty(cfg.conditions) || isempty(nRepeat) || isempty(restMs)
    error('Protocol07:ParametersNotSpecified', ...
        ['Protocol 07 is not executable yet: numeric stimulus parameters, ', ...
         'repeat number and rest time are absent from the source protocol. ', ...
         'Fill cfg.conditions, nRepeat and restMs in this script.']);
end

stimuli = repmat(makeStimulusRecord("placeholder","placeholder",0),0,1);
for iCond = 1:numel(cfg.conditions)
    C = cfg.conditions(iCond);
    switch lower(string(C.kind))
        case "click"
            if isscalar(C.iciMs)
                n = ceil(C.durationMs/C.iciMs);
                iciSeq = repmat(C.iciMs,n,1);
            else
                iciSeq = C.iciMs(:);
            end
            [wave,actualICI] = makeClickTrain(iciSeq,fs);
            stimuli(end+1) = makeStimulusRecord(string(C.id),string(C.label), ...
                wave,iciSeqMs=actualICI); %#ok<AGROW>
        case "toneburst"
            if isscalar(C.iciMs)
                n = ceil(C.durationMs/C.iciMs);
                iciSeq = repmat(C.iciMs,n,1);
            else
                iciSeq = C.iciMs(:);
            end
            if isscalar(C.frequencyHz)
                fSeq = repmat(C.frequencyHz,numel(iciSeq),1);
            else
                fSeq = C.frequencyHz(:);
            end
            [wave,actualICI] = makeToneBurstTrain(iciSeq,fSeq,fs, ...
                pulseLenMs=C.pulseLenMs,rfTimeMs=C.rfTimeMs, ...
                harmonics=C.harmonics(:));
            stimuli(end+1) = makeStimulusRecord(string(C.id),string(C.label), ...
                wave,timingSeqMs=actualICI); %#ok<AGROW>
        otherwise
            error('Protocol07:UnknownKind','Unknown condition kind: %s',C.kind);
    end
end

params = struct('protocol',"Two Types of Pitch",'configuration',cfg);
outDir = fullfile(projectRoot,'Stimuli','P07_TwoTypesOfPitch');
writeStimulusSet(stimuli,string(outDir),fs, ...
    nRepeat=nRepeat,restMs=restMs,randomSeed=randomSeed,params=params);
