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

unit lists;

{$mode ObjFPC}{$H+}

(* Gestione Liste *)


Interface

Type    Baseptr = ^tbase;
        Tbase   = Object
                   constructor init;
                   destructor cancella;virtual;
                  end;

        NodoPtr = ^Nodo;
        Nodo    = record
                   Next,last:Nodoptr;
                   ogg : baseptr
                  end;

        Plist0  = ^list0;
        List0   = Object
                   Primo   :Nodoptr;
                   Ultimo  :nodoptr;
                   Actual  :nodoptr;

                   { metodi }

                   Constructor Init;
                   Destructor Cancella;
                   Procedure Svuota;
                   Function Vuota : boolean;
		   Procedure Addnodo(nn:baseptr);
		   Procedure Insnodo(nn:baseptr);
		   Procedure AddnodoFirst(nn:baseptr);
		   Procedure Cancellanodo(n0:Pointer);
		   Procedure cancellaattuale;
		   Procedure Tronca(q:Pointer);

                   Procedure reset;
                   Procedure preset;
                   Function fine:boolean;
                   procedure avanti;
                   procedure indietro;
                   Procedure Ruota;
                   function attuale:pointer;
                   function IsUltimo:Boolean;
                  end;

Implementation

Constructor list0.Init;
begin
 primo:=nil;ultimo:=nil;actual:=nil
end;

Function list0.Vuota : boolean;
Begin
 vuota:=primo=nil
end;

Procedure list0.Addnodo(nn:baseptr);
begin
 If vuota then
  begin new(primo);ultimo:=primo;primo^.last:=nil end else
  begin new(ultimo^.next);ultimo^.next^.last:=ultimo;ultimo:=ultimo^.next end;
 ultimo^.next:=nil;
 ultimo^.ogg:=nn;
 actual:=ultimo
end;

Procedure list0.Insnodo(nn:baseptr);
Var OldNext : NodoPtr;
begin

 If vuota then
  begin new(primo);ultimo:=primo;primo^.last:=nil;actual:=ultimo end else
  begin
   If actual=ultimo then
    begin
     addnodo(nn);
     exit
    end;
   OldNext:=actual^.next;
   new(actual^.next);
   Actual^.next^.last:=actual;
   Actual:=actual^.next;
   Actual^.next:=oldnext
  end;
 actual^.ogg:=nn
end;

Procedure list0.AddnodoFirst(nn:baseptr);
Var Nx : NodoPtr;
begin
 If vuota then
  begin
   new(primo);ultimo:=primo;primo^.last:=nil;ultimo^.next:=nil
  end else
  begin
   Nx:=Primo;New(Primo);Primo^.last:=nil;
   primo^.next:=nx;Nx^.last:=Primo
  end;
 Primo^.ogg:=nn;
 actual:=primo
end;

Procedure list0.Ruota;  {Ruota la lista : 1<-2,2<-3 ..... n-1<-n,1->n }
Var OldP:Nodoptr;
Begin
 If vuota then exit;
 If primo=ultimo then exit;
 If primo^.next=nil then exit;

 Ultimo^.next     := Primo;
 Primo            := Primo^.next;
 Ultimo           := Ultimo^.next;
 Ultimo^.next     := nil;
 Primo^.last      := nil

end;


procedure list0.Tronca(q:pointer);
var p,l:nodoptr;
begin
 if q=nil then exit;
 reset;
 while (not fine) and (actual<>q) do avanti;
 if fine then exit;
 l:=actual^.last;
 while actual<>nil do
  begin
   p:=actual;
   actual:=actual^.next;
   dispose(p^.ogg,cancella);
   dispose(p)
  end;
 ultimo:=l;Ultimo^.next:=nil;
 reset
end;


Procedure list0.cancellanodo(n0:Pointer);
var l,n:nodoptr;
begin
 if n0=nil then exit;
 reset;
 while not (fine or (n0=attuale)) do avanti;
 if fine or (n0<>Actual^.Ogg) then exit;
 l:=actual^.last;n:=actual^.next;
 if l<>nil then l^.next:=n else primo:=n;
 if n<>nil then n^.last:=l else ultimo:=l;
 If actual^.ogg<>nil then Dispose(actual^.ogg,cancella);
 Dispose(actual)
end;

Procedure list0.cancellaattuale;
var l,n:nodoptr;
begin
 if actual=nil then exit;
 l:=actual^.last;n:=actual^.next;
 if l<>nil then l^.next:=n else primo:=n;
 if n<>nil then n^.last:=l else ultimo:=l;
 If actual^.ogg<>nil then Dispose(actual^.ogg,cancella);
 Dispose(actual);
 Actual:=n
end;

Destructor list0.Cancella;
begin
 Svuota
end;

Procedure list0.Svuota;
var p:nodoptr;
begin
 while primo<>nil do
  begin
   p:=primo;primo:=primo^.next;
   dispose(p^.ogg,cancella);
   dispose(p)
  end;
 ultimo:=nil;
 actual:=nil
end;


Procedure list0.reset;
begin
 actual:=primo
end;

Procedure list0.preset;
begin
 actual:=ultimo
end;

Function list0.fine:boolean;
Begin
 fine:=actual=nil
end;

Procedure list0.avanti;
begin
 if actual<>nil then
  actual:=actual^.next else actual:=primo
end;

Procedure list0.indietro;
begin
 if actual<>nil then actual:=actual^.last else actual:=ultimo
end;

Function list0.Attuale:pointer;
begin
 if actual<>nil then attuale:=actual^.ogg else attuale:=nil
end;

Function list0.IsUltimo:Boolean;
begin
 IsUltimo:=actual=Ultimo
end;

Destructor Tbase.cancella;
begin
end;

Constructor Tbase.init;
begin
end;


Begin
end.
