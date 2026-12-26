%% Protocol 09 - Transitional Click Train (Change Response)
%
% Output is separated by subprotocol and then partitioned so that each
% playback folder contains fewer than 10 WAV files.
%
% P09.1: 5 conditions per ICI1 folder.
% P09.2: 4 conditions per ratio folder.
%
% Each leaf folder has its own WAV files, order.txt and
% generation_parameters.mat.

clearvars; clc; close all;

codeRoot = fileparts(mfilename('fullpath'));
projectRoot = fileparts(codeRoot);
addpath(genpath(fullfile(codeRoot,'dependency')));

fs = 97656;
restMs = 2000;
nRepeat = 30;
randomSeed = 2026;

%% 9.1 Ratio experiment
ici1List = [3 4];
ici2List = { [3 3.03 3.38 3.75 4.5], [4 4.04 4.5 5 6] };

ratioStimuli = repmat(makeStimulusRecord("placeholder","placeholder",0),0,1);

for iBase = 1:numel(ici1List)
    ici1 = ici1List(iBase);

    for ici2 = ici2List{iBase}
        [wave,actualICI] = localTransition(ici1,ici2,fs);
        id = sprintf('Ratio_I%g_D%g',ici1,ici2);
        meta = struct('module',"Ratio",'ICI1_ms',ici1,'ICI2_ms',ici2, ...
            'ratio',ici2/ici1,'durationSegments_s',[2 1]);

        ratioStimuli(end+1) = makeStimulusRecord(string(id), ...
            sprintf('Ratio transition %.3g to %.3g ms',ici1,ici2), ...
            wave,iciSeqMs=actualICI,meta=meta); %#ok<AGROW>
    end
end

for iBase = 1:numel(ici1List)
    ici1 = ici1List(iBase);
    selected = arrayfun(@(s) s.meta.ICI1_ms==ici1,ratioStimuli);
    currentStimuli = ratioStimuli(selected);

    params = struct();
    params.protocol = "Transitional Click Train - 9.1 Ratio";
    params.ICI1_ms = ici1;
    params.ICI2_ms = ici2List{iBase};
    params.ratios = ici2List{iBase}/ici1;
    params.segmentDuration_s = [2 1];
    params.restMs = restMs;
    params.nConditions = numel(currentStimuli);

    outDir = fullfile(projectRoot,'Stimuli','P09_TransitionalClickTrain', ...
        '9.1_Ratio',sprintf('ICI1_%gms',ici1));

    assert(numel(currentStimuli)<10, ...
        'TDTFileLimit:TooManyWAVs', ...
        'Each playback folder must contain fewer than 10 WAV files.');
    writeStimulusSet(currentStimuli,string(outDir),fs, ...
        nRepeat=nRepeat,restMs=restMs, ...
        randomSeed=randomSeed+iBase,params=params);
end

%% 9.2 ICI-length experiment
ici1Values = [3 6 9 12];
ratios = [1.015 1.5];

lengthStimuli = repmat(makeStimulusRecord("placeholder","placeholder",0),0,1);

for ratio = ratios
    for ici1 = ici1Values
        ici2 = ici1*ratio;
        [wave,actualICI] = localTransition(ici1,ici2,fs);
        id = sprintf('Length_R%g_I%g_D%g',ratio,ici1,ici2);
        meta = struct('module',"ICILength",'ICI1_ms',ici1, ...
            'ICI2_ms',ici2,'ratio',ratio,'durationSegments_s',[2 1]);

        lengthStimuli(end+1) = makeStimulusRecord(string(id), ...
            sprintf('Length ratio %.3g: %.3g to %.3g ms',ratio,ici1,ici2), ...
            wave,iciSeqMs=actualICI,meta=meta); %#ok<AGROW>
    end
end

for iRatio = 1:numel(ratios)
    ratio = ratios(iRatio);
    selected = arrayfun(@(s) abs(s.meta.ratio-ratio)<1e-10,lengthStimuli);
    currentStimuli = lengthStimuli(selected);

    ratioLabel = strrep(sprintf('%g',ratio),'.','p');
    params = struct();
    params.protocol = "Transitional Click Train - 9.2 ICI Length";
    params.ratio = ratio;
    params.ICI1_ms = ici1Values;
    params.ICI2_ms = ici1Values*ratio;
    params.segmentDuration_s = [2 1];
    params.restMs = restMs;
    params.nConditions = numel(currentStimuli);

    outDir = fullfile(projectRoot,'Stimuli','P09_TransitionalClickTrain', ...
        '9.2_ICILength',['Ratio_' ratioLabel]);

    assert(numel(currentStimuli)<10, ...
        'TDTFileLimit:TooManyWAVs', ...
        'Each playback folder must contain fewer than 10 WAV files.');
    writeStimulusSet(currentStimuli,string(outDir),fs, ...
        nRepeat=nRepeat,restMs=restMs, ...
        randomSeed=randomSeed+10+iRatio,params=params);
end

function [wave,actualICI] = localTransition(ici1,ici2,fs)
[wave,~,actualICI] = mu.ctgen([ici1 ici2]*1e-3,[2 1],fs,'REG');
wave = double(wave(:));
actualICI = double(actualICI(:)*1000);
end
