%% Protocol 13 - Rat state-comparison acoustic stimuli (MSTI / Change / Offset)
% Based on Species-comparison Protocol_09, Protocol_10 and their exporter
% conventions; parameters from Rat_Anesthesia_MSTI_Change_Offset_Protocol_v1.0.
%
% One self-contained script; MATLAB R2021a+; no MATLABUtils dependency.
% Offline stimulus generation only. No connection to TDT or animal apparatus.
% WAV amplitudes are uncalibrated digital values, not acoustic SPL.
% Use the exact same output files for the two states.
%
% ICIseq_<ID>.txt: true onset-to-next-onset intervals (ms), Nclick-1 rows.
% First click is at t=0; no leading wait and NO terminal fake click interval.
% Repo makeClickTrain may include a terminal slot; this script records it
% separately in MAT (terminalToWaveEnd_ms, terminalToSweepEnd_ms).
% Check reader compatibility offline before using any output.
%
% All leaf folders have fewer than 10 WAVs. The 10 Change conditions are
% split into 6 short-base + 4 long-base conditions, randomized within each.
% Offset duration is one packed WAV, not six independent sweeps.
clearvars; clc;

%% Configuration
fs = 97656;
pulseLenMs = 0.2;
pulseSamples = floor(pulseLenMs*fs/1000);   % 19 samples; repo mu.ctgen convention
targetPeak = 0.98;                         % digital peak only, not calibrated
randomSeed = 2026;
nRepeat = 15;
writeFiles = true;                         % false = geometry/parameter checks only
codeRoot = fileparts(mfilename('fullpath'));
if isempty(codeRoot), codeRoot = pwd; end
[~,codeFolder] = fileparts(codeRoot);
if strcmpi(codeFolder,'Code') || isfolder(fullfile(codeRoot,'dependency'))
    projectRoot = fileparts(codeRoot);
else
    projectRoot = codeRoot;
end
outRoot = fullfile(projectRoot,'Stimuli','P13_RatAnesthesiaComparison');
rng(randomSeed,'twister');
cfg = struct('fs',fs,'pulseLenMs',pulseLenMs,'pulseSamples',pulseSamples, ...
    'actualPulseLenMs',pulseSamples/fs*1000,'targetPeak',targetPeak, ...
    'randomSeed',randomSeed,'writeFiles',writeFiles, ...
    'iciTextConvention',"next onset only; no initial or terminal dummy ICI", ...
    'levelStatus',"Uncalibrated digital stimuli; fixed pulse peak");
assert(pulseSamples>0);
summary = repmat(struct('protocol',"",'outDir',"",'nStimulus',0, ...
    'sweeptimeMs',0,'sweeploop',0,'totalDurationMs',0),0,1);

