function [wave, actualICIseqMs] = makeToneBurstTrain( ...
    ICIseqMs, frequencySeqHz, fs, options)
%MAKETONEBURSTTRAIN Synthesize a tone-burst train using mu.tbgen.
arguments
    ICIseqMs (:,1) double {mustBePositive, mustBeFinite}
    frequencySeqHz (:,1) double {mustBeNonnegative, mustBeFinite}
    fs (1,1) double {mustBePositive}
    options.pulseLenMs (1,1) double {mustBePositive} = 3
    options.rfTimeMs (1,1) double {mustBeNonnegative} = 1
    options.harmonics (:,1) double {mustBePositive} = 1
end
if numel(ICIseqMs) ~= numel(frequencySeqHz)
    error('makeToneBurstTrain:InputSizeMismatch', ...
        'ICIseqMs and frequencySeqHz must have the same number of elements.');
end
iciSec = ICIseqMs(:) * 1e-3;
[wave, ~, actualICIseqSec] = mu.tbgen( ...
    iciSec, iciSec, frequencySeqHz(:), fs, 'REG', ...
    'pulseLen', options.pulseLenMs * 1e-3, ...
    'rfTime', options.rfTimeMs * 1e-3, ...
    'harmonics', options.harmonics(:));
wave = double(wave(:));
actualICIseqMs = double(actualICIseqSec(:) * 1000);
end
