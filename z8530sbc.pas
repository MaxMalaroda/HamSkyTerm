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

unit z8530sbc;

{$mode ObjFPC}{$H+}


{*********************************************************************}
{           Routine di gestione delle 8530                            }
{                                                                     }
{ 290400 - Eliminate nella proc. Ip_byteaddress                       }
{          le seguenti variabili: K                                   }
{          Eliminate nella proc. Ramtext_put                          }
{          le seguenti variabili: K                                   }
{          Eliminate nella proc. Ramtext_get                          }
{          le seguenti variabili: L                                   }
{ 220500 - Per la porta con swdcd in off viene assegnato il valore    }
{          E9 come avviene su itahost invece di C9.                   }
{          Impostato $11 anziche' $13 come avviene in Itahost.        }
{          Modifiche di prova da verificare gli effetti               }
{ 230500 - Asteriscata la funzione sendempty perche' non utilizzata   }
{ 240500 - Nella funzione delay0 il campo L e' stato definito         }
{          integer anziche' longint.                                  }
{ 250500 - Asteriscata la funzione keypressed perche' non utilizzata  }
{*********************************************************************}
Interface

Uses Lists;

Const MaxChannels = 4;

Type  TAprsMode = (Aprs_Nessuno,Aprs_Ricezione,Aprs_Trasmissione,Aprs_entrambi,Aprs_RxTxNoloc);

      TChnConst = Array [1..maxchannels] of record
                  Cname:String[4];
                  CClockDiv:Byte;
                  Cvelocita:Longint;
                  Ctxdelay,
                  Ctxdecay,
                  Ctxinfradelay,
                  Ctxrndmin,
                  Ctxrndmax:Byte;
                  Csemprelibero:Boolean;
                  CKissMode:Boolean;
                  Crepeatdelay:Word;
                  CWatchDog:Word;
                  Cimpacchetta,
                  Cdigipeater : boolean;
                  Cslip       : Boolean;
                  CswDCD     : Boolean;
                  Cautoroute : byte;
                  CaprsMode : Taprsmode;
                  Cpersistence:Byte
                 end;

     TGlobalConst = Record
                     CMaxRetries:Byte;
                     CInfoDelay:Longint;
                     CInactivity:Longint
                    end;
     Pglobalconst = ^tglobalconst;

Const DAprsMode : Array [taprsmode] of string[5] = ('No','Rx','Tx','Rx/Tx','RxTxN');



       ChnConst : Tchnconst =

{ Porta 1 } ( (Cname:'PR1';
               Cclockdiv:1;
               cvelocita:38400;
               Ctxdelay:1;
               Ctxdecay:1;
               Ctxinfradelay:1;
               Ctxrndmin:4;
               Ctxrndmax:8;
               Csemprelibero:false;
               CKissMode:false;
               Crepeatdelay:100;
               CWatchDog:500;
               Cimpacchetta:false;
               Cdigipeater:false;
               Cslip:false;
               Cswdcd:false;
               Cautoroute:0;
               Caprsmode:Aprs_Nessuno;
               Cpersistence:128),

{ Porta 2 }   (Cname:'PR2';
               Cclockdiv:0;
               cvelocita:38400;
               Ctxdelay:8;
               Ctxdecay:3;
               Ctxinfradelay:3;
               Ctxrndmin:5;
               Ctxrndmax:15;
               Csemprelibero:false;
               CKissMode:true;
               Crepeatdelay:200;
               CWatchDog:700;
               Cimpacchetta:false;
               Cdigipeater:false;
               Cslip:false;
               Cswdcd:false;
               Cautoroute:0;
               Caprsmode:Aprs_nessuno;
               Cpersistence:128),


{ Porta 3 }   (Cname:'PR3';
               Cclockdiv:0;
               cvelocita:19200;
               Ctxdelay:1;
               Ctxdecay:1;
               Ctxinfradelay:1;
               Ctxrndmin:10;
               Ctxrndmax:15;
               Csemprelibero:false;
               CKissMode:true;
               Crepeatdelay:500;
               CWatchDog:600;
               Cimpacchetta:false;
               Cdigipeater:false;
               Cslip:false;
               cswdcd:false;
               CAutoroute:0;
               Caprsmode:Aprs_nessuno;
               Cpersistence:128),

{ Porta 4 }   (Cname:'PR4';
               Cclockdiv:0;
               cvelocita:19200;
               Ctxdelay:1;
               Ctxdecay:1;
               Ctxinfradelay:1;
               Ctxrndmin:10;
               Ctxrndmax:15;
               Csemprelibero:false;
               CKissMode:true;
               Crepeatdelay:400;
               CWatchDog:1300;
               Cimpacchetta: false;
               Cdigipeater:false;
               Cslip:false;
               cswdcd:false;
               Cautoroute:0;
               Caprsmode:Aprs_Nessuno;
               Cpersistence:128));


      CTIMEDIV : Array [1..1] of word = (7500);

      XTAL    = 4915200;

      MyIpAddressStr = '044.134.181.023';
      {myipaddressstr = '000.000.000.000  023';}



      MaxFrameSize = $410;
      recbufsize   = $fff;
      RecBufMask   = 7;

      TransportMaxSize = $400;

Type  RamTextBlocks=(Tnodes,Tinfo,Tprompt,Troutes,Thtml,Terror,tsignature,tgenparms,TaprsInfo);

      Taltriflags=(AF_NoPortCall,AF_85230,AF_3,AF_4,AF_5,AF_6,AF_7,AF_8,AF_9,AF_10);

Const RamTextBlockSize : array [ramtextblocks] of word =
       (5000,5000,5000,5000,5000,5000,64,3000,512);

      MaxRecBuf = 10000;    { Dimensione max dei blocchi DMA in RX }

Const CMyCall = 'IV3ZXF-15';
      CMyAlias= 'ZXF   ';

      NumTransparent = 4;
      Transpartable : array[1..numtransparent] of string[6] =
                      ('AAAAAA','BBBBBB','CCCCCC','DDDDDD');

      PWLEN  = 5;
      PASSWD : ARRAY [1..PWLEN] OF BYTE = (0,0,0,0,0);

      MaxFrameInit : Array [1..maxchannels] of byte = (6,6,6,4);

      ParaData : Array [1..3] of char = ('N','0','0');


      AltriFlags: Array [taltriflags] of boolean = (true,true,true,false,true,false,true,false,true,false);

      NTxBufFrames = 10;

      MaxTextBlockSize = 5000;

      IperPwd : array [1..pwlen] of byte = (1,8,8,6,2);

Type PRamText = ^TramText;
     TRamText = Record
                 Dimensione,P:Word;
                 Tipo : RamTextBlocks;
                 Ch:Array [1..MaxTextBlockSize] of char
                end;


     Trecbuffer = array [0..recbufsize] of byte;
     Precbuffer = ^trecbuffer;

     TsendBuffer = array [1..MaxFrameSize] of byte;
     PsendBuffer = ^Tsendbuffer;

     TrecMem = Array [1..MAXRECBUF+10] of byte;
     Precmem = ^trecmem;

     TCalend = record giorno,mese:byte;anno:word end;
     Pcalend = ^tcalend;

     Tin_addr = record case integer of
      0:(s_b1,s_b2,s_b3,s_b4:byte);
      1:(s_w1,s_w2:word);
      2:(s_addr:longint)
     end;






Type TSendStatus = (Stop,AttesaRandom,preframe,frame,postframe,Test);


{Function SendEmpty(channel:byte):Boolean;                  230500 }

Var FreeChannel:array [1..maxchannels] of Boolean;
    ChannelCall:array [1..maxchannels] of string[12];
    NodesText,InfoText,PromptText,RoutesText,HtmlText,
    ErrorText,signtext,GenParmText,AprsInfoText : Pramtext;
    Sentinella : Word;
    KissChannel : Byte;
    TimeDiv : word;
    ChnMemory : ^Tchnconst;
    GlobConst : PglobalConst;
    MyIpAddress : Longint;
    CCDUsed : Boolean;
    Calendario : Pcalend;
    Ha_Link_Parallelo:Boolean;
    Para_Address,Para_RemoteAddress : Byte;
    Par_SendList : List0;


Function PutFrame(Var B;FrameSize:Word;Channel:byte;Go:Boolean;KissCh:Byte;Parallelo:boolean):Word;
 { Scrive nel buffer TX tot frames }
var Numinter : Word;
    Tipinter : Byte;


    ActiveChannels : Byte;

    ClockCount : Byte;

    MinStack : Word;

{ Status per Kiss }
Type  TKissRxstat = (RStop,RStart,Rdata,Rescape,Rparam);
      TKissTxstat = (TStop,Tstart,Tdata,Tescape,Tok);

Const Fend  = $C0;
      Fesc  = $DB;
      Tfend = $DC;
      Tfesc = $DD;


var  ChannelData : Array [1..maxchannels] of record
      IsDMA : Boolean;
      FrameLen    : array [0..recbufmask] of word;
      FramePos    : array [0..recbufmask] of word;
      RecBuffer   : Precbuffer;

      LastRecTime,ChanRecBytes,ChanSentBytes : Longint;

      RecWrBuffer,recRdBuffer  : byte;


      Velocita    : Longint;
      Divisore    : Word;
      ClockDiv    : Byte;
      repeatdelay : Word;
      FreeChnCount: shortint;

      RecCounter  : Word;
      FrameLenCounter : Word;

      BaseTimer : Longint;

      OldErrorCount : Word;

      Impacchetta,Digipeater : Boolean;

      SendActualFrameSize : Word;
      SendPointer   : Word;
      SendStatus    : Tsendstatus;
      SendBufSeg,SendBufOfs:word;
      TxDelay       : byte;
      TxInfradelay  : byte;
      TxDecay       : byte;
      TxRndmin,
      TxRndMax      : Byte;
      WatchDog      : Word;
      Semprelibero  : Boolean;  { per gestire le porte locali, senza DCD }

      Timer1:integer;

      { Array per verificare il funzionamento del buffer TX }
      Txbufferhits,RxBufferHits : array [0..5] of word;
      {txintpos : array [0..257] of integer;}

      TxAborts : Word;


      TxUnderrun : Boolean;
      UnderrunTimes : Byte;


      SendBufPtr : Array [0..15] of psendbuffer;
      SendBufSize : Array [0..15] of word;
      SendBufP1,SendBufP2,sendbufpx : Byte;
      SendGo:Boolean;

      Nexttosend : Word;

      Daresettaredma : Boolean;

      RecPtr        : Precmem;
      Cnt,Spt,Opt   : Word;
      Lopt,Lspt  : Word;
      CpuDmaAddress,cpudma4,cpudma6 : Word;

      CountTr,CountTx,CountRx,PercTx,PercRx:word;

      NumRecPacks,Syncs : Longint;

      Z8530Addr,z8530data : word;    { indirizzi della 8530  }

      ResetTimer : word;

      SwDcd : Boolean;


      { Variabili per la gestione del KISS }
      KissMode   : Boolean;
      SlipMode   : Boolean;
      Kiss_Abort  : Boolean;
      Kiss_RxSts : TKissRxStat;
      Kiss_TxSts : TKissTxStat;
      Kiss_Chn   : Byte;
      Kiss_NxtCh : Byte;
      RxParamCode: Byte;
      RxKissChan : Array [0..$F] of byte; { canale virtuale KISS del frame }
      TxKissChan : Array [0..$F] of byte;
      KissReset,kissrxwd  : Word;

      PlusCount : Byte;

      { Controllo AUTOROUTING }
      AutoRoute_Interval : byte; {0 = no autorouting 1..n = minuti autor.}
      AutoRoute_IntervalCent : Longint; { Intervallo autorouting in cent. di secondo }
      AutoRoute_Count : Longint;

      AprsMode : Taprsmode;
      Persistence : byte
     end;

Var MemTime:^Longint;
    StatInit : Longint;
    StatDateInit : Tcalend;
    InfoTimer : Longint;
    Invalidchannels:word;


Implementation

{ Routines per la gestione SBCC }


Const  Data_A   =$1180;     { registro Led }
       Data_B   =$1182;     { PIO porta B - dati          }
       Data_C   =$1184;     { PIO porta C - controllo LCD }
       CTRL_PIO =$1186;     { PIO registro di controllo   }


       GGmese : Array [1..12] of byte= (31,28,31,30,31,30,31,31,30,31,30,31);
       Par_bufsize = 2047;



Type TparBlock=Record
                Sign : Longint;
                Address : Byte;
                Lunghezza : word
               end;
     TPar_Buffer = Array[1..maxframesize+100] of byte;
     PPar_Buffer = ^tpar_buffer;

       T_par_buffer = Object (tbase)
                       Len : word;
                       buf : Ppar_Buffer;
                       constructor Init(B:pointer;l:word);
                       destructor cancella;virtual;
                      end;
       P_par_buffer = ^t_par_buffer;

    tsendbuf = object(tbase)
                Dati : pointer;
                Framesize:word;
                channel:byte;
                go:boolean;
                kissch:byte;
                parallelo:boolean;
                Constructor Init(Var B;Frs:Word;Ch:byte;G:Boolean;KCh:Byte;Par:boolean);
                destructor cancella;virtual;
               end;
    psendbuf = ^tsendbuf;

var sendbufqueue:list0;

Constructor tsendbuf.Init(Var B;Frs:Word;Ch:byte;G:Boolean;KCh:Byte;Par:boolean);
begin
 Getmem(dati,frs);move(b,dati^,frs);
 framesize:=frs;channel:=ch;go:=g;kissch:=kch;parallelo:=par
end;
Destructor tsendbuf.cancella;
begin
 freemem(dati,framesize)
end;
constructor t_par_buffer.Init(B:pointer;l:word);
begin
 len:=l;
 getmem(buf,len);
 move(b^,Buf^,len)
end;

destructor t_par_buffer.cancella;
begin
 freemem(buf,len)
end;

Var Clicker : Byte;
    {Serv1,serv2 : Boolean;}

    { Dati per parallela }
    Par_ReceivedData : Boolean;
    Par_Buffer : Array [0..Par_bufsize] of byte;
    Par_Ptr1,Par_Ptr2:word;

    Lcd_Buffer:string[41];
    Lcd_Delay:Integer;




Procedure AggMinStack;
Begin
end;




Var Par_Rx_Buffer : PPar_Buffer;
    Par_Rx_len : Word;  { Numero di bytes pronti ad essere ricevuti ...}



Function Ip_ByteAddress(z:string):Longint;
Var z1,z2:string[63];
    h:integer;
    a:tin_addr;
begin
 Z1:=z;A.S_Addr:=0;
 If pos('.',z1)>0 then
  begin
   z2:=copy(z1,1,pos('.',z1)-1);delete(z1,1,pos('.',z1));
   Val(z2,a.s_b1,h);If h<>0 then a.s_b1:=0
  end;

 If pos('.',z1)>0 then
  begin
   z2:=copy(z1,1,pos('.',z1)-1);delete(z1,1,pos('.',z1));
   Val(z2,a.s_b2,h);If h<>0 then a.s_b2:=0
  end;

 If pos('.',z1)>0 then
  begin
   z2:=copy(z1,1,pos('.',z1)-1);delete(z1,1,pos('.',z1));
   Val(z2,a.s_b3,h);If h<>0 then a.s_b3:=0
  end;

 Val(z1,a.s_b4,h);If h<>0 then a.s_b4:=0;

 Ip_Byteaddress:=A.S_Addr

end;



Function Ip_StrAddress(L:longint):string;
Var z1,z2:string[63];
    a:tin_addr;
begin
 A.S_Addr:=L;
 With A do
  begin
   Str(s_b1,z1);
   Str(s_b2,z2);z1:=z1+'.'+z2;
   Str(s_b3,z2);z1:=z1+'.'+z2;
   Str(s_b4,z2);z1:=z1+'.'+z2
  end;
 Ip_straddress:=z1
end;

Function Ip_InternetChkSum(I:pointer;l:word):word;
Type Tcheck = array[1..1024] of word;Pcheck=^tcheck;
Var S : Longint;
    K,H,J : integer;
begin
 S:=0;
 H:=L div 2;J:=0;
 for k:=1 to h do
  begin
   Inc(J);
   s:=s + swap(Pcheck(I)^[J])
  end;

 If odd(L) then
  begin
   Inc(j);
   S:=S+(swap(Pcheck(I)^[J]) and $FF00)
  end;

 S:=(s shr 16) + (s and $ffff);
 S:=s+(s shr 16);

 Ip_InternetChksum:=(not S) and $ffff
end;



Procedure Norm0(var z1:string;k:byte);
begin
 While length(z1)<k do z1:='0'+z1;
end;


Procedure RamText_Clear(pt:Pramtext);
begin
 With Pt^ do begin dimensione:=0;p:=1 end
end;

Procedure RamText_Reset(pt:Pramtext);
begin
 With Pt^ do begin p:=1;If dimensione>ramtextblocksize[tipo] then dimensione:=0 end
end;

Function RamText_End(pt:Pramtext):Boolean;
begin
 With Pt^ do RamText_End:=(P>dimensione) or (P>ramtextblocksize[tipo])
end;

Function RamText_Size(pt:Pramtext):Longint;
begin
 With Pt^ do RamText_size:=dimensione
end;

Function RamText_Put(Pt:Pramtext;Var B;LL:Integer;Addcard:boolean):integer;
Begin
 RamText_Put:=0;
 With Pt^ do
  begin
   If (dimensione+LL)<RamTextBlockSize[tipo] then
    begin
     Move(B,ch[dimensione+1],LL);
     Inc(dimensione,LL);
     Ramtext_Put:=LL
    end;
   If AddCarD and (dimensione<RamTextBlockSize[tipo]) then begin Inc(dimensione);Ch[dimensione]:=chr($d) end
  end
end;

Function RamText_Get(Pt:pramtext):string;
var z:string;
Begin
 RamText_Get:='';Z:='';
 With Pt^ do
  begin
   while (p<=dimensione) and (Ch[p]<>chr($D)) and (length(z)<255) do
    begin
     z:=z+ch[p];
     inc(p)
    end;
   inc(p)
  end;
 ramtext_get:=z
end;

Procedure RamText_GetBuf(Pt:pramtext;var buf;size:word);
var Ll:word;
Begin
 With Pt^ do
  begin
   If p>dimensione then exit;
   LL:=size;
   If (p+ll)>dimensione then ll:=dimensione-p+1;
   Move(ch[p],buf,ll);
   p:=p+ll
  end
end;

Procedure Delay0;
Var L : Integer;                                              {240500}
begin
 For L:=1 to 500 do
end;

Procedure Delay(N:Integer);
Var K:Integer;
Begin
 For k:=1 to n do delay0
end;






Procedure Z8530RxMode(addr:word;chan:byte);
Var So:Longint;
Begin


end;




{ 230500 inizio   ******************************************
Function SendEmpty;
Begin
 if channel=9 then
  begin
   sendempty:=true;
   exit
  end;
 sendempty:=false;
 If not validchannel(channel) then exit;
 sendempty:=sendbufqueue.vuota;
end;     *****************************************   230500 fine }

(* Caso limite (esempio):
   P2 = 8
   P1 = 7
   In questo caso il risultato deve essere 0
   6 - 7 = -1 -> 16 - 1 = 15
   15 - 15 -> 0


   P1=0 P2=15 15-0=15 15-15=0

   P1=15 P2=0 0-15=-15 -15+16=1 15-1=14


   *)


Function PutFrame(Var B;FrameSize:Word;Channel:byte;
                     Go:Boolean;KissCh:Byte;Parallelo:boolean):Word;
begin
end;


Procedure PutFrameLocal(Var B;FrameSize:Word;Channel:byte;
                     Go:Boolean;KissCh:Byte;Parallelo:boolean);
begin
end;





end.

