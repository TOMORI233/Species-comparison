function [combinedWave, combinedIntervalSeqMs, patternInfo] = ...
    combinePatternWaves(patternWaves, patternIntervalSeqsMs, ...
    patternMetadata, fs, restTimeMs)
%COMBINEPATTERNWAVES Pack multiple patterns into one continuous waveform.
%
% The final interval of EVERY pattern is replaced by restTimeMs. This
% includes the final pattern in the WAV, so the packed WAV ends with the
% full inter-pattern interval. When the next WAV starts immediately, the
% onset-to-onset interval across the file boundary is also restTimeMs.
%
% The waveform is assembled by retaining each generated pattern waveform
% and appending only the additional silence required to realize the exact
% onset-to-onset interval. Original pattern sequences and sample/time
% boundaries are retained in patternInfo.
arguments
    patternWaves cell
    patternIntervalSeqsMs cell
    patternMetadata cell
    fs (1,1) double {mustBePositive,mustBeFinite}
    restTimeMs (1,1) double {mustBePositive,mustBeFinite}
end

nPattern = numel(patternWaves);
if nPattern < 1
    error('combinePatternWaves:EmptyInput','At least one pattern is required.');
end
if numel(patternIntervalSeqsMs) ~= nPattern || numel(patternMetadata) ~= nPattern
    error('combinePatternWaves:InputSizeMismatch', ...
        'Waveforms, interval sequences and metadata must have equal lengths.');
end

restSamples = round(restTimeMs*1e-3*fs);
actualRestTimeMs = restSamples/fs*1000;

template = struct( ...
    'playbackOrder',0, ...
    'patternID',"", ...
    'patternStartSample',0, ...
    'patternEndSample',0, ...
    'patternStartTimeMs',0, ...
    'patternEndTimeMs',0, ...
    'patternDurationMs',0, ...
    'firstEventOnsetSample',0, ...
    'lastEventOnsetSample',0, ...
    'firstEventOnsetTimeMs',0, ...
    'lastEventOnsetTimeMs',0, ...
    'followingICI_ms',NaN, ...
    'nextEventWithinFile',false, ...
    'interPatternGapSamples',0, ...
    'combinedIntervalStartIndex',0, ...
    'combinedIntervalEndIndex',0, ...
    'iciSeqMs',zeros(0,1), ...
    'metadata',struct());

patternInfo = repmat(template,nPattern,1);
combinedWave = zeros(0,1);
combinedIntervalSeqMs = zeros(0,1);
cursorSample = 0;
cursorInterval = 0;

for iPattern = 1:nPattern
    wave = double(patternWaves{iPattern}(:));
    intervalSeq = double(patternIntervalSeqsMs{iPattern}(:));
    metadata = patternMetadata{iPattern};

    if isempty(wave) || any(~isfinite(wave))
        error('combinePatternWaves:InvalidWaveform', ...
            'Pattern %d has an empty or non-finite waveform.',iPattern);
    end
    if numel(intervalSeq) < 2 || any(~isfinite(intervalSeq)) || any(intervalSeq<=0)
        error('combinePatternWaves:InvalidIntervalSequence', ...
            'Pattern %d must have at least two positive finite intervals.',iPattern);
    end
    if ~isstruct(metadata) || ~isscalar(metadata)
        error('combinePatternWaves:InvalidMetadata', ...
            'Metadata for pattern %d must be a scalar struct.',iPattern);
    end

    nSamples = numel(wave);
    lastEventOffsetSamples = round(sum(intervalSeq(1:end-1))*1e-3*fs);
    if lastEventOffsetSamples >= nSamples
        error('combinePatternWaves:PatternTimingExceedsWaveform', ...
            ['Pattern %d last event onset falls outside its waveform. ', ...
             'Check the interval sequence returned by the generator.'],iPattern);
    end

    % Replace the original final interval by the requested long interval.
    tailSamples = nSamples-lastEventOffsetSamples;
    gapSamples = restSamples-tailSamples;
    if gapSamples < 0
        error('combinePatternWaves:RestTimeTooShort', ...
            ['restTimeMs (%.6g ms) is shorter than the remaining waveform ', ...
             'tail after the last event in pattern %d.'], ...
            actualRestTimeMs,iPattern);
    end

    startSample = cursorSample+1;
    endSample = cursorSample+nSamples;
    firstEventSample = startSample;
    lastEventSample = startSample+lastEventOffsetSamples;

    intervalStartIndex = cursorInterval+1;
    intervalsToAppend = [intervalSeq(1:end-1);actualRestTimeMs];
    intervalEndIndex = cursorInterval+numel(intervalsToAppend);

    patternID = "";
    if isfield(metadata,'patternID')
        patternID = string(metadata.patternID);
    end

    patternInfo(iPattern).playbackOrder = iPattern;
    patternInfo(iPattern).patternID = patternID;
    patternInfo(iPattern).patternStartSample = startSample;
    patternInfo(iPattern).patternEndSample = endSample;
    patternInfo(iPattern).patternStartTimeMs = (startSample-1)/fs*1000;
    patternInfo(iPattern).patternEndTimeMs = endSample/fs*1000;
    patternInfo(iPattern).patternDurationMs = nSamples/fs*1000;
    patternInfo(iPattern).firstEventOnsetSample = firstEventSample;
    patternInfo(iPattern).lastEventOnsetSample = lastEventSample;
    patternInfo(iPattern).firstEventOnsetTimeMs = (firstEventSample-1)/fs*1000;
    patternInfo(iPattern).lastEventOnsetTimeMs = (lastEventSample-1)/fs*1000;
    patternInfo(iPattern).followingICI_ms = actualRestTimeMs;
    patternInfo(iPattern).nextEventWithinFile = iPattern < nPattern;
    patternInfo(iPattern).interPatternGapSamples = gapSamples;
    patternInfo(iPattern).combinedIntervalStartIndex = intervalStartIndex;
    patternInfo(iPattern).combinedIntervalEndIndex = intervalEndIndex;
    patternInfo(iPattern).iciSeqMs = intervalSeq;
    patternInfo(iPattern).metadata = metadata;

    combinedWave = [combinedWave;wave]; %#ok<AGROW>
    if gapSamples > 0
        combinedWave = [combinedWave;zeros(gapSamples,1)]; %#ok<AGROW>
    end
    combinedIntervalSeqMs = [combinedIntervalSeqMs;intervalsToAppend]; %#ok<AGROW>

    cursorSample = endSample+gapSamples;
    cursorInterval = intervalEndIndex;
end
end
