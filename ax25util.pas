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

unit ax25util;

{$mode ObjFPC}{$H+}

{*********************************************************************}
{ Funzioni di utilita' generale                                       }
{                                                                     }
{ 020500 - Nella visualizzazione dei parametri inserito nell'elemento }
{          zero la velocita'                                          }
{*********************************************************************}

Interface
Const NumParms = 12;
ParmName : Array [0..numparms] of string[18] =          {020500}
           ('Velocita','TxDelay','TxDecay','TxInfraDelay','TxRandomMin',
            'TxRandomMax','MaxFrameInit','WatchDog','Frack',
            'Trasporto','Digipeater','AutoRouteTime','Modo APRS');

Function NewStrLen(z1:string;ll:Integer):string;
Procedure Zupcase(Var Z:String);
Procedure ZnoBegBlank(Var Z:String);
Procedure ZnoendBlank(Var Z:String);
Function NodePrompt(ww:string) : String;
Procedure ZFirstBlank(Var W:String);
Function CeTratt(z:string):Boolean;
Procedure ZnormCall(Var W:String);
Function OnlyCall(z:string):string;
Procedure depura(var z:string;b:byte);
Function Estract(var w:String):String;
Function ShowParm(Codice:Byte):String;
Procedure InsertNewLine(var dat;lng:word);
Function NewLineDim(var dat;len:word):word;
procedure znormIpAddress(var z:string);
Function EqCall(z1,z2:string):boolean;
Function PortQuality(P:byte):integer;
Function Elabvirgola(var z:String):String;
Function Barra(w:string;Var z:string):Boolean;

Var Myalias,Mycall : string[10];

Implementation
Uses z8530sbc;
Procedure depura(var z:string;b:byte);
begin
 While pos(chr(b),z)>0 do delete(z,pos(chr(b),z),1)
end;
Function ShowParm(Codice:Byte):String;
Var W  : String;
    Y  : String[7];
    W1 : String[4];
    I  : Integer;
begin
 W:='';
 For I:=1 to activechannels do
  begin
   Str(i,y);
   W1:=y+'XX=';
   With channeldata[i] do case codice of
    0 : str(velocita,Y);                                        {020500}
    1 : str(txdelay,Y);
    2 : str(txdecay,Y);
    3 : str(txinfradelay,Y);
    4 : str(txrndmin,Y);
    5 : str(txrndmax,Y);
    6 : Str(MaxFrameInit[i],Y);
    7 : str(WatchDog,Y);
    8 : str(RepeatDelay,Y);
    9 : If impacchetta then Y:='ON ' else Y:='OFF';
   10 : If digipeater then Y:='ON ' else Y:='OFF';
   11 : str(autoroute_interval,Y);
   12 : Y:=Daprsmode[aprsmode]
   end;
   W:=W+newstrlen(w1+y,10);                                     {020500}
  end;
 Str(Codice,Y);
 If length(y)<2 then
    Y:='0'+Y;
 ShowParm:=Newstrlen('X'+Y+' '+ParmName[Codice],25)+W;
end;


Procedure InsertNewLine(var dat;lng:word);
Type tarr = array[1..2048] of byte;

Var found:boolean;
    k,l,Base:integer;
    Len:word;
    LocBuf:pointer;
Begin
 Base:=1;Len:=Lng;
 repeat
  k:=base;
  Found:=false;
  while (k<=len) and (tarr(dat)[k]<>$D) do inc(k);
  If k<=len then
   begin
    found:=true;
    L:=Len-k+1;
    Getmem(locbuf,l);
    move(tarr(dat)[k],locbuf^,l);
    move(locbuf^,tarr(dat)[k+1],l);
    tarr(dat)[k]:=$d;
    tarr(dat)[k+1]:=$a;
    FreeMem(locbuf,l);
    Base:=K+1;
    Inc(len)
   end
 until not found
end;

Function EqCall(z1,z2:string):boolean;
Var x1,x2:string;
Begin
 {eqcall:=(Copy(z1,1,length(z2))=z2) or (copy(z2,1,length(z1))=z1)}
 x1:=copy(z1,1,20);x2:=copy(z2,1,20);

 if pos('-',x1)>0 then x1:=copy(x1,1,pos('-',x1)-1);
 if pos('-',x2)>0 then x2:=copy(x2,1,pos('-',x2)-1);
 znoendblank(x1);znoendblank(x2);

 eqcall:=x1=x2
end;


procedure znormIpAddress(var z:string);
Var w:string[20];
    az:array[1..4] of string[3];
    K,P:integer;
begin
 w:=z;fillchar(az,sizeof(az),0);
 for k:=1 to 3 do
  begin
   p:=pos('.',w);
   If P>0 then
    begin
     az[k]:=copy(w,1,p-1);
     delete(w,1,p)
    end
  end;
 az[4]:=w;
 for k:=1 to 4 do while length(az[k])<3 do az[k]:='0'+az[k];
 w:=az[4];
 for k:=3 downto 1 do w:=az[k]+'.'+w;
 z:=w
end;

Function NewLineDim(var dat;len:word):word;
Type tarr = array[1..2048] of byte;

Var k,h:word;

Begin
 H:=0;
 For k:=1 to len do if tarr(dat)[k]=$d then inc(h);
 NewLineDim:=H
end;

Function Estract(var w:String):String;
Var I : Integer;
begin
 I:=pos(' ',w);If I=0 then I:=length(w)+1;
 estract:=copy(w,1,I-1);delete(w,1,I)
end;

Function NewStrLen(z1:string;ll:Integer):string;
Var z:string;K:integer;
Begin
 K:=LL;If k>250 then k:=250;
 Z:=z1;
 While length(Z)<K do z:=z+' ';
 Newstrlen:=z
end;
Procedure Zupcase(Var Z:String);
Var K:INteger;
begin
 for k:=1 to length(z) do z[k]:=Upcase(z[k])
end;
Procedure ZnoBegBlank(Var Z:String);
begin
 while copy(z,1,1)=' ' do delete(z,1,1)
end;
Procedure ZnoendBlank(Var Z:String);
begin
 while copy(z,length(z),1)=' ' do delete(z,length(z),1)
end;
Function NodePrompt(ww:string) : String;
Var z1,z2:string;
Begin
 z1:=Myalias;Z2:=MyCall;
 Znoendblank(z1);Znoendblank(z2);
 NodePrompt:=Z1+':'+z2+'> '+ww
end;
Procedure ZFirstBlank(Var W:String);
begin
 If pos(' ',w)>0 then w:=Copy(w,1,pos(' ',w)-1)
end;
Function CeTratt(z:string):Boolean;
begin
 Cetratt:=Pos('-',z)>0
end;
Procedure ZnormCall(Var W:String);
Var W1:String;
begin

 If cetratt(w) then
  begin
   W1:=Newstrlen(Copy(copy(w,1,pos('-',w)-1),1,6),6);
   delete(w,1,pos('-',w));w:=copy(w,1,2);
   W:=Copy(W1+'-'+w,1,9)
  end
end;
Function OnlyCall(z:string):string;
var w:string;h:integer;
begin
 W:=copy(z,1,6);
 h:=pos('-',w);
 If H>0 then w:=copy(w,1,H-1);
 Znoendblank(w);
 onlycall:=w
end;

Function PortQuality(P:byte):integer;
Begin
 PortQuality:=1000;
 If P=9 then
  begin
   PortQuality:=1;
   exit
  end;
 If not (p in [1..4]) then exit;
 With Channeldata[p] do
  begin
   If velocita = 38400 then If clockdiv=0 then portquality:=20 else portquality:=3;
   if velocita = 19200 then portquality:=35;
   If velocita = 9600  then portquality:=50;
   if velocita = 4800  then portquality:=80;
   If velocita = 2400  then portquality:=110;
   If velocita = 1200  then portquality:=150;
   If Kissmode then portquality:=10;
  end
end;
Function Elabvirgola(var z:String):String;
begin
 Elabvirgola:=Copy(z,1,pos(',',z)-1);delete(z,1,pos(',',z))
end;

Function Barra(w:string;Var z:string):Boolean;
begin
 Barra:=false;
 If pos(w,Z)>0 then begin Barra:=true;delete(Z,pos(w,Z),length(w)) end
end;

begin
end.


