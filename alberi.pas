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

unit alberi;

{$mode ObjFPC}{$H+}

Interface

Type Tvalptr=^string;
     Basetreeptr = ^tbasetree;
     Tbasetree= Object
		 Destructor Cancella;Virtual;
		end;

     Tptnodotree = ^Tnodotree;
     TnodoTree   = Object
		    Indietro,sinistro,destro : Tptnodotree;
		    V     : Tvalptr;
		    Ogg   : Basetreeptr;
                    Constructor Init(i,s,d:tptnodotree;vvv:string;O:basetreeptr);
                    destructor cancella;virtual;
		   end;

     Tdirezione = (dirdestra,dirsinistra,dirnulla);


     Palbero     = ^albero;
     Albero      = Object
		    Radice,actual : Tptnodotree;

                    Constructor Init;
                    Destructor Cancella;
                    Procedure Svuota;

		    Function Find(P:tptnodotree;var val:string):tptnodotree;
		    Function FindP(P:tptnodotree;var val:string):tptnodotree;
		    Function FindPrec(P,C:tptnodotree;Dir:tdirezione;var val:string):tptnodotree;
                    Procedure Remove(P:Tptnodotree);
                    PROCEDURE SHOW(NODO:Tptnodotree;LEVEL,POS,PASSO:INTEGER);
		    Procedure addnodo(var p:Tptnodotree;Back:tptnodotree;val:string;O:basetreeptr);
		    Function LevD(n:tptnodotree):Word;
		    Function LevS(n:tptnodotree):Word;
		    Procedure RRight(C:Tptnodotree);
		    Procedure RLeft(A:Tptnodotree);
		    Procedure Preset;
		    Procedure Reset;
                    Procedure ResetPtr(var a:tptnodotree);
		    Procedure Avanti;
                    Procedure AvantiPtr(var a:tptnodotree);
		    Procedure VaIndietro;
		    Function Fogliadestra(N:tptnodotree):tptnodotree;
                    Function Fogliasinistra(N:tptnodotree):tptnodotree;
                    Function Vuoto:Boolean;
		    Function Fine:Boolean;
                    Function FinePtr(a:tptnodotree):boolean;
		    Function KeyAttuale:string;
                    Function KeyAttualePtr(a:tptnodotree):string;
		    Function Attuale:pointer;
                    Function AttualePtr(a:tptnodotree):Pointer;
                    Procedure CancellaAttuale;
		    Procedure Trova(z:string);
		    Procedure TrovaP(z:string);
		    Procedure TrovaPrec(z:string);
		   end;

Implementation

Constructor Tnodotree.Init(i,s,d:tptnodotree;vvv:string;O:basetreeptr);
Var Vl:String;
Begin
 Indietro:=I;sinistro:=S;destro:=S;
 Vl:=VVV;Getmem(v,length(vl)+1);Move(vl,v^,length(vl)+1);
 Ogg:=O
end;

Destructor Tnodotree.Cancella;
begin
 If sinistro<>nil then Dispose(sinistro,cancella);
 If destro<>nil then dispose(destro,cancella);
 If v<>nil then Freemem(V,length(v^)+1);
 If ogg<>nil then Dispose(Ogg,Cancella)
end;


Destructor Tbasetree.Cancella;
Begin
end;

{ La cancellazione di un nodo dell'albero non e' proprio semplice !!! }

Procedure Albero.CancellaAttuale;
Var Bil,P,Q,Old,sottosinistro,sottodestro : Tptnodotree;
Begin
 If actual=nil then exit;
 Old := Actual;Bil:=nil;

 If (old=radice) and (radice^.destro=nil) and (radice^.sinistro=nil) then
  begin
   dispose(radice,cancella);
   radice:=nil;
   actual:=nil;
   exit
  end;

 Avanti; { sposto la posizione avanti di 1 prima di fare qualcosa altro }

 Sottosinistro:=old^.sinistro;   { sottoalbero sinistro }
 Sottodestro:=old^.destro;       { sottoalbero destro }
 P:=old^.indietro;               { ramo da cui scende il nodo da togliere }

 If P=nil then { old = radice...}
  begin
   If sottosinistro<>nil then
    begin
     radice:=sottosinistro;radice^.indietro:=nil; { Nuova radice }
     { appendo il sottoalbero destro in fondo a destra }
     If sottodestro<>nil then
      begin
       Q:=Fogliadestra(radice);Bil:=radice;
       Sottodestro^.Indietro:=Q;Q^.destro:=Sottodestro
      end
    end else
    begin
     Radice:=Sottodestro;Radice^.indietro:=nil; { Nuova radice }
     { appendo il sottoalbero in fondo a sinistra }
     If sottosinistro<>nil then
      begin
       Q:=Fogliasinistra(radice);Bil:=radice;
       Sottosinistro^.Indietro:=Q;Q^.sinistro:=Sottosinistro
      end
    end
  end else
  begin



 { sono in un sottoalbero sinistro }
   If P^.sinistro=old then
    begin
     If (sottosinistro=nil) and (sottodestro=nil) then P^.sinistro:=nil else
     If sottosinistro<>nil then
      begin
       sottosinistro^.indietro:=P;
       P^.sinistro:=sottosinistro;
       If sottodestro<>nil then
        begin
         bil:=sottosinistro;
         Q:=Fogliadestra(sottosinistro);
         Sottodestro^.Indietro:=Q;
         Q^.destro:=Sottodestro
        end
      end else
      begin
       sottodestro^.indietro:=P;
       P^.sinistro:=sottodestro;
      end
    end;

   { sono in un sottoalbero destro }
   If P^.destro=old then
    begin
     If (sottodestro=nil) and (sottosinistro=nil) then P^.destro:=nil else
     If sottodestro<>nil then
      begin
       sottodestro^.indietro:=P;
       P^.destro:=sottodestro;
       If sottosinistro<>nil then
        begin
         bil:=sottodestro;
         Q:=Fogliasinistra(sottodestro);
         Sottosinistro^.Indietro:=Q;
         Q^.sinistro:=Sottosinistro
        end
      end else
      begin
       sottosinistro^.indietro:=P;
       P^.destro:=sottosinistro
      end
    end
  end;

 With old^ do
  begin
   indietro:=nil;sinistro:=nil;destro:=nil
  end;

 dispose(old,cancella);

 { necessario il ribilanciamento }
 If bil<>nil then
  begin
   If Levs(bil)>(Levd(bil)+2) then   while Levs(bil)>(Levd(bil)+2) do rright(bil) else
    while Levd(bil)>(levs(bil)+2) do Rleft(bil)
  end

