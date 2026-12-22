{ HAM Sky Term - packet radio terminal for amateur satellites
  Copyright (C) 2026 IV3ZXF

  This program is free software: you can redistribute it and/or modify
  it under the terms of the GNU General Public License as published by
  the Free Software Foundation, either version 3 of the License, or
  (at your option) any later version.

  This program is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
  GNU General Public License for more details.

  You should have received a copy of the GNU General Public License
  along with this program.  If not, see <https://www.gnu.org/licenses/>. }

unit amsatform01;

{$mode ObjFPC}{$H+}

{ Reports to status.amsat.org: list, preparation and sending.
  A report is sent when the operator presses SEND or, in automatic mode with
  "send immediately" checked, as soon as it is prepared (it is saved first). }

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls,
  Grids, Contnrs, amsatstatus01, netpost01;

type

  { TForm_Amsat }

  TForm_Amsat = class(TForm)
    bt_now: TButton;
    bt_addrep: TButton;
    bt_sendrep: TButton;
    bt_discard: TButton;
    cb_newsat: TComboBox;
    cb_newtype: TComboBox;
    cb_type: TComboBox;
    e_newtime: TEdit;
    GroupBox1: TGroupBox;
    GroupBox2: TGroupBox;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    l_mode: TLabel;
    l_detail: TLabel;
    Memo1: TMemo;
    Panel1: TPanel;
    sg_rep: TStringGrid;
    procedure bt_addrepClick(Sender: TObject);
    procedure bt_discardClick(Sender: TObject);
    procedure bt_nowClick(Sender: TObject);
    procedure bt_sendrepClick(Sender: TObject);
    procedure cb_typeSelect(Sender: TObject);
    procedure FormActivate(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure sg_repSelection(Sender: TObject; aCol, aRow: Integer);
  private
    reports:TObjectList;
    httpa:TPostThread;
    next_id:integer;
    filling:boolean;
    log_error_shown:boolean;

    // satellite passes : name and time of the last frame heard
    pass_name:array of string;
    pass_time:array of tdatetime;

    function selected:TAmsatReport;
    function find_report(id:integer):TAmsatReport;
    function new_report(const sat,amsatname,rtype:string;t:tdatetime;auto:boolean):TAmsatReport;
    function same_period(r:TAmsatReport):TAmsatReport;
    function station_ok:boolean;
    function pass_index(const z:string):integer;
    procedure store_passes;
    procedure load_passes;
    procedure store_reports;
    procedure load_reports;
    procedure show_reports;
    procedure show_selected;
    procedure fill_satellites;
    procedure add_log(const z:string);
    procedure error_box(const z:string);
    function send_report(r:TAmsatReport;interactive:boolean):boolean;
    procedure result_event(job:TPostJob;res:t_post_result);
  public
    procedure sat_heard(satidx:integer;digipeated:boolean;utc:tdatetime);
    function status_text:string;
    procedure timer_tick;
    procedure shutdown;
  end;

var
  Form_Amsat: TForm_Amsat;

implementation

{$R *.lfm}

uses hamskyterm01,hamskysetup01,viaform01,LazSysUtils,lcltype;

const
  MAX_OLD_REPORTS = 100;       // finished reports kept in the list

{ TForm_Amsat }

procedure TForm_Amsat.FormCreate(Sender: TObject);
begin
 reports:=TObjectList.Create(true);
 next_id:=1;
 filling:=false;
 log_error_shown:=false;
 load_passes;
 load_reports;
 show_reports;
 bt_nowClick(nil);
 // the thread starts with the first report sent
 httpa:=nil;
end;

procedure TForm_Amsat.FormDestroy(Sender: TObject);
begin
 reports.Free;
end;

procedure TForm_Amsat.FormShow(Sender: TObject);
begin
 bt_nowClick(nil);
end;

procedure TForm_Amsat.FormActivate(Sender: TObject);
begin
 fill_satellites;
end;

procedure TForm_Amsat.error_box(const z:string);
begin
 application.MessageBox(pchar(z),'AMSAT status',mb_iconstop);
end;

{ Every report and every result goes to the window and to the log file }
procedure TForm_Amsat.add_log(const z:string);
var w,e:string;
begin
 w:=amsat_time(NowUTC)+' '+z;
 while Memo1.Lines.Count>MAX_LOG_LINES do Memo1.Lines.Delete(0);
 Memo1.Lines.Add(w);
 e:=write_log('amsat_status.log',w);
 if (e<>'') and (not log_error_shown) then
  begin
   log_error_shown:=true;
   Memo1.Lines.Add('The log file cannot be written: '+e);
  end;
end;

{ --- satellite passes --- }

function TForm_Amsat.pass_index(const z:string):integer;
var k:integer;
begin
 for k:=0 to high(pass_name) do if pass_name[k]=z then exit(k);
 k:=length(pass_name);
 setlength(pass_name,k+1);
 setlength(pass_time,k+1);
 pass_name[k]:=z;
 pass_time[k]:=0;
 pass_index:=k;
end;

procedure TForm_Amsat.store_passes;
var k,n:integer;
begin
 with form1.xp1 do
  begin
   DeletePath('amsat/passes');
   n:=0;
   for k:=0 to high(pass_name) do if abs(NowUTC-pass_time[k])*86400<=AMSAT_PASS_GAP_SEC then
    begin
     inc(n);
     SetValue('amsat/passes/p'+inttostr(n)+'/name',pass_name[k]);
     SetValue('amsat/passes/p'+inttostr(n)+'/time',amsat_show_time(pass_time[k]));
    end;
   SetValue('amsat/passes/count',n);
  end;
end;

procedure TForm_Amsat.load_passes;
var k,n:integer;
    t:tdatetime;
    z:string;
begin
 with form1.xp1 do
  for k:=1 to GetValue('amsat/passes/count',0) do
   begin
    z:=GetValue('amsat/passes/p'+inttostr(k)+'/name','');
    if (z<>'') and amsat_parse_time(GetValue('amsat/passes/p'+inttostr(k)+'/time',''),t) then
     begin
      n:=pass_index(z);      // it can move the arrays: not inside the next line
      pass_time[n]:=t;
     end;
   end;
end;

{ Called for each valid frame received from a satellite of the list.
  In automatic mode it prepares one report for each pass }
procedure TForm_Amsat.sat_heard(satidx:integer;digipeated:boolean;utc:tdatetime);
var k:integer;
    sat,amsatname,key,rtype:string;
    new_pass,heard_done,tel_sent,modified:boolean;
    r:TAmsatReport;
begin
 if not (f_setup.cb_amsat_on.Checked and (f_setup.rg_amsat_mode.ItemIndex=1)) then exit;

 sat:=Form_Via.getSatName(satidx);
 amsatname:=Form_Via.getAmsatName(satidx);
 key:=amsatname;
 if key='' then key:='('+sat+')';

 k:=pass_index(key);
 new_pass:=abs(utc-pass_time[k])*86400>AMSAT_PASS_GAP_SEC;
 pass_time[k]:=utc;

 if digipeated then rtype:=AMSAT_HEARD else rtype:=AMSAT_TELEMETRY;

 if not new_pass then
  begin
   if not digipeated then exit;
   // telemetry first, then a digipeated frame: the digipeater works
   heard_done:=false;
   tel_sent:=false;
   modified:=false;
   for k:=0 to reports.Count-1 do
    begin
     r:=TAmsatReport(reports[k]);
     if (not r.auto_type) or (r.amsat_name<>amsatname) or
        (abs(utc-r.time_utc)*86400>AMSAT_PASS_GAP_SEC) then continue;
     if r.report=AMSAT_HEARD then
      begin
       if r.state<>as_rejected then heard_done:=true;
      end else
     if r.report=AMSAT_TELEMETRY then
      begin
       if r.state=as_ready then
        begin
         r.report:=AMSAT_HEARD;
         r.time_utc:=utc;
         heard_done:=true;
         modified:=true;
         add_log(sat+': digipeated frame heard, the report is now "'+AMSAT_HEARD+'"');
         // send_report does not remove reports from the list: safe inside the loop
         if f_setup.amsat_send_now and (not r.pending) then send_report(r,false);
        end else
       if r.state in [as_queued,as_sent] then tel_sent:=true;
      end;
    end;
   // store_reports can delete old reports: never inside the loop
   if modified then
    begin
     store_reports;
     show_reports;
    end;
   // immediate sending: "Telemetry Only" is already at AMSAT, send "Heard" too
   if f_setup.amsat_send_now and tel_sent and (not heard_done) then
    begin
     r:=new_report(sat,amsatname,AMSAT_HEARD,utc,true);
     add_log(sat+': digipeated frame heard, report prepared, "'+AMSAT_HEARD+'" as '+amsatname+' '+amsat_time(utc));
     store_reports;
     send_report(r,false);
     store_reports;
     show_reports;
    end;
   exit;
  end;

 store_passes;

 if amsatname='' then
  begin
   add_log(sat+': heard, no report because the AMSAT NAME is empty in the satellite list');
   exit;
  end;
 if not amsat_call_ok(amsat_basecall(form1.mycall)) then
  begin
   add_log(sat+': heard, no report because your callsign is not set');
   exit;
  end;

 r:=new_report(sat,amsatname,rtype,utc,true);
 if same_period(r)<>nil then
  begin
   reports.Remove(r);
   exit;
  end;
 add_log(sat+': report prepared, "'+rtype+'" as '+amsatname+' '+amsat_time(utc));
 // saved first, then sent if the operator wants it immediately
 store_reports;
 if f_setup.amsat_send_now then
  begin
   send_report(r,false);
   store_reports;
  end;
 show_reports;
end;

{ --- list of reports --- }

function TForm_Amsat.new_report(const sat,amsatname,rtype:string;t:tdatetime;auto:boolean):TAmsatReport;
var r:TAmsatReport;
begin
 r:=TAmsatReport.Create;
 r.id:=next_id;
 inc(next_id);
 r.state:=as_ready;
 r.sat:=sat;
 r.amsat_name:=amsatname;
 r.report:=rtype;
 r.time_utc:=t;
 r.callsign:=amsat_basecall(form1.mycall);
 r.grid:=f_setup.my_grid;
 r.note:='';
 r.auto_type:=auto;
 reports.Add(r);
 new_report:=r;
end;

function TForm_Amsat.find_report(id:integer):TAmsatReport;
var k:integer;
begin
 find_report:=nil;
 for k:=0 to reports.Count-1 do if TAmsatReport(reports[k]).id=id then exit(TAmsatReport(reports[k]));
end;

{ Newest report of the same satellite, call and 15 minutes period.
  AMSAT keeps only one report for each of them }
function TForm_Amsat.same_period(r:TAmsatReport):TAmsatReport;
var k:integer;
    w:TAmsatReport;
begin
 same_period:=nil;
 for k:=reports.Count-1 downto 0 do
  begin
   w:=TAmsatReport(reports[k]);
   if (w<>r) and (w.state<>as_rejected) and (w.amsat_name=r.amsat_name) and
      (w.callsign=r.callsign) and (amsat_slot(w.time_utc)=amsat_slot(r.time_utc)) then exit(w);
  end;
end;

procedure TForm_Amsat.store_reports;
var k,old:integer;
    p:string;
begin
 old:=0;
 for k:=reports.Count-1 downto 0 do
  if TAmsatReport(reports[k]).state in [as_sent,as_rejected] then
   begin
    inc(old);
    if old>MAX_OLD_REPORTS then reports.Delete(k);
   end;

 with form1.xp1 do
  begin
   DeletePath('amsat/reports');
   SetValue('amsat/reports/count',reports.Count);
   for k:=0 to reports.Count-1 do with TAmsatReport(reports[k]) do
    begin
     p:='amsat/reports/r'+inttostr(k+1)+'/';
     SetValue(p+'state',ord(state));
     SetValue(p+'sat',sat);
     SetValue(p+'amsatname',amsat_name);
     SetValue(p+'report',report);
     SetValue(p+'time',amsat_show_time(time_utc));
     SetValue(p+'call',callsign);
     SetValue(p+'grid',grid);
     SetValue(p+'note',note);
     SetValue(p+'autotype',auto_type);
    end;
  end;
 form1.save_settings;
end;

procedure TForm_Amsat.load_reports;
var k,st:integer;
    p:string;
    t:tdatetime;
    r:TAmsatReport;
begin
 with form1.xp1 do for k:=1 to GetValue('amsat/reports/count',0) do
  begin
   p:='amsat/reports/r'+inttostr(k)+'/';
   st:=GetValue(p+'state',-1);
   if (st<ord(low(t_amsat_state))) or (st>ord(high(t_amsat_state))) then continue;
   if not amsat_parse_time(GetValue(p+'time',''),t) then continue;
   r:=TAmsatReport.Create;
   r.id:=next_id;
   inc(next_id);
   r.state:=t_amsat_state(st);
   r.sat:=GetValue(p+'sat','');
   r.amsat_name:=GetValue(p+'amsatname','');
   r.report:=GetValue(p+'report','');
   r.time_utc:=t;
   r.callsign:=GetValue(p+'call','');
   r.grid:=GetValue(p+'grid','');
   r.note:=GetValue(p+'note','');
   r.auto_type:=GetValue(p+'autotype',false);
   if r.state=as_queued then
    begin
     // the program ended in the middle of the transmission
     r.state:=as_unknown;
     r.note:='program closed while sending, check the AMSAT page';
    end;
   reports.Add(r);
  end;
end;

procedure TForm_Amsat.show_reports;
var k,id:integer;
    r:TAmsatReport;
begin
 id:=0;
 r:=selected;
 if r<>nil then id:=r.id;
 filling:=true;
 with sg_rep do
  begin
   RowCount:=reports.Count+1;
   for k:=0 to reports.Count-1 do
    begin
     r:=TAmsatReport(reports[k]);
     Cells[0,k+1]:=DESC_AMSAT_STATE[r.state];
     Cells[1,k+1]:=r.sat;
     Cells[2,k+1]:=r.amsat_name;
     Cells[3,k+1]:=r.report;
     Cells[4,k+1]:=amsat_show_time(r.time_utc);
     Cells[5,k+1]:=r.callsign;
     Cells[6,k+1]:=r.grid;
     Cells[7,k+1]:=r.note;
     Objects[0,k+1]:=r;
     if r.id=id then Row:=k+1;
    end;
   if (id=0) and (RowCount>1) then Row:=RowCount-1;
  end;
 filling:=false;
 show_selected;
end;

function TForm_Amsat.selected:TAmsatReport;
var r:integer;
    w:tobject;
begin
 selected:=nil;
 r:=sg_rep.Row;
 if (r<1) or (r>=sg_rep.RowCount) then exit;
 w:=sg_rep.Objects[0,r];
 // a report deleted from the list is not in the grid any more
 if reports.IndexOf(w)>=0 then selected:=TAmsatReport(w);
end;

procedure TForm_Amsat.show_selected;
var r:TAmsatReport;
begin
 r:=selected;
 cb_type.Enabled:=(r<>nil) and (r.state=as_ready);
 bt_sendrep.Enabled:=(r<>nil) and (r.state in [as_ready,as_unknown]);
 bt_discard.Enabled:=r<>nil;
 if r=nil then
  begin
   cb_type.ItemIndex:=-1;
   l_detail.Caption:='No report selected';
  end else
  begin
   cb_type.ItemIndex:=cb_type.Items.IndexOf(r.report);
   l_detail.Caption:=r.amsat_name+'   "'+r.report+'"   '+amsat_show_time(r.time_utc)+' UTC   '+r.callsign+'   '+r.grid;
  end;
end;

procedure TForm_Amsat.sg_repSelection(Sender: TObject; aCol, aRow: Integer);
begin
 if not filling then show_selected;
end;

procedure TForm_Amsat.cb_typeSelect(Sender: TObject);
var r:TAmsatReport;
begin
 r:=selected;
 if (r=nil) or (r.state<>as_ready) or (cb_type.ItemIndex<0) then exit;
 r.report:=cb_type.Items[cb_type.ItemIndex];
 r.auto_type:=false;
 store_reports;
 show_reports;
end;

{ --- new report --- }

{ Only the satellites with an AMSAT name }
procedure TForm_Amsat.fill_satellites;
var k,n:integer;
    z:string;
begin
 z:=cb_newsat.Text;
 if z='' then z:=Form_Via.getSatName(form1.cb_sat.ItemIndex);
 cb_newsat.Items.BeginUpdate;
 cb_newsat.Items.Clear;
 n:=Form_Via.sg_via.RowCount-1;
 for k:=0 to n-1 do if Form_Via.getAmsatName(k)<>'' then
  cb_newsat.Items.AddObject(Form_Via.getSatName(k),tobject(ptrint(k)));
 cb_newsat.Items.EndUpdate;
 cb_newsat.ItemIndex:=cb_newsat.Items.IndexOf(z);
end;

procedure TForm_Amsat.bt_nowClick(Sender: TObject);
begin
 e_newtime.Text:=amsat_show_time(NowUTC);
end;

function TForm_Amsat.station_ok:boolean;
begin
 station_ok:=false;
 if not f_setup.cb_amsat_on.Checked then
  begin
   error_box('The AMSAT reports are disabled (Setup Panel, AMSAT status)');
   exit;
  end;
 if not amsat_call_ok(amsat_basecall(form1.mycall)) then
  begin
   error_box('Set your callsign first (Setup Panel, My station)');
   exit;
  end;
 station_ok:=true;
end;

procedure TForm_Amsat.bt_addrepClick(Sender: TObject);
var t:tdatetime;
    idx:integer;
    r,w:TAmsatReport;
begin
 if not station_ok then exit;
 if cb_newsat.ItemIndex<0 then
  begin
   error_box('Select a satellite. Only the satellites with an AMSAT NAME in the satellite list are here');
   exit;
  end;
 if cb_newtype.ItemIndex<0 then
  begin
   error_box('Select the type of report');
   exit;
  end;
 if not amsat_parse_time(e_newtime.Text,t) then
  begin
   error_box('Write the UTC time as yyyy-mm-dd hh:mm');
   exit;
  end;
 if t>NowUTC then
  begin
   error_box('The time is in the future. It must be UTC, not local time');
   exit;
  end;

 idx:=ptrint(cb_newsat.Items.Objects[cb_newsat.ItemIndex]);
 r:=new_report(Form_Via.getSatName(idx),Form_Via.getAmsatName(idx),cb_newtype.Items[cb_newtype.ItemIndex],t,false);
 w:=same_period(r);
 if (w<>nil) and (w.report=r.report) then
  begin
   reports.Remove(r);
   error_box('This report is already in the list ('+DESC_AMSAT_STATE[w.state]+')');
   exit;
  end;
 add_log(r.sat+': report written, "'+r.report+'" as '+r.amsat_name+' '+amsat_time(t));
 store_reports;
 show_reports;
 sg_rep.Row:=sg_rep.RowCount-1;
end;

procedure TForm_Amsat.bt_discardClick(Sender: TObject);
var r:TAmsatReport;
begin
 r:=selected;
 if r=nil then exit;
 if r.state=as_queued then
  if (httpa<>nil) and (not httpa.Cancel(r.id)) then
   begin
    error_box('This report is being sent now, it cannot be stopped');
    exit;
   end;
 if r.state in [as_ready,as_queued] then
  add_log(r.sat+': report discarded, "'+r.report+'" '+amsat_time(r.time_utc));
 reports.Remove(r);
 store_reports;
 show_reports;
end;

{ --- transmission --- }

procedure TForm_Amsat.bt_sendrepClick(Sender: TObject);
var r:TAmsatReport;
begin
 r:=selected;
 if r=nil then exit;
 if send_report(r,true) then
  begin
   store_reports;
   show_reports;
  end;
end;

{ Sends one report, true when it went to the sending thread (state changed).
  interactive: the operator pressed SEND, problems and questions in message boxes.
  Not interactive: immediate sending of an automatic report, no window opens:
  problems go to the log and to the note of the report, which stays READY.
  The caller saves the list }
function TForm_Amsat.send_report(r:TAmsatReport;interactive:boolean):boolean;
var w:TAmsatReport;
    mail,z:string;
    job:TPostJob;

  procedure problem(const msg,shortnote:string);
  begin
   r.pending:=false;
   if interactive then error_box(msg) else
    begin
     r.note:='not sent: '+shortnote;
     add_log(r.sat+': '+r.note);
    end;
  end;

begin
 send_report:=false;
 if not (r.state in [as_ready,as_unknown]) then exit;
 if interactive then
  begin
   if not station_ok then exit;
  end else
  begin
   // automatic: only READY reports, the others need the operator
   if r.state<>as_ready then exit;
   if not f_setup.cb_amsat_on.Checked then exit;
   if not amsat_call_ok(r.callsign) then
    begin
     problem('','callsign not set, press SEND');
     exit;
    end;
  end;

 mail:=trim(f_setup.e_amsat_mail.Text);
 if not amsat_mail_ok(mail) then
  begin
   problem('Write your e-mail first (Setup Panel, AMSAT status): AMSAT asks for a contact',
           'e-mail not set (Setup Panel, AMSAT status), press SEND');
   exit;
  end;
 if r.time_utc>NowUTC then
  begin
   problem('The time of this report is in the future: check the clock of the computer',
           'time in the future, check the clock of the computer');
   exit;
  end;

 w:=same_period(r);
 if (w<>nil) and (w.state<>as_ready) then
  begin
   if w.state=as_queued then
    begin
     if interactive then
       error_box('Another report for this satellite and this 15 minutes period is waiting: wait for its result')
     else if not r.pending then
      begin
       // sent when the previous one has its result (timer_tick)
       r.pending:=true;
       r.note:='waiting for the result of the previous report';
       add_log(r.sat+': '+r.note);
      end;
     exit;
    end;
   if w.report=r.report then
    begin
     problem('The same report has been sent already for this 15 minutes period',
             'the same report has been sent already for this 15 minutes period');
     exit;
    end;
   if interactive then
    begin
     z:='A report "'+w.report+'" has been sent already for this satellite and this 15 minutes period.'+LineEnding+
        'AMSAT will replace it with "'+r.report+'". Send the correction?';
     if application.MessageBox(pchar(z),'AMSAT status',MB_ICONQUESTION+MB_YESNO)<>IDYES then exit;
    end else
     add_log(r.sat+': correction, "'+r.report+'" replaces "'+w.report+'" for this 15 minutes period');
  end;
 if r.state=as_unknown then
  begin
   z:='The answer to this report did not arrive, AMSAT could have it already.'+LineEnding+
      'Check the AMSAT page first. Send it again?';
   if application.MessageBox(pchar(z),'AMSAT status',MB_ICONQUESTION+MB_YESNO)<>IDYES then exit;
  end;

 r.pending:=false;
 job:=TPostJob.Create;
 job.id:=r.id;
 // this value can be changed only in the settings file, for local tests
 job.url:=form1.xp1.GetValue('amsat/url',AMSAT_URL);
 job.ctype:='application/json';
 job.agent:=PROGRAM_AGENT+' ('+mail+')';
 job.body:=amsat_json(r);
 job.info:=r.sat;

 if httpa=nil then httpa:=TPostThread.Create([60,300,900,1800],@result_event);

 r.state:=as_queued;
 r.note:='';
 if interactive then add_log(r.sat+': SEND '+job.body)
                else add_log(r.sat+': SEND (immediate) '+job.body);
 if not httpa.Add(job) then
  begin
   r.state:=as_ready;
   r.note:='too many reports are waiting';
   if not interactive then add_log(r.sat+': not sent - '+r.note);
  end;
 // true also when refused: the state and the note changed, the list must be saved
 send_report:=true;
end;

procedure TForm_Amsat.result_event(job:TPostJob;res:t_post_result);
var r:TAmsatReport;
    z:string;
begin
 z:='';
 r:=find_report(job.id);
 if r=nil then exit;
 case res of
   pr_ok:
    begin
     r.state:=as_sent;
     if amsat_is_correction(job.reply) then r.note:='accepted, it replaces the previous report'
                                       else r.note:='accepted';
    end;
   pr_rejected:
    begin
     r.state:=as_rejected;
     z:=amsat_error_text(job.reply);
     if z='' then z:=job.error else z:=job.error+' '+z;
     r.note:=z;
    end;
   pr_retry:
     r.note:=job.error+' - new attempt in '+inttostr(job.retry_sec div 60)+' min';
   pr_giveup:
    begin
     r.state:=as_ready;
     r.note:=job.error+' - not sent, press SEND to try again';
    end;
   pr_unknown:
    begin
     r.state:=as_unknown;
     r.note:='no answer ('+job.error+'), check the AMSAT page';
    end;
 end;
 add_log(r.sat+': '+DESC_AMSAT_STATE[r.state]+' - '+r.note);
 store_reports;
 show_reports;
end;

{ --- called by the main window --- }

function TForm_Amsat.status_text:string;
var k,n:integer;
    z:string;
begin
 n:=0;
 for k:=0 to reports.Count-1 do if TAmsatReport(reports[k]).state=as_ready then inc(n);
 z:='';
 if f_setup.cb_amsat_on.Checked then
  begin
   if f_setup.amsat_send_now then z:='AMSAT: automatic, sent immediately'
   else if f_setup.rg_amsat_mode.ItemIndex=1 then z:='AMSAT: automatic' else z:='AMSAT: manual';
   if n=1 then z:=z+', 1 report ready' else if n>1 then z:=z+', '+inttostr(n)+' reports ready';
  end;
 status_text:=z;
end;

procedure TForm_Amsat.timer_tick;
var z:string;
    k:integer;
    r:TAmsatReport;
    modified:boolean;
begin
 // immediate sending: the reports waiting for a previous one of the same period
 modified:=false;
 if f_setup.amsat_send_now then for k:=0 to reports.Count-1 do
  begin
   r:=TAmsatReport(reports[k]);
   if r.pending and (r.state=as_ready) then
    begin
     if send_report(r,false) then modified:=true
     else if not r.pending then modified:=true;     // refused, the note changed
    end;
  end;
 if modified then
  begin
   store_reports;
   show_reports;
  end;

 z:=status_text;
 if z='' then z:='AMSAT: disabled (Setup Panel, AMSAT status)';
 if l_mode.Caption<>z then l_mode.Caption:=z;
end;

procedure TForm_Amsat.shutdown;
var k:integer;
    r:TAmsatReport;
    ended:boolean;
begin
 store_passes;
 if httpa<>nil then
  begin
   ended:=httpa.Stop(2000);
   for k:=0 to reports.Count-1 do
    begin
     r:=TAmsatReport(reports[k]);
     if r.state=as_queued then
      begin
       if httpa.Cancel(r.id) then
        begin
         r.state:=as_ready;
         r.note:='not sent, the program was closed';
        end else
        begin
         r.state:=as_unknown;
         r.note:='program closed while sending, check the AMSAT page';
        end;
       add_log(r.sat+': '+DESC_AMSAT_STATE[r.state]+' - '+r.note);
      end;
    end;
   if ended then FreeAndNil(httpa);
  end;
 store_reports;
end;

end.
