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

unit satnogsform01;

{$mode ObjFPC}{$H+}

{ Frames for the SatNOGS DB: list, sending and results.
  Manual    : the frames wait in the list until the operator presses SEND.
  Automatic : each frame is sent as soon as it is received. }

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls,
  Grids, Contnrs, amsatstatus01, netpost01;

type

  { TSatFrame }

  TSatFrame = class(tobject)
    public
      id:integer;
      state:t_amsat_state;     // same states of the AMSAT reports
      sat:string;
      norad:string;
      time_utc:tdatetime;
      text:string;             // readable frame
      body:string;             // what is sent
      note:string;
  end;

  { TForm_Satnogs }

  TForm_Satnogs = class(TForm)
    bt_sendall: TButton;
    bt_sendone: TButton;
    bt_discard: TButton;
    bt_discardall: TButton;
    l_server: TLabel;
    l_mode: TLabel;
    Panel1: TPanel;
    sg_frames: TStringGrid;
    procedure bt_discardallClick(Sender: TObject);
    procedure bt_discardClick(Sender: TObject);
    procedure bt_sendallClick(Sender: TObject);
    procedure bt_sendoneClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure sg_framesSelection(Sender: TObject; aCol, aRow: Integer);
  private
    frames:TObjectList;
    next_id:integer;
    filling:boolean;
    not_saved:boolean;           // not saved yet
    save_tick:qword;

    function count_ready:integer;
    function make_room:boolean;
    function selected:TSatFrame;
    function production_ok(n:integer):boolean;
    procedure queue_frame(f:TSatFrame);
    procedure store_frames;
    procedure load_frames;
    procedure list_changed;
    procedure show_frames;
    procedure show_buttons;
  public
    function status_text:string;
    procedure add_frame(const sat,norad,atext,abody:string;t:tdatetime;send_now:boolean);
    procedure frame_result(job:TPostJob;res:t_post_result);
    procedure timer_tick;
    procedure shutdown;
  end;

var
  Form_Satnogs: TForm_Satnogs;

implementation

{$R *.lfm}

uses hamskyterm01,hamskysetup01,LazSysUtils,lcltype;

const
  MAX_FRAMES   = 500;          // frames in the list
  SAVE_WAIT_MS = 10000;        // the list is not written at each frame

{ TForm_Satnogs }

procedure TForm_Satnogs.FormCreate(Sender: TObject);
begin
 frames:=TObjectList.Create(true);
 next_id:=1;
 filling:=false;
 not_saved:=false;
 save_tick:=GetTickCount64;
 load_frames;
 show_frames;
end;

procedure TForm_Satnogs.FormDestroy(Sender: TObject);
begin
 frames.Free;
end;

procedure TForm_Satnogs.FormShow(Sender: TObject);
begin
 show_frames;
end;

function TForm_Satnogs.count_ready:integer;
var k,n:integer;
begin
 n:=0;
 for k:=0 to frames.Count-1 do if TSatFrame(frames[k]).state=as_ready then inc(n);
 count_ready:=n;
end;

{ The oldest finished frame leaves the list when it is full }
function TForm_Satnogs.make_room:boolean;
var k:integer;
begin
 make_room:=true;
 if frames.Count<MAX_FRAMES then exit;
 for k:=0 to frames.Count-1 do if TSatFrame(frames[k]).state in [as_sent,as_rejected,as_unknown] then
  begin
   frames.Delete(k);
   exit;
  end;
 make_room:=false;
end;

{ Called by the setup form, that prepares the data.
  send_now is used by the TEST button }