%% A. MSTI: preserve original 2 conditions, 6 sweeps each, 15 Dev/sweep
stdCounts = [7 6 9 5 8 4 10 7 5 8 6 10 4 9 7];
bgICI = 5; pairs = [6.3 4; 4 6.3];   % first condition in source order figure
stimuli = repmat(localEmpty(),0,1);
for k = 1:size(pairs,1)
    stdICI = pairs(k,1); devICI = pairs(k,2);
    % Each row: duration, ICI, role, group, preceding Std count.
    duration = 2000; icis = bgICI; roles = "LeadBG"; groups = 0; history = 0;
    for g = 1:numel(stdCounts)
        for j = 1:stdCounts(g)
            duration = [duration;300;300]; %#ok<AGROW>
            icis = [icis;stdICI;bgICI]; %#ok<AGROW>
            roles = [roles;"Std";"BG"]; %#ok<AGROW>
            groups = [groups;g;g]; history = [history;j-1;j]; %#ok<AGROW>
        end
        duration = [duration;300;300]; %#ok<AGROW>
        icis = [icis;devICI;bgICI]; %#ok<AGROW>
        roles = [roles;"Dev";"BG"]; %#ok<AGROW>
        groups = [groups;g;g]; history = [history;stdCounts(g);stdCounts(g)]; %#ok<AGROW>
    end
    duration = [duration;1000]; icis = [icis;bgICI];
    roles = [roles;"TailBG"]; groups = [groups;0]; history = [history;0];
    edges = localSamples([0;cumsum(duration)],fs);
    onsets = zeros(0,1);
    eventFirst = zeros(numel(duration),1); eventLast = eventFirst;
    eventCount = eventFirst;
    for j = 1:numel(duration)
        % Exact nominal block boundary; no duplicated boundary click.
        % Last onset must accommodate the entire pulse before next block.
        z = localGrid(icis(j),edges(j+1)-edges(j),cfg)+edges(j);
        eventFirst(j)=z(1); eventLast(j)=z(end); eventCount(j)=numel(z);
        onsets=[onsets;z]; %#ok<AGROW>
    end
    moduleTable = table((1:numel(duration)).',roles,groups,history,icis,duration, ...
        edges(1:end-1),edges(2:end),eventFirst,eventLast,eventCount, ...
        eventFirst/fs*1000,eventLast/fs*1000, ...
        'VariableNames',{'ModuleIndex','Role','Group','PrecedingStdCount', ...
        'NominalICI_ms','NominalDuration_ms','StartSample0','EndSampleExclusive0', ...
        'FirstOnsetSample0','LastOnsetSample0','ClickCount','FirstOnset_ms','LastOnset_ms'});
    assert(sum(roles=="Std")==105 && sum(roles=="Dev")==15);
    assert(sum(duration)==75000);
    id = sprintf('MSTI_BG5_Std%s_Dev%s',localTag(stdICI),localTag(devICI));
    meta = struct('module',"MSTI",'backgroundICI_ms',bgICI, ...
        'standardICI_ms',stdICI,'deviantICI_ms',devICI,'stdCounts',stdCounts, ...
        'nStd',105,'nDev',15,'moduleTable',moduleTable, ...
        'boundaryRule',"Nominal 300-ms modules, grids reset at module boundary; no duplicate pulse", ...
        'sourceStatus',"Reconstructed from source document; not original waveform");
    stimuli(end+1) = localRecord(id,onsets,edges(end),meta,cfg); %#ok<SAGROW>
end
params = struct('protocol',"MSTI",'stdCounts',stdCounts,'conditionPairs_ms',pairs, ...
    'nRepeatPerCondition',6,'restMs',6000);
order = repmat([1;2],6,1);
summary(end+1) = localExport(stimuli,order,81000,fullfile(outRoot,'A_MSTI'),params,cfg); %#ok<SAGROW>

%% B. Change response: two leaf folders, 6 + 4 conditions (<10 each)
conditionGroups = {[3 1;3 1.25;3 1.5;4 1;4 1.25;4 1.5], ...
                   [6 1;6 1.5;12 1;12 1.5]};
