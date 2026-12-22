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

unit amsatstatus01;

{$mode ObjFPC}{$H+}

{ status.amsat.org reports: data and rules, without GUI and without network.

  API, from https://github.com/AMSAT-NA/satellite-status (api/v1, v. 1.5):
    POST https://status.amsat.org/api/v1/reports.php     (JSON, no token)
    name, report, callsign, grid_square (optional), observation_time
    201 = stored ; 400/422 = rejected, with error.code and error.message
  Only this call is used. }

interface

uses
  Classes, SysUtils;

const
  AMSAT_URL = 'https://status.amsat.org/api/v1/reports.php';

  AMSAT_PASS_GAP_SEC = 30*60;     // silence that closes a satellite pass

  AMSAT_HEARD     = 'Heard';
  AMSAT_TELEMETRY = 'Telemetry Only';
  AMSAT_NOTHEARD  = 'Not Heard';
  AMSAT_CREW      = 'Crew Active';

type
  t_amsat_state = (as_ready,      // waiting for the operator
                   as_queued,     // SEND pressed, waiting for the server
                   as_sent,       // stored by AMSAT
                   as_rejected,   // refused by AMSAT
                   as_unknown);   // sent, the answer did not arrive

  { TAmsatReport }

  TAmsatReport = class(tobject)
    public
      id:integer;
      state:t_amsat_state;
      sat:string;              // name in the satellite list
      amsat_name:string;       // name expected by AMSAT
      report:string;
      time_utc:tdatetime;
      callsign:string;
      grid:string;
      note:string;
      auto_type:boolean;       // type chosen by the program, not by the operator
      pending:boolean;         // immediate sending: waits for the result of the previous
                               // report of the same 15 minutes period (not saved)
  end;

const
  DESC_AMSAT_STATE : array[t_amsat_state] of string =
     ('READY','WAITING','SENT','REJECTED','UNKNOWN');

function amsat_grid(lat,lon:double; chars:integer):string;
function amsat_norm_locator(const z:string):string;   // '' if not a valid locator
function amsat_basecall(const z:string):string;
function amsat_call_ok(const z:string):boolean;
function amsat_mail_ok(const z:string):boolean;
function amsat_time(t:tdatetime):string;                          // ISO 8601, UTC
function amsat_show_time(t:tdatetime):string;                     // for the screen
function amsat_parse_time(const z:string; out t:tdatetime):boolean;
function amsat_slot(t:tdatetime):int64;                           // 15 minutes period
function amsat_json(r:TAmsatReport):string;
function amsat_error_text(const reply:string):string;
function amsat_is_correction(const reply:string):boolean;

implementation

uses fpjson, jsonparser;

function amsat_grid(lat,lon:double; chars:integer):string;
var a,b:double;
    z:string;
begin
 a:=lon+180;
 b:=lat+90;
 if a<0 then a:=0;
 if a>359.99999 then a:=359.99999;
 if b<0 then b:=0;
 if b>179.99999 then b:=179.99999;
 z:=chr(ord('A')+trunc(a/20))+chr(ord('A')+trunc(b/10));
 a:=a-20*trunc(a/20);
 b:=b-10*trunc(b/10);
 z:=z+chr(ord('0')+trunc(a/2))+chr(ord('0')+trunc(b));
 if chars>=6 then
  begin
   a:=a-2*trunc(a/2);
   b:=b-trunc(b);
   z:=z+chr(ord('a')+trunc(a*12))+chr(ord('a')+trunc(b*24));
  end;
 amsat_grid:=z;
end;

{ Maidenhead locator of 4 or 6 characters, written as AA00aa.
  Returns '' when z is not a valid locator }
function amsat_norm_locator(const z:string):string;
var w:string;
begin
 amsat_norm_locator:='';
 w:=trim(z);
 if (length(w)<>4) and (length(w)<>6) then exit;
 w:=uppercase(copy(w,1,4))+lowercase(copy(w,5,2));
 if not ((w[1] in ['A'..'R']) and (w[2] in ['A'..'R'])) then exit;
 if not ((w[3] in ['0'..'9']) and (w[4] in ['0'..'9'])) then exit;
 if length(w)=6 then
  if not ((w[5] in ['a'..'x']) and (w[6] in ['a'..'x'])) then exit;
 amsat_norm_locator:=w;