procedure TForm_Satnogs.add_frame(const sat,norad,atext,abody:string;t:tdatetime;send_now:boolean);
var f:TSatFrame;
begin
 if not make_room then
  begin
   f_setup.add_log('*** LOST *** '+sat+': too many frames are waiting in the SatNOGS list');
   exit;
  end;
 f:=TSatFrame.Create;
 f.id:=next_id;
 inc(next_id);
 f.state:=as_ready;
 f.sat:=sat;
 f.norad:=norad;
 f.time_utc:=t;
 f.text:=atext;
 f.body:=abody;
 f.note:='';
 frames.Add(f);
 if send_now or f_setup.satnogs_automatic then queue_frame(f)
  else f_setup.add_log('SatNOGS '+sat+' '+amsat_time(t)+': frame prepared, waiting for SEND');
 list_changed;
end;

procedure TForm_Satnogs.queue_frame(f:TSatFrame);
var job:TPostJob;
begin
 if form1.httpth=nil then exit;
 job:=TPostJob.Create;
 job.id:=f.id;
 job.url:=trim(f_setup.e_satnogsurl.Text);
 job.ctype:='application/x-www-form-urlencoded';
 job.agent:=PROGRAM_AGENT;
 job.body:=f.body;
 job.info:='SatNOGS '+f_setup.satnogs_server+' '+f.sat+' '+amsat_time(f.time_utc);
 f_setup.add_log(job.info+' send arg:'+f.body);
 f.state:=as_queued;
 f.note:='';
 if not form1.httpth.Add(job) then
  begin
   f.state:=as_ready;
   f.note:='too many frames are waiting, press SEND later';
  end;
end;

{ Called in the main thread after each attempt }
procedure TForm_Satnogs.frame_result(job:TPostJob;res:t_post_result);
var f:TSatFrame;
    k:integer;
    z:string;
begin
 z:='';
 case res of
   pr_ok       : z:='accepted (HTTP '+inttostr(job.code)+')';
   pr_rejected : z:=job.error+' '+job.reply;
   pr_retry    : z:='not sent, '+job.error+' - new attempt in '+inttostr(job.retry_sec)+' s';
   pr_giveup   : z:='not sent, '+job.error+' after '+inttostr(job.attempts)+' attempts - press SEND to try again';
   pr_unknown  : z:='no answer ('+job.error+'), the server could have it already';
 end;

 f:=nil;
 for k:=0 to frames.Count-1 do if TSatFrame(frames[k]).id=job.id then f:=TSatFrame(frames[k]);
 if f=nil then
  begin
   f_setup.add_log(job.info+': '+z);
   exit;
  end;

 case res of
   pr_ok       : f.state:=as_sent;
   pr_rejected : f.state:=as_rejected;
   pr_retry    : f.state:=as_queued;
   pr_giveup   : f.state:=as_ready;
   pr_unknown  : f.state:=as_unknown;
 end;
 f.note:=z;
 f_setup.add_log(job.info+': '+DESC_AMSAT_STATE[f.state]+' - '+z);
 list_changed;
end;

{ --- list --- }

procedure TForm_Satnogs.list_changed;
begin
 not_saved:=true;
 if Visible then show_frames;
end;

procedure TForm_Satnogs.store_frames;
var k:integer;
    p:string;
begin
 with form1.xp1 do
  begin
   DeletePath('satnogs/frames');
   SetValue('satnogs/frames/count',frames.Count);
   for k:=0 to frames.Count-1 do with TSatFrame(frames[k]) do
    begin
     p:='satnogs/frames/r'+inttostr(k+1)+'/';
     SetValue(p+'state',ord(state));
     SetValue(p+'sat',sat);
     SetValue(p+'norad',norad);
     SetValue(p+'time',amsat_time(time_utc));
     SetValue(p+'text',text);
     SetValue(p+'body',body);
     SetValue(p+'note',note);
    end;
  end;
 form1.save_settings;
 not_saved:=false;
 save_tick:=GetTickCount64;
end;

procedure TForm_Satnogs.load_frames;
var k,st:integer;
    p,z:string;
    t:tdatetime;
    f:TSatFrame;
