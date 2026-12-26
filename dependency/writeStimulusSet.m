function summary = writeStimulusSet(stimuli, outDir, fs, options)
%WRITESTIMULUSSET Export WAVs, generation parameters, ICI files and order.txt.
%
% One WAV is written per stimulus condition. order.txt contains the
% randomized condition/repetition sequence used by the playback program.
arguments
    stimuli struct
    outDir (1,1) string
    fs (1,1) double {mustBePositive}
    options.nRepeat (1,1) double {mustBeInteger, mustBePositive} = 1
    options.restMs (1,1) double {mustBeNonnegative} = 0
    options.randomSeed (1,1) double {mustBeInteger, mustBeNonnegative} = 2026
    options.randomize (1,1) logical = true
    options.targetPeak (1,1) double {mustBePositive, mustBeLessThanOrEqual(options.targetPeak,1)} = 0.98
    options.bitsPerSample (1,1) double {mustBeMember(options.bitsPerSample,[16,24])} = 24
    options.params struct = struct()
end

if isempty(stimuli)
    error('writeStimulusSet:EmptyStimulusSet','No stimuli were supplied.');
end
if ~isvector(stimuli)
    error('writeStimulusSet:InvalidStimulusArray', ...
        'stimuli must be a one-dimensional struct array.');
end

requiredFields = {'id','label','wave','iciSeqMs', ...
    'iciSeqLeftMs','iciSeqRightMs','timingSeqMs','meta'};
for iField = 1:numel(requiredFields)
    if ~isfield(stimuli,requiredFields{iField})
        error('writeStimulusSet:InvalidStimulusRecord', ...
            'Stimulus records must contain field "%s".',requiredFields{iField});
    end
end

if ~exist(outDir,'dir')
    mkdir(outDir);
end
rng(options.randomSeed,'twister');

nStimulus = numel(stimuli);
durationMs = zeros(nStimulus,1);
template = struct('id',"",'label',"",'waveFile',"",'nSamples',0, ...
    'durationMs',0,'peakBeforeExport',0,'scaleFactor',1, ...
    'iciSeqMs',zeros(0,1),'iciSeqLeftMs',zeros(0,1), ...
    'iciSeqRightMs',zeros(0,1),'timingSeqMs',zeros(0,1),'meta',struct());
stimulusInfo = repmat(template,nStimulus,1);
patternInfo = cell(nStimulus,1);

for iStim = 1:nStimulus
    wave = double(stimuli(iStim).wave);
    if isrow(wave)
        wave = wave(:);
    end
    if isempty(wave) || any(~isfinite(wave(:)))
        error('writeStimulusSet:InvalidWaveform', ...
            'Waveform for stimulus %s is empty or contains non-finite values.', ...
            stimuli(iStim).id);
    end

    peakBefore = max(abs(wave(:)));
    scaleFactor = 1;
    if peakBefore > options.targetPeak
        scaleFactor = options.targetPeak/peakBefore;
        wave = wave*scaleFactor;
    end

    fileID = regexprep(char(stimuli(iStim).id),'[^A-Za-z0-9_-]','_');
    waveFile = string([fileID '.wav']);
    audiowrite(fullfile(outDir,char(waveFile)),wave,fs);

    if ~isempty(stimuli(iStim).iciSeqMs)
        writematrix(stimuli(iStim).iciSeqMs(:), ...
            fullfile(outDir,['ICIseq_' fileID '.txt']),'Delimiter','tab');
    end
    if ~isempty(stimuli(iStim).iciSeqLeftMs)
        writematrix(stimuli(iStim).iciSeqLeftMs(:), ...
            fullfile(outDir,['ICIseq_' fileID '_L.txt']),'Delimiter','tab');
    end
    if ~isempty(stimuli(iStim).iciSeqRightMs)
        writematrix(stimuli(iStim).iciSeqRightMs(:), ...
            fullfile(outDir,['ICIseq_' fileID '_R.txt']),'Delimiter','tab');
    end

    durationMs(iStim) = size(wave,1)/fs*1000;
    stimulusInfo(iStim).id = string(stimuli(iStim).id);
    stimulusInfo(iStim).label = string(stimuli(iStim).label);
    stimulusInfo(iStim).waveFile = waveFile;
    stimulusInfo(iStim).nSamples = size(wave,1);
    stimulusInfo(iStim).durationMs = durationMs(iStim);
    stimulusInfo(iStim).peakBeforeExport = peakBefore;
    stimulusInfo(iStim).scaleFactor = scaleFactor;
    stimulusInfo(iStim).iciSeqMs = stimuli(iStim).iciSeqMs(:);
    stimulusInfo(iStim).iciSeqLeftMs = stimuli(iStim).iciSeqLeftMs(:);
    stimulusInfo(iStim).iciSeqRightMs = stimuli(iStim).iciSeqRightMs(:);
    stimulusInfo(iStim).timingSeqMs = stimuli(iStim).timingSeqMs(:);
    stimulusInfo(iStim).meta = stimuli(iStim).meta;

    if isfield(stimuli(iStim).meta,'patternInfo')
        patternInfo{iStim} = stimuli(iStim).meta.patternInfo;
    else
        patternInfo{iStim} = struct([]);
    end
