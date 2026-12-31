function RecordingApp(lang,book)
% RecordingApp('EN') or RecordingApp('CN'). MATLAB R2022b or later.
if nargin<1,lang='EN';end
home=fileparts(fileparts(mfilename('fullpath')));
if nargin<2,book=fullfile(mu.getlastpath(home, 1),'Docs','record.xlsx');end
book=char(book);cn=strcmpi(lang,'CN');
f=uifigure('Name','Species comparison','Position',[80 70 920 720]);
movegui(f, "center");
g=uigridlayout(f,[5 2]);g.RowHeight={38,255,185,40,30};
top=uigridlayout(g,[1 3]);top.Layout.Column=[1 2];top.ColumnWidth={130,'1x',100};top.Padding=[0 0 0 0];
uibutton(top,'Text',tr('Open Excel','选择 Excel'),'ButtonPushedFcn',@choose);
pathLabel=uilabel(top,'Text',book,'Interpreter','none');
uibutton(top,'Text',tr('中文','English'),'ButtonPushedFcn',@toggle);
h=struct;
section(1,tr('1   Sort / Block','1   排序与数据块'), ...
 {'id','raw','protocol','bad','dat','depth'}, ...
 {'Sort ID','BLOCKPATH','Protocol','Bad channels','datPath','Depth (µm)'}, ...
 {'Sort ID','数据路径','实验范式','当日坏道','数据文件路径','深度 (µm)'}, ...
 {'','','MSTI / Change / Offset',tr('none or 3,7','none 或 3,7'),tr('TDT: blank','TDT 留空'),tr('Blank if unknown','未知留空')});
section(2,tr('2   Sort / Probe preset','2   排序与电极预设'), ...
 {'tech','ap','code','width','site','probe'}, ...
 {'System','AP (Hz)','chNum code','Binary columns','Site / side','Probe / map'}, ...
 {'采集系统','AP (Hz)','chNum 代码','二进制列数','脑区及侧别','电极及通道图'}, ...
 {'TDT / RHD / NP','','','', 'AC-L','P01'});
p=uipanel(g,'Title',tr('3   Optional details','3   补充信息（选填）'));p.Layout.Column=[1 2];
q=uigridlayout(p,[3 4]);q.ColumnWidth={115,'1x',115,'1x'};
keys={'state','lfp','animal','dz','notes','operator'};
en={'State','LFP (Hz)','Animal','dz (µm)','Notes','Operator'};zh={'状态','LFP (Hz)','动物号','dz (µm)','备注','记录人'};
for j=1:6
 uilabel(q,'Text',tr(en{j},zh{j}), 'HorizontalAlignment', 'right');h.(keys{j})=uieditfield(q,'text','Placeholder',tr('Leave blank','默认留空'));
end
user=getenv('USERNAME');if isempty(user),user=getenv('USER');end
if isempty(user),user='unknown';end
h.operator.Placeholder=user;
bar=uigridlayout(g,[1 5]);bar.Layout.Column=[1 2];bar.Padding=[0 0 0 0];
buttons={tr('Pick Block','选择 Block'),tr('Load preset','加载预设'),tr('Save preset','保存预设'),tr('No bad channels','确认无坏道'),tr('Insert & save','插入并保存')};
for j=1:5,uibutton(bar,'Text',buttons{j},'ButtonPushedFcn',@(src,evt)runAction(find(strcmp(src.Text,buttons),1)));end
msg=uilabel(g,'Text','','Interpreter','none');msg.Layout.Column=[1 2];
fixed={'tech','ap','code','width','site','probe','lfp','dz','animal'};
try
 if isfile(fullfile(home,'Config','config.mat'))&&strcmp(book,fullfile(mu.getlastpath(home, 1),'Docs','record.xlsx')),preset(fullfile(home,'Config','config.mat'));end
 refreshBook();