groupNames = ["ShortICI","LongICI"];
for g = 1:numel(conditionGroups)
    cond = conditionGroups{g};
    stimuli = repmat(localEmpty(),0,1);
    for k = 1:size(cond,1)
        i1 = cond(k,1); ratio = cond(k,2); i2 = i1*ratio;
        endS = localSamples(3000,fs);
        % Nearest realizable shared transition onset. Keep first ICI exact
        % in nominal time rather than introduce a short interval at 2 s.
        nPre = round(2000/i1);
        changeS = localSamples(nPre*i1,fs);
        pre = localSamples((0:nPre-1)'*i1,fs);
        if ratio==1
            % No-change: truly continuous regular grid (no phase reset).
            onsets = localGrid(i1,endS,cfg);
            assert(onsets(nPre+1)==changeS);
        else
            % Quantize absolute nominal times; avoid cumulative rounding.
            nPost = ceil(1001/i2)+2;
            post = localSamples(nPre*i1+(0:nPost)'*i2,fs);
            post = post(post+cfg.pulseSamples<=endS);
            assert(post(1)==changeS);
            onsets = [pre;post];
        end
        assert(sum(onsets==changeS)==1);
        id = sprintf('Change_I%s_D%s',localTag(i1),localTag(i2));
        meta = struct('module',"Change",'ICI1_ms',i1,'ICI2_ms',i2, ...
            'ratio',ratio,'nominalChange_ms',2000,'changeOnsetSample0',changeS, ...
            'actualChange_ms',changeS/fs*1000,'changeClickIndex',nPre+1, ...
            'isNoChange',ratio==1,'nominalDurationMs',3000);
        stimuli(end+1)=localRecord(id,onsets,endS,meta,cfg); %#ok<SAGROW>
    end
    order=localOrder(numel(stimuli),nRepeat,randomSeed+10+g);
    params=struct('protocol',"Change",'conditions_ICI1_ratio',cond, ...
        'nRepeatPerCondition',nRepeat,'nominalDurationMs',3000,'restMs',2000, ...
        'orderSeed',randomSeed+10+g);
    summary(end+1)=localExport(stimuli,order,5000,fullfile(outRoot,'B_Change',char(groupNames(g))),params,cfg); %#ok<SAGROW>
end

%% C1. Offset - Different ICI
ICIlist = [2 4 8 16 32 128];
durationMs=2500;
stimuli=repmat(localEmpty(),0,1);
for ici=ICIlist
    endS=localSamples(durationMs,fs);
    onsets=localGrid(ici,endS,cfg);
    % Fixed 2500-ms waveform slot; actual acoustic offset is the end
    % of the final pulse (recorded separately, especially important for 128 ms).
    meta=struct('module',"DifferentICI",'ICI_ms',ici,'nominalDurationMs',durationMs);
    stimuli(end+1)=localRecord(sprintf('DifferentICI_%gms',ici),onsets,endS,meta,cfg); %#ok<SAGROW>
end
params=struct('protocol',"DifferentICI",'ICI_ms',ICIlist,'nominalDurationMs',durationMs, ...
    'nRepeatPerCondition',nRepeat,'restMs',2000,'orderSeed',randomSeed+21);
summary(end+1)=localExport(stimuli,localOrder(numel(stimuli),nRepeat,randomSeed+21), ...
    4500,fullfile(outRoot,'C_Offset','C1_DifferentICI'),params,cfg); %#ok<SAGROW>

%% C2. Offset - Different duration: packed, ascending N
ici=4;
clickNumbers=[1 4 16 64 256 512];
restICI_ms=2000;
restS=localSamples(restICI_ms,fs);
onsets=zeros(0,1); cursor=0;
nBlock=numel(clickNumbers);
firstS=zeros(nBlock,1); lastS=firstS; offsetS=firstS;
firstIndex=firstS; lastIndex=firstS; nextS=firstS;
for k=1:nBlock
    nClick=clickNumbers(k);
    block=cursor+localSamples((0:nClick-1)'*ici,fs);
    assert(numel(block)==nClick);
    firstIndex(k)=numel(onsets)+1;
    lastIndex(k)=numel(onsets)+nClick;
    firstS(k)=block(1); lastS(k)=block(end);
    offsetS(k)=lastS(k)+pulseSamples;
    onsets=[onsets;block]; %#ok<AGROW>
    % As in the repository packed helper: 2000 ms ONSET-to-ONSET
    % across sub-blocks. No 2000-ms interval at file start.
    cursor=block(end)+restS;
    nextS(k)=cursor;
end
% N=1 first: the first true ICI is 2000 ms, from the t=0 click to
% the next block. It is NOT a leading delay before the first click.
assert(onsets(1)==0 && numel(onsets)==sum(clickNumbers));
assert(onsets(2)-onsets(1)==restS);
assert(all(firstS(2:end)-lastS(1:end-1)==restS));
assert(all(lastIndex-firstIndex+1==clickNumbers(:)));
packedEndS=cursor;                      % includes final full rest interval
sweepS=localSamples(16000,fs);           % conservative fixed period
assert(packedEndS<=sweepS);
patternInfo=table((1:nBlock)',clickNumbers(:),firstIndex,lastIndex,firstS,lastS,offsetS, ...
    nextS,firstS/fs*1000,lastS/fs*1000,offsetS/fs*1000, ...
    (offsetS-firstS)/fs*1000,repmat((restS-pulseSamples)/fs*1000,nBlock,1), ...
    'VariableNames',{'BlockIndex','ClickNumber','FirstClickIndex','LastClickIndex', ...
    'FirstOnsetSample0','LastOnsetSample0','OffsetSampleExclusive0', ...
    'NextNominalOnsetSample0','FirstOnset_ms','LastOnset_ms','Offset_ms', ...
    'AcousticDuration_ms','SilenceAfterLastPulse_ms'});
meta=struct('module',"DifferentDuration",'ICI_ms',ici,'clickNumbers',clickNumbers, ...
    'patternInfo',patternInfo,'restICI_ms',restICI_ms,'packedIntervalConvention',"onset-to-onset", ...
    'packedDuration_ms',packedEndS/fs*1000,'outerRest_ms',(sweepS-packedEndS)/fs*1000);
stimuli=localRecord('DifferentDuration_I4_Packed',onsets,packedEndS,meta,cfg);
params=struct('protocol',"DifferentDuration",'ICI_ms',ici,'clickNumbers',clickNumbers, ...
    'restICI_ms',restICI_ms,'nRepeatPerCondition',nRepeat,'restMs',(sweepS-packedEndS)/fs*1000);
summary(end+1)=localExport(stimuli,ones(nRepeat,1),16000, ...
    fullfile(outRoot,'C_Offset','C2_DifferentDuration'),params,cfg); %#ok<SAGROW>

%% C3. Offset - Effective Window
muMs=4; sigmaMs=muMs/2;  % v1.0 specification: SD, not variance
lastNvalues=[4 12 36 108 324 inf];
endS=localSamples(2500,fs);
stimuli=repmat(localEmpty(),0,1);
rng(randomSeed+31,'twister');
for lastN=lastNvalues
    if isinf(lastN)
        % Whole regular reference uses same first-onset alignment as C1.
        onsets=localGrid(muMs,endS,cfg);
        transitionS=0; regularStartIndex=1;
        histICI=zeros(0,1); tailLabel='ControlInf';
    else
        % Keep the same last pulse and exact nominal waveform slot as the
        % all-regular 4-ms reference. Fix the transition to the beginning
        % of the final N-click regular tail, with one shared boundary click.
        ref=localGrid(muMs,endS,cfg);
        assert(lastN<=numel(ref));
        tail=ref(end-lastN+1:end);
        transitionS=tail(1);
        [history,histICI]=localGaussianHistory(transitionS,muMs,sigmaMs,cfg);
        % History contains t=0 and the transition; do NOT duplicate shared click.
        onsets=[history(1:end-1);tail];
        regularStartIndex=numel(history);
        assert(numel(onsets)-regularStartIndex+1==lastN);
        assert(sum(onsets==transitionS)==1);
        tailLabel=sprintf('N%d',lastN);
    end
    meta=struct('module',"EffectiveWindow",'meanICI_ms',muMs,'sigma_ms',sigmaMs, ...
        'variance_ms2',sigmaMs^2,'lastRegularN',lastN,'nominalDurationMs',2500, ...
        'regularStartClickIndex',regularStartIndex,'transitionOnsetSample0',transitionS, ...
        'actualTransition_ms',transitionS/fs*1000,'historyICI_ms',histICI, ...
        'randomSeed',randomSeed+31,'samplingRule',"Truncated Gaussian, rescaled to exact transition duration");
    if ~isempty(histICI)
        meta.actualHistoryMean_ms=mean(histICI);
        meta.actualHistorySD_ms=std(histICI);
    else
        meta.actualHistoryMean_ms=NaN; meta.actualHistorySD_ms=NaN;
    end
    stimuli(end+1)=localRecord(sprintf('EffectiveWindow_M4_%s',tailLabel), ...
        onsets,endS,meta,cfg); %#ok<SAGROW>
end
params=struct('protocol',"EffectiveWindow",'meanICI_ms',muMs,'sigma_ms',sigmaMs, ...
    'lastRegularN',lastNvalues,'nominalDurationMs',2500,'restMs',2000, ...
    'historySeed',randomSeed+31,'orderSeed',randomSeed+32,'nRepeatPerCondition',nRepeat);
summary(end+1)=localExport(stimuli,localOrder(numel(stimuli),nRepeat,randomSeed+32), ...
    4500,fullfile(outRoot,'C_Offset','C3_EffectiveWindow'),params,cfg); %#ok<SAGROW>

%% Summary / verification
sweepSummary=struct2table(summary);
totalDurationMs=sum(sweepSummary.totalDurationMs);
nSweeps=sum(sweepSummary.sweeploop);
remainingBudgetMs=3600000-totalDurationMs;
assert(nSweeps==357,'Unexpected sweep count.');
assert(abs(totalDurationMs-2772000)<1e-6,'Unexpected total duration.');
assert(sum(sweepSummary.nStimulus)==25,'Unexpected number of stimulus templates.');
assert(all(sweepSummary.nStimulus<10),'TDT file limit violated.');
disp(sweepSummary(:,{'protocol','nStimulus','sweeptimeMs','sweeploop','totalDurationMs'}));
fprintf('\nTOTAL: %d sweeps | %.0f ms = %d min %02d s\n', ...
    nSweeps,totalDurationMs,floor(totalDurationMs/60000),mod(round(totalDurationMs/1000),60));
fprintf('Remaining arithmetic budget below 1 h: %.0f ms (not a safe anesthesia time).\n',remainingBudgetMs);
if writeFiles
    writetable(sweepSummary,fullfile(outRoot,'sweep_summary.csv'));
    save(fullfile(outRoot,'generation_parameters.mat'),'cfg','sweepSummary', ...
        'totalDurationMs','nSweeps','remainingBudgetMs','-v7.3');
end
fprintf('All offline geometry checks passed. Output: %s\n',outRoot);

%% Local helpers
function s=localSamples(ms,fs)
s=round(double(ms)*fs/1000);
end

function tag=localTag(x)
tag=strrep(sprintf('%g',x),'.','p');
end

function z=localGrid(ici,durS,cfg)
% Start at sample 0. Absolute cumulative rounding avoids long-term drift.
nMax=ceil(durS/(ici*cfg.fs/1000));
z=localSamples((0:nMax)'*ici,cfg.fs);
z=z(z+cfg.pulseSamples<=durS);
assert(~isempty(z) && z(1)==0);
end

function [history,iciActual]=localGaussianHistory(targetS,muMs,sigmaMs,cfg)
% Draw legal positive intervals from a truncated Gaussian. Fix their sum
% by one shared factor (conditioning on the transition duration).
% Accept only if the final quantized intervals still meet the legal range.
targetMs=targetS/cfg.fs*1000;
n=max(1,round(targetMs/muMs));
lowerMs=0.5; upperMs=muMs+3*sigmaMs;
for attempt=1:1000
    x=muMs+sigmaMs*randn(n,1);
    bad=x<lowerMs | x>upperMs;
    while any(bad)
        x(bad)=muMs+sigmaMs*randn(nnz(bad),1);
        bad=x<lowerMs | x>upperMs;
    end
    x=x*(targetMs/sum(x));
    history=localSamples([0;cumsum(x)],cfg.fs);
    history(end)=targetS;
    ds=diff(history);
    iciActual=ds/cfg.fs*1000;
    if all(ds>=cfg.pulseSamples) && all(iciActual>=lowerMs) && all(iciActual<=upperMs)
        assert(history(1)==0 && history(end)==targetS);
        return
    end
end
error('Protocol13:GaussianHistory','Unable to generate a valid constrained Gaussian history.');
end

function S=localEmpty()
S=struct('id',"",'onsets',zeros(0,1),'nSamples',0,'meta',struct());
end

function S=localRecord(id,onsets,nSamples,meta,cfg)
onsets=double(onsets(:));
assert(~isempty(onsets) && onsets(1)==0,'First click must occur at sample 0.');
assert(all(isfinite(onsets)) && all(onsets==round(onsets)));
assert(all(diff(onsets)>=cfg.pulseSamples),'Overlapping or duplicate clicks.');
assert(onsets(end)+cfg.pulseSamples<=nSamples,'Pulse exceeds waveform slot.');
assert(nSamples==round(nSamples));
S=struct('id',string(id),'onsets',onsets,'nSamples',nSamples,'meta',meta);
end

function order=localOrder(nStim,nRepeat,seed)
rng(seed,'twister');
order=repelem((1:nStim)',nRepeat);
order=order(randperm(numel(order)));
order=order(:);
end

function summary=localExport(stimuli,order,periodMs,outDir,params,cfg)
% Export the repo's file layout while keeping exact onset/terminal geometry.
% WAV is the stimulus slot only; configured period includes external rest.
fs=cfg.fs; nStimulus=numel(stimuli); order=order(:);
assert(nStimulus<10 && all(order>=1 & order<=nStimulus & order==round(order)));
counts=accumarray(order,1,[nStimulus,1]);
assert(all(counts==params.nRepeatPerCondition),'Unbalanced condition repetitions.');
periodS=localSamples(periodMs,fs);
sweeptimeMs=periodS/fs*1000;
sweeploop=numel(order);
totalDurationMs=sweeptimeMs*sweeploop;
params.fs=fs; params.nStimulusConditions=nStimulus; params.nTrials=sweeploop;
params.sweeptimeMs=sweeptimeMs; params.pulseSamples=cfg.pulseSamples;
params.pulseLenMs=cfg.actualPulseLenMs; params.targetPeak=cfg.targetPeak;
params.isCalibrated=false; params.bitsPerSample=24; params.iciTextConvention=cfg.iciTextConvention;
template=struct('id',"",'label',"",'waveFile',"",'nSamples',0,'durationMs',0, ...
    'peakBeforeExport',cfg.targetPeak,'scaleFactor',1,'iciSeqMs',zeros(0,1), ...
    'iciSeqLeftMs',zeros(0,1),'iciSeqRightMs',zeros(0,1),'timingSeqMs',zeros(0,1), ...
    'nClick',0,'nIntervals',0,'clickOnsetSamples0',zeros(0,1), ...
    'clickOnsetMs',zeros(0,1),'acousticOffset_ms',0,'terminalToWaveEnd_ms',0, ...
    'terminalToSweepEnd_ms',0,'meta',struct());
stimulusInfo=repmat(template,nStimulus,1);
patternInfo=cell(nStimulus,1);
if cfg.writeFiles
    if ~isfolder(outDir), mkdir(outDir); end
    existing=dir(fullfile(outDir,'*.wav'));
    expected=[stimuli.id]+".wav";
    assert(all(ismember(string({existing.name}),expected)), ...
        'Unexpected WAV files in output directory; use a clean folder.');
end
for k=1:nStimulus
    S=stimuli(k); z=S.onsets;
    assert(S.nSamples<=periodS,'Waveform exceeds sweep period.');
    ds=diff(z); ici=ds/fs*1000;
    assert(numel(ici)==numel(z)-1);
    assert(isequal([0;cumsum(round(ici*fs/1000))],z));
    fileID=char(S.id); waveFile=string([fileID '.wav']);
    if cfg.writeFiles
        wave=zeros(S.nSamples,1,'single');
        % Fill the pulse samples vectorially; sample0 positions -> MATLAB 1-based.
        for q=1:cfg.pulseSamples
            wave(z+q)=single(cfg.targetPeak);
        end
        audiowrite(fullfile(outDir,char(waveFile)),wave,fs,'BitsPerSample',24);
        file=fullfile(outDir,['ICIseq_' fileID '.txt']);
        fid=fopen(file,'w');
        assert(fid~=-1,'Cannot open ICI file: %s',file);
        cleaner=onCleanup(@() fclose(fid));
        fprintf(fid,'%.12f\n',ici);
        clear cleaner
        % Read back the text file and verify every interval against the sample grid.
        check=readmatrix(file);
        assert(isequal(round(check(:)*fs/1000),ds),'ICI text round-trip failed.');
        info=audioinfo(fullfile(outDir,char(waveFile)));
        assert(info.TotalSamples==S.nSamples && info.SampleRate==fs,'WAV geometry mismatch.');
        clear wave
    end
    stimulusInfo(k).id=S.id; stimulusInfo(k).label=S.id;
    stimulusInfo(k).waveFile=waveFile; stimulusInfo(k).nSamples=S.nSamples;
    stimulusInfo(k).durationMs=S.nSamples/fs*1000;
    stimulusInfo(k).iciSeqMs=ici;
    stimulusInfo(k).nClick=numel(z); stimulusInfo(k).nIntervals=numel(ds);
    stimulusInfo(k).clickOnsetSamples0=z; stimulusInfo(k).clickOnsetMs=z/fs*1000;
    stimulusInfo(k).acousticOffset_ms=(z(end)+cfg.pulseSamples)/fs*1000;
    stimulusInfo(k).terminalToWaveEnd_ms=(S.nSamples-z(end))/fs*1000;
    stimulusInfo(k).terminalToSweepEnd_ms=(periodS-z(end))/fs*1000;
    stimulusInfo(k).meta=S.meta;
    if isfield(S.meta,'patternInfo'), patternInfo{k}=S.meta.patternInfo;
    else, patternInfo{k}=struct([]); end
end
repeatIndex=zeros(sweeploop,1); seen=zeros(nStimulus,1);
for t=1:sweeploop
    seen(order(t))=seen(order(t))+1; repeatIndex(t)=seen(order(t));
end
stimulusIndex=order;
stimulusID=reshape([stimulusInfo(order).id],[],1);
waveFile=reshape([stimulusInfo(order).waveFile],[],1);
trialDurationMs=reshape([stimulusInfo(order).durationMs],[],1);
restDurationMs=sweeptimeMs-trialDurationMs;
assert(all(restDurationMs>=0));
orderTable=table((1:sweeploop)',stimulusIndex,stimulusID,repeatIndex, ...
    waveFile,trialDurationMs,restDurationMs, ...
    'VariableNames',{'TrialIndex','StimulusIndex','StimulusID','RepeatIndex','WaveFile', ...
    'StimulusDuration_ms','RestDuration_ms'});
if cfg.writeFiles
    writematrix(stimulusIndex,fullfile(outDir,'order.txt'));
    writetable(orderTable,fullfile(outDir,'order_details.csv'));
    save(fullfile(outDir,'generation_parameters.mat'),'params','stimulusInfo', ...
        'patternInfo','orderTable','fs','sweeptimeMs','sweeploop','totalDurationMs','-v7.3');
end
fprintf('\n%s\n',outDir);
fprintf('sweeptime(ms) * sweeploop = %.3f * %d = %.3f ms (%.3f min)\n', ...
    sweeptimeMs,sweeploop,totalDurationMs,totalDurationMs/60000);
summary=struct('protocol',string(params.protocol),'outDir',string(outDir), ...
    'nStimulus',nStimulus,'sweeptimeMs',sweeptimeMs,'sweeploop',sweeploop, ...
    'totalDurationMs',totalDurationMs);
end
