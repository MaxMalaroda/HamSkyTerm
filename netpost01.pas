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

unit netpost01;

{$mode ObjFPC}{$H+}

{ HTTP(S) POST queue working in its own thread, used for SatNOGS and AMSAT.

  - Add() never blocks and never overwrites waiting jobs.
  - A job that surely did not reach the server (no connection, HTTP 429 or
    5xx) is sent again later. A job whose answer got lost is NOT sent again,
    because the server could have stored it already.
  - on_result is always called in the main thread.

  HTTPS needs the OpenSSL 3 libraries:
    Windows : libssl-3-x64.dll + libcrypto-3-x64.dll near the program
    Linux   : libssl / libcrypto of the distribution }

interface

uses
  Classes, SysUtils, syncobjs;

type
  t_post_result = (pr_ok,          // HTTP 2xx
                   pr_rejected,    // any other answer: do not send again
                   pr_retry,       // not delivered, will be sent again
                   pr_giveup,      // not delivered, too many attempts
                   pr_unknown);    // sent, but the answer did not arrive

  { TPostJob }

  TPostJob = class(tobject)
    public
      id:integer;
      url,ctype,agent,body:string;
      info:string;                 // text for the log
      attempts:integer;            // answers with a server error
      // result of the last attempt
      code:integer;
      reply:string;
      error:string;
      retry_sec:integer;
  end;

  TPostResultEvent = procedure(job:TPostJob; res:t_post_result) of object;

  { TPostThread }

  TPostThread = class(TThread)
    private
      cs:TCriticalSection;
      wake:PRTLEvent;
      jobs:TFPList;
      delays:array of integer;
      failures:integer;
      max_server_errors:integer;
      cur_job:TPostJob;
      cur_res:t_post_result;
      on_result:TPostResultEvent;
      procedure do_result;
      function post(job:TPostJob):t_post_result;
      procedure pause(sec:integer);
    protected
      procedure Execute; override;
    public
      constructor Create(const adelays:array of integer; aonresult:TPostResultEvent);
      destructor Destroy; override;
      function Add(job:TPostJob):boolean;      // false = queue full, job freed
      function Cancel(id:integer):boolean;     // false = not waiting any more
      function Waiting:integer;
      function Stop(max_ms:integer):boolean;   // true = the thread has ended
  end;

const
  MAX_WAITING_JOBS = 500;

{ Adds one line to a log file in the program data folder:
    Windows : C:\Users\<user>\AppData\Local\hamskyterm
    Linux   : ~/.config/hamskyterm
  Empty result = written, otherwise the error text }
function write_log(const name,line:string):string;

implementation

uses fphttpclient, ssockets, openssl, opensslsockets;

const
  CONNECT_TIMEOUT_MS = 10000;
  IO_TIMEOUT_MS      = 20000;

function write_log(const name,line:string):string;
var f:textfile;
    z:string;
begin
 write_log:='';
 try
  z:=IncludeTrailingPathDelimiter(GetAppConfigDir(false));
  if not ForceDirectories(z) then raise EInOutError.Create('cannot create '+z);
  z:=z+name;
  assignfile(f,z);
  if FileExists(z) then append(f) else rewrite(f);
  try
   writeln(f,line);
  finally
   closefile(f);
  end;
 except
  on e:Exception do write_log:=e.Message;
 end;
end;

constructor TPostThread.Create(const adelays:array of integer; aonresult:TPostResultEvent);
var k:integer;
begin
 cs:=TCriticalSection.Create;
 wake:=RTLEventCreate;
 jobs:=TFPList.Create;
 setlength(delays,length(adelays));
 for k:=0 to high(adelays) do delays[k]:=adelays[k];
 failures:=0;
 max_server_errors:=5;
 on_result:=aonresult;
 inherited Create(false);
 FreeOnTerminate:=false;
end;

destructor TPostThread.Destroy;
var k:integer;
begin
 inherited Destroy;         // waits for the end of Execute
 for k:=0 to jobs.Count-1 do tobject(jobs[k]).Free;
 jobs.Free;
 RTLEventDestroy(wake);
 cs.Free;
end;

function TPostThread.Add(job:TPostJob):boolean;
begin
 cs.Enter;
 try
  Add:=jobs.Count<MAX_WAITING_JOBS;
  if jobs.Count<MAX_WAITING_JOBS then jobs.Add(job) else job.Free;
 finally
  cs.Leave;
 end;
 RTLEventSetEvent(wake);
end;

function TPostThread.Cancel(id:integer):boolean;
var k:integer;
begin
 Cancel:=false;
 cs.Enter;
 try
  for k:=jobs.Count-1 downto 0 do if TPostJob(jobs[k]).id=id then
   begin
    tobject(jobs[k]).Free;
    jobs.Delete(k);
    Cancel:=true;
   end;
 finally
  cs.Leave;
 end;
end;

function TPostThread.Waiting:integer;
begin
 cs.Enter;
 try
  Waiting:=jobs.Count;
 finally
  cs.Leave;
 end;
end;

function TPostThread.Stop(max_ms:integer):boolean;
var t:qword;
begin
 Terminate;
 RTLEventSetEvent(wake);
 t:=GetTickCount64;
 while (not Finished) and (GetTickCount64-t<max_ms) do CheckSynchronize(20);
 on_result:=nil;
 Stop:=Finished;
end;