begin
 with form1.xp1 do for k:=1 to GetValue('satnogs/frames/count',0) do
  begin
   p:='satnogs/frames/r'+inttostr(k)+'/';
   st:=GetValue(p+'state',-1);
   if (st<ord(low(t_amsat_state))) or (st>ord(high(t_amsat_state))) then continue;
   z:=GetValue(p+'time','');            // yyyy-mm-ddThh:mm:ssZ
   if not amsat_parse_time(copy(z,1,10)+' '+copy(z,12,5),t) then continue;
   t:=t+strtointdef(copy(z,18,2),0)/86400;
   f:=TSatFrame.Create;
   f.id:=next_id;
   inc(next_id);
   f.state:=t_amsat_state(st);
   f.sat:=GetValue(p+'sat','');
   f.norad:=GetValue(p+'norad','');
   f.time_utc:=t;
   f.text:=GetValue(p+'text','');
   f.body:=GetValue(p+'body','');
   f.note:=GetValue(p+'note','');
   if f.state=as_queued then
    begin
     // the program ended in the middle of the transmission
     f.state:=as_unknown;
     f.note:='program closed while sending, the server could have it already';
    end;
   frames.Add(f);
  end;
end;

procedure TForm_Satnogs.show_frames;
var k,id:integer;
    f:TSatFrame;
    last:boolean;
begin
 id:=0;
 last:=sg_frames.Row>=sg_frames.RowCount-1;
 f:=selected;
 if f<>nil then id:=f.id;
 filling:=true;
 sg_frames.BeginUpdate;
 with sg_frames do
  begin
   RowCount:=frames.Count+1;
   for k:=0 to frames.Count-1 do
    begin
     f:=TSatFrame(frames[k]);
     Cells[0,k+1]:=DESC_AMSAT_STATE[f.state];
     Cells[1,k+1]:=f.sat;
     Cells[2,k+1]:=f.norad;
     Cells[3,k+1]:=amsat_time(f.time_utc);
     Cells[4,k+1]:=f.text;
     Cells[5,k+1]:=f.note;
     Objects[0,k+1]:=f;
    end;
  end;
 sg_frames.EndUpdate;
 // the last frame stays selected while new frames arrive
 if last then sg_frames.Row:=sg_frames.RowCount-1 else
  for k:=0 to frames.Count-1 do if TSatFrame(frames[k]).id=id then sg_frames.Row:=k+1;
 filling:=false;
 show_buttons;
end;

function TForm_Satnogs.selected:TSatFrame;
var r:integer;
    w:tobject;
begin
 selected:=nil;
 r:=sg_frames.Row;
 if (r<1) or (r>=sg_frames.RowCount) then exit;
 w:=sg_frames.Objects[0,r];
 // a frame deleted from the list is not in the grid any more
 if frames.IndexOf(w)>=0 then selected:=TSatFrame(w);
end;

procedure TForm_Satnogs.show_buttons;
var f:TSatFrame;
    n:integer;
begin
 f:=selected;
 n:=count_ready;
 bt_sendall.Enabled:=n>0;
 bt_sendall.Caption:='SEND ALL READY ('+inttostr(n)+')';
 bt_sendone.Enabled:=(f<>nil) and (f.state in [as_ready,as_rejected,as_unknown]);
 bt_discard.Enabled:=f<>nil;
 bt_discardall.Enabled:=frames.Count>0;
end;

procedure TForm_Satnogs.sg_framesSelection(Sender: TObject; aCol, aRow: Integer);
begin
 if not filling then show_buttons;
end;

{ --- buttons --- }

function TForm_Satnogs.production_ok(n:integer):boolean;
var z:string;
begin
 production_ok:=true;
 if f_setup.satnogs_server<>'PRODUCTION' then exit;
 z:='Frames to send to the SatNOGS PRODUCTION database: '+inttostr(n)+LineEnding+'Continue?';
 production_ok:=application.MessageBox(pchar(z),'SatNOGS',MB_ICONQUESTION+MB_YESNO)=IDYES;
end;

