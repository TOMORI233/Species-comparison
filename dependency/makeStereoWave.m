function [wave, leftICIseqMs, rightICIseqMs] = ...
    makeStereoWave(ipsiWave, contraWave, ipsiICIseqMs, contraICIseqMs, options)
%MAKESTEREOWAVE Map ipsilateral/contralateral signals to a stereo WAV.
arguments
    ipsiWave (:,1) double
    contraWave (:,1) double
    ipsiICIseqMs (:,1) double = zeros(0,1)
    contraICIseqMs (:,1) double = zeros(0,1)
    options.ipsiChannel (1,1) string ...
        {mustBeMember(options.ipsiChannel, ["left","right"])} = "left"
end
n = max(numel(ipsiWave), numel(contraWave));
ipsiWave(end+1:n,1) = 0;
contraWave(end+1:n,1) = 0;
if options.ipsiChannel == "left"
    wave = [ipsiWave, contraWave];
    leftICIseqMs = ipsiICIseqMs;
    rightICIseqMs = contraICIseqMs;
else
    wave = [contraWave, ipsiWave];
    leftICIseqMs = contraICIseqMs;
    rightICIseqMs = ipsiICIseqMs;
end
end
