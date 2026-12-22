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

unit viaform01;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ValEdit,
  Grids;

type

  { TForm_Via }

  TForm_Via = class(TForm)
    bt_save: TButton;
    bt_add: TButton;
    bt_delete: TButton;
    bt_up: TButton;
    bt_down: TButton;
    bt_fill: TButton;
    bt_ignore: TButton;
    sg_via: TStringGrid;
    procedure bt_addClick(Sender: TObject);
    procedure bt_deleteClick(Sender: TObject);
    procedure bt_downClick(Sender: TObject);
    procedure bt_fillClick(Sender: TObject);
    procedure bt_saveClick(Sender: TObject);
    procedure bt_upClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure sg_viaBeforeSelection(Sender: TObject; aCol, aRow: Integer);
    procedure sg_viaDblClick(Sender: TObject);
    procedure sg_viaKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure sg_viaSetEditText(Sender: TObject; ACol, ARow: Integer;
      const Value: string);
  private
     function noblanks(z:string):string;

  public
     function getNorad(idx:integer):string;
     function getVia(idx:integer):string;
     function getAddedVia(idx:integer):string;
     function getSatIdx(ks:string):integer;
     function getSatName(idx:integer):string;
     function getAmsatName(idx:integer):string;
     procedure load_list;
  end;

var
  Form_Via: TForm_Via;

implementation

{$R *.lfm}
uses hamskyterm01,lcltype;

{ TForm_Via }

function tform_via.getSatIdx(ks:string):integer;
var sidx:integer;
begin
 getSatIdx:=-1;
 if ks='' then exit;
 sidx:=sg_via.cols[2].IndexOf(ks,0);
 if sidx<1 then sidx:=sg_via.Cols[4].IndexOf(ks,0);
 if sidx>0 then getSatIdx:=sidx-1
end;

function tform_via.getNorad(idx:integer):string;
begin
 getNorad:='*****';
 if idx<(sg_via.RowCount-1) then getNorad:=sg_via.Cells[1,idx+1];
end;
function tform_via.getVia(idx:integer):string;
begin
 getVia:='******';
 if idx<(sg_via.RowCount-1) then getVia:=sg_via.Cells[2,idx+1];
end;
function tform_via.getAddedVia(idx:integer):string;
begin
 getAddedVia:='******';
 if idx<(sg_via.RowCount-1) then getAddedVia:=sg_via.Cells[4,idx+1];
end;

function tform_via.getSatName(idx:integer):string;
begin
 getSatName:='';
 if (idx>=0) and (idx<(sg_via.RowCount-1)) then getSatName:=sg_via.Cells[0,idx+1];
end;
function tform_via.getAmsatName(idx:integer):string;
begin
 getAmsatName:='';
 if (idx>=0) and (idx<(sg_via.RowCount-1)) then getAmsatName:=trim(sg_via.Cells[5,idx+1]);
end;

function tform_via.noblanks(z:string):string;
var w:string;
begin
 w:=z;
 while (pos(' ',w)>0) do w[pos(' ',w)]:='_';
 noblanks:=w;
end;

procedure TForm_Via.sg_viaSetEditText(Sender: TObject; ACol, ARow: Integer;
  const Value: string);
begin
 if (acol<>3) and (acol<>5) and (Value <> UpperCase(Value)) then
  begin
    (sender as TStringGrid).Cells[ACol, ARow] := UpperCase(Value);
  end;
end;

procedure TForm_Via.bt_saveClick(Sender: TObject);
var r,c:integer;
    z:string;
