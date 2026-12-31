%% Protocol 10 - Offset
%
% Each subprotocol is written to its own directory. Subprotocols with more
% than 9 conditions are further partitioned into leaf folders containing
% fewer than 10 WAV files. Each leaf folder has its own order.txt and MAT.

clearvars; clc; close all;

codeRoot = fileparts(mfilename('fullpath'));
projectRoot = fileparts(codeRoot);
addpath(genpath(fullfile(codeRoot,'dependency')));

fs = 97656;
restMs = 2000;
nRepeat = 30;
randomSeed = 2026;

%% 10.1 Different ICI: regular trains plus a noise control
ICIlist = [1 2 4 8 16 32 64 128];
durationMs = 2500;

iciStimuli = repmat(makeStimulusRecord("placeholder","placeholder",0),0,1);
for ici = ICIlist
    [wave,actualICI] = makeClickTrain(repmat(ici,ceil(durationMs/ici),1),fs);
    id = sprintf('DifferentICI_%gms',ici);
    meta = struct('module',"DifferentICI",'ICI_ms',ici, ...
        'nominalDurationMs',durationMs);

    iciStimuli(end+1) = makeStimulusRecord(string(id), ...
        sprintf('Regular click train, ICI %g ms',ici), ...
        wave,iciSeqMs=actualICI,meta=meta); %#ok<AGROW>
end

% The source specifies a noise condition but not its level.
% This editable default is recorded explicitly in the parameter MAT file.
noiseRMS = 0.1;
rng(randomSeed,'twister');
noiseWave = randn(round(durationMs*1e-3*fs),1);
noiseWave = noiseWave-mean(noiseWave);
noiseWave = noiseWave/std(noiseWave)*noiseRMS;

iciStimuli(end+1) = makeStimulusRecord("DifferentICI_Noise", ...
    "Broadband white-noise control",noiseWave, ...
    meta=struct('module',"DifferentICI",'noiseRMS',noiseRMS, ...
    'levelStatus',"Editable default; source protocol does not specify noise level")); %#ok<AGROW>

params = struct();
params.protocol = "Offset - 10.1 Different ICI";
params.differentICI_ms = ICIlist;
params.durationMs = durationMs;
params.noiseRMS = noiseRMS;
params.noiseRMSStatus = ...
    "Editable default; source protocol does not specify noise level.";
params.restMs = restMs;
params.nConditions = numel(iciStimuli);

outDir = fullfile(projectRoot,'Stimuli','P10_Offset','10.1_DifferentICI');
assert(numel(iciStimuli)<10, ...
    'TDTFileLimit:TooManyWAVs', ...
    'Each playback folder must contain fewer than 10 WAV files.');
writeStimulusSet(iciStimuli,string(outDir),fs, ...
    nRepeat=nRepeat,restMs=restMs, ...
    randomSeed=randomSeed,params=params);

%% 10.2 Different duration / click number
% One packed trial per ICI: N = 1, 2, 4, ..., 512 in ascending order.
% mu.ctgen generates one click at the beginning of every ICI, so replace
% the final ICI of each N block (including N=1) by restMs. This preserves
% exactly N clicks per block and leaves a full rest interval after the
% final click of the packed trial. No additional sweep rest is needed.
ICIvalues = [3 4];
clickNumbers = 2.^(0:9);
nPatterns = numel(clickNumbers);
lastICIindex = cumsum(clickNumbers);
firstICIindex = [1,lastICIindex(1:end-1)+1];

