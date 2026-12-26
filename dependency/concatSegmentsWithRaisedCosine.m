function wave = concatSegmentsWithRaisedCosine(segments, fs, rampDurationMs)
%CONCATSEGMENTSWITHRAISEDCOSINE Concatenate segments with edge ramps.
%
% Length-preserving raised-cosine boundary smoothing. The ramp is capped at
% half of each segment duration, including the shortest TCI segments.
arguments
    segments cell
    fs (1,1) double {mustBePositive}
    rampDurationMs (1,1) double {mustBeNonnegative}
end
if isempty(segments)
    wave = zeros(0,1);
    return;
end
for iSeg = 1:numel(segments)
    x = double(segments{iSeg}(:));
    nRamp = min(round(rampDurationMs*1e-3*fs),floor(numel(x)/2));
    if nRamp > 1
        ramp = 0.5-0.5*cos(pi*(0:nRamp-1)'/(nRamp-1));
        x(1:nRamp) = x(1:nRamp).*ramp;
        x(end-nRamp+1:end) = x(end-nRamp+1:end).*flipud(ramp);
    end
    segments{iSeg} = x;
end
wave = vertcat(segments{:});
end
