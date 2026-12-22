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

unit kissstream01;

{$mode ObjFPC}{$H+}

{ KISS receiver for a TCP stream.
  TCP does not keep frame limits: one read can hold part of a frame, one
  frame or several frames. One decoder per connection keeps its state from
  one read to the next and reports every complete frame.
  No GUI and no operating system calls. }

interface

uses
  Classes, SysUtils, ax25frame01;

const
  KISS_FEND  = $C0;    // Frame  End
  KISS_FESC  = $DB;    // Frame  Escape
  KISS_TFEND = $DC;    // Transposed Frame End
  KISS_TFESC = $DD;    // Transposed Frame Escape

  KISS_MIN_FRAME = 3;  // shorter blocks are ignored

type
  TKissFrameEvent = procedure(var buf:tframebuf; len:integer; second:boolean) of object;

  { TKissDecoder }

  TKissDecoder = class(tobject)
    private
      frame:tframebuf;
      count:integer;
      synced:boolean;      // a FEND has been received
      has_cmd:boolean;     // the KISS command byte has been received
      cmd:byte;
      escape:boolean;
      overflow:boolean;
      second_rx:boolean;
      on_frame:TKissFrameEvent;
      procedure start_frame;
      procedure add_byte(b:byte);
    public
      constructor Create(asecond:boolean; aonframe:TKissFrameEvent);
      procedure Reset;
      procedure Feed(const data; len:integer);
  end;

implementation

constructor TKissDecoder.Create(asecond:boolean; aonframe:TKissFrameEvent);
begin
 inherited Create;
 second_rx:=asecond;
 on_frame:=aonframe;
 Reset;
end;

procedure TKissDecoder.start_frame;
begin
 count:=0;
 has_cmd:=false;
 cmd:=0;
 escape:=false;
 overflow:=false;
end;

procedure TKissDecoder.Reset;
begin
 synced:=false;
 start_frame;
end;

procedure TKissDecoder.add_byte(b:byte);
begin
 if not has_cmd then
  begin
   has_cmd:=true;
   cmd:=b;
  end else if count<MaxFrameData then
  begin
   inc(count);
   frame[count]:=b;
  end else overflow:=true;
end;

procedure TKissDecoder.Feed(const data; len:integer);
var p:pbyte;
    k:integer;
    b:byte;
begin
 p:=@data;
 for k:=1 to len do
  begin
   b:=p^;
   inc(p);

   if b=KISS_FEND then
    begin
     // low nibble of the command byte = 0 : data frame (any KISS port)
     if synced and has_cmd and (not overflow) and ((cmd and $0F)=0) and (count>=KISS_MIN_FRAME) then
       on_frame(frame,count,second_rx);
     synced:=true;
     start_frame;
    end else if synced then
    begin
     if escape then
      begin
       escape:=false;
       case b of
         KISS_TFEND: add_byte(KISS_FEND);
         KISS_TFESC: add_byte(KISS_FESC);
         else add_byte(b);
       end;
      end else if b=KISS_FESC then escape:=true
               else add_byte(b);
    end;
  end;
end;

end.
