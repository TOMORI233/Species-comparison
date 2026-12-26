function [stimuli, params] = buildTCIStimuli(sourceDir, fs, segmentDurationsMs, options)
%BUILDTCISTIMULI Build two TCI sequence orders for each segment duration.
arguments
    sourceDir (1,1) string
    fs (1,1) double {mustBePositive}
    segmentDurationsMs (1,:) double {mustBePositive}
    options.sourceDurationMs (1,1) double {mustBePositive} = 2000
    options.sequenceDurationS (1,1) double {mustBePositive} = 20
    options.rampDurationMs (1,1) double {mustBeNonnegative} = 31.25
    options.targetSourceRMS (1,1) double {mustBePositive} = 0.025
    options.randomSeed (1,1) double {mustBeInteger,mustBeNonnegative} = 2026
end

sourceFiles = dir(fullfile(sourceDir,'*.wav'));
if numel(sourceFiles) ~= 10
    error('buildTCIStimuli:SourceCount', ...
        'TCI requires exactly 10 source WAV files in %s; found %d.', ...
        sourceDir,numel(sourceFiles));
end
[~,sortIndex] = sort(lower(string({sourceFiles.name})));
sourceFiles = sourceFiles(sortIndex);

sourceDurationS = options.sourceDurationMs/1000;
if abs(sourceDurationS*numel(sourceFiles)-options.sequenceDurationS)>1e-9
    error('buildTCIStimuli:DurationMismatch', ...
        '10 sources x 2 s must equal the requested sequence duration.');
end

sourceWave = cell(numel(sourceFiles),1);
for iSource = 1:numel(sourceFiles)
    filePath = fullfile(sourceFiles(iSource).folder,sourceFiles(iSource).name);
    [x,fsIn] = audioread(filePath);
    if size(x,2)>1
        x = mean(x,2);
    end
    if fsIn ~= fs
        [p,q] = rat(fs/fsIn,1e-12);
        x = resample(x,p,q);
    end
    nTarget = round(sourceDurationS*fs);
    if numel(x)<nTarget
        error('buildTCIStimuli:SourceTooShort', ...
            'Source WAV %s is shorter than the required 2-s excerpt.', ...
            sourceFiles(iSource).name);
    end
    x = x(1:nTarget);
    currentRMS = sqrt(mean(x.^2));
    if currentRMS>0
        x = x/currentRMS*options.targetSourceRMS;
    end
    sourceWave{iSource}=double(x(:));
end

stimuli = repmat(makeStimulusRecord("placeholder","placeholder",0),0,1);
segmentOrderInfo = cell(numel(segmentDurationsMs),2);

for iDuration = 1:numel(segmentDurationsMs)
    segmentDurationMs = segmentDurationsMs(iDuration);
    nSegPerSource = round(options.sourceDurationMs/segmentDurationMs);
    if abs(nSegPerSource*segmentDurationMs-options.sourceDurationMs)>1e-6
        error('buildTCIStimuli:NonDivisibleSegmentDuration', ...
            'Each segment duration must divide the 2-s source duration.');
    end

    segments = cell(numel(sourceFiles)*nSegPerSource,1);
    segmentSource = zeros(numel(segments),1);
    segmentIndex = zeros(numel(segments),1);
    k = 0;
    for iSource = 1:numel(sourceFiles)
        x = sourceWave{iSource};
        edges = round(linspace(1,numel(x)+1,nSegPerSource+1));
        for iSegment = 1:nSegPerSource
            k = k+1;
            segments{k}=x(edges(iSegment):edges(iSegment+1)-1);
            segmentSource(k)=iSource;
            segmentIndex(k)=iSegment;
        end
    end

    rng(options.randomSeed+iDuration,'twister');
    orders = generateTCIOrders(numel(segments),2);
    for iOrder = 1:2
        orderedSegments = segments(orders(:,iOrder));
        wave = concatSegmentsWithRaisedCosine( ...
            orderedSegments,fs,options.rampDurationMs);
        id = sprintf('D%gms_Order%d',segmentDurationMs,iOrder);
        meta = struct();
        meta.segmentDurationMs = segmentDurationMs;
        meta.orderIndex = iOrder;
        meta.segmentOrder = orders(:,iOrder);
        meta.segmentSourceIndex = segmentSource(orders(:,iOrder));
        meta.segmentIndexWithinSource = segmentIndex(orders(:,iOrder));
        meta.sourceFiles = string({sourceFiles.name});
        meta.rampDurationMs = options.rampDurationMs;
        meta.rampMethod = "length-preserving raised-cosine edge ramps";
        stimuli(end+1) = makeStimulusRecord(string(id), ...
            sprintf('TCI %.3g ms, order %d',segmentDurationMs,iOrder), ...
            wave,meta=meta); %#ok<AGROW>
        segmentOrderInfo{iDuration,iOrder}=orders(:,iOrder);
    end
end

params = struct();
params.sourceFiles = string({sourceFiles.name});
params.sourceDurationMs = options.sourceDurationMs;
params.sourceRMS = options.targetSourceRMS;
params.sequenceDurationS = options.sequenceDurationS;
params.segmentDurationsMs = segmentDurationsMs;
params.nOrdersPerDuration = 2;
params.rampDurationMs = options.rampDurationMs;
params.rampMethod = "length-preserving raised-cosine edge ramps";
params.segmentOrders = segmentOrderInfo;
params.randomSeed = options.randomSeed;
end