catch e,msg.Text=e.message;end
 function t=tr(a,b)
 if cn,t=b;else,t=a;end
 end
 function section(col,title,fields,eng,chi,ph)
 panel=uipanel(g,'Title',title,'FontWeight','bold');panel.Layout.Row=2;panel.Layout.Column=col;
 grid=uigridlayout(panel,[6 2]);grid.ColumnWidth={125,'1x'};
 for m=1:6
  uilabel(grid,'Text',tr(eng{m},chi{m}), 'HorizontalAlignment', 'right');h.(fields{m})=uieditfield(grid,'text','Placeholder',ph{m});
 end
 end
 function toggle(~,~)
 if strcmp(uiconfirm(f,tr('Clear the form and switch language?','清空表单并切换语言？'),'Language','Options',{'OK','Cancel'},'CancelOption',2),'OK'),RecordingApp(tr('CN','EN'),book);delete(f);end
 end
 function refreshBook()
 [~,ids]=readStandard(book);h.id.Value=num2str(max([0;ids])+1);
 pathLabel.Text=book;pathLabel.Tooltip=book;
 msg.Text=sprintf(tr('%d saved rows. Close Excel before inserting.','已有 %d 行。插入前请关闭 Excel。'),numel(ids));
 end
 function choose(~,~)
 [n,d]=uigetfile('*.xlsx');if isequal(n,0),return,end
 try
  candidate=fullfile(d,n);readStandard(candidate);book=candidate;
  for kk=fieldnames(h)',h.(kk{1}).Value='';end
  refreshBook();
 catch e,uialert(f,e.message,tr('Check workbook','核对工作簿'));end
 end
 function preset(file)
 s=load(file,'config');assert(all(isfield(s.config,fixed)),tr('Invalid preset','预设字段不完整'));
 for ii=1:numel(fixed),k=fixed{ii};h.(k).Value=char(s.config.(k));end
 h.bad.Value='';msg.Text=file;
 end
 function runAction(i)
 try
 switch i
 case 1
  d=uigetdir(fileparts(book));if ischar(d),h.raw.Value=d;end
 case 2
  [n,d]=uigetfile('*.mat');if ischar(n),preset(fullfile(d,n));end
 case 3
  [n,d]=uiputfile('*.mat','MAT',fullfile(home,'config.mat'));if ~ischar(n),return,end
  config=struct;
  for ii=1:numel(fixed),k=fixed{ii};config.(k)=h.(k).Value;end
  save(fullfile(d,n),'config');msg.Text=fullfile(d,n);
 case 4
  h.bad.Value='none';
 case 5
  x=struct;
  for kk=fieldnames(h)',k=kk{1};x.(k)=strtrim(h.(k).Value);
   assert(isempty(regexp(x.(k),'^[=+@]|^-[^0-9]','once')),tr('Invalid first character','请检查字段首字符'));
  end
  if isempty(x.operator),x.operator=user;end
  for kk={'id','raw','protocol','bad','tech','ap','code','width','site','probe'}
   assert(~isempty(x.(kk{1})),[tr('Required field ','必填项 ') kk{1}]);
  end
  assert(any(strcmpi(x.tech,{'TDT','RHD','NP','Neuropixels','Neuropixel'})),tr('Unknown system','采集系统无效'));
  assert(strcmpi(x.tech,'TDT')||~isempty(x.dat),tr('datPath required','需要 datPath'));
  for kk={'id','ap','code','width','depth','lfp','dz'}
   k=kk{1};if isempty(x.(k)),continue,end
   v=str2double(x.(k));assert(isreal(v)&&isfinite(v)&&(v>0||strcmp(k,'depth')),['Invalid / 数值无效 ' k]);
   if any(strcmp(k,{'id','width'})),assert(v==fix(v)&&v<flintmax,'Integer required / 请填整数');end
   x.(k)=v;
  end
  bad='';
  if ~strcmpi(x.bad,'none')
   assert(~isempty(regexp(x.bad,'^\d+([,， ]+\d+)*$','once')),tr('Use 3,7 or none','请填 3,7 或 none'));
   z=sort(str2double(regexp(x.bad,'\d+','match')));
   assert(all(z>=1&z<=x.width)&&numel(unique(z))==numel(z),tr('Bad channel range or duplicate','坏道越界或重复'));
   if numel(z)>1,bad=['[' strjoin(cellstr(string(z)),',') ']'];else,bad=z;end
  end
  note=strtrim(strjoin({x.probe,x.animal,x.state,x.notes},' '));
  row={x.id,x.raw,x.protocol,x.dat,x.ap,x.lfp,x.site,x.depth,0,0,0,x.tech,x.code,bad,'',x.dz,'','',note};
  pos=insertRow(book,row,x);
  msg.Text=sprintf(tr('Saved row %d. Check ID before the next block.','已保存至第 %d 行。下一块请核对 ID。'),pos);
  for kk={'raw','dat','bad','protocol','notes'},h.(kk{1}).Value='';end
  if ischar(bad)&&~isempty(bad),msg.Text=[msg.Text tr(' Multi-channel list needs a compatible reader.',' 多坏道需兼容读取器。')];end
 end
 catch e,uialert(f,e.message,tr('Check entry','请核对'));end
 end
