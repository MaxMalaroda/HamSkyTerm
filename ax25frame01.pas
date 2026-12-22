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

unit ax25frame01;

{$mode ObjFPC}{$H+}
{*********************************************************************}
{ 040400  - La variabile Zxf nella Tframe.init e' stata portata da    }
{           String[32] a String[2] in quanto e' utilizzata per        }
{           per appoggio del ssid che e' di 2 caratteri massimo.      }
{           Eliminata la variabile Subaddry in quanto serviva a       }
{           memorizzare il ssid del digi ed e' quindi stata sostituita}
{           da zxf.                                                   }
{           Corretto il fatto che il SSid del digi non veniva         }
{           valorizzato.                                              }
{           LA lunghezza della variabile Addry e' stata portata a     }
{           9 byte invece che 32 in quanto deve memorizzare solo      }
{           il nominativo che e' massimo 9 byte.                      }
{ 290400 - Eliminate nella proc. Show le seguenti variabili non piu'  }
{          utilizzate: Z1, Z2                                         }
{*********************************************************************}
Interface
Uses classes,sysutils,alberi,lists,z8530sbc,ax25util;
Const UAmask       = $63;
      UImask       = $03;
      SABMmask     = $2F;
      DISCmask     = $43;
      FRMRmask     = $87;
      DMmask       = $0F;
      RRMASK  = $1;
      RNRMASK = $5;
      REJMASK = $9;
      MaxDigi = 10;
      MaxFrameData = 2048;
  PID_X25     =$01;    { CCITT X.25 PLP }
  PID_SEGMENT =$08;    { Segmentation fragment }
  PID_AUTOROUT=$75;    { ITANET Autorouting info }
  PID_TEXNET  =$c3;    { TEXNET datagram protocol }
  PID_LQ      =$c4;    { Link quality protocol }
  PID_APPLETALK=  $ca;    { Appletalk }
  PID_APPLEARP =  $cb;    { Appletalk ARP }
  PID_IP      =$cc;    { ARPA Internet Protocol }
  PID_ARP     =$cd;    { ARPA Address Resolution Protocol }
  PID_RARP    =$ce;    { ARPA Reverse Address Resolution Protocol }
  PID_NETROM  =$cf;    { NET/ROM }
  PID_NO_L3x   =$f0;    { No level 3 protocol }

Type Str9=String; // String[9];
     TframeBuf = Array [1..maxframedata + 250] of byte;
     Pframebuf = ^tframebuf;
     Pdatabuf  = ^Tdatabuf;
     Tdatabuf  = Array [1..maxframedata] of byte;

     Psession_seme = ^tsession_seme;


     TseSsstatus = (Null,Disattiva,DaAttivare,DaRispondere,Attiva,AckToSend,AckToRec,
                    RejectToSend,DiscReceived,DaSconnettere,rejreceived,
                    FRMRtosend,PollRequested,Pollreceived,daresettare,RNRreceived,dachiudere,
                    damandareDM,RNRripr,PollForce,TcpIpMode);

     Tsession_seme = Object(tbasetree)
                      Status,NextStatus,Statusbeforernr : TsessStatus;
                      Procedure AddString(Z:String);virtual;
                      procedure sendstrings;virtual;
                     end;

Const DescSessstatus :array[tsessstatus] of string[3] =
                  ('Nul','Dis','DaA','DaR','Att','ATS','ATR',
                    'RjS','DRc','DSc','rjr',
                    'FRM','PRq','Prc','drs','RNR','Dch',
                    'TDM','RRR','PFr','Tcp');


type Tdigirec = record
                 addrx:str9;
                 ctlbyte:byte   { e' il byte usato per verificare l'avvenuto passaggio del pacchetto per il digi }
                end;
     Pdigiaddr = ^tdigiaddr;
     Tdigiaddr = Array [1..MaxDigi] of tdigirec;
     Tsottotipo = (NUL,INFO,SABM,DISC,DM,UA,FRMR,UI,RR,RNR,REJ);

     PUnusedframe  = ^tunusedframe;
     Tunusedframe  = Object(tbase)
                      Datalen : Integer;
                      Data    : Pdatabuf;
                      Npr     : Byte;
                      FrameCrc : Word;
                      Constructor Init(Dt:Pdatabuf;L:Integer;Np:Byte;Crccrc:word);
                      destructor Cancella;Virtual;
                     end;

     Pframe  = ^tframe;
     Tframe  = Object(tunusedframe)
                Addr1   : Str9;
                Addr2   : Str9;
                DigiList : Tdigiaddr;   { Lista di digiaddr }
                Tipo    : Char;     { I=Info U=Unnumbered S=Service }
                Nr,Ns   : Byte;
                Poll,Final,Command,Response : Boolean;
                Sottotipo : Tsottotipo;
                CtrlByte  : Byte;
                PId       : Byte;
                TraceOk   : Boolean;
                InfraFrame : Boolean;
                Chn     : byte;
                F_Parallela : Boolean;
                FrameTime : qword;
                OrgInfraSession : {Pinfrasession;} pointer;
                Valid     : Boolean;    { false = received data is not a correct AX.25 frame }
                Constructor Init(inp:Pframebuf;Len:Word;c:byte);
                Destructor Cancella;Virtual;
                Function CreaBuffer(var out:tframebuf;Var Digi:Tdigiaddr):Word;
                Function TraceInfo(datayes,infra:boolean) : String;
                Function AddDigiID(d:string;flag:byte):boolean; { aggiunge l'ID anti - loop }
                Function HasThisId(d:string):Boolean;
                Procedure Show;
               end;
Const  DesSottotipo : Array  [tsottotipo] of string[4] =
                ('','I','SABM','DISC','DM','UA','FRMR','UI','RR','RNR','REJ');


Var traccia : psession_seme;
    SMonitor : Psession_seme;
    Lcd_monitor : boolean;
    TracciaCh : byte;
    TraceFilter : string[20];

{ true if z can be sent as AX.25 address: 1-6 letters/digits, SSID 0-15 }
Function Ax25AddrOk(z:string):boolean;

Implementation

Function Ax25AddrOk(z:string):boolean;
var w,s:string;
    k,n:integer;
begin
 Ax25AddrOk:=false;
 w:=trim(z);s:='0';
 if pos('-',w)>0 then
  begin
   s:=copy(w,pos('-',w)+1,length(w));
   w:=copy(w,1,pos('-',w)-1)
  end;
 if (length(w)<1) or (length(w)>6) then exit;
 for k:=1 to length(w) do if not (w[k] in ['A'..'Z','0'..'9']) then exit;
 if (length(s)<1) or (length(s)>2) then exit;
 for k:=1 to length(s) do if not (s[k] in ['0'..'9']) then exit;
 n:=strtoint(s);
 Ax25AddrOk:=n<=15
end;

Procedure tsession_seme.AddString(Z:String);
begin
end;
Procedure tsession_seme.sendstrings;
begin
end;

Function Tframe.AddDigiID(d:string;flag:byte):boolean;
Var k:integer;
    giapresente:boolean;
begin
 k:=0;
 repeat
  k:=k+1;
  giapresente:=digilist[k].addrx=d
 until (k>maxdigi) or (digilist[k].addrx='') or giapresente;


 if giapresente then
  begin
   adddigiid:=true;
   exit
  end;

 AddDigiId:=false;

 If k<=maxdigi then
  begin
   AddDigiID:=true;
   with digilist[k] do
    begin
     addrx:=copy(d,1,9);
     ctlbyte:=flag and $80
    end
  end
end;

Function tframe.hasthisid(d:string):boolean;
var k,l:integer;
begin
 k:=1;l:=length(d);
 while (k<maxdigi) and (digilist[k].addrx<>'') and (copy(digilist[k].addrx,1,l)<>d) do k:=k+1;
 hasthisid:=copy(digilist[k].addrx,1,l)=d
end;

Constructor Tunusedframe.Init(Dt:Pdatabuf;L:Integer;Np:Byte;Crccrc:word);
begin
 Datalen:=0;Data:=nil;npr:=$ff;
 If L=0 then exit;
 Datalen:=L;GetMem(data,DataLen);Move(dt^,data^,datalen);
 Npr:=Np;
 FrameCRC:=CrcCrc
end;


Destructor TunusedFrame.Cancella;
begin
 If data<>nil then freemem(data);
 data:=nil
end;



Function Tframe.CreaBuffer(var out:tframebuf;Var Digi:Tdigiaddr):Word;
Var P,K,J,D : Integer;
    B : Byte;
    w1,w2:string;

procedure Sdoppia(var inp,o1,o2:string);
begin
 o1:=trim(inp);o2:='0';   { macros add blanks after the call }
 If pos('-',o1)>0 then
  begin
   o2:=o1;
   o1:=copy(o1,1,pos('-',o1)-1);
   delete(o2,1,pos('-',o2))
  end
end;

Begin
 Fillchar(out,sizeof(out),0);P:=0;
 CreaBuffer:=0;
 command:=not response;
 sdoppia(addr1,w1,w2);
 For K:=1 to 6 do       { Destinatario }
  begin
   Inc(p);
   If k<=length(w1) then out[p]:=ord(w1[k]) shl 1 else out[p]:=$40
  end;
 Val(w2,B,J);If J<>0 then B:=0;B:=((B shl 1) or $60) and $7f;
 If command then B:=b or $80;
 Inc(P);Out[P]:=B;

 sdoppia(addr2,w1,w2);

 For K:=1 to 6 do   { Mittente }
  begin
   Inc(p);
   If k<=length(w1) then out[p]:=ord(w1[k]) shl 1 else out[p]:=$40
  end;
 Val(w2,B,J);If J<>0 then B:=0;B:=((B shl 1) or $61) and $7f;
 If response then B:=b or $80;
 If digi[1].addrx<>'' then b:=b and $FE;
 Inc(P);Out[P]:=B;
 { lista DIGITS }
 If digi[1].addrx<>'' then
  begin
   D:=1;
   while (D<=maxdigi) and (digi[d].addrx<>'') do
    begin
     with digi[D] do
      begin
       sdoppia(addrx,w1,w2);
       For K:=1 to 6 do
        begin
         Inc(p);
         If k<=length(w1) then out[p]:=ord(w1[k]) shl 1 else out[p]:=$40
        end;
       Inc(p);
       Val(w2,B,J);If J<>0 then B:=0;
       B:=((B shl 1) or $60) and $7e;
       B:=B or (ctlbyte and $80);
       Out[p]:=B
      end;
     inc(d)
    end
  end;
 Out[p]:=out[p] or 1;
 { codifica del byte di controllo }
 B:=0;
 Case SottoTipo of
  Info : B:=((Nr shl 5) and $E0) or ((ns shl 1) and $0e);
  { Frame di tipo S }
  RR   : B:=((Nr shl 5) and $E0) or RRMask;
  RNR  : B:=((Nr shl 5) and $E0) or RNRMask;
  REJ  : B:=((Nr shl 5) and $E0) or RejMask;
  { Frame di tipo U }
  SABM : B:=SABMMask;
  DISC : B:=DiscMask;
  DM   : B:=DmMask;
  UA   : B:=UaMask;
  FRMR : B:=FrmrMask;
  UI   : B:=UiMask
 end;
 If poll or final then B:=b or $10;
 Inc(P);out[p]:=B;
 If sottotipo in [Info,ui,sabm] then
  begin
   Inc(P);
   {Out[p]:=$F0;}
   out[p]:=pid;
   If datalen>0 then
    begin
     K:=Datalen;
     If K>(sizeof(out)-P) then K:=sizeof(out)-P;
     Inc(p);Move(Data^[1],Out[P],K);
     Inc(p,K-1)
    end
  end;
 CreaBuffer:=P
end;

{******************************************************************* }
{ Analizza il frame e ricevuto e estrae i dati di controllo e le     }
{ informazioni                                                       }
{ campi passati Inp         = Frame ricevuto e caricato nel buffer   }
{               Len         = Lunghezza                              }
{               C           = Canale                                 }
{******************************************************************* }
Constructor TFrame.init(inp:Pframebuf;Len:Word;c:byte);
Var K        : Integer;
    W        : Integer;
    P        : Integer;
    CallOk   : Boolean;
    Addry    : String;// String[09];                                   { 040400 }
    Zxf      : String; // String[02];                                   { 040400 }

Begin
 Fillchar(addr1,sizeof(addr1),0);
 Fillchar(addr2,sizeof(addr2),0);
 Fillchar(Digilist,sizeof(digilist),0);
 Tipo            := ' ';
 Nr              := 0;
 Ns              := 0;
 FrameCRC        := 0;
 Datalen         := 0;
 Data            := Nil;
 OrgInfraSession := Nil;
 Poll            := False;
 Final           := False;
 Command         := False;
 Response        := False;
 Infraframe      := False;
 TraceOk         := True;
 F_Parallela     := False;
 Sottotipo       := Nul;
 Chn             := C;
 FrameTime       := GetTickCount64;
 Pid             := Pid_no_l3x;
 Valid           := False;
 If len=0 then exit;
{                     shortest frame: 2 addresses (14) + control byte (1) }
 If len<15 then begin
    Addr1:='******';
    Addr2:='$$$$$$';
    Exit;
 end;
 P:=1;
{                                                       Destinatario }
 For K:=1 to 6 do begin
     Addr1:=addr1 + Chr(inp^[P] shr 1);
     Inc(P)
 end;
 Str((Inp^[p] shr 1) and $f,zxf);
 znoendblank(addr1);
 If zxf<>'0' then
    addr1:=addr1 + '-' + zxf;
 Command:=(Inp^[p] and $80)=$80;
 Inc(P);
{                                                           Mittente }
 For K:=1 to 6 do begin
     Addr2:=addr2 + Chr(inp^[P] shr 1);
     Inc(P)
 end;
 Str((Inp^[p] shr 1) and $f,zxf);
 znoendblank(addr2);
 If zxf<>'0' then
    addr2:=addr2 + '-' + zxf;
 Response:=(Inp^[p] and $80)=$80;
{                                               Controllo Nominativi }
 CallOk:=true;
 For K:=1 to length(addr1) do
     If not (addr1[k] in ['A'..'Z','0'..'9',' ','-']) then
        CallOk:=false;
 If callok then
    For K:=1 to length(addr2) do
        If not (addr2[k] in ['A'..'Z','0'..'9',' ','-']) then
           CallOk:=false;
 If Addr2='' then CallOk:=false;
 If not callOk then begin
    Addr1:='******';
    Addr2:='$$$$$$';
    Exit;
 end;
{                                                      Digipeater }
 W:=1;
 While ((inp^[p] and 1)=0) and (w<=maxdigi) do begin
    If (P+8)>Len then Break;       { digi address (7) + control byte (1) }
    Inc(P);
    AddrY:='';
    For K:=1 to 6 do begin
        AddrY:=addrY + Chr(inp^[P] shr 1);
        Inc(P);
    end;
    Str((Inp^[p] shr 1) and $f,zxf);                         { 040400 }
    Znoendblank(addry);
    With Digilist[W] do begin
         If zxf <> '0' then                                  { 040400 }
            Addry:= Addry + '-' + Zxf;                       { 040400 }
         Addrx:=addry;
         Ctlbyte:=inp^[p];
    end;
    Inc(w)
 end;
{                     the address field must end inside the received data }
 If (inp^[p] and 1)=0 then begin
    Addr1:='******';
    Addr2:='$$$$$$';
    For K:=1 to MaxDigi do begin
        DigiList[K].addrx:='';
        DigiList[K].ctlbyte:=0;
    end;
    Exit;
 end;
 Valid:=True;
 Inc(P);
{           Command e response non possono valere contemporaneamente }
 If command and response then begin
    Command:=false;
    Response:=false
 end;
{                                     bits di controllo del pacchetto }
 CtrlByte:=Inp^[P];
 Case Inp^[P] and 3 of
   1:   tipo:='S';
   3:   tipo:='U'
   else begin
        tipo:='I';
        sottotipo:=Info;
        end
   end;
{                                             calcolo sequence number }
 Ns:=0;
 Nr:=0;
 If tipo in ['I','S'] then
    Nr:=(Inp^[P] shr 5) and 7;
 If tipo='I' then
    Ns:=(Inp^[P] shr 1) and 7;
 Poll:=false;
 Final:=false;
{                                       interpretazione di poll-final }
 If (Inp^[P] and $10) = $10 then begin
    If Command then
       Poll:=true;
    If Response then
       Final:=true;
 end;
 If tipo='U' then
    Case inp^[p] and $EF of
         SABMMask : Sottotipo:=Sabm;
         DISCMask : Sottotipo:=Disc;
         DMMask   : Sottotipo:=Dm;
         UAmask   : Sottotipo:=Ua;
         FRMRMask : Sottotipo:=Frmr;
         UIMask   : Sottotipo:=UI
         end;
 If tipo='S' then
    Case inp^[p] and $f of
         RRmask : Sottotipo:=RR;
         RNRmask: Sottotipo:=RNR;
         REJmask: Sottotipo:=REJ
         end;
{                                                  valorizzazione pid }
 Inc(P);
 If P<=Len then Pid:=inp^[p];
{                                                  dati del pacchetto }
 Inc(P);
 If (tipo='I') or ((tipo='U') and (sottotipo in [ui,sabm])) then begin
    DataLen:= Len-P+1;
    If datalen<0 then
       Datalen:=0;
    If Datalen>sizeof(Tdatabuf) then
       DataLen:=Sizeof(Tdatabuf);
    If datalen>0 then begin
       GetMem(data,datalen);
       Move(inp^[P],data^,Datalen);
       For K:=1 to datalen do
           FrameCrc:=FrameCrc xor (FrameCrc + data^[k]);       { crc }
    end
    else
       pid:=Pid_no_l3x;
 end
 else
    pid:=Pid_no_l3x;
end;

Function Tframe.TraceInfo(datayes,Infra:boolean):string;
Var Z,Z1:string;
    L,K,D : Integer;
    S,O,blocklen:Word;
    {Msgw : P_inframessage;}
Begin
 z:='*** ';//Timestr(frametime)+' ';
 If Poll or Final then
  begin
   poll:=false;final:=false;
   if command then poll:=true;
   if response then final:=true
  end;
 z:=z+Addr2+'>'+addr1;
 z:=z+' '+dessottotipo[sottotipo];
 If sottotipo in [info,rr,rnr,rej] then begin str(nr,z1);z:=z+','+z1 end;
 If sottotipo=info then begin str(ns,z1);z:=z+','+z1 end;
 If poll then z:=z+',P';
 If Final then z:=z+',F';
 z:=z+' '+inttohex(pid,2)+' ';
 If digilist[1].addrx<>'' then
  begin
   z:=z+' Dg:';
   For D:=1 to maxdigi do with digilist[d] do if addrx<>'' then
    begin
     if (ctlbyte and $80)=0 then z1:='/N ' else z1:='/R ';
     z:=z+addrx+z1
    end;
  end;

 str(FrameCrc,z1);z:=z+','+z1+' ';


 If (data<>nil) and (datalen>0) and datayes and (not infra) then
  begin
   str(datalen:4,z1);
   z:=z+z1+' ';
   L:=79-length(z);
   If l>datalen then l:=datalen;
   For k:=1 to L do
    If data^[k]<$20 then  z:=z+'#' else z:=z+chr(data^[k])
  end;
{ If (datalen>0) and infra then
  begin
   S:=Seg(data^);O:=Ofs(data^);k:=0;
   while k<datalen do
    begin
     msgw:=ptr(s,o+k);
     BlockLen:=sizeof(msgw^) + msgw^.infralen - 2;
     if blocklen=0 then k:=datalen;
     k:=k + blocklen;

     With msgw^ do if length(z)<100 then
      z:=z+' '+mittente+'|'+destinatario+copy(Infradesc[InfraCommand],1,10)
    end
  end; }

 TraceInfo:=copy(z,1,79);


end;

Procedure Tframe.Show;
Begin
 FrameTime:=GetTickCount64;
 If (tracefilter='') or (pos(tracefilter,addr1)>0) or (pos(tracefilter,addr2)>0)
  then
   If (traccia<>nil) and traceOk and (chn=tracciaCh) then with traccia^ do
    addstring(traceinfo(true,infraframe));
end;

Destructor Tframe.Cancella;
begin
 If data<>nil then Freemem(data);
 data:=nil
end;

begin
 traccia:=nil;tracciach:=0;Smonitor:=nil;Tracefilter:='';lcd_monitor:=false
end.

