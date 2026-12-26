function [wave, actualICIseqMs] = makeClickTrain(ICIseqMs, fs, options)
%MAKECLICKTRAIN Synthesize a monopolar click train using mu.ctgen.
arguments
    ICIseqMs (:,1) double {mustBePositive, mustBeFinite}
    fs (1,1) double {mustBePositive}
    options.pulseLenMs (1,1) double {mustBePositive} = 0.2
end
iciSec = ICIseqMs(:) * 1e-3;
[wave, ~, actualICIseqSec] = mu.ctgen( ...
    iciSec, iciSec, fs, 'REG', ...
    'pulseLen', options.pulseLenMs * 1e-3);
wave = double(wave(:));
actualICIseqMs = double(actualICIseqSec(:) * 1000);
end