end

% Balanced condition x repetition list, then randomized across all trials.
stimulusIndex = repelem((1:nStimulus).',options.nRepeat);
repeatIndex = repmat((1:options.nRepeat).',nStimulus,1);
if options.randomize
    shuffleIndex = randperm(numel(stimulusIndex));
    stimulusIndex = stimulusIndex(shuffleIndex);
    repeatIndex = repeatIndex(shuffleIndex);
end

nTrial = numel(stimulusIndex);
stimulusID = strings(nTrial,1);
waveFile = strings(nTrial,1);
trialDurationMs = zeros(nTrial,1);
for iTrial = 1:nTrial
    k = stimulusIndex(iTrial);
    stimulusID(iTrial) = stimulusInfo(k).id;
    waveFile(iTrial) = stimulusInfo(k).waveFile;
    trialDurationMs(iTrial) = stimulusInfo(k).durationMs;
end

orderTable = table( ...
    (1:nTrial).',stimulusIndex,stimulusID,repeatIndex, ...
    waveFile,trialDurationMs,repmat(options.restMs,nTrial,1), ...
    'VariableNames',{'TrialIndex','StimulusIndex','StimulusID', ...
    'RepeatIndex','WaveFile','StimulusDuration_ms','RestDuration_ms'});

% writetable(orderTable,fullfile(outDir,'order.txt'), ...
%     'Delimiter','\t','FileType','text');
writematrix(stimulusIndex(:), fullfile(outDir,'order.txt'));

totalDurationMs = sum(trialDurationMs)+options.restMs*nTrial;
sweeploop = nTrial;
sweeptimeMs = totalDurationMs/sweeploop;

params = options.params;
params.fs = fs;
params.nRepeatPerCondition = options.nRepeat;
params.restMs = options.restMs;
params.randomSeed = options.randomSeed;
params.randomizedOrder = options.randomize;
params.targetPeak = options.targetPeak;
params.bitsPerSample = options.bitsPerSample;
params.nStimulusConditions = nStimulus;
params.nTrials = nTrial;

save(fullfile(outDir,'generation_parameters.mat'), ...
    'params','stimulusInfo','patternInfo','orderTable','fs','sweeptimeMs', ...
    'sweeploop','totalDurationMs','-v7.3');

fprintf('\nOutput directory: %s\n',outDir);
fprintf('Stimulus conditions: %d\n',nStimulus);
fprintf('Trials: %d\n',sweeploop);
fprintf('sweeptime = %.3f ms\n',sweeptimeMs);
fprintf('sweeploop = %d\n',sweeploop);
fprintf('sweeptime(ms) * sweeploop = %.3f ms (%.3f min)\n', ...
    sweeptimeMs,sweeploop,totalDurationMs/60000);

summary = struct('outDir',outDir,'nStimulus',nStimulus, ...
    'sweeptimeMs',sweeptimeMs,'sweeploop',sweeploop, ...
    'totalDurationMs',totalDurationMs,'orderTable',orderTable);
end