end;

Constructor Albero.Init;
Begin
 Radice:=nil;Actual:=nil
end;

Function Albero.Vuoto:boolean;
Begin
 Vuoto:=Radice=nil
end;

Function Albero.attuale:pointer;
Begin
 attuale:=actual^.ogg
end;

Function Albero.attualeptr(a:tptnodotree):pointer;
Begin
 attualeptr:=a^.ogg
end;


Function Albero.Fine:boolean;
Begin
 Fine:=fineptr(Actual)
end;

Function Albero.Fineptr(a:tptnodotree):boolean;
Begin
 FinePtr:=a=nil
end;

Procedure Albero.reset;
begin
 resetptr(actual)
end;

Procedure Albero.resetptr(var a:tptnodotree);
Var p:tptnodotree;
begin
 p:=radice;a:=radice;
 while p<>nil do
  begin
   a:=p;
   p:=p^.sinistro
  end
end;


Procedure Albero.Preset;
Var p:tptnodotree;
begin
 p:=radice;actual:=radice;
 while p<>nil do
  begin
   actual:=p;
   p:=p^.destro
  end
end;

Procedure Albero.Avanti;
begin
 AvantiPtr(actual)
end;

Procedure Albero.AvantiPtr(var a:tptnodotree);
var P:tptnodotree;
begin
 If a=nil then exit;
 P:=Fogliasinistra(a^.destro);
 If P=nil then
  begin
   If A^.Indietro<>nil then
    begin
     p:=a;
     while (p^.indietro<>nil) and (p^.indietro^.sinistro<>p) do p:=p^.indietro;
     p:=p^.indietro
    end
  end;
 a:=p
end;


Procedure Albero.VaIndietro;
var P:tptnodotree;
begin
 If actual=nil then exit;
 P:=Fogliadestra(actual^.sinistro);
 If P=nil then
  begin
   If Actual^.Indietro<>nil then
    begin
     p:=actual;
     while (p^.indietro<>nil) and (p^.indietro^.destro<>p) do
      p:=p^.indietro;
     p:=p^.indietro
    end
  end;
 actual:=p
end;


Function Albero.keyattualeptr(a:tptnodotree):string;
Begin
 KeyattualePtr:='###';
 If a<>nil then Keyattualeptr:=a^.v^
end;

Function Albero.keyattuale:string;
Begin
 Keyattuale:=keyattualePtr(actual)
end;


Procedure Albero.Remove(P:tptnodotree);
begin
 If p<>nil then Dispose(P,Cancella);
end;

Destructor Albero.cancella;
Begin
 Svuota
end;

Procedure Albero.Svuota;
Begin
 Remove(Radice);
 Radice:=nil;
 actual:=nil
end;

Function Albero.Find(P:tptnodotree;var val:string):tptnodotree;
Begin
 Find:=p;
 If p=nil then exit;
 If p^.v^ = val then exit;
 If Val > p^.v^ then Find:=Find(p^.destro,val) else Find:=find(p^.sinistro,val)
end;

Function Albero.FindP(P:tptnodotree;var val:string):tptnodotree;
Var Q:Tptnodotree;
Begin
 FindP:=p;If p=nil then exit;
 If p^.v^ = val then exit;
 If Val > p^.v^ then Q:=FindP(p^.destro,val) else Q:=findP(p^.sinistro,val);
 If q=nil then
  begin
   if val>p^.v^ then exit else findp:=Fogliasinistra(p^.indietro)
  end else findP:=q
end;

