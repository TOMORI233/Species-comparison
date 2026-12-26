function [soundWave,envelope,tClick,carrier] = ...
    generateFrozenNoiseICI(ICIseq,fsSound,opts)
%GENERATEFROZENNOISEICI Frozen-noise carrier with smooth temporal pulses.
% Adapted from TOMORI233/PTS/dependency/generateFrozenNoiseICI.m.
arguments
    ICIseq (1,:) double {mustBeReal,mustBeFinite,mustBePositive}
    fsSound (1,1) double {mustBeReal,mustBeFinite,mustBePositive}
    opts.pulseDuration (1,1) double {mustBePositive} = 1.5
    opts.riseDuration (1,1) double {mustBeNonnegative} = 0.3
    opts.preDuration (1,1) double {mustBeNonnegative} = 10
    opts.postDuration (1,1) double {mustBeNonnegative} = 10
    opts.noiseSeed (1,1) double {mustBeInteger,mustBeNonnegative} = 2026
    opts.targetRMS (1,1) double {mustBePositive} = 0.1
    opts.normalizeMode (1,1) string ...
        {mustBeMember(opts.normalizeMode,["rms","peak"])} = "rms"
end
if 2*opts.riseDuration > opts.pulseDuration
    error('generateFrozenNoiseICI:InvalidRamp', ...
        'Twice riseDuration must not exceed pulseDuration.');
end

tClick = opts.preDuration+[0,cumsum(ICIseq)];
totalDuration = tClick(end)+opts.pulseDuration+opts.postDuration;
nSample = ceil(totalDuration/1000*fsSound);
nPulse = max(1,round(opts.pulseDuration/1000*fsSound));
nRise = round(opts.riseDuration/1000*fsSound);

pulse = ones(nPulse,1);
if nRise>0
    phase = (1:nRise).'/(nRise+1);
    ramp = 0.5-0.5*cos(pi*phase);
    pulse(1:nRise)=ramp;
    pulse(end-nRise+1:end)=flipud(ramp);
end

envelope = zeros(nSample,1);
onsetSample = round(tClick/1000*fsSound)+1;
for iEvent = 1:numel(onsetSample)
    idx = onsetSample(iEvent)+(0:nPulse-1);
    idx = idx(idx<=nSample);
    envelope(idx)=max(envelope(idx),pulse(1:numel(idx)));
end

previousState = rng;
cleanupObj = onCleanup(@() rng(previousState)); %#ok<NASGU>
rng(opts.noiseSeed,'twister');
carrier = randn(nSample,1);
carrier = carrier-mean(carrier);
carrier = carrier/std(carrier);
soundWave = carrier.*envelope;

switch opts.normalizeMode
    case "rms"
        active = envelope>0;
        currentRMS = sqrt(mean(soundWave(active).^2));
        if currentRMS>0
            soundWave = soundWave/currentRMS*opts.targetRMS;
        end
    case "peak"
        currentPeak = max(abs(soundWave));
        if currentPeak>0
            soundWave = soundWave/currentPeak*opts.targetRMS;
        end
end
end
