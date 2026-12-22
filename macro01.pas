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

unit macro01;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, Grids,
  ExtCtrls, Buttons, XMLConf;

type

  { Tform_macro }

  Tform_macro = class(TForm)
    bt_ok: TBitBtn;
    bt_ignore: TBitBtn;
    bt_call_add: TButton;
    bt_answer_add: TButton;
    bt_call_delete: TButton;
    bt_answer_delete: TButton;
    bt_answer_down: TButton;
    bt_call_up: TButton;
    bt_call_down: TButton;
    bt_answer_up: TButton;
    GroupBox1: TGroupBox;
    GroupBox2: TGroupBox;
    Panel1: TPanel;
    sg_macro_call: TStringGrid;
    sg_macro_answer: TStringGrid;
    procedure bt_answer_addClick(Sender: TObject);
    procedure bt_answer_deleteClick(Sender: TObject);
    procedure bt_call_addClick(Sender: TObject);
    procedure bt_call_deleteClick(Sender: TObject);
    procedure bt_okClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure sg_macro_answerKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure sg_macro_answerSetEditText(Sender: TObject; ACol, ARow: Integer;
      const Value: string);
    procedure sg_macro_callKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure sg_macro_callSetEditText(Sender: TObject; ACol, ARow: Integer;
      const Value: string);
  private
    xp1: TXMLConfig;
  public
    procedure load_macro;
  end;

var
  form_macro: Tform_macro;

implementation

{$R *.lfm}

{ Tform_macro }

uses hamskyterm01,lcltype;

function stdstring(z:string):string;
var k:integer;
    o:string;
begin
 o:='';
 for k:=1 to length(z) do if (z[k]<>' ') and (z[k]<>'"') and (z[k]<>'<') and (z[k]<>'>') and (z[k]<>'/')
  then o:=o+z[k];
 if o='' then o:='*****';
 stdstring:=o;
end;

procedure Tform_macro.bt_call_addClick(Sender: TObject);
begin
  with sg_macro_call do
   begin

    rowcount:=RowCount+1;
    row:=rowcount-1;
    cells[0,row]:=inttostr(row);
   end;
end;

procedure Tform_macro.bt_answer_addClick(Sender: TObject);
begin
  with sg_macro_answer do
   begin
    RowCount:=RowCount+1;
    row:=rowcount-1;
    cells[0,row]:=inttostr(row);
   end;
end;

procedure Tform_macro.bt_answer_deleteClick(Sender: TObject);
begin
  with sg_macro_answer do if (rowcount>1) and (row>1) then DeleteRow(row);

end;

procedure Tform_macro.bt_call_deleteClick(Sender: TObject);
begin
  with sg_macro_call do if (rowcount>1) and (row>1) then DeleteRow(row);
end;

procedure Tform_macro.bt_okClick(Sender: TObject);
var r,c:integer;
    val_ok:boolean;
begin

 r:=1;val_ok:=true;
 with sg_macro_call do while (r<rowcount) and val_ok do
  begin
   c:=1;
   while (c<colcount) and val_ok do if cells[c,r]='' then val_ok:=false
                                                     else c:=c+1;
   if val_ok then r:=r+1;
  end;

 if not val_ok then
  begin
    showmessage('Error : please on call section, step '+inttostr(r) + ' fill all fields !');
    exit;
  end;

 r:=1;val_ok:=true;
 with sg_macro_answer do while (r<rowcount) and val_ok do
  begin
   c:=1;
   while (c<colcount) and val_ok do if cells[c,r]='' then val_ok:=false
                                                     else c:=c+1;
   if val_ok then r:=r+1;
  end;

 if not val_ok then
  begin
    showmessage('Error : please on answer section, step '+inttostr(r) + ' fill all fields !');
    exit;
  end;



 with sg_macro_call do
  begin
   xp1.SetValue('macro/call/count',rowcount);
   for r:=1 to rowcount-1 do for c:=1 to colcount-1 do
    xp1.SetValue('macro/call/r'+inttostr(r)+'/'+stdstring(cells[c,0]),cells[c,r]);
   r:=rowcount;
   while xp1.GetValue('macro/call/r'+inttostr(r)+'/'+stdstring(cells[1,0]),'')<>'' do
    begin
     xp1.DeletePath('macro/call/r'+inttostr(r));
     r:=r+1;
    end;
  end;

 with sg_macro_answer do
  begin
   xp1.SetValue('macro/answer/count',rowcount);
   for r:=1 to rowcount-1 do for c:=1 to colcount-1 do
    xp1.SetValue('macro/answer/r'+inttostr(r)+'/'+stdstring(cells[c,0]),cells[c,r]);
   r:=rowcount;
   while xp1.GetValue('macro/answer/r'+inttostr(r)+'/'+stdstring(cells[1,0]),'')<>'' do
    begin
     xp1.DeletePath('macro/answer/r'+inttostr(r));
     r:=r+1;
    end;
  end;

 form1.save_settings;

 close;
end;

procedure Tform_macro.load_macro;
var r,c:integer;
begin
  xp1:=form1.xp1;

  with sg_macro_call do
   begin
    while rowcount>1 do DeleteRow(rowcount-1);
    rowcount:=xp1.GetValue('macro/call/count',rowcount);
    for r:=1 to rowcount-1 do for c:=1 to colcount-1 do
     cells[c,r]:=xp1.GetValue('macro/call/r'+inttostr(r)+'/'+stdstring(cells[c,0]),'');
   end;
  with sg_macro_answer do
   begin
    while rowcount>1 do DeleteRow(rowcount-1);
    rowcount:=xp1.GetValue('macro/answer/count',rowcount);
    for r:=1 to rowcount-1 do for c:=1 to colcount-1 do
     cells[c,r]:=xp1.GetValue('macro/answer/r'+inttostr(r)+'/'+stdstring(cells[c,0]),'');
   end;

end;

procedure Tform_macro.FormShow(Sender: TObject);
begin
 load_macro;
end;

procedure Tform_macro.sg_macro_answerKeyDown(Sender: TObject; var Key: Word;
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

procedure Tform_macro.sg_macro_answerSetEditText(Sender: TObject; ACol,
  ARow: Integer; const Value: string);
begin
 if (acol=1) and (arow>0) then
   begin
    if Value <> UpperCase(Value) then
    begin
     (sender as TStringGrid).Cells[ACol, ARow] := UpperCase(Value);
    end;
  end;
end;

procedure Tform_macro.sg_macro_callKeyDown(Sender: TObject; var Key: Word;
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

procedure Tform_macro.sg_macro_callSetEditText(Sender: TObject; ACol,
  ARow: Integer; const Value: string);
begin
  if (acol=1) and (arow>0) then
   begin
    if Value <> UpperCase(Value) then
    begin
     (sender as TStringGrid).Cells[ACol, ARow] := UpperCase(Value);
    end;
  end;
end;

end.