begin
  with form1 do
   begin
    z:='';
    if cb_sat.ItemIndex>=0 then z:=cb_sat.Items[cb_sat.ItemIndex];
    xp1.DeletePath('viaconfig');
    xp1.SetValue('viaconfig/numvia',sg_via.RowCount-1);
    with sg_via do for r:=1 to RowCount-1 do for c:=0 to ColCount-1 do
      xp1.SetValue('viaconfig/r'+inttostr(r)+'/'+noblanks(cells[c,0]),Cells[c,r]);

    cb_sat.Clear;
    for r:=1 to sg_via.RowCount-1 do cb_sat.Items.Add(sg_via.Cells[0,r]);

    // the selected satellite stays selected
    if z<>'' then cb_sat.ItemIndex:=cb_sat.Items.IndexOf(z);
    xp1.SetValue('viaconfig/selected',cb_sat.ItemIndex);
    save_settings;
   end;
end;

procedure TForm_Via.bt_upClick(Sender: TObject);
begin

  if sg_via.Row>1 then sg_via.MoveColRow(false,sg_via.Row,sg_via.row-1);
  if sg_via.Row=1 then bt_up.Enabled:=false;
end;

procedure TForm_Via.load_list;
var r,c,rr,cc:integer;
begin
  with form1 do
   begin
    sg_via.RowCount:=xp1.GetValue('viaconfig/numvia',sg_via.RowCount-1)+1;
    rr:=sg_via.RowCount-1;cc:=sg_via.ColCount-1;
    with sg_via do for r:=1 to rr do for c:=0 to cc do
      cells[c,r]:=xp1.GetValue('viaconfig/r'+inttostr(r)+'/'+noblanks(cells[c,0]),'');
   end;
end;

procedure TForm_Via.FormCreate(Sender: TObject);
var r:integer;
begin
  with form1 do
   begin
    // without a saved list the grid keeps its first example row
    if xp1.GetValue('viaconfig/numvia',-1)<0 then bt_saveClick(nil) else
     begin
      load_list;
      for r:=1 to sg_via.RowCount-1 do cb_sat.Items.Add(sg_via.Cells[0,r]);
     end;
    cb_sat.ItemIndex:=xp1.GetValue('viaconfig/selected',cb_sat.ItemIndex);

   end;
end;
procedure TForm_Via.sg_viaBeforeSelection(Sender: TObject; aCol, aRow: Integer);
begin
 if arow>1  then bt_up.Enabled:=true else bt_up.Enabled:=false;
 if arow<(sg_via.RowCount-1) then bt_down.Enabled:=true else bt_down.Enabled:=false;
 if arow>0 then bt_fill.Enabled:=true else bt_fill.Enabled:=false;
end;

procedure TForm_Via.sg_viaDblClick(Sender: TObject);
var k:integer;
begin
 if sg_via.Row>0 then with form1 do
  begin
   for k:=1 to sg_tx.RowCount-1 do sg_tx.Cells[3,k]:=sg_via.cells[2,sg_via.row];
   // by name: rows moved but not saved have another position
   cb_sat.ItemIndex:=cb_sat.Items.IndexOf(sg_via.Cells[0,sg_via.Row]);
   xp1.SetValue('viaconfig/selected',cb_sat.ItemIndex);
  end;
 close;
end;

procedure TForm_Via.sg_viaKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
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

procedure TForm_Via.bt_addClick(Sender: TObject);
begin
  sg_via.RowCount:=sg_via.RowCount+1;
end;

procedure TForm_Via.bt_deleteClick(Sender: TObject);
begin
  if sg_via.row>0 then  sg_via.DeleteRow(sg_via.row);
end;

procedure TForm_Via.bt_downClick(Sender: TObject);
begin
  if sg_via.Row<(sg_via.RowCount-1) then sg_via.MoveColRow(false,sg_via.Row,sg_via.row+1);
  if sg_via.Row=(sg_via.RowCount-1) then bt_down.Enabled:=false;

end;

procedure TForm_Via.bt_fillClick(Sender: TObject);
var k:integer;
begin
 if sg_via.Row>0 then with form1 do
   for k:=1 to sg_tx.RowCount-1 do sg_tx.Cells[3,k]:=sg_via.cells[2,sg_via.row];
end;

end.

