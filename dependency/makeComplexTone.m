function [wave, actualDurationsMs] = makeComplexTone( ...
    frequencySeqHz, durationSeqMs, fs, options)
%MAKECOMPLEXTONE Synthesize a pure/complex tone using mu.tonegen.
arguments
    frequencySeqHz (:,1) double {mustBeNonnegative, mustBeFinite}
    durationSeqMs (:,1) double {mustBePositive, mustBeFinite}
    fs (1,1) double {mustBePositive}
    options.harmonics (:,1) double {mustBePositive} = 1
    options.rfTimeMs (1,1) double {mustBeNonnegative} = 1
    options.phaseOpt (1,1) string {mustBeMember(options.phaseOpt, ...
        ["continuous","reset"])} = "continuous"
end
if numel(frequencySeqHz) ~= numel(durationSeqMs)
    error('makeComplexTone:InputSizeMismatch', ...
        'frequencySeqHz and durationSeqMs must have the same number of elements.');
end
[wave, ~, actualDurationsSec] = mu.tonegen( ...
    frequencySeqHz(:), durationSeqMs(:) * 1e-3, fs, ...
    harmonics=options.harmonics(:), ...
    rfTime=options.rfTimeMs * 1e-3, ...
    rfOpt="both", normOpt=true, phaseOpt=options.phaseOpt);
wave = double(wave(:));
actualDurationsMs = double(actualDurationsSec(:) * 1000);
end
