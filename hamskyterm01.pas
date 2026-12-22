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

unit hamskyterm01;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, Grids, ExtCtrls,
  ComCtrls, StdCtrls, Menus, ActnList, PairSplitter, AdvLed, lNetComponents,
  lNet, ax25frame01, kissstream01, netpost01, XMLConf, Types;

const
   A_KISS_FEND = $C0;    // Frame  End
   A_KISS_FESC = $DB;    // Frame  Escape
   A_KISS_TFEND= $DC;    // Transposed Frame End
   A_KISS_TFESC= $DD;    // Transposed Frame Escape


   sg1_col_from = 1;
   sg1_col_to = 2;
   sg1_col_via = 3;
   sg1_col_msg = 4;
   sg1_col_dup = 5;

   SETTINGS_FILE = 'hamskyterm.xml';

   PROGRAM_AGENT = 'HamSkyTerm/1.3';

   MAX_TX_TEXT = 256;             // AX.25 information field

   CONNECT_WAIT_MS  = 10000;      // time allowed for a connection attempt
   CONNECT_RETRY_MS = 3000;       // pause between two attempts

   SAME_FRAME_MS = 5000;          // same frame heard by the other modem

   MAX_LOG_LINES = 2000;

type

  t_rec_frame_status = (st_null,st_loaded,st_shown);

  Tax25frame = class(tobject)
    private
       frame:pframe;
       status:t_rec_frame_status;
       ticktime:qword;
       tx:boolean;
       fromradio : boolean;
       second_rx:boolean;
       chiave:string;
       orig_frame:pframebuf;
       orig_len:integer;
       rx_utc:TDateTime;
    public
      constructor Create;
      destructor destroy; override;
    end;


  tcellinfo = class(tobject)
    private
    public
      zz:string;
      color:tcolor;
      constructor Create;
  end;

  theardinfo = class(tobject)
    private
    public
      timestamp:TDateTime;
      counter:integer;
      selected:boolean;
      constructor Create;
  end;

  tsaveframe = class(tobject)
    private
    public
      rt : char;
      len:integer;
      buf:Pframebuf;
      constructor create;
      destructor destroy; override;
  end;


  t_sess_mode = (mode_qso,mode_cq,mode_answer);


  // frame uploaded to SatNOGS a short time ago
  tsentframe = class(tobject)
    private
    public
      raw:rawbytestring;
      second_rx:boolean;
      tick:qword;
  end;

  { TForm1 }

  TForm1 = class(TForm)
    bt_add: TButton;
    bt_clear_rx: TButton;
    bt_cq: TButton;
    bt_del: TButton;
    bt_macro: TButton;
    bt_next: TButton;
    bt_pos: TButton;
    bt_prev: TButton;
    bt_send: TButton;
    cb_sat: TComboBox;
    cb_savebin: TCheckBox;
    GroupBox1: TGroupBox;
    GroupBox2: TGroupBox;
    GroupBox3: TGroupBox;
    GroupBox4: TGroupBox;
    gr_heardlist: TGroupBox;
    led_connected: TAdvLed;
    led_connected_rx: TAdvLed;
    MenuItem5: TMenuItem;
    ps1: TPairSplitter;
    ps2: TPairSplitter;
    ps1_1: TPairSplitterSide;
    ps1_2: TPairSplitterSide;
    ps2_1: TPairSplitterSide;
    ps2_2: TPairSplitterSide;
    Panel1: TPanel;
    SatList: TAction;
    AmsatReports: TAction;
    SatnogsFrames: TAction;
    MenuItem6: TMenuItem;
    MenuItem7: TMenuItem;
    a_setup: TAction;
    MainMenu1: TMainMenu;
    MenuItem1: TMenuItem;
    MenuItem2: TMenuItem;
    MenuItem3: TMenuItem;
    MenuItem4: TMenuItem;
    OpenSavedBin: TAction;
    ActionList1: TActionList;
    ktcp: TLTCPComponent;
    ktcprx: TLTCPComponent;
    od1: TOpenDialog;
    sb1: TStatusBar;
    sg1: TStringGrid;
    sg_tx: TStringGrid;
    sg_heard: TStringGrid;
    Timer1: TTimer;
    xp1: TXMLConfig;
    procedure a_setupExecute(Sender: TObject);
    procedure bt_addClick(Sender: TObject);
    procedure bt_clear_rxClick(Sender: TObject);
    procedure bt_cqClick(Sender: TObject);
    procedure bt_delClick(Sender: TObject);
    procedure bt_macroClick(Sender: TObject);
    procedure bt_nextClick(Sender: TObject);
    procedure bt_posClick(Sender: TObject);
    procedure bt_prevClick(Sender: TObject);
    procedure bt_sendClick(Sender: TObject);
    procedure cb_satSelect(Sender: TObject);
    procedure cb_savebinChange(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure FormCreate(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormShow(Sender: TObject);
    procedure ktcpConnect(aSocket: TLSocket);
    procedure ktcpDisconnect(aSocket: TLSocket);
    procedure ktcpReceive(aSocket: TLSocket);
    procedure ktcprxConnect(aSocket: TLSocket);
    procedure ktcprxDisconnect(aSocket: TLSocket);
    procedure ktcprxReceive(aSocket: TLSocket);
    procedure OpenSavedBinExecute(Sender: TObject);
    procedure SatListExecute(Sender: TObject);
    procedure AmsatReportsExecute(Sender: TObject);
    procedure SatnogsFramesExecute(Sender: TObject);
    procedure sg1DblClick(Sender: TObject);
    procedure sg1GetCellHint(Sender: TObject; ACol, ARow: Integer;
      var HintText: String);
    procedure sg1MouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure sg1PrepareCanvas(Sender: TObject; aCol, aRow: Integer;
      aState: TGridDrawState);
    procedure sg_heardDblClick(Sender: TObject);
    procedure sg_heardPrepareCanvas(Sender: TObject; aCol, aRow: Integer;
      aState: TGridDrawState);
    procedure sg_txDblClick(Sender: TObject);
    procedure sg_txKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure sg_txPrepareCanvas(Sender: TObject; aCol, aRow: Integer;
      aState: TGridDrawState);
    procedure sg_txSelectEditor(Sender: TObject; aCol, aRow: Integer;
      var Editor: TWinControl);
    procedure sg_txSelection(Sender: TObject; aCol, aRow: Integer);
    procedure sg_txSetEditText(Sender: TObject; ACol, ARow: Integer;
      const Value: string);
    procedure Timer1Timer(Sender: TObject);
  private
    rec_frame_list : tstringlist;
    sav_buf_list : tstringlist;

    hiscall:string;

    sess_mode : t_sess_mode;

    hearselected:theardinfo;

    kiss_main,kiss_second : TKissDecoder;

    try_main,try_second : qword;         // time of the next connection attempt
    wait_main,wait_second : qword;       // limit of the attempt in progress

    sent_list : tstringlist;             // frames uploaded in the last seconds

    start_dir : string;

    closing : boolean;
    save_error_shown : boolean;

    procedure kiss_frame(var buf:tframebuf;len:integer;second:boolean);
    procedure check_connections;
    procedure load_settings;
    procedure clear_sg1;
    procedure delete_heard(r:integer);
    function heard_by_other_modem(wax25:Tax25frame):boolean;
    procedure satnogs_result(job:TPostJob;res:t_post_result);
    procedure show_waiting;
    function tx_fields_ok(zfrom,zto,zvia,ztext:string):boolean;
    function send_ui(zfrom,zto,zvia,ztext:string;to_satnogs:boolean):boolean;

    function toKiss(input:tframebuf;output:pframebuf;len:integer):integer;
    procedure savebin;
    procedure perform_send;
    procedure perform_sendpos;

    function macro_symbol(z:string):string;

    procedure agg_his_call_on_answer;

    procedure open_saved_binary;


    function lattoAPRS(inp:double):string;
    function lontoAPRS(inp:double):string;


  public
    mycall:string;
    heard_secs:integer;                  // last valid heard list duration
    httpth:TPostThread;                  // SatNOGS uploads

    procedure aggpanel;

    procedure save_settings;
    procedure drop_main;                 // closes the connection, then retries
    procedure drop_second;

  end;

var
  Form1: TForm1;

implementation

{$R *.lfm}

{ TForm1 }

uses lcltype,viaform01,macro01,hamskysetup01,amsatform01,satnogsform01,dateutils,LazSysUtils,DOM,XMLRead;

type   tsavebuf = packed record
        rt     : char;
        time   : array[0..28] of char;
        len    : word;
        data   : tdatabuf
       end;

 const desc_sess_mode : array [mode_qso..mode_answer] of string = ( 'QSO','CQ','ANSWER');


function tform1.toKiss(input:tframebuf;output:pframebuf;len:integer):integer;
var ptr,pout:pbyte;
   k,kisslen:integer;
begin
ptr:=@input[1];
pout:=pbyte(output);
pout^:=A_KISS_FEND;inc(pout);
pout^:=0;inc(pout);kisslen:=2; // primo byte a 0

for k:=1 to len do
 begin
  case ptr^ of
    A_KISS_FEND:
    begin
      if kisslen<maxframedata then begin pout^:=A_KISS_FESC;inc(pout);inc(kisslen) end;
      if kisslen<maxframedata then begin pout^:=A_KISS_TFEND;inc(pout);inc(kisslen) end;
    end;

    A_KISS_FESC:
    begin
      if kisslen<maxframedata then begin pout^:=A_KISS_FESC;inc(pout);inc(kisslen) end;
      if kisslen<maxframedata then begin pout^:=A_KISS_TFESC;inc(pout);inc(kisslen) end;
    end;

    else
    begin
      if kisslen<maxframedata then begin pout^:=ptr^;inc(pout);inc(kisslen) end;
    end;
  end;
  // do_crc(kiss_tx_crc,cc1,cc2,ptr^);
  inc(ptr);
 end;
 pout^:=A_KISS_FEND;inc(kisslen);
 tokiss:=kisslen;
end;


constructor tcellinfo.Create;
begin
 Inherited create;
 zz:='';
 color:=0;
end;

constructor Tax25frame.Create;
begin

 Inherited Create;
 frame:=nil;
 status:=st_null;
 ticktime:=GetTickCount64;
 tx:=false;
 second_rx:=false;
 chiave:=timetostr(now);
 fromradio:=false;
 orig_frame:=nil;
 orig_len:=0;
 rx_utc:=NowUTC;
end;


constructor tsaveframe.create;
begin
 inherited create;
 rt:=' ';
 len:=0;
 buf:=nil;
end;

destructor tsaveframe.destroy;
begin
 if buf<>nil then freemem(buf);
 inherited destroy;
end;

destructor Tax25frame.destroy;
begin
 if frame<>nil then dispose(frame,cancella);
 if orig_frame<>nil then Freemem(orig_frame);
 inherited destroy;
end;

constructor theardinfo.Create;
begin
 timestamp:=now;
 counter:=1;
 selected:=false;
end;

procedure TForm1.Timer1Timer(Sender: TObject);
var k,pt,r,hidx,satidx:integer;
    tick:qword;
    z,w,digiall:string;
    cellinfo:tcellinfo;
    for_me,txdup:boolean;
    uplidx,amsidx:integer;

    cl:array[1..4] of string;

    sn_via,sn_addedvia:string;
    digipeated:boolean;
    hinfo:theardinfo;

    heardtimelimit : tdatetime;


    procedure fill_cl(pp:pframe);
    var kk:integer;
    begin

     with pp^ do
      begin

       cl[1]:=addr2;
       cl[2]:=addr1;
       z:=digilist[1].addrx;
       if (digilist[1].ctlbyte and $80)=$80 then z:=z+'*';
       cl[3]:=z;
       k:=2;
       while (k<=maxdigi) and (digilist[k].addrx<>'') do
        begin
         z:=z+','+digilist[k].addrx;
         if (digilist[k].ctlbyte and $80)=$80 then z:=z+'*';
         inc(k);
        end;
       digiall:=z;
       z:='';
       for kk:=1 to Datalen do z:=z+chr(data^[kk]);
       cl[4]:=z;
      end;
    end;

begin

 tick:=GetTickCount64;

 check_connections;

 pt:=0;
 while pt<rec_frame_list.Count do with Tax25frame(rec_frame_list.Objects[pt]) do
  begin
   case status of
     st_loaded:
      begin
       status:=st_shown;
       txdup:=false;

       fill_cl(frame);

       with frame^ do
        begin


         if tx and (sg1.rowcount>1) then with sg1 do
          begin
           if  (cells[sg1_col_from,rowcount-1]=cl[1]) and
               (cells[sg1_col_to,rowcount-1]=cl[2]) and
               (tcellinfo(objects[sg1_col_via,rowcount-1]).zz=digiall) and
               (cells[sg1_col_msg,rowcount-1]=cl[4]) then txdup:=true;
          end;

         if txdup then with sg1 do
          begin
           cells[0,RowCount-1]:=chiave;// TimeToStr(now);

           cells[sg1_col_dup,rowcount-1]:=inttostr(strtoint(cells[sg1_col_dup,rowcount-1])+1);
           exit;
          end;


         z:='';
         for k:=1 to Datalen do z:=z+chr(data^[k]);

         for_me:=false;
         if copy(z,1,1)=':' then
          begin
           w:=z;
           delete(w,1,1);
           if pos(' ',w)>0 then w:=copy(w,1,pos(' ',w)-1);
           if w=mycall then for_me:=true;
          end;

         // APRS message: ':' + addressee on 9 characters
         if (copy(z,1,1)=':') and (trim(copy(z,2,9))=mycall) then for_me:=true;

         if addr1=mycall then for_me:=true;



         sg1.RowCount:=sg1.RowCount+1;

         if tx then
          begin
           cellinfo:=tcellinfo.Create;
           cellinfo.color:=clYellow;
           sg1.Objects[0,sg1.RowCount-1]:=cellinfo;
          end else if for_me then
          begin
           cellinfo:=tcellinfo.Create;
           cellinfo.color:=RGBToColor($ff,$a0,$a0);
           sg1.Objects[0,sg1.RowCount-1]:=cellinfo;
          end else if addr2=mycall  then
          begin

           cellinfo:=tcellinfo.Create;
           if second_rx then cellinfo.color:=RGBToColor($70,$C0,$70)
                        else cellinfo.color:=RGBToColor($a0,$ff,$a0);
           sg1.Objects[0,sg1.RowCount-1]:=cellinfo;
          end else if second_rx then
          begin
           cellinfo:=tcellinfo.Create;
           cellinfo.color:=RGBToColor($a0,$a0,$a0);
           sg1.Objects[0,sg1.RowCount-1]:=cellinfo;
          end;


         if (not tx) and fromradio and valid then
          begin
           z:=addr2;
           hidx:=sg_heard.Cols[0].IndexOf(z);
           with sg_heard do if hidx<0 then
            begin
             RowCount:=RowCount+1;
             hinfo:=theardinfo.Create;
             Cells[0,rowcount-1]:=addr2;
             Objects[0,rowcount-1]:=hinfo;
             cells[1,RowCount-1]:=TimeToStr(hinfo.timestamp);
             cells[2,RowCount-1]:=inttostr(hinfo.counter);
            end else with theardinfo(Objects[0,hidx]) do
            begin
             timestamp:=now;
             cells[1,hidx]:=TimeToStr(timestamp);
             counter:=counter+1;
             cells[2,hidx]:=inttostr(counter)
            end;
          end;

         //if for_me then
         // begin
         //  hiscall:=addr2;
         //  aggpanel;

           // with sg_tx do for r:=2 to rowcount-1 do
           // begin
           //  cells[2,r]:=macro_symbol(cells[2,r]);
           //  cells[4,r]:=macro_symbol(cells[4,r]);
           //  sg_tx.Row:=2;
           // end;


         // end;



         with sg1 do
          begin
           cells[0,RowCount-1]:=chiave;// TimeToStr(now);
           cells[sg1_col_from,rowcount-1]:=addr2;
           cells[sg1_col_to,rowcount-1]:=addr1;
           z:=digilist[1].addrx;
           digipeated:=(digilist[1].ctlbyte and $80)=$80;

           if fromradio and valid then
            begin
             uplidx:=-1;    // satellite for SatNOGS : one upload for each frame
             amsidx:=-1;    // satellite for AMSAT

             satidx:=Form_Via.getSatIdx(z);
             if satidx>=0 then
              begin
               sn_via:=Form_Via.getVia(satidx);
               sn_addedvia:=form_via.getAddedVia(satidx);
               if ((sn_via<>'') and (z=sn_via) and digipeated) or ((z=sn_addedvia) and (sn_addedvia<>'')) then
                begin
                 if f_setup.cb_satnogs_via.Checked then uplidx:=satidx;
                 if z<>mycall then amsidx:=satidx;
                end
              end;
             if amsidx>=0 then Form_Amsat.sat_heard(amsidx,true,rx_utc);

             satidx:=Form_Via.getSatIdx(addr2);
             if (satidx>=0) and (addr2<>mycall) then
              begin
               if f_setup.cb_satnogs_src.Checked and (uplidx<0) then uplidx:=satidx;
               if amsidx<0 then Form_Amsat.sat_heard(satidx,false,rx_utc);
              end;

             if (uplidx>=0) and (not heard_by_other_modem(Tax25frame(rec_frame_list.Objects[pt]))) then
              f_setup.satnogs_send_message(orig_frame,orig_len,uplidx,rx_utc);
            end;

           if digipeated then z:=z+'*';
           cells[sg1_col_via,rowcount-1]:=z;
           k:=2;
           while (k<=maxdigi) and (digilist[k].addrx<>'') do
            begin
             z:=z+','+digilist[k].addrx;
             if (digilist[k].ctlbyte and $80)=$80 then z:=z+'*';
             inc(k);
            end;
           cellinfo:=tcellinfo.Create;
           cellinfo.zz:=z;
           sg1.Objects[sg1_col_via,rowcount-1]:=cellinfo;

           z:='';
           for k:=1 to Datalen do z:=z+chr(data^[k]);
           cells[sg1_col_msg,rowcount-1]:=z;
           cells[sg1_col_dup,rowcount-1]:='1';
          end;
        end;

      end;
    end;
   if sg1.RowCount>1 then sg1.Row:=sg1.RowCount-1;

   if ((tick - ticktime)>1000) and (status=st_shown) then
    rec_frame_list.Delete(pt) else pt:=pt+1;
  end;



 // only a valid duration is used, otherwise the last one stays
 if not f_setup.e_heard_dur.Focused then
  if trystrtoint(f_setup.e_heard_dur.Text,k) and (k>0) then heard_secs:=k;

 with sg_heard do if not f_setup.e_heard_dur.Focused then
  begin
   k:=1;
   heardtimelimit:=IncSecond(now, -heard_secs);

   while k<RowCount do
    if theardinfo(Objects[0,k]).timestamp<heardtimelimit then delete_heard(k)
                                                         else k:=k+1;
  end;

 for k:=sent_list.Count-1 downto 0 do
  if (GetTickCount64-tsentframe(sent_list.Objects[k]).tick)>SAME_FRAME_MS then sent_list.Delete(k);

 Form_Amsat.timer_tick;
 Form_Satnogs.timer_tick;
 show_waiting;

end;

procedure TForm1.delete_heard(r:integer);
begin
 if sg_heard.Objects[0,r]<>nil then
  begin
   if hearselected=theardinfo(sg_heard.Objects[0,r]) then hearselected:=nil;
   sg_heard.Objects[0,r].Free;
   sg_heard.Objects[0,r]:=nil;
  end;
 sg_heard.DeleteColRow(false,r);
end;

procedure TForm1.clear_sg1;
var r,c:integer;
begin
 for r:=1 to sg1.RowCount-1 do for c:=0 to sg1.ColCount-1 do if sg1.Objects[c,r]<>nil then
  begin
   sg1.Objects[c,r].Free;
   sg1.Objects[c,r]:=nil;
  end;
 while sg1.RowCount>1 do sg1.DeleteColRow(false,1);
end;

{ The same transmission is normally received by both modems: it is uploaded
  once. Equal frames from the same modem are different transmissions. }
function TForm1.heard_by_other_modem(wax25:Tax25frame):boolean;
var raw:rawbytestring;
    k:integer;
    sf:tsentframe;
begin
 heard_by_other_modem:=false;
 raw:='';
 setlength(raw,wax25.orig_len);
 if wax25.orig_len>0 then move(wax25.orig_frame^,raw[1],wax25.orig_len);

 for k:=0 to sent_list.Count-1 do
  begin
   sf:=tsentframe(sent_list.Objects[k]);
   if (sf.second_rx<>wax25.second_rx) and (sf.raw=raw) and ((GetTickCount64-sf.tick)<=SAME_FRAME_MS) then
    begin
     sent_list.Delete(k);      // one copy for each upload
     heard_by_other_modem:=true;
     exit;
    end;
  end;

 sf:=tsentframe.Create;
 sf.raw:=raw;
 sf.second_rx:=wax25.second_rx;
 sf.tick:=GetTickCount64;
 sent_list.AddObject('',sf);
end;

procedure TForm1.satnogs_result(job:TPostJob;res:t_post_result);
begin
 Form_Satnogs.frame_result(job,res);
end;

{ Status bar: what is waiting for the operator }
procedure TForm1.show_waiting;
var z,w:string;
begin
 z:=Form_Amsat.status_text;
 w:=Form_Satnogs.status_text;
 if (z<>'') and (w<>'') then z:=z+'  -  ';
 z:=z+w;
 if sb1.Panels[4].Text<>z then sb1.Panels[4].Text:=z;
end;

{ One attempt at a time for each modem, without disturbing the other one }
procedure TForm1.check_connections;
var tick:qword;
    port:integer;
begin
 if closing then exit;
 tick:=GetTickCount64;

 if not ktcp.Connected then
  if (ktcp.Connecting and (tick>=wait_main)) or ((not ktcp.Connecting) and (tick>=try_main)) then
   begin
    led_connected.State:=lsOff;
    try_main:=tick+CONNECT_RETRY_MS;
    wait_main:=tick+CONNECT_WAIT_MS;
    port:=strtointdef(f_setup.e_port.Text,0);
    if (port>0) and (port<65536) then
     try
      kiss_main.Reset;
      ktcp.Connect(f_setup.e_serverkiss.Text,port);
     except
      led_connected.State:=lsOff;
     end;
   end;

 if f_setup.cb_rxport.Checked and (not ktcprx.Connected) then
  if (ktcprx.Connecting and (tick>=wait_second)) or ((not ktcprx.Connecting) and (tick>=try_second)) then
   begin
    led_connected_rx.State:=lsOff;
    try_second:=tick+CONNECT_RETRY_MS;
    wait_second:=tick+CONNECT_WAIT_MS;
    port:=strtointdef(f_setup.e_port_rx.Text,0);
    if (port>0) and (port<65536) then
     try
      kiss_second.Reset;
      ktcprx.Connect(f_setup.e_serverkiss_rx.Text,port);
     except
      led_connected_rx.State:=lsOff;
     end;
   end;
end;

procedure TForm1.drop_main;
begin
 ktcp.Disconnect(true);
 led_connected.State:=lsOff;
 bt_send.Enabled:=false;
 bt_pos.Enabled:=false;
 try_main:=0;
end;

procedure TForm1.drop_second;
begin
 ktcprx.Disconnect(true);
 led_connected_rx.State:=lsOff;
 try_second:=0;
end;

procedure TForm1.ktcpDisconnect(aSocket: TLSocket);
begin
  led_connected.State:=lsOff;
  bt_send.Enabled:=false;
  bt_pos.Enabled:=false;
end;

procedure TForm1.ktcpReceive(aSocket: TLSocket);
var kisslen:integer;
    kissbuf:tframebuf;
begin
  // 0 = nothing to read, or closed by the server: in this case lNet
  // calls ktcpDisconnect after this event
  kisslen:=aSocket.Get(kissbuf,maxframedata);
  if kisslen>0 then kiss_main.Feed(kissbuf,kisslen);
end;

procedure TForm1.kiss_frame(var buf:tframebuf;len:integer;second:boolean);
var wax25:Tax25frame;
    wsav:tsaveframe;
begin
  if sav_buf_list<>nil then
   begin
    wsav:=tsaveframe.create;
    wsav.len:=len;
    if second then wsav.rt:='r' else wsav.rt:='R';
    getmem(wsav.buf,len);
    Move(buf,wsav.buf^,len);
    sav_buf_list.AddObject(DateTimeToStr(now),wsav);
   end;

  wax25:=Tax25frame.Create;

  wax25.orig_len:=len;
  getmem(wax25.orig_frame,len);
  move(buf,wax25.orig_frame^,len);

  new(  wax25.frame,init(pframebuf(@buf),len,0));
  wax25.second_rx:=second;
  wax25.fromradio:=true;
  wax25.status:=st_loaded;
  with wax25.frame^ do
   rec_frame_list.AddObject(addr1+addr2,wax25);
end;

procedure TForm1.ktcprxConnect(aSocket: TLSocket);
begin
  led_connected_rx.State:=lsOn;
end;

procedure TForm1.ktcprxDisconnect(aSocket: TLSocket);
begin
  led_connected_rx.State:=lsOff;
end;

procedure TForm1.ktcprxReceive(aSocket: TLSocket);
var kisslen:integer;
    kissbuf:tframebuf;
begin
  kisslen:=aSocket.Get(kissbuf,maxframedata);
  if kisslen>0 then kiss_second.Feed(kissbuf,kisslen);
end;

procedure TForm1.OpenSavedBinExecute(Sender: TObject);
begin
  open_saved_binary;
end;

procedure TForm1.SatListExecute(Sender: TObject);
begin
    // every exit but SAVE discards the changes
    if Form_Via.ShowModal<>mrYes then Form_Via.load_list;
end;

procedure TForm1.AmsatReportsExecute(Sender: TObject);
begin
  Form_Amsat.Show;
end;

procedure TForm1.SatnogsFramesExecute(Sender: TObject);
begin
  Form_Satnogs.Show;
end;

procedure tform1.agg_his_call_on_answer;
var r:integer;
begin
  with form_macro do
       begin
        load_macro;
        if sg_macro_answer.RowCount<2 then exit;

        sg_tx.RowCount:=sg_macro_answer.RowCount;

        sg_tx.Cells[0,1]:='';

        sg_tx.Cells[2,1]:=macro_symbol(sg_macro_answer.cells[1,1]);
        sg_tx.Cells[4,1]:=macro_symbol(sg_macro_answer.cells[2,1]);

        for r:=2 to sg_macro_answer.RowCount-1 do
         begin
          sg_tx.Cells[0,r]:='';
          sg_tx.cells[1,r]:=sg_tx.cells[1,1];
          sg_tx.Cells[2,r]:=macro_symbol(sg_macro_answer.cells[1,r]);
          sg_tx.cells[3,r]:=sg_tx.cells[3,1];
          sg_tx.Cells[4,r]:=macro_symbol(sg_macro_answer.cells[2,r]);
         end
      end
end;

procedure TForm1.sg1DblClick(Sender: TObject);
var z,w:string;
    r,c,k:integer;
    z_call:string;
    samehis:boolean;
begin
    if sg1.row>0 then
     begin
      // risponde a me ?
      z_call:=sg1.cells[sg1_col_from,sg1.Row];

      if z_call=mycall then exit;

      samehis:=hiscall=z_call;
      hiscall:=z_call;



      z:=':'+mycall;
      w:=sg1.Cells[sg1_col_msg,sg1.Row];

      if (sess_mode=mode_cq) and ((pos(z,w)>0) or (sg1.cells[sg1_col_to,sg1.Row]=mycall)) then
       begin
        with sg_tx do for r:=2 to rowcount-1 do
         begin
          cells[2,r]:=macro_symbol(cells[2,r]);
          cells[4,r]:=macro_symbol(cells[4,r]);
         end;
        sg_tx.Row:=2;
        sess_mode:=mode_qso;
       end else if not samehis then
       begin
        agg_his_call_on_answer;
        sg_tx.Row:=1;
        sess_mode:=mode_answer;
        sg_tx.Cells[0,1]:='';
       end;
      aggpanel;
     end
end;

procedure TForm1.sg1GetCellHint(Sender: TObject; ACol, ARow: Integer;
  var HintText: String);
begin
  if sg1.Objects[acol,arow]<>nil then
   hinttext:=tcellinfo(sg1.Objects[acol,arow]).zz
  else hinttext:='';
end;

procedure TForm1.sg1MouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var acol,arow,k:integer;
begin
  sg1.MouseToCell(X, Y, ACol, ARow);
  if (arow>0) and (acol=1) then
   begin
    for k:=1 to sg_tx.RowCount-1 do sg_tx.Cells[2,k]:=sg1.Cells[acol,arow];
   end;
end;

procedure TForm1.sg1PrepareCanvas(Sender: TObject; aCol, aRow: Integer;
  aState: TGridDrawState);
begin
  if acol=0 then exit;
  if arow=0 then exit;
  // if arow=sg1.Row then exit; > if gdSelected  in astate...
  with (sender as TStringGrid) do
   begin
    if (objects[0,aRow]<>nil) and (tcellinfo(objects[0,arow]).color>0) then
     begin
      Canvas.Brush.Color:=tcellinfo(sg1.objects[0,arow]).color;
      Canvas.font.Color:=clBlack;
     end else
     begin
      Canvas.Brush.Color:=clWhite;
      Canvas.font.Color:=clBlack;
     end;
    if gdSelected in aState then canvas.Font.Bold:=true;
   end
end;

procedure TForm1.sg_heardDblClick(Sender: TObject);
begin
 if sg_heard.Row>0 then
  begin
   hiscall:=sg_heard.Cells[0,sg_heard.row];
   agg_his_call_on_answer;
   sg_tx.Row:=1;
   sess_mode:=mode_answer;

   if sg_heard.Objects[0,sg_heard.Row]<>nil then
    begin
     if hearselected<>nil then hearselected.selected:=false;
     hearselected:=theardinfo(sg_heard.Objects[0,sg_heard.Row]);
     hearselected.selected:=true;
    end;

   aggpanel;
   sg_heard.Invalidate;
  end;
end;

procedure TForm1.sg_heardPrepareCanvas(Sender: TObject; aCol, aRow: Integer;
  aState: TGridDrawState);
begin
 with (sender as TStringGrid) do
  begin
   if (objects[0,arow]<>nil) and  theardinfo(sg_heard.Objects[0,arow]).selected then
    begin
     canvas.Brush.Color:=clYellow;
     canvas.Font.Bold:=true;
    end
  end
end;

procedure TForm1.sg_txDblClick(Sender: TObject);

var
  MousePos: TPoint;
  ACol, ARow: Integer;

begin

   MousePos := Sg_tx.ScreenToClient(Mouse.CursorPos);
   sg_tx.MouseToCell(mousepos.X,mousepos.Y,acol,arow);
   if arow<1 then exit;      // title row
   sg_tx.Row:=arow;

  if ktcp.Connected then perform_send
   else application.MessageBox('Cannot send if not connected to server !!!','ERROR',MB_IconStop);
end;

procedure TForm1.sg_txKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState
  );
begin
  if ord(key)=VK_TAB then with tstringgrid(sender) do if ssShift in Shift then
     begin
      if Col>1 then
       begin
        Col:=Col-1;
        EditorMode:=true;
        key:=0;
       end else if row>1 then
       begin
        row:=row-1;
        Col:=1;
        EditorMode:=true;
        key:=0;

       end;
     end else

     begin
      if Col<(ColCount-1) then
       begin
        Col:=Col+1;
        EditorMode:=true;
        key:=0;
       end else if row<(rowcount-1) then
       begin
        row:=row+1;
        Col:=1;
        EditorMode:=true;
        key:=0;

       end;
     end;

end;

procedure TForm1.sg_txPrepareCanvas(Sender: TObject; aCol, aRow: Integer;
  aState: TGridDrawState);
begin
  if acol=0 then exit;

  with (sender as TStringGrid) do if RowCount > 2 then
   begin
    if aRow = Row then
     begin
      canvas.Brush.Color:=clLime;
      canvas.font.Color:=clBlack;
     end;
   end;
end;

procedure TForm1.sg_txSelectEditor(Sender: TObject; aCol, aRow: Integer;
  var Editor: TWinControl);
var k:integer;
begin
end;

procedure TForm1.sg_txSelection(Sender: TObject; aCol, aRow: Integer);
begin
  if sg_tx.Row>1 then
   begin
    sess_mode:=mode_qso;
    aggpanel;
   end;
end;

procedure TForm1.sg_txSetEditText(Sender: TObject; ACol, ARow: Integer;
  const Value: string);
begin
  if (Value <> UpperCase(Value)) and (acol<>4) then
  begin
    (sender as TStringGrid).Cells[ACol, ARow] := UpperCase(Value);
  end;

  if (acol=1) and (arow=1) then
   begin
    xp1.SetValue('station/call',sg_tx.Cells[1,1]);
    mycall:=sg_tx.Cells[1,1];
    aggpanel;
   end;

end;

procedure tform1.aggpanel;
begin
  sb1.Panels[1].Text:='My call:'+mycall;
  if hiscall='' then
   begin
    sb1.Panels[2].Text:='His call:*NONE*';
    if hearselected<>nil then
     begin
      hearselected.selected:=false;
      hearselected:=nil;
      sg_heard.Invalidate;
     end;
   end
                else   sb1.panels[2].text:='His call:'+hiscall;
  sb1.Panels[3].text:='Mode:'+desc_sess_mode[sess_mode];

end;

procedure TForm1.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
var r,c,st:integer;
begin


  xp1.SetValue('txgrid/rowcount',sg_tx.RowCount-1);

  with sg_tx do for r:=1 to rowcount-1 do
   begin
    if r=1 then st:=2 else st:=1;
    for c:=st to colcount-1 do xp1.SetValue('txgrid/rows/r'+inttostr(r)+'/c'+inttostr(c),cells[c,r]);
   end;
  r:=sg_tx.RowCount;
  while xp1.GetValue('txgrid/rows/r'+inttostr(r)+'/c1','') <> '' do
   begin
    xp1.DeletePath('txgrid/rows/r'+inttostr(r));
    inc(r);
   end;
  xp1.SetValue('mainwindow/position/top',top);
  xp1.SetValue('mainwindow/position/left',left);
  xp1.SetValue('mainwindow/size/width',width);
  xp1.SetValue('mainwindow/size/height',height);

  xp1.SetValue('mainwindow/internal/ps1',ps1.position);
  xp1.SetValue('mainwindow/internal/ps2',ps2.position);

  with sg1 do
   begin
    for c:=0 to colcount-1 do xp1.SetValue('mainwindow/sg1/c'+inttostr(c),colwidths[c]);
   end;

  with sg_tx do
   begin
    for c:=0 to colcount-1 do xp1.SetValue('mainwindow/sg_tx/c'+inttostr(c),colwidths[c]);
   end;



  xp1.SetValue('session/mode',ord(sess_mode));
  xp1.SetValue('session/hiscall',hiscall);


  save_settings;
  canclose:=true;
end;

{ true if the file exists and is a readable settings file }
function settings_file_ok(const z:string):boolean;
var d:TXMLDocument;
begin
 settings_file_ok:=false;
 if not FileExists(z) then exit;
 d:=nil;
 try
  try
   ReadXMLFile(d,z);
   settings_file_ok:=(d<>nil) and (d.DocumentElement<>nil) and (d.DocumentElement.NodeName='CONFIG');
  except
   // damaged file
  end;
 finally
  d.Free;
 end;
end;

procedure tform1.load_settings;
var z,bad:string;
begin
 z:=start_dir+SETTINGS_FILE;
 if not settings_file_ok(z) then
  begin
   if FileExists(z) then
    begin
     DateTimeToString(bad,'yyyymmddhhnnss',Now);
     bad:=z+'.damaged_'+bad;
     RenameFile(z,bad);
     if settings_file_ok(z+'.bak')
      then ShowMessage('The settings file was damaged: the last good copy is used.'+LineEnding+'Damaged file: '+bad)
      else ShowMessage('The settings file was damaged: the program starts with default settings.'+LineEnding+'Damaged file: '+bad);
    end;
   if settings_file_ok(z+'.bak') then z:=z+'.bak' else exit;
  end;
 try
  xp1.LoadFromFile(z);
 except
  on e:Exception do ShowMessage('Cannot read the settings: '+e.Message);
 end;
end;

{ Writes a new file first, so that a crash never leaves a damaged one.
  The previous settings are kept in hamskyterm.xml.bak }
procedure tform1.save_settings;
var z:string;
    ff:TFileStream;
begin
 z:=start_dir+SETTINGS_FILE;
 try
  ff:=TFileStream.Create(z+'.new',fmCreate);
  try
   xp1.SaveToStream(ff);
  finally
   ff.Free;
  end;
  if FileExists(z) then
   begin
    if FileExists(z+'.bak') then DeleteFile(z+'.bak');
    if not RenameFile(z,z+'.bak') then raise EInOutError.Create('cannot replace '+z);
   end;
  if not RenameFile(z+'.new',z) then raise EInOutError.Create('cannot create '+z);
  save_error_shown:=false;
 except
  on e:Exception do if not save_error_shown then
   begin
    save_error_shown:=true;
    ShowMessage('Cannot save the settings: '+e.Message);
   end;
 end;
end;

procedure tform1.savebin;
var z,w:string;
    ff : TFileStream;
    k:integer;
    sbuf:tsavebuf;
begin
 if sav_buf_list=nil then exit;
 if sav_buf_list.Count=0 then exit;
 DateTimeToString(z, 'yyyymmddhhmmss', Now);

 w:='';
 if cb_sat.ItemIndex>=0 then
  begin
   w:='_'+cb_sat.Items[cb_sat.ItemIndex]+'_';
   while pos(' ',w)>0 do delete(w,pos(' ',w),1);
   // characters not allowed in file names
   for k:=1 to length(w) do if not (w[k] in ['A'..'Z','a'..'z','0'..'9','_','-','.']) then w[k]:='_';
  end;

 ff:=nil;
 try
 try
 ff:=tfilestream.Create(start_dir+'HAMFRA'+w+z+'.bin',fmCreate);
 for k:=0 to sav_buf_list.count-1 do  with tsaveframe(sav_buf_list.Objects[k]) do
  begin
   fillchar(sbuf,sizeof(sbuf)-sizeof(sbuf.data),0);
   sbuf.rt:=rt;
   sbuf.len:=len;
   move(buf^,sbuf.data,len);
   StrPCopy(sbuf.time,sav_buf_list.Strings[k]);
   ff.WriteBuffer(sbuf,sizeof(sbuf) - sizeof(sbuf.data) + sbuf.len);
  end;
 finally
  ff.Free;
 end;
 except
  on e:Exception do ShowMessage('Cannot save the binary traffic: '+e.Message);
 end;
end;

procedure TForm1.FormClose(Sender: TObject; var CloseAction: TCloseAction);
var ended:boolean;
begin
 closing:=true;
 Timer1.Enabled:=false;

 ktcp.Disconnect(true);
 ktcprx.Disconnect(true);

 // a thread still busy with the network ends with the program
 ended:=httpth.Stop(2000);
 Form_Satnogs.shutdown;
 if ended then FreeAndNil(httpth);
 Form_Amsat.shutdown;

 rec_frame_list.Clear;
 sent_list.Clear;

 if sav_buf_list<>nil then
  begin
   savebin;
   sav_buf_list.Clear;

  end;

 clear_sg1;
 while sg_heard.RowCount>1 do delete_heard(1);
end;

procedure TForm1.bt_sendClick(Sender: TObject);
begin
 perform_send;
end;

procedure TForm1.cb_satSelect(Sender: TObject);
var r:integer;
    z:string;
begin
 z:=Form_Via.getVia(cb_sat.ItemIndex);
 for r:=1 to sg_tx.RowCount-1 do sg_tx.Cells[3,r]:=z;
 xp1.SetValue('viaconfig/selected',cb_sat.ItemIndex);


end;

procedure TForm1.cb_savebinChange(Sender: TObject);
begin

  xp1.SetValue('options/savebin',cb_savebin.Checked);

  if cb_savebin.Checked then
   begin
    if sav_buf_list=nil then
     begin
      sav_buf_list:=TStringList.Create;
      sav_buf_list.OwnsObjects:=true;
     end;
   end else
   begin
    if sav_buf_list<>nil then
     begin
      savebin;
      sav_buf_list.Clear;
      sav_buf_list.Free;
      sav_buf_list:=nil;
     end;
   end;
end;




procedure TForm1.bt_addClick(Sender: TObject);
var k:integer;
begin
  with sg_tx do
   begin
    rowcount:=rowcount+1;
    for k:=1 to ColCount-1 do cells[k,rowcount-1]:=cells[k,1];
   end;
end;

procedure TForm1.a_setupExecute(Sender: TObject);
begin
  f_setup.Show;
end;

procedure TForm1.bt_clear_rxClick(Sender: TObject);
begin
 clear_sg1;
end;

function tform1.macro_symbol(z:string):string;
var w,t,h,m:string;
    p:integer;

begin

 w:=z;

 t:='{MY}';
 p:=pos(t,w);
 m:=mycall;
 while length(m)<9 do m:=m+' ';
 while p>0 do
  begin
   delete(w,p,length(t));
   insert(m,w,p);
   p:=pos(t,w);
  end;

 if hiscall<>'' then
  begin
   h:=hiscall;
   while length(h)<9 do h:=h+' ';
   t:='{HIS}';
   p:=pos(t,w);
   while p>0 do
    begin
     delete(w,p,length(t));
     insert(h,w,p);
     p:=pos(t,w);
    end;
  end;

 macro_symbol:=w
end;

procedure TForm1.bt_cqClick(Sender: TObject);
var r,c:integer;
    z_via:string;
begin
 hiscall:='';
 sess_mode:=mode_cq;
 aggpanel;
  with form_macro do
   begin
    load_macro;

    if sg_macro_call.RowCount<2 then exit;

    sg_tx.RowCount:=sg_macro_call.RowCount;

    sg_tx.Cells[2,1]:=macro_symbol(sg_macro_call.cells[1,1]);
    sg_tx.Cells[4,1]:=macro_symbol(sg_macro_call.cells[2,1]);



    for r:=2 to sg_macro_call.RowCount-1 do
     begin
      sg_tx.cells[1,r]:=sg_tx.cells[1,1];
      sg_tx.Cells[2,r]:=macro_symbol(sg_macro_call.cells[1,r]);
      sg_tx.cells[3,r]:=sg_tx.cells[3,1];
      sg_tx.Cells[4,r]:=macro_symbol(sg_macro_call.cells[2,r]);


     end;


   end;
  sg_tx.Row:=1;
end;

procedure TForm1.bt_delClick(Sender: TObject);
begin
  if sg_tx.RowCount>2 then sg_tx.DeleteRow(sg_tx.row);
end;

procedure TForm1.bt_macroClick(Sender: TObject);
begin
  form_macro.ShowModal;
end;

procedure TForm1.bt_nextClick(Sender: TObject);
begin
  with sg_tx do if row<(rowcount-1) then row:=row+1;
end;

procedure TForm1.bt_posClick(Sender: TObject);
begin
  if ktcp.Connected then  perform_sendpos else
    application.MessageBox('You cannot send position if KISS server is not connected!','ERROR',MB_ICONSTOP);
end;


procedure tform1.open_saved_binary;
var ff:tfilestream;
    l1,l2:integer;
    sb:tsavebuf;
    wax25:tax25frame;
    z:string;
begin
  if od1.Execute then
   begin
    try
    ff:=TFileStream.Create(od1.FileName,fmOpenRead or fmShareDenyWrite);
    try
    repeat
     l1:=ff.Read(sb,sizeof(sb)-sizeof(sb.data));
     if l1=(sizeof(sb)-sizeof(sb.data)) then
      begin
       if sb.len>sizeof(sb.data) then raise EReadError.Create('not a HamFrame file, or damaged');
       l2:=ff.Read(sb.data,sb.len);
       if l2<sb.len then raise EReadError.Create('the file is not complete');
       sb.time[high(sb.time)]:=#0;
       if l2>0 then
        begin

         wax25:=Tax25frame.Create;
         new(  wax25.frame,init(pframebuf(@sb.data),sb.len,0));
         wax25.status:=st_loaded;
         wax25.tx:=sb.rt='T';
         wax25.second_rx:=sb.rt='r';
         z:=strpas(sb.time);
         if pos(' ',z)>0 then
          begin
           delete(z,1,pos(' ',z));
           wax25.chiave:=z
          end;
         with wax25.frame^ do
          rec_frame_list.AddObject(addr1+addr2,wax25);
        end;
      end;
    until l1<>(sizeof(sb)-sizeof(sb.data));
    finally
     ff.Free;
    end;
    except
     on e:Exception do ShowMessage('Open saved binary file: '+e.Message);
    end;
   end;
end;


procedure TForm1.bt_prevClick(Sender: TObject);
begin
 with sg_tx do if row>1 then row:=row-1;
end;

procedure TForm1.FormCreate(Sender: TObject);
var r,c,st,k,h:integer;
begin
  closing:=false;
  save_error_shown:=false;
  // the open dialog can change the current folder
  start_dir:=IncludeTrailingPathDelimiter(GetCurrentDir);

  rec_frame_list:=tstringlist.Create;
  rec_frame_list.OwnsObjects:=true;
  sent_list:=tstringlist.Create;
  sent_list.OwnsObjects:=true;
  kiss_main:=TKissDecoder.Create(false,@kiss_frame);
  kiss_second:=TKissDecoder.Create(true,@kiss_frame);
  try_main:=0;wait_main:=0;
  try_second:=0;wait_second:=0;
  heard_secs:=120;

  DefaultFormatSettings.DecimalSeparator := '.';

  load_settings;
  if xp1.GetValue('author/Copyright','')='' then
   begin
    xp1.SetValue('author/Copyright','C IV3ZXF-2026');
    save_settings;
   end;

  hearselected:=nil;

  top:=xp1.GetValue('mainwindow/position/top',top);
  left:=xp1.GetValue('mainwindow/position/left',left);
  Width:=xp1.GetValue('mainwindow/size/width',width);
  Height:=xp1.GetValue('mainwindow/size/height',height);

  ps1.Position:=xp1.GetValue('mainwindow/internal/ps1',ps1.position);
  ps2.position:=xp1.GetValue('mainwindow/internal/ps2',ps2.position);

  with sg1 do
   begin
    for c:=0 to colcount-1 do ColWidths[c]:=xp1.GetValue('mainwindow/sg1/c'+inttostr(c),colwidths[c]);
   end;

  with sg_tx do
   begin
    for c:=0 to colcount-1 do ColWidths[c]:=xp1.GetValue('mainwindow/sg_tx/c'+inttostr(c),colwidths[c]);
   end;


  sess_mode:=t_sess_mode(xp1.GetValue('session/mode',ord(mode_qso)));
  hiscall:=xp1.GetValue('session/hiscall','');
  sg_tx.Cells[1,1]:=xp1.GetValue('station/call','NOCALL');
  mycall:=sg_tx.Cells[1,1];
  aggpanel;

  sg_tx.RowCount:=xp1.GetValue('txgrid/rowcount',sg_tx.RowCount-1)+1;

  with sg_tx do for r:=1 to rowcount-1 do
   begin
    if r=1 then st:=2 else st:=1;
    for c:=st to colcount-1 do cells[c,r]:=xp1.GetValue('txgrid/rows/r'+inttostr(r)+'/c'+inttostr(c),cells[c,r]);
   end;


  cb_savebin.Checked:=xp1.GetValue('options/savebin',cb_savebin.Checked);

  cb_savebinChange(nil);      // creates the list if needed



  if paramcount>0 then
   begin
    k:=1;
    while (k<paramcount) and (ParamStr(k)<>'-V') do k:=k+1;
    if k<paramcount then
     begin
      k:=k+1;
      for h:=1 to sg_tx.RowCount-1 do sg_tx.Cells[3,h]:=uppercase(copy(paramstr(k),1,9))
     end;

   end;

  httpth:=TPostThread.Create([5,15,30,60,120],@satnogs_result);
end;

{ APRS format: degrees, minutes and hundredths of minute (DDMM.hh) }
function tform1.lattoAPRS(inp:double):string;
var h:integer;
    z:string;
begin
 h:=round(abs(inp)*6000);
 z:=format('%.2d%.2d.%.2d',[h div 6000,(h mod 6000) div 100,h mod 100]);
 if inp<0 then lattoAPRS:=z+'S'
          else lattoAPRS:=z+'N';
end;

function tform1.lontoAPRS(inp:double):string;
var h:integer;
    z:string;
begin
 h:=round(abs(inp)*6000);
 z:=format('%.3d%.2d.%.2d',[h div 6000,(h mod 6000) div 100,h mod 100]);
 if inp<0 then lontoAPRS:=z+'W'
          else lontoAPRS:=z+'E';
end;

function tform1.tx_fields_ok(zfrom,zto,zvia,ztext:string):boolean;
var z:string;
begin
 z:='';
 if not Ax25AddrOk(zfrom) then z:='FROM' else
 if not Ax25AddrOk(zto) then z:='TO' else
 if (trim(zvia)<>'') and (not Ax25AddrOk(zvia)) then z:='VIA';
 if z<>'' then
  begin
   z:='Field '+z+' is not a valid address: 1-6 letters or digits, then -0 ... -15 if needed. Only one VIA is possible.';
   application.MessageBox(pchar(z),'ERROR',mb_iconstop);
   exit(false);
  end;
 if length(ztext)>MAX_TX_TEXT then
  begin
   z:='Text too long: '+inttostr(length(ztext))+' characters, maximum '+inttostr(MAX_TX_TEXT);
   application.MessageBox(pchar(z),'ERROR',mb_iconstop);
   exit(false);
  end;
 tx_fields_ok:=true;
end;

{ Sends one UI frame. The fields have been checked by tx_fields_ok }
function tform1.send_ui(zfrom,zto,zvia,ztext:string;to_satnogs:boolean):boolean;
var k,framelen,kisslen,vialen:integer;
    fr:Pframe;
    buf1,buf2:TframeBuf;
    wax25:Tax25frame;
    wsav:tsaveframe;
begin
  send_ui:=false;

  new(fr,init(nil,0,0));

  with fr^ do
   begin
    addr1:=trim(zto);
    addr2:=trim(zfrom);

    Sottotipo:=UI;

    pid:=$f0;

    for k:=1 to MaxDigi do
     begin
      DigiList[k].addrx:='';
      digilist[k].ctlbyte:=0;
     end;
    vialen:=1;
    digilist[vialen].addrx:=trim(zvia);

    datalen:=Length(ztext);
    if datalen>0 then
     begin
      getmem(data,datalen);
      for k:=1 to datalen do data^[k]:=ord(ztext[k]);
     end;

    framelen:=CreaBuffer(buf1,digilist);
    kisslen:=toKiss(buf1,@buf2,framelen);

    if ktcp.Send(buf2,kisslen)<>kisslen then
     begin
      dispose(fr,cancella);
      drop_main;
      application.MessageBox('Frame NOT sent: the KISS server does not accept data','ERROR',mb_iconstop);
      exit;
     end;

    if sav_buf_list<>nil then
     begin
      wsav:=tsaveframe.create;
      wsav.len:=framelen;
      wsav.rt:='T';
      getmem(wsav.buf,framelen);
      Move(buf1,wsav.buf^,framelen);
      sav_buf_list.AddObject(DateTimeToStr(now),wsav);
     end;

    if to_satnogs and f_setup.cb_satnogs_tx.Checked and (cb_sat.ItemIndex>=0) then
     f_setup.satnogs_send_message(@buf1,framelen,cb_sat.ItemIndex,NowUTC);

    wax25:=Tax25frame.Create;
    wax25.tx:=true;
    wax25.frame:=fr;
    wax25.status:=st_loaded;
    rec_frame_list.AddObject(addr1+addr2,wax25);
   end;

  send_ui:=true;
end;

procedure tform1.perform_sendpos;
 var z:string;
     lat,lon:double;
begin
  if not ktcp.Connected then exit;

  if (f_setup.e_lat.Text='') or (f_setup.e_lon.Text='') then
   begin
    application.MessageBox('Set your position in the Setup Panel first','ERROR',mb_iconstop);
    exit;
   end;

  f_setup.latlonfromstring(lat,lon,f_setup.e_lat.text,f_setup.e_lon.text);

  z:='!'+lattoAPRS(lat) +'/'+lontoAPRS(lon)+copy(f_setup.e_primarysymbol.Text,1,1);

  if not tx_fields_ok(mycall,sg_tx.Cells[2,1],sg_tx.Cells[3,1],z) then exit;

  send_ui(mycall,sg_tx.Cells[2,1],sg_tx.Cells[3,1],z,false);
end;

procedure tform1.perform_send;
var rr:integer;
begin
  if not ktcp.Connected then exit;

  rr:=sg_tx.Row;
  if rr<1 then exit;

  with sg_tx do if (cells[1,rr]='') or (cells[2,rr]='') then
   begin
    application.MessageBox('Fill out all mandatory fields please','ERROR',mb_iconstop);
    exit
   end;

  with sg_tx do if (pos('{HIS}',cells[4,rr])+pos('{MY}',cells[4,rr]))>0 then
   begin
    application.MessageBox('Cannot send message with unresolved symbols !','ERROR',mb_iconstop);
    exit;
   end;

  with sg_tx do
   begin
    if not tx_fields_ok(cells[1,rr],cells[2,rr],cells[3,rr],cells[4,rr]) then exit;
    if send_ui(cells[1,rr],cells[2,rr],cells[3,rr],cells[4,rr],true) then Cells[0,rr]:=timetostr(now);
   end;
end;

procedure TForm1.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState
  );
begin
  if key=VK_F1  then perform_send;
end;

{ The timer uses the other forms: it starts when all of them exist }
procedure TForm1.FormShow(Sender: TObject);
begin
  Timer1.Enabled:=not closing;
end;

procedure TForm1.ktcpConnect(aSocket: TLSocket);
begin
 led_connected.State:=lsOn;
 bt_send.Enabled:=true;
 bt_pos.Enabled:=true;
end;

end.

