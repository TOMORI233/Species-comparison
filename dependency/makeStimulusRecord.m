function S = makeStimulusRecord(id, label, wave, options)
%MAKESTIMULUSRECORD Create a standardized stimulus record.
arguments
    id (1,1) string
    label (1,1) string
    wave (:,:) double
    options.iciSeqMs double = zeros(0,1)
    options.iciSeqLeftMs double = zeros(0,1)
    options.iciSeqRightMs double = zeros(0,1)
    options.timingSeqMs double = zeros(0,1)
    options.meta struct = struct()
end
S = struct();
S.id = id;
S.label = label;
S.wave = wave;
S.iciSeqMs = options.iciSeqMs(:);
S.iciSeqLeftMs = options.iciSeqLeftMs(:);
S.iciSeqRightMs = options.iciSeqRightMs(:);
S.timingSeqMs = options.timingSeqMs(:);
S.meta = options.meta;
end