for iICI = 1:numel(ICIvalues)
    ici = ICIvalues(iICI);

    % Generate one continuous sequence instead of separate WAVs per N.
    packedICI = repmat(ici,sum(clickNumbers),1);
    packedICI(lastICIindex) = restMs;
    [wave,actualICI] = makeClickTrain(packedICI,fs);
    assert(numel(actualICI)==sum(clickNumbers) && ...
        all(abs(actualICI-packedICI)<1e-8), ...
        'Protocol10:UnexpectedICISequence', ...
        'The click generator must preserve the packed ICI sequence.');

    % Measure the actual sample boundaries from the waveform; mu.ctgen
    % quantizes each ICI individually, so nominal cumulative ms can drift.
    clickOnsetSamples = find(wave>0 & [true;wave(1:end-1)<=0]);
    clickEndSamples = find(wave>0 & [wave(2:end)<=0;true]);
    assert(numel(clickOnsetSamples)==sum(clickNumbers) && ...
        numel(clickEndSamples)==sum(clickNumbers), ...
        'Protocol10:UnexpectedClickCount', ...
        'The packed trial must contain exactly sum(clickNumbers) clicks.');
    actualIntervalSamples = diff([clickOnsetSamples;numel(wave)+1]);

    patternInfo = struct([]);
    for iN = 1:nPatterns
        nClick = clickNumbers(iN);
        firstIndex = firstICIindex(iN);
        lastIndex = lastICIindex(iN);
        startSample = clickOnsetSamples(firstIndex);
        lastOnsetSample = clickOnsetSamples(lastIndex);
        endSample = clickEndSamples(lastIndex);
        blockEndSample = lastOnsetSample+actualIntervalSamples(lastIndex)-1;

        % All sample indices are 1-based; onset times are relative to the
        % first sample of the WAV. End times mark the exclusive boundary.
        patternInfo(iN).playbackOrder = iN;
        patternInfo(iN).patternID = string(sprintf('DifferentDuration_I%g_N%d',ici,nClick));
        patternInfo(iN).nClick = nClick;
        patternInfo(iN).ICI_ms = ici;
        patternInfo(iN).nominalDurationMs = nClick*ici;
        patternInfo(iN).patternStartSample = startSample;
        patternInfo(iN).patternEndSample = endSample; % last nonzero sample
        patternInfo(iN).patternStartTimeMs = (startSample-1)/fs*1000;
        patternInfo(iN).patternEndTimeMs = endSample/fs*1000;
        patternInfo(iN).patternDurationMs = (endSample-startSample+1)/fs*1000;
        patternInfo(iN).firstEventOnsetSample = startSample;
        patternInfo(iN).lastEventOnsetSample = lastOnsetSample;
        patternInfo(iN).firstEventOnsetTimeMs = (startSample-1)/fs*1000;
        patternInfo(iN).lastEventOnsetTimeMs = (lastOnsetSample-1)/fs*1000;
        patternInfo(iN).followingICI_ms = actualIntervalSamples(lastIndex)/fs*1000;
        patternInfo(iN).nextEventWithinFile = iN<nPatterns;
        patternInfo(iN).interPatternGapSamples = blockEndSample-endSample;
        patternInfo(iN).blockEndSample = blockEndSample; % includes rest
        patternInfo(iN).combinedIntervalStartIndex = firstIndex;
        patternInfo(iN).combinedIntervalEndIndex = lastIndex;
        patternInfo(iN).iciSeqMs = repmat(ici,nClick,1); % original, before packing
        patternInfo(iN).packedICIseqMs = actualICI(firstIndex:lastIndex);
        patternInfo(iN).actualICIseqMs = actualIntervalSamples(firstIndex:lastIndex)/fs*1000;
        patternInfo(iN).metadata = struct('module',"DifferentDuration", ...
            'ICI_ms',ici,'nClick',nClick,'nominalDurationMs',nClick*ici);
    end

    id = string(sprintf('DifferentDuration_I%g_Packed',ici));
    meta = struct('module',"DifferentDuration",'ICI_ms',ici, ...
        'clickNumbers',clickNumbers,'nPatterns',nPatterns, ...
        'patternOrder',1:nPatterns,'restTimeMs',restMs, ...
        'actualRestTimeMs',patternInfo(end).followingICI_ms, ...
        'packingMethod',"Replace each N block's final ICI with restMs", ...
        'patternInfo',patternInfo);
    currentStimuli = makeStimulusRecord(id, ...
        sprintf('ICI %g ms, N=1 to 512 ascending',ici), ...
        wave,iciSeqMs=actualICI,meta=meta);

    params = struct();
    params.protocol = "Offset - 10.2 Different Duration";
    params.ICI_ms = ici;
    params.clickNumbers = clickNumbers;
    params.nPatterns = nPatterns;
    params.nConditions = 1;
    params.nDurationConditions = nPatterns;
    params.restTimeBetweenPatternsMs = restMs;
    params.repeatWholePackedFile = nRepeat;
    params.patternOrderNote = "Ascending N in every trial; final rest is included in the WAV.";

    outDir = fullfile(projectRoot,'Stimuli','P10_Offset', ...
        '10.2_DifferentDuration',sprintf('ICI%gms',ici));
    writeStimulusSet(currentStimuli,string(outDir),fs, ...
        nRepeat=nRepeat,restMs=0,randomize=false, ...
        randomSeed=randomSeed+10*iICI,params=params);