end

function [C,ids]=readStandard(file)
C=readcell(file,'Sheet',1);
H=strsplit('ID BLOCKPATH paradigm datPath SR_AP SR_LFP sitePos depth sort lfpExported spkExported recTech chNum badChannel cf dz ks_ChSel ks_ID comments');
T=repmat({'string'},1,19);T{1}='0';T([5 6 8 9 10 11 13 14 16])=repmat({'double'},1,9);
assert(size(C,2)==19&&size(C,1)>=2,'Expected 19 columns / 首表应为 19 列');
for j=1:numel(C)
 v=C{j};if isempty(v)||all(ismissing(v),'all'),C{j}='';elseif isstring(v),C{j}=char(v);end
end
assert(isequal(asText(C(1,:)),string(H))&&isequal(asText(C(2,:)),string(T)),'Check headers and types / 请检查表头和类型行');
ids=str2double(asText(C(3:end,1)));ids=ids(:);
assert(all(isfinite(ids)&ids>0&ids==fix(ids)),'Invalid ID or empty row / ID 无效或存在空行');
end

function pos=insertRow(file,row,x)
[folder,name]=fileparts(file);
assert(~isfile(fullfile(folder,['~$' name '.xlsx'])),'Close Excel / 请关闭 Excel');
backup=fullfile(folder,'History');if ~isfolder(backup),mkdir(backup);end
stamp=char(datetime('now','Format','yyyyMMdd_HHmmss_SSS'));
base=fullfile(backup,[name '_' stamp]);assert(~isfile([base '.xlsx']),'Retry / 请重试');
copyfile(file,[base '.xlsx']);
tmp=[tempname(folder) '.xlsx'];copyfile([base '.xlsx'],tmp);clean=onCleanup(@()removeTemp(tmp));
[C,ids]=readStandard(tmp);
archive=java.util.zip.ZipFile(tmp);closing=onCleanup(@()archive.close());
ent=archive.getEntry('xl/worksheets/sheet1.xml');
if ~isempty(ent)
 stream=archive.getInputStream(ent);reader=java.util.Scanner(stream,'UTF-8');reader.useDelimiter('\A');xml=char(reader.next());reader.close();
 assert(isempty(regexp(xml,'<(\w+:)?(f|mergeCell)(\s|>)','once')),'Plain data only / 请使用无公式、无合并单元格的记录表');
end
clear closing
for i=1:numel(ids)
 r=C(i+2,:);
 assert(~strcmpi(normpath(r{2},folder),normpath(x.raw,folder)),'Duplicate BLOCKPATH / 路径已登记');
 if ids(i)==x.id
  for k=[5 6 7 8 12 13 14 16]
   assert(strcmpi(string(r{k}),string(row{k})),['Group mismatch / 同组参数不同 ' C{1,k}]);
  end
  assert(~any(str2double(asText(r(9:11)))==1),'Processed ID. Use a new ID / 已处理组请使用新 ID');
 end
end
D=[C(3:end,:);row];n=size(D,1);
[~,ix]=sortrows([[ids;x.id] (1:n)'],[1 2]);D=D(ix,:);pos=find(ix==n)+2;
% Only the plain data rectangle on the first sheet is updated.
writecell(D,tmp,'Sheet',1,'Range','A3','AutoFitWidth',false);
[check,newids]=readStandard(tmp);
assert(issorted(newids)&&isequaln(asText(check(3:end,:)),asText(D))&&isequal(sheetnames(file),sheetnames(tmp)),'Verification failed / 回读不一致');
assert(isequal(bytes(file),bytes([base '.xlsx'])),'Workbook changed / 工作簿已变化');
log=struct('time',stamp,'row',pos,'book',name,'entry',x,'status','pending');
save([base '.mat'],'log');[ok,why]=movefile(tmp,file,'f');assert(ok,'%s',why);
log.status='saved';save([base '.mat'],'log');
end
function b=bytes(p)
fid=fopen(p,'rb');assert(fid>=0,'Read failed / 读取失败');c=onCleanup(@()fclose(fid));b=fread(fid,inf,'*uint8');
end
function y=normpath(p,folder)
p=char(p);if isempty(regexp(p,'^([A-Za-z]:|[\\/])','once')),p=fullfile(folder,p);end
y=char(java.io.File(p).getCanonicalPath());
end
function removeTemp(p)
if isfile(p),delete(p);end
end

function t=asText(c)
t=strings(size(c));
for i=1:numel(c)
 if ~isempty(c{i}),t(i)=string(c{i});end
end
end