procedure TForm_Satnogs.bt_sendallClick(Sender: TObject);
var k,last_id:integer;
begin
 if (count_ready=0) or (frames.Count=0) then exit;
 // frames received while the question is open are not included
 last_id:=TSatFrame(frames[frames.Count-1]).id;
 if not production_ok(count_ready) then exit;
 for k:=0 to frames.Count-1 do with TSatFrame(frames[k]) do
  if (state=as_ready) and (id<=last_id) then queue_frame(TSatFrame(frames[k]));
 list_changed;
end;

procedure TForm_Satnogs.bt_sendoneClick(Sender: TObject);
var f:TSatFrame;
    z:string;
begin
 f:=selected;
 if (f=nil) or not (f.state in [as_ready,as_rejected,as_unknown]) then exit;
 if f.state=as_unknown then
  begin
   z:='The answer for this frame did not arrive, SatNOGS could have it already.'+LineEnding+'Send it again?';
   if application.MessageBox(pchar(z),'SatNOGS',MB_ICONQUESTION+MB_YESNO)<>IDYES then exit;
  end;
 if not production_ok(1) then exit;
 if frames.IndexOf(f)<0 then exit;
 queue_frame(f);
 list_changed;
end;

procedure TForm_Satnogs.bt_discardClick(Sender: TObject);
var f:TSatFrame;
begin
 f:=selected;
 if f=nil then exit;
 if f.state=as_queued then
  if (form1.httpth<>nil) and (not form1.httpth.Cancel(f.id)) then
   begin
    application.MessageBox('This frame is being sent now, it cannot be stopped','SatNOGS',mb_iconstop);
    exit;
   end;
 if f.state in [as_ready,as_queued] then f_setup.add_log('SatNOGS '+f.sat+' '+amsat_time(f.time_utc)+': frame discarded');
 frames.Remove(f);
 list_changed;
end;

{ All but the frames on their way to the server }
procedure TForm_Satnogs.bt_discardallClick(Sender: TObject);
var k,n:integer;
    z:string;
begin
 n:=count_ready;
 if n>0 then
  begin
   z:='Frames not sent yet: '+inttostr(n)+LineEnding+'Discard all?';
   if application.MessageBox(pchar(z),'SatNOGS',MB_ICONQUESTION+MB_YESNO)<>IDYES then exit;
   f_setup.add_log('SatNOGS: frames discarded without sending: '+inttostr(n));
  end;
 for k:=frames.Count-1 downto 0 do if TSatFrame(frames[k]).state<>as_queued then frames.Delete(k);
 list_changed;
end;

{ --- called by the main window --- }

function TForm_Satnogs.status_text:string;
var n:integer;
begin
 n:=count_ready;
 status_text:='';
 if n>0 then status_text:='SatNOGS: '+inttostr(n)+' ready';
end;

procedure TForm_Satnogs.timer_tick;
var z:string;
begin
 if not_saved and (GetTickCount64-save_tick>SAVE_WAIT_MS) then store_frames;
 if not Visible then exit;
 z:='Server: '+f_setup.satnogs_server;
 if l_server.Caption<>z then
  begin
   l_server.Caption:=z;
   if f_setup.satnogs_server='PRODUCTION' then l_server.Font.Color:=clRed else l_server.Font.Color:=clDefault;
  end;
 if f_setup.satnogs_automatic then z:='Automatic: frames are sent when received' else z:='Manual: frames wait for SEND';
 if l_mode.Caption<>z then l_mode.Caption:=z;
end;

{ The thread is already stopped here }
procedure TForm_Satnogs.shutdown;
var k:integer;
begin
 for k:=0 to frames.Count-1 do with TSatFrame(frames[k]) do if state=as_queued then
  begin
   if form1.httpth.Cancel(id) then
    begin
     state:=as_ready;
     note:='not sent, the program was closed';
    end else
    begin
     state:=as_unknown;
     note:='program closed while sending, the server could have it already';
    end;
   not_saved:=true;
  end;
 if not_saved then store_frames;
end;

end.