end

%% 10.3 Effective window: irregular history followed by a regular tail
meanICIvalues = [3 4];
lastNvalues = [4 12 36 108 324 inf];
varianceScale = 0.5; % source: variance = mean ICI / 2
totalDurationMs = 2500;

effectiveWindowStimuli = ...
    repmat(makeStimulusRecord("placeholder","placeholder",0),0,1);

for meanICI = meanICIvalues
    sigmaMs = sqrt(meanICI/2);
    sigmaFraction = sigmaMs/meanICI;

    for lastN = lastNvalues
        if isinf(lastN)
            [wave,actualICI] = makeClickTrain( ...
                repmat(meanICI,ceil(totalDurationMs/meanICI),1),fs);
        else
            tailDurationMs = lastN*meanICI;
            historyDurationMs = totalDurationMs-tailDurationMs;

            if historyDurationMs<=0
                error('Protocol10:InvalidTailLength', ...
                    'The selected regular tail is too long for the 2.5-s stimulus.');
            end

            [~,~,historyICIsec] = mu.ctgen( ...
                meanICI*1e-3,historyDurationMs*1e-3,fs,'IRREG', ...
                'sigmas',sigmaFraction);
            historyICI = historyICIsec(:)*1000;
            fullICI = [historyICI;repmat(meanICI,lastN,1)];
            [wave,actualICI] = makeClickTrain(fullICI,fs);
        end

        if isinf(lastN)
            tailLabel = "ControlInf";
            nLabel = "inf";
        else
            tailLabel = "N"+string(lastN);
            nLabel = num2str(lastN);
        end

        id = sprintf('EffectiveWindow_M%g_%s',meanICI,char(tailLabel));
        meta = struct('module',"EffectiveWindow",'meanICI_ms',meanICI, ...
            'variance_ms2',meanICI*varianceScale,'sigma_ms',sigmaMs, ...
            'lastRegularN',lastN,'nominalDurationMs',totalDurationMs);

        effectiveWindowStimuli(end+1) = makeStimulusRecord(string(id), ...
            sprintf('Mean ICI %g ms, last regular N=%s',meanICI,nLabel), ...
            wave,iciSeqMs=actualICI,meta=meta); %#ok<AGROW>
    end
end

for iMean = 1:numel(meanICIvalues)
    meanICI = meanICIvalues(iMean);
    selected = arrayfun(@(s) s.meta.meanICI_ms==meanICI,effectiveWindowStimuli);
    currentStimuli = effectiveWindowStimuli(selected);

    params = struct();
    params.protocol = "Offset - 10.3 Effective Window";
    params.meanICI_ms = meanICI;
    params.variance_ms2 = meanICI*varianceScale;
    params.sigma_ms = sqrt(meanICI/2);
    params.lastRegularN = lastNvalues;
    params.totalDurationMs = totalDurationMs;
    params.restMs = restMs;
    params.nConditions = numel(currentStimuli);

    outDir = fullfile(projectRoot,'Stimuli','P10_Offset', ...
        '10.3_EffectiveWindow',sprintf('MeanICI%gms',meanICI));

    assert(numel(currentStimuli)<10, ...
        'TDTFileLimit:TooManyWAVs', ...
        'Each playback folder must contain fewer than 10 WAV files.');
    writeStimulusSet(currentStimuli,string(outDir),fs, ...
        nRepeat=nRepeat,restMs=restMs, ...
        randomSeed=randomSeed+20+iMean,params=params);
end