end;

function amsat_basecall(const z:string):string;
var w:string;
begin
 w:=uppercase(trim(z));
 if pos('-',w)>0 then w:=copy(w,1,pos('-',w)-1);
 amsat_basecall:=w;
end;

function amsat_call_ok(const z:string):boolean;
var k:integer;
    letter,digit:boolean;
begin
 letter:=false;
 digit:=false;
 amsat_call_ok:=false;
 if (length(z)<4) or (z='NOCALL') then exit;
 for k:=1 to length(z) do
  case z[k] of
    'A'..'Z':letter:=true;
    '0'..'9':digit:=true;
    else exit;
  end;
 amsat_call_ok:=letter and digit;
end;

function amsat_mail_ok(const z:string):boolean;
var k,p:integer;
begin
 amsat_mail_ok:=false;
 p:=pos('@',z);
 if (p<2) or (p=length(z)) then exit;
 if pos('.',copy(z,p+1,length(z)))<2 then exit;
 // it goes into an HTTP header: printable characters only
 for k:=1 to length(z) do
  if not (z[k] in ['A'..'Z','a'..'z','0'..'9','@','.','-','_','+']) then exit;
 amsat_mail_ok:=true;
end;

function amsat_time(t:tdatetime):string;
begin
 amsat_time:=formatdatetime('yyyy"-"mm"-"dd"T"hh":"nn":"ss"Z"',t);
end;

function amsat_show_time(t:tdatetime):string;
begin
 amsat_show_time:=formatdatetime('yyyy"-"mm"-"dd" "hh":"nn',t);
end;

function amsat_parse_time(const z:string; out t:tdatetime):boolean;
var w:string;
    y,m,d,h,n:integer;
    d1,d2:tdatetime;
begin
 amsat_parse_time:=false;
 t:=0;
 w:=trim(z);
 if length(w)<>16 then exit;
 if (w[5]<>'-') or (w[8]<>'-') or (w[11]<>' ') or (w[14]<>':') then exit;
 if not trystrtoint(copy(w,1,4),y) then exit;
 if not trystrtoint(copy(w,6,2),m) then exit;
 if not trystrtoint(copy(w,9,2),d) then exit;
 if not trystrtoint(copy(w,12,2),h) then exit;
 if not trystrtoint(copy(w,15,2),n) then exit;
 if (y<1) or (m<1) or (d<1) or (h<0) or (n<0) then exit;
 if not tryencodedate(y,m,d,d1) then exit;
 if not tryencodetime(h,n,0,0,d2) then exit;
 t:=d1+d2;
 amsat_parse_time:=true;
end;

function amsat_slot(t:tdatetime):int64;
begin
 amsat_slot:=trunc(t*96+0.0001);      // 96 periods of 15 minutes in one day
end;

function amsat_json(r:TAmsatReport):string;
var o:TJSONObject;
begin
 o:=TJSONObject.Create;
 try
  o.Add('name',r.amsat_name);
  o.Add('report',r.report);
  o.Add('callsign',r.callsign);
  if r.grid<>'' then o.Add('grid_square',r.grid);
  o.Add('observation_time',amsat_time(r.time_utc));
  amsat_json:=o.AsJSON;
 finally
  o.Free;
 end;
end;

function amsat_error_text(const reply:string):string;
var d,e:TJSONData;
begin
 amsat_error_text:='';
 d:=nil;
 try
  try
   d:=GetJSON(reply);
   if d is TJSONObject then
    begin
     e:=TJSONObject(d).Find('error');
     if e is TJSONObject then
       amsat_error_text:=TJSONObject(e).Get('code','')+': '+TJSONObject(e).Get('message','');
    end;
  except
   // not JSON: no text
  end;
 finally
  d.Free;
 end;
end;

function amsat_is_correction(const reply:string):boolean;
var d,e:TJSONData;
begin
 amsat_is_correction:=false;
 d:=nil;
 try
  try
   d:=GetJSON(reply);
   if d is TJSONObject then
    begin
     e:=TJSONObject(d).Find('data');
     if e is TJSONObject then amsat_is_correction:=TJSONObject(e).Get('correction',false);
    end;
  except
   // not JSON
  end;
 finally
  d.Free;
 end;
end;

end.