procedure TPostThread.do_result;
begin
 // main thread
 if cur_res=pr_retry then
  begin
   // back to the first place. Done here, in the same thread that calls
   // Cancel, so that the job cannot be freed while it is reported
   cs.Enter;
   try
    jobs.Insert(0,cur_job);
   finally
    cs.Leave;
   end;
  end;
 if assigned(on_result) then on_result(cur_job,cur_res);
end;

procedure TPostThread.pause(sec:integer);
var t:qword;
begin
 t:=GetTickCount64+qword(sec)*1000;
 while (not Terminated) and (GetTickCount64<t) do RTLEventWaitFor(wake,500);
end;

function TPostThread.post(job:TPostJob):t_post_result;
var ht:TFPHTTPClient;
    req:TStringStream;
    ans:TStringStream;
begin
 job.code:=0;
 job.reply:='';
 job.error:='';
 req:=TStringStream.Create(job.body);
 ans:=TStringStream.Create('');
 ht:=nil;
 try
  try
   ht:=TFPHTTPClient.Create(nil);
   ht.ConnectTimeout:=CONNECT_TIMEOUT_MS;
   ht.IOTimeout:=IO_TIMEOUT_MS;
   ht.AddHeader('Content-Type',job.ctype);
   if job.agent<>'' then ht.AddHeader('User-Agent',job.agent);
   ht.RequestBody:=req;
   ht.HTTPMethod('POST',job.url,ans,[]);
   job.code:=ht.ResponseStatusCode;
   job.reply:=copy(ans.DataString,1,2000);
   if job.code=0 then
    begin
     job.error:='connection closed by the server';
     post:=pr_unknown;
    end else
   if (job.code>=200) and (job.code<300) then post:=pr_ok else
   if (job.code=429) or (job.code>=500) then
    begin
     job.error:='HTTP '+inttostr(job.code);
     inc(job.attempts);
     if job.attempts>=max_server_errors then post:=pr_giveup else post:=pr_retry;
    end else
    begin
     job.error:='HTTP '+inttostr(job.code);
     post:=pr_rejected;
    end;
  except
   on e:ESocketError do
    begin
     job.error:='no connection: '+e.Message;
     post:=pr_retry;
    end;
   on e:EInOutError do
    begin
     job.error:='OpenSSL libraries not found ('+e.Message+')';
     post:=pr_retry;
    end;
   on e:Exception do
    begin
     job.error:=e.ClassName+': '+e.Message;
     if (ht<>nil) and (ht.ResponseStatusCode>0) then job.code:=ht.ResponseStatusCode;
     post:=pr_unknown;
    end;
  end;
 finally
  if ht<>nil then
   begin
    ht.RequestBody:=nil;
    ht.Free;
   end;
  req.Free;
  ans.Free;
 end;
end;

procedure TPostThread.Execute;
var k:integer;
begin
 while not Terminated do
  begin
   cur_job:=nil;
   cs.Enter;
   try
    if jobs.Count>0 then
     begin
      cur_job:=TPostJob(jobs[0]);
      jobs.Delete(0);
     end;
   finally
    cs.Leave;
   end;

   if cur_job=nil then RTLEventWaitFor(wake,1000) else
    begin
     cur_res:=post(cur_job);
     if cur_res=pr_retry then
      begin
       k:=failures;
       if k>high(delays) then k:=high(delays);
       cur_job.retry_sec:=delays[k];
       inc(failures);
       Synchronize(@do_result);
       cur_job:=nil;
       pause(delays[k]);
      end else
      begin
       if cur_res<>pr_giveup then failures:=0;
       Synchronize(@do_result);
       FreeAndNil(cur_job);
      end;
    end;
  end;
end;

{$IFDEF UNIX}{$IFNDEF DARWIN}
{ FPC 3.2.2 does not look for OpenSSL 3 ("libssl.so.3"), the only one
  installed by recent distributions. It is added after version 1.1. }
procedure add_openssl3;
var k:integer;
begin
 for k:=low(DLLVersions) to high(DLLVersions) do if DLLVersions[k]='.3' then exit;
 if high(DLLVersions)-low(DLLVersions)<3 then exit;
 for k:=high(DLLVersions) downto low(DLLVersions)+3 do DLLVersions[k]:=DLLVersions[k-1];
 DLLVersions[low(DLLVersions)+2]:='.3';
end;

initialization
 add_openssl3;
{$ENDIF}{$ENDIF}

{$IFDEF WINDOWS}
{ FPC 3.2.2 looks only for OpenSSL 1.0 (ssleay32/libeay32) and 1.1 on Windows.
  Both have no security updates any more: only OpenSSL 3 is used. All the
  names point to it, so that libssl and libcrypto of different versions are
  never mixed. The libraries are loaded at the first HTTPS connection. }
procedure use_openssl3;
begin
 {$IFDEF WIN64}
 DLLSSLName:='libssl-3-x64.dll';
 DLLUtilName:='libcrypto-3-x64.dll';
 {$ELSE}
 DLLSSLName:='libssl-3.dll';
 DLLUtilName:='libcrypto-3.dll';
 {$ENDIF}
 DLLSSLName2:=DLLSSLName;
 DLLSSLName3:=DLLSSLName;
 DLLUtilName2:=DLLUtilName;
end;

initialization
 use_openssl3;
{$ENDIF}

end.