Function Albero.FindPrec(P,C:tptnodotree;dir:tdirezione;var val:string):tptnodotree;
Var Q:Tptnodotree;
Begin
 FindPrec:=p;If p=nil then exit;
 {write('P=<',p^.v^,'> val=<',val,'>');}

 Q:=C;

 If val>p^.v^ then
  begin
   If dir=dirdestra then q:=c else q:=p^.indietro;
   If p^.destro<>nil then findprec:=findprec(p^.destro,q,dirdestra,val)
  end;

 If val<p^.v^ then
  begin
   If dir=dirsinistra then q:=c else q:=p^.indietro;
   if p^.sinistro<>nil then findprec:=findPrec(p^.sinistro,q,dirsinistra,val)
                       else findprec:=q;
  end
end;

Procedure Albero.Trova(z:string);
begin
 Actual:=Find(radice,z)
end;

Procedure Albero.TrovaP(z:string);
begin
 Actual:=FindP(radice,z)
end;
Procedure Albero.TrovaPrec(z:string);
begin
 Actual:=FindPrec(radice,radice,dirnulla,z)
end;

Procedure Albero.Rleft(A:Tptnodotree);
VAR B,C,R:Tptnodotree;
Begin
{      R                  R      }
{      |                  |      }
{      A                  C      }
{     / \                / \     }
{   As   C              A   Cd   }
{       / \     ==>    / \       }
{      B   Cd        As   B      }
{     / \                / \     }
{   Bs   Bd            Bs   Bd   }
 If (a=nil) or (A^.Destro=nil) then exit;

 C:=a^.destro; B:=c^.sinistro; R:=a^.Indietro;

 C^.sinistro:=A;  A^.Indietro:=C;
 A^.destro:=B;    If b<>nil then B^.indietro:=A;


 If r=nil then Radice:=c else With R^ do
  begin
   If (a<>sinistro) and (a<>destro) then write(chr(7));
   If A=Sinistro then Sinistro:=C else Destro:=C
  end;
 C^.indietro:=R
End;

Procedure Albero.RRight(C:Tptnodotree);
VAR A,B,R:Tptnodotree;
Begin
{      R                  R      }
{      |                  |      }
{      C                  A      }
{     / \                / \     }
{    A   Cd            As   C    }
{   / \       ===>         / \   }
{ As   B                  B   Cd }
{     / \                / \     }
{   Bs   Bd            Bs   Bd   }

 If (c=nil) or (c^.sinistro=nil) then exit;
 A:=C^.sinistro; B:=A^.destro; R:=C^.Indietro;

 A^.destro  :=C;  C^.indietro:=A;
 C^.sinistro:=B;  If b<>nil then B^.indietro:=C;

 If r=nil then Radice:=A else With R^ do
  begin
   If (C<>sinistro) and (C<>destro) then write(chr(7));
   If C=Sinistro then Sinistro:=A else Destro:=A
  end;
 A^.indietro:=R
END;



Function Albero.Levd(N:tptnodotree):word;
Begin
 If n=nil then Levd:=0 else levd:=levd(n^.destro) + 1
end;

Function Albero.Levs(N:tptnodotree):word;
Begin
 If n=nil then Levs:=0 else levs:=levs(n^.sinistro) + 1
end;

Function Albero.Fogliasinistra(N:tptnodotree):tptnodotree;
var x:tptnodotree;
Begin
 Fogliasinistra:=n;
 If n=nil then exit;
 x:=fogliasinistra(n^.sinistro);
 If x<>nil then Fogliasinistra:=x
end;

Function Albero.Fogliadestra(N:tptnodotree):tptnodotree;
var x:tptnodotree;
Begin
 Fogliadestra:=n;
 If n=nil then exit;
 x:=fogliadestra(n^.destro);
 If x<>nil then Fogliadestra:=x
end;

Procedure Albero.addnodo(var p:Tptnodotree;Back:tptnodotree;val:string;O:basetreeptr);
Begin
 If p=nil then
  begin
   New(P,Init(back,nil,nil,val,O));
   actual:=p
  end else
  begin
   If Val<=p^.V^ then addnodo(p^.sinistro,p,val,o)
		 else addnodo(p^.destro,  p,val,o)
  end;
 If Levs(p)>(Levd(p)+2) then Rright(p) else
  begin
   if Levd(p)>(levs(p)+2) then Rleft(p)
  end
end;

PROCEDURE Albero.SHOW(NODO:Tptnodotree;LEVEL,POS,PASSO:INTEGER);
BEGIN
{ IF (NODO<>NIl) AND (PASSO>=0) and (pos>0) THEN
  BEGIN
   GOTOXY(POS,LEVEL);WRITE(levs(nodo)-1,' ',Nodo^.V^,' ',levd(nodo)-1);
   gotoxy(POS-1,LEVEL+1);(* WRITE(Nodo^.V^); *)
   SHOW(Nodo^.Sinistro,LEVEL+2,POS-PASSO,PASSO DIV 2);
   SHOW(Nodo^.Destro,LEVEL+2,POS+PASSO,PASSO DIV 2)
  END}
END;

Begin
end.
