"""Cek bahwa `acuan` di JSON v2 = hitung ulang dari barPemanasan + bar (kontrak tes paritas app)."""
import json,sys
sys.path.insert(0,'.')
from dasar_kartu import sma,bollinger,atr,vol_rasio
def gab(g):
    b=g["barPemanasan"]+g["bar"]; return [list(x) for x in zip(*b)]
def hitung(nama,g):
    o,h,l,c,v=gab(g); p=len(g["barPemanasan"])
    m,u,lo=bollinger(c); a=atr(h,l,c)
    D={"sma20":sma(c,20),"sma50":sma(c,50),"bollingerTengah":m,"bollingerAtas":u,"bollingerBawah":lo,"atr14":a,
       "rasioVolume":vol_rasio(v),"rataVolume20":sma(v,20),
       "bandWidth":[None if x is None else (x2-x3)/x*100 for x,x2,x3 in zip(m,u,lo)],
       "persenB":[None if x2 is None else (cc-x3)/(x2-x3) for cc,x2,x3 in zip(c,u,lo)]}
    return [D[nama][i] for i in range(p,len(c))] if nama in D else None
def sama(a,b,tol=6e-4):
    if len(a)!=len(b): return False
    for x,y in zip(a,b):
        if (x is None)!=(y is None): return False
        if x is not None and abs(x-y)>tol*max(1,abs(y)): return False
    return True
salah=0; dicek=0
for f in sys.argv[1:]:
    d=json.load(open(f))
    for k in d["kartu"]:
        for g in k["grafik"]:
            item=[(x["indikator"],x["acuan"]) for x in g["garis"]]
            if g.get("pita"): item+=[("bollingerAtas",g["pita"]["atas"]),("bollingerBawah",g["pita"]["bawah"])]
            if g.get("garisVolume"): item.append((g["garisVolume"]["indikator"],g["garisVolume"]["acuan"]))
            pb=g.get("panelBawah")
            if pb:
                item+=[(x["indikator"],x["acuan"]) for x in pb["deret"]]
                if pb["batang"]: item.append((pb["batang"]["indikator"],pb["batang"]["acuan"]))
            for nama,ac in item:
                r=hitung(nama,g); dicek+=1
                if r is None or not sama(ac,r): salah+=1; print("BEDA",f,k["id"],nama)
print("deret dicek",dicek,"beda",salah)
