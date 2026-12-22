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

unit hamskysetup01;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ComCtrls,
  ExtCtrls, mvMapViewer, mvGpsObj, mvDrawingEngine, Types, ax25frame01;

type

  { Tf_setup }

  Tf_setup = class(TForm)
    Button1: TButton;
    cb_rxport: TCheckBox;
    cb_satnogs_via: TCheckBox;
    cb_satnogs_src: TCheckBox;
    cb_satnogs_tx: TCheckBox;
    e_primarysymbol: TEdit;
    e_heard_dur: TEdit;
    e_satframe: TEdit;
    e_satnogsurl: TEdit;
    e_lat: TEdit;
    e_lon: TEdit;
    e_mycall: TEdit;
    e_port: TEdit;
    e_port_rx: TEdit;
    e_serverkiss: TEdit;
    e_serverkiss_rx: TEdit;
    GroupBox1: TGroupBox;
    GroupBox2: TGroupBox;
    GroupBox3: TGroupBox;
    GroupBox4: TGroupBox;
    GroupBox5: TGroupBox;
    GroupBox6: TGroupBox;
    GroupBox7: TGroupBox;
    GroupBox8: TGroupBox;
    il1: TImageList;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    Label6: TLabel;
    l_lat: TLabel;
    l_lon: TLabel;
    Map1: TMapView;
    Memo1: TMemo;
    pc_1: TPageControl;
    TabSheet1: TTabSheet;
    TabSheet2: TTabSheet;
    TabSheet3: TTabSheet;
    TabSheet4: TTabSheet;
    TabSheet5: TTabSheet;
    cb_amsat_on: TCheckBox;
    cb_amsat_send: TCheckBox;
    GroupBox10: TGroupBox;
    e_locator: TEdit;
    bt_locator: TButton;
    rg_amsat_mode: TRadioGroup;
    rg_amsat_grid: TRadioGroup;
    GroupBox9: TGroupBox;
    e_amsat_mail: TEdit;
    l_amsat_info: TLabel;
    l_amsat_grid: TLabel;
    rg_satnogs_mode: TRadioGroup;
    procedure rg_satnogs_modeClick(Sender: TObject);
    procedure amsatChange(Sender: TObject);
    procedure bt_locatorClick(Sender: TObject);
    procedure e_locatorChange(Sender: TObject);
    procedure e_locatorExit(Sender: TObject);
    procedure e_heard_durExit(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure cb_rxportChange(Sender: TObject);
    procedure cb_satnogs_srcChange(Sender: TObject);
    procedure cb_satnogs_txChange(Sender: TObject);
    procedure cb_satnogs_viaChange(Sender: TObject);
    procedure e_heard_durChange(Sender: TObject);
    procedure e_mycallChange(Sender: TObject);
    procedure e_portExit(Sender: TObject);
    procedure e_port_rxExit(Sender: TObject);
    procedure e_primarysymbolChange(Sender: TObject);
    procedure e_primarysymbolEditingDone(Sender: TObject);
    procedure e_satframeChange(Sender: TObject);
    procedure e_satnogsurlChange(Sender: TObject);
    procedure e_serverkissExit(Sender: TObject);
    procedure e_serverkiss_rxExit(Sender: TObject);
    procedure FormActivate(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure Map1DrawGpsPoint(Sender: TObject;
      ADrawer: TMvCustomDrawingEngine; APoint: TGpsPoint);
    procedure Map1MouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure Map1MouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure pc_1Change(Sender: TObject);
  private



    loading_cfg:boolean;
    log_error_shown:boolean;
    procedure show_server;
    procedure show_grid;
    function position_locator:string;
    procedure AddMarkerToMap(ALatitude, ALongitude: string; AText: String);


  public
    procedure latlonfromstring(var lat,lon:double;zlat,zlon:string);

    procedure satnogs_send_message(fr:pframebuf;lng:integer;satidx:integer;t_utc:tdatetime);
    procedure add_log(z:string);
    function satnogs_server:string;
    function satnogs_automatic:boolean;
    function my_grid:string;
    function amsat_send_now:boolean;

  end;

var
  f_setup: Tf_setup;

implementation

{$R *.lfm}

uses hamskyterm01,AdvLed,mvTypes,   // per TRealPoint
  mvEngine,mvGeoMath,
  viaform01,lazsysutils,netpost01,amsatstatus01,satnogsform01,uriparser,lcltype;

{ Tf_setup }

procedure TF_setup.e_serverkissExit(Sender: TObject);
begin
  if form1.xp1.GetValue('serverkiss/address','127.0.0.1')=e_serverkiss.Text then exit;
  form1.xp1.SetValue('serverkiss/address',e_serverkiss.Text);
  form1.drop_main;
end;

procedure Tf_setup.e_serverkiss_rxExit(Sender: TObject);
begin
  if form1.xp1.GetValue('serverkiss/rxaddress','127.0.0.1')=e_serverkiss_rx.Text then exit;
  form1.xp1.SetValue('serverkiss/rxaddress',e_serverkiss_rx.Text);
  form1.drop_second;
end;

procedure Tf_setup.FormActivate(Sender: TObject);
begin
  map1.Active:=true;
  map1.Invalidate;
end;



procedure Tf_setup.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin


    form1.xp1.SetValue('station/map/lat',lattostr(map1.Center.Lat,false));
    form1.xp1.SetValue('station/map/lon',lontostr(map1.Center.lon,false));
    form1.xp1.SetValue('station/map/zoom',map1.Zoom);


    map1.Active:=false;

    form1.save_settings;
end;

procedure Tf_setup.FormCreate(Sender: TObject);
var pos:trealpoint;

begin
 loading_cfg:=true;
 log_error_shown:=false;
 with form1 do
  begin
   e_serverkiss.Text:=xp1.GetValue('serverkiss/address','127.0.0.1');
   e_port.Text:=xp1.GetValue('serverkiss/port','8100');
   e_port_rx.text:=xp1.GetValue('serverkiss/rxport','8101');
   cb_rxport.Checked:=xp1.GetValue('serverkiss/userxport',false);
   e_serverkiss_rx.Text:=xp1.GetValue('serverkiss/rxaddress','127.0.0.1');

   pc_1.ActivePageIndex:=xp1.GetValue('setupwindow/pageindex',pc_1.ActivePageIndex);

   e_lat.Text:=xp1.GetValue('station/position/lat','');
   e_lon.Text:=xp1.GetValue('station/position/lon','');

   e_primarysymbol.Text:=xp1.GetValue('station/primarysymbol',e_primarysymbol.Text);

   heard_secs:=xp1.GetValue('other/heardlist/duration',120);
   if heard_secs<1 then heard_secs:=120;
   e_heard_dur.Text:=inttostr(heard_secs);
   gr_heardlist.Caption:='Heard list (last '+e_heard_dur.Text+' s)';

   latlonfromstring(pos.lat,pos.lon,
              form1.xp1.GetValue('station/map/lat',lattostr(map1.Center.Lat,false)),
              form1.xp1.GetValue('station/map/lon',lontostr(map1.Center.lon,false))    );

   map1.Center:=pos;
   map1.zoom:=  form1.xp1.GetValue('station/map/zoom',map1.Zoom);
   AddMarkerToMap(e_lat.Text,e_lon.Text,form1.mycall);

   e_satnogsurl.Text:=form1.xp1.GetValue('satnogs/url',e_satnogsurl.Text);
   e_satframe.Text:=form1.xp1.GetValue('satnogs/frame',e_satframe.Text);

   cb_satnogs_via.Checked:=form1.xp1.GetValue('satnogs/enable/viadigi',cb_satnogs_via.Checked);
   cb_satnogs_src.Checked:=form1.xp1.GetValue('satnogs/enable/srcfld',cb_satnogs_src.Checked);
   cb_satnogs_tx.Checked:=form1.xp1.GetValue('satnogs/enable/txfld',cb_satnogs_tx.Checked);

   if xp1.GetValue('satnogs/automatic',false) then rg_satnogs_mode.ItemIndex:=1 else rg_satnogs_mode.ItemIndex:=0;

   cb_amsat_on.Checked:=xp1.GetValue('amsat/enabled',false);
   if xp1.GetValue('amsat/automatic',false) then rg_amsat_mode.ItemIndex:=1 else rg_amsat_mode.ItemIndex:=0;
   cb_amsat_send.Checked:=xp1.GetValue('amsat/sendimmediately',false);
   if xp1.GetValue('amsat/gridchars',6)=4 then rg_amsat_grid.ItemIndex:=0 else rg_amsat_grid.ItemIndex:=1;
   e_amsat_mail.Text:=xp1.GetValue('amsat/email','');

   // first start with this version: the locator comes from the saved position
   if xp1.GetValue('station/locator','?')='?' then
     xp1.SetValue('station/locator',position_locator);
   e_locator.Text:=xp1.GetValue('station/locator','');
  end;
 loading_cfg:=false;
 show_server;
 show_grid;
 cb_amsat_send.Enabled:=rg_amsat_mode.ItemIndex=1;
end;

procedure Tf_setup.amsatChange(Sender: TObject);
begin
 if loading_cfg then exit;
 with form1 do
  begin
   xp1.SetValue('amsat/enabled',cb_amsat_on.Checked);
   xp1.SetValue('amsat/automatic',rg_amsat_mode.ItemIndex=1);
   xp1.SetValue('amsat/sendimmediately',cb_amsat_send.Checked);
   if rg_amsat_grid.ItemIndex=0 then xp1.SetValue('amsat/gridchars',4) else xp1.SetValue('amsat/gridchars',6);
   xp1.SetValue('amsat/email',trim(e_amsat_mail.Text));
  end;
 cb_amsat_send.Enabled:=rg_amsat_mode.ItemIndex=1;
 show_grid;
end;

{ Automatic mode with immediate sending: the reports are sent without SEND }
function Tf_setup.amsat_send_now:boolean;
begin
 amsat_send_now:=cb_amsat_on.Checked and (rg_amsat_mode.ItemIndex=1) and cb_amsat_send.Checked;
end;

{ Locator of 6 characters from Latitude and Longitude, empty if there is no position }
function Tf_setup.position_locator:string;
var lat,lon:double;
begin
 position_locator:='';
 if (trim(e_lat.Text)='') or (trim(e_lon.Text)='') then exit;
 latlonfromstring(lat,lon,e_lat.Text,e_lon.Text);
 position_locator:=amsat_grid(lat,lon,6);
end;

procedure Tf_setup.bt_locatorClick(Sender: TObject);
var z:string;
begin
 z:=position_locator;
 if z='' then
  begin
   application.MessageBox('Set your position on the map first (SHIFT + click)','My locator',mb_iconstop);
   exit;
  end;
 e_locator.Text:=z;          // e_locatorChange saves it
end;

procedure Tf_setup.e_locatorChange(Sender: TObject);
begin
 // red while the text is not a valid locator
 if (trim(e_locator.Text)<>'') and (amsat_norm_locator(e_locator.Text)='') then
   e_locator.Font.Color:=clRed
 else
   e_locator.Font.Color:=clDefault;
 if loading_cfg then exit;
 if (trim(e_locator.Text)='') or (amsat_norm_locator(e_locator.Text)<>'') then
   form1.xp1.SetValue('station/locator',amsat_norm_locator(e_locator.Text));
 show_grid;
end;

procedure Tf_setup.e_locatorExit(Sender: TObject);
var z:string;
begin
 z:=amsat_norm_locator(e_locator.Text);
 if z<>'' then
  begin
   if e_locator.Text<>z then e_locator.Text:=z;      // written as AA00aa
  end else
 if trim(e_locator.Text)<>'' then
   application.MessageBox('This is not a valid locator: write 4 or 6 characters, e.g. JN45 or JN45ab',
                          'My locator',mb_iconwarning);
end;

{ Grid square for the AMSAT reports: the locator of "My station",
  cut to 4 characters if chosen. Empty if the locator is not set or not valid }
function Tf_setup.my_grid:string;
var z:string;
begin
 z:=amsat_norm_locator(e_locator.Text);
 if rg_amsat_grid.ItemIndex=0 then z:=copy(z,1,4);
 my_grid:=z;
end;

procedure Tf_setup.show_grid;
begin
 if my_grid='' then l_amsat_grid.Caption:='Grid square: none (set your locator in "My station")'
               else l_amsat_grid.Caption:='Grid square: '+my_grid;
end;

function Tf_setup.satnogs_automatic:boolean;
begin
 satnogs_automatic:=rg_satnogs_mode.ItemIndex=1;
end;

procedure Tf_setup.rg_satnogs_modeClick(Sender: TObject);
begin
 if not loading_cfg then form1.xp1.SetValue('satnogs/automatic',satnogs_automatic);
end;

{ Log of the SatNOGS page and file satnogs.log }
procedure Tf_setup.add_log(z:string);
var e:string;
begin
 while Memo1.Lines.Count>MAX_LOG_LINES do Memo1.Lines.Delete(0);
 Memo1.Lines.Add(TimeToStr(now)+' '+z);
 e:=write_log('satnogs.log',amsat_time(NowUTC)+' '+z);
 if (e<>'') and (not log_error_shown) then
  begin
   log_error_shown:=true;
   Memo1.Lines.Add('The log file cannot be written: '+e);
  end;
end;

function Tf_setup.satnogs_server:string;
var h:string;
begin
 h:=lowercase(ParseURI(trim(e_satnogsurl.Text)).Host);
 if h='db-dev.satnogs.org' then satnogs_server:='TEST' else
 if h='db.satnogs.org' then satnogs_server:='PRODUCTION'
                       else satnogs_server:='UNKNOWN';
end;

procedure Tf_setup.show_server;
begin
 GroupBox4.Caption:='URL - '+satnogs_server+' server';
 if satnogs_server='PRODUCTION' then GroupBox4.Font.Color:=clRed
                                else GroupBox4.Font.Color:=clDefault;
 Button1.Enabled:=satnogs_server<>'PRODUCTION';
end;

procedure Tf_setup.FormShow(Sender: TObject);
begin
  e_mycall.text:=form1.sg_tx.Cells[1,1];
end;

procedure Tf_setup.Map1DrawGpsPoint(Sender: TObject;
  ADrawer: TMvCustomDrawingEngine; APoint: TGpsPoint);
var p:tpoint;
    bmp:tbitmap;
begin
 P := TMapView(Sender).LonLatToScreen(APoint.RealPoint);

 bmp:=tbitmap.Create;

 try
  il1.GetBitmap(0,bmp);
  adrawer.DrawBitmap(p.x - (bmp.Width div 2),p.y - (bmp.Height div 2),bmp,true);
 finally
  bmp.Free;
 end;
end;

procedure tf_setup.latlonfromstring(var lat,lon:double;zlat,zlon:string);
var z:string;
begin
 lat:=0;lon:=0;
 if (zlon='') or (zlat='') then exit;
 if (pos('°',zlat)=0) or (pos('°',zlon)=0) then exit;
 lat:=strtofloat(copy(zlat,1,pos('°',zlat)-1));
 lon:=strtofloat(copy(zlon,1,pos('°',zlon)-1));
 if copy(zlat,length(zlat),1)<>'N' then lat:=-lat;
 if copy(zlon,length(zlon),1)<>'E' then lon:=-lon;

end;

procedure tf_setup.AddMarkerToMap(ALatitude, ALongitude: String; AText: String);
var
  GpsPoint: TGpsPoint;
  RealPt: TRealPoint;

begin

  map1.GPSItems.Clear(0);

  // 1. Definisci le coordinate GPS (Latitudine e Longitudine)

  latlonfromstring(realpt.lat,realpt.lon,alatitude,alongitude);

  // 2. Crea l'oggetto punto GPS
  GpsPoint := TGpsPoint.CreateFrom(RealPt);
  GpsPoint.Name := AText; // Testo che apparirà sotto o vicino al punto

  // 3. Aggiungi il punto alla mappa (assegnando un ID o indice numerico all'occorrenza)
  map1.GPSItems.Add(GpsPoint, 0);

  // 4. Forza il ridisegno della mappa per mostrare subito il segnaposto
  Map1.Invalidate;
end;

procedure Tf_setup.Map1MouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var pos : trealpoint;
    pxy : tpoint;

begin

  if ssShift in Shift then
   begin
    pxy.X:=x;pxy.y:=y;
    pos:=map1.ScreenToLatLon(pxy);



    l_lat.caption:=LatToStr(pos.Lat,false);
    l_lon.caption:=LonToStr(pos.Lon,false);
    e_lat.Text:=l_lat.Caption;
    e_lon.Text:=l_lon.Caption;
    form1.xp1.SetValue('station/position/lat',e_lat.Text);
    form1.xp1.SetValue('station/position/lon',e_lon.Text);

    AddMarkerToMap(e_lat.Text,e_lon.Text,form1.mycall);
    show_grid;

   end;


end;


procedure Tf_setup.Map1MouseMove(Sender: TObject; Shift: TShiftState; X,
  Y: Integer);

var pos : trealpoint;
    pxy : tpoint;

begin
  pxy.X:=x;pxy.y:=y;
  pos:=map1.ScreenToLatLon(pxy);
  l_lat.caption:=LatToStr(pos.Lat,false);
  l_lon.caption:=LonToStr(pos.Lon,false);
end;

procedure Tf_setup.pc_1Change(Sender: TObject);
begin
  form1.xp1.SetValue('setupwindow/pageindex',pc_1.ActivePageIndex);
end;

procedure Tf_setup.cb_rxportChange(Sender: TObject);
begin
   form1.xp1.SetValue('serverkiss/userxport',cb_rxport.Checked);
   if not cb_rxport.Checked then form1.drop_second;

end;

procedure Tf_setup.cb_satnogs_srcChange(Sender: TObject);
begin
 form1.xp1.SetValue('satnogs/enable/srcfld',cb_satnogs_src.Checked);
end;

procedure Tf_setup.cb_satnogs_txChange(Sender: TObject);
begin
  form1.xp1.SetValue('satnogs/enable/txfld',cb_satnogs_tx.Checked);
end;

procedure Tf_setup.cb_satnogs_viaChange(Sender: TObject);
begin
 form1.xp1.SetValue('satnogs/enable/viadigi',cb_satnogs_via.Checked);
end;

procedure Tf_setup.e_heard_durChange(Sender: TObject);
var k:integer;
begin
  // only valid values are saved
  if not (trystrtoint(e_heard_dur.Text,k) and (k>0)) then exit;
  form1.xp1.SetValue('other/heardlist/duration',k);
  form1.gr_heardlist.Caption:='Heard list (last '+inttostr(k)+' s)';
end;

procedure Tf_setup.e_heard_durExit(Sender: TObject);
var k:integer;
begin
  if trystrtoint(e_heard_dur.Text,k) and (k>0) then form1.heard_secs:=k
                                               else e_heard_dur.Text:=inttostr(form1.heard_secs);
end;

procedure Tf_setup.Button1Click(Sender: TObject);
begin
  if satnogs_server='PRODUCTION' then exit;
  if Form1.cb_sat.ItemIndex<0 then add_log('TEST: select a satellite in the main window first')
   else satnogs_send_message(nil,0,Form1.cb_sat.ItemIndex,NowUTC);
end;

procedure Tf_setup.e_mycallChange(Sender: TObject);
begin
  with form1 do
   begin
    sg_tx.Cells[1,1]:=e_mycall.Text;
    mycall:=e_mycall.Text;
    xp1.SetValue('station/call',e_mycall.Text);
    aggpanel;
    save_settings;
   end;
end;

procedure Tf_setup.e_portExit(Sender: TObject);
begin
  with form1 do
   begin
    if xp1.GetValue('serverkiss/port','8100')=e_port.Text then exit;
    xp1.SetValue('serverkiss/port',e_port.Text);
    drop_main;
   end;
end;

procedure Tf_setup.e_port_rxExit(Sender: TObject);
begin
  with form1 do
   begin
    if xp1.GetValue('serverkiss/rxport','8101')=e_port_rx.Text then exit;
    xp1.SetValue('serverkiss/rxport',e_port_rx.Text);
    drop_second;
   end;
end;

procedure Tf_setup.e_primarysymbolChange(Sender: TObject);
begin
  e_primarysymbol.Text:=copy(e_primarysymbol.Text,1,1);
end;

procedure Tf_setup.e_primarysymbolEditingDone(Sender: TObject);
begin
 form1.xp1.SetValue('station/primarysymbol',e_primarysymbol.Text);
end;

procedure Tf_setup.e_satframeChange(Sender: TObject);
begin
  form1.xp1.SetValue('satnogs/frame',e_satframe.Text);
end;

procedure Tf_setup.e_satnogsurlChange(Sender: TObject);
begin
 if loading_cfg then exit;
 form1.xp1.SetValue('satnogs/url',e_satnogsurl.Text);
 show_server;
end;






procedure tf_setup.satnogs_send_message(fr:pframebuf;lng:integer;satidx:integer;t_utc:tdatetime);
var
    k:integer;
    z,w,fz,norad,txt:string;
    lat,lon:double;
    latc,lonc:char;
    pb:pbyte;
    wfr:pframe;
    ok:boolean;

begin
 z:='';
 if satidx<0 then exit;

 norad:=trim(Form_Via.getNorad(satidx));
 ok:=norad<>'';
 for k:=1 to length(norad) do if not (norad[k] in ['0'..'9','A'..'Z']) then ok:=false;
 if not ok then
  begin
   add_log('Not sent: '+Form_Via.getSatName(satidx)+' has no valid NORAD ID in the satellite list');
   exit;
  end;

 if (e_lat.Text='') or (e_lon.Text='') then
  begin
   add_log('Not sent: set your position in "My station" first');
   exit;
  end;

 w:=form1.mycall;
 if pos('-',w)>0 then w:=copy(w,1,pos('-',w)-1);
 if (w='') or (w='NOCALL') then
  begin
   add_log('Not sent: set your callsign in "My station" first');
   exit;
  end;

 latlonfromstring(lat,lon,e_lat.Text,e_lon.Text);
 latc:='N';lonc:='E';
 if lat<0 then begin lat:=-lat;latc:='S' end;
 if lon<0 then begin lon:=-lon;lonc:='W' end;

 fz:='';
 if (lng>0) and (fr<>nil) then
  begin
   pb:=pbyte(fr);

   for k:=1 to lng do
    begin
     fz:=fz+IntToHex(pb^,2);
     inc(pb);
    end;


  end;

 z:='noradID='+norad;
 z:=z+'&source='+w;
 z:=z+'&timestamp='+formatdatetime('yyyy"-"mm"-"dd"T"hh":"nn":"ss"Z"',t_utc);

 if fz<>'' then z:=z+'&frame='+fz
           else z:=z+'&frame='+e_satframe.Text;

 z:=z+'&locator=longLat';
 z:=z+'&longitude='+FloatToStrF(lon,ffFixed,6,2)+lonc;
 z:=z+'&latitude='+FloatToStrF(lat,ffFixed,6,2)+latc;

 // readable text for the list
 if (lng>0) and (fr<>nil) then
  begin
   new(wfr,init(fr,lng,0));
   txt:=wfr^.addr2+'>'+wfr^.addr1+': ';
   for k:=1 to wfr^.datalen do
    if wfr^.data^[k] in [32..126] then txt:=txt+chr(wfr^.data^[k]) else txt:=txt+'.';
   dispose(wfr,cancella);
  end else txt:='TEST '+e_satframe.Text;

 Form_Satnogs.add_frame(Form_Via.getSatName(satidx),norad,txt,z,t_utc,fr=nil);

end;


end.