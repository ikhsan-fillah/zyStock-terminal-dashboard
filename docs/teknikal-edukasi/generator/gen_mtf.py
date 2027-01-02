"""7k · Multi-timeframe harian dan mingguan (DATA CONTOH). Candle mingguan = gabungan hari bursa dalam satu minggu."""
from dasar_kartu import *
ND=60; NW=24
def mingguan(dd,panjang):
    out=dict(o=[],h=[],l=[],c=[],v=[]); i=0
    for p in panjang:
        s=slice(i,i+p); out["o"].append(dd["o"][i]); out["h"].append(max(dd["h"][s])); out["l"].append(min(dd["l"][s])); out["c"].append(dd["c"][i+p-1]); out["v"].append(sum(dd["v"][s])); i+=p
    return out
def muat(d,span): return math.log(max(d["h"]))-math.log(min(d["l"]))<=span*0.85
K=[]
def potong_awal(dd,a): return {k:v[:a] for k,v in dd.items()}
def tambah(j,w,pts,cek,teks,libur=None,wu=0,sig=0.0126):
    def f(seed):
        panjang=[5]*(NW+wu)
        if libur is not None: panjang[libur+wu]=4
        nt=sum(panjang); full=build(pts,seed,nt,sig=sig)
        wk=mingguan(full,panjang); a=sum(panjang[:wu])
        d=potong(full,nt-ND); wkv=potong(wk,wu)
        if not muat(d,0.29) or not muat(wkv,0.42): return None
        r=cek(d,wkv,full,wk,panjang[wu:])
        return (d,wkv,r,potong_awal(full,nt-ND),potong_awal(wk,wu),(panjang[:wu],panjang[wu:])) if r else None
    K.append((j,w,f,teks))
def jendela(r,pj):   # minggu yang tercakup jendela harian (60 hari terakhir)
    tot=0; k=0
    for p in reversed(pj):
        tot+=p; k+=1
        if tot>=ND: break
    return NW-k
def c_bentuk(d,w,full,wk,pj):
    return {"kotak_d":[(ND-10,ND-6,"minggu lalu"),(ND-5,ND-1,"minggu ini")],"kotak_w":[(NW-2,NW-2,"minggu lalu"),(NW-1,NW-1,"minggu ini")]}
tambah("CARA MEMBENTUK CANDLE MINGGUAN",B,[(0,96),(60,104),(119,108)],c_bentuk,"Satu candle mingguan menggabungkan semua hari bursa di minggu itu: open = open hari pertama, high = high tertinggi, low = low terendah, close = close hari terakhir, volume = jumlah volume harian.")
def c_sembunyi(d,w,full,wk,pj):
    o,h,l,c=w["o"][-1],w["h"][-1],w["l"][-1],w["c"][-1]
    if abs(c-o)>0.18*(h-l) or (h-l)/o<0.045: return None
    return {"kotak_d":[(ND-5,ND-1,"5 hari")],"kotak_w":[(NW-1,NW-1,"1 candle")]}
tambah("SATU CANDLE MENYEMBUNYIKAN GERAK HARIAN",Y,[(0,98),(112,104),(114,108),(119,104)],c_sembunyi,"Dalam lima hari terakhir harga naik jauh lalu turun lagi. Di chart mingguan semua itu menjadi satu candle berbadan kecil dengan bayangan panjang.")
def arah(c,n): return (c[-1]/c[-n]-1)
def c_beda(wn,dn):
    def c(d,w,full,wk,pj):
        aw=arah(w["c"],NW); ad=arah(d["c"],15)
        if (aw>0.08)!=(wn=="naik") or (aw<-0.08)!=(wn=="turun"): return None
        if dn=="turun" and ad>-0.04: return None
        if dn=="naik" and ad<0.04: return None
        return {"label_d":[(ND-1,f"15 hari: {dn}","a" if dn=="naik" else "b")],"label_w":[(NW-1,f"24 minggu: {wn}","a" if wn=="naik" else "b")]}
    return c
tambah("MINGGUAN NAIK, HARIAN TURUN",Y,[(0,88),(105,112),(119,105)],c_beda("naik","turun"),"Dalam 24 minggu harga naik, tetapi dalam 15 hari terakhir turun. Kedua pernyataan benar sekaligus; yang berbeda hanya rentang waktunya.")
tambah("MINGGUAN TURUN, HARIAN NAIK",Y,[(0,112),(105,90),(119,97)],c_beda("turun","naik"),"Kebalikan kartu sebelumnya: tren 24 minggu turun, tetapi 15 hari terakhir naik.")
tambah("KEDUANYA SEARAH",G,[(0,88),(119,112)],c_beda("naik","naik"),"Chart mingguan dan harian sama-sama naik. Keadaan searah lebih mudah dibaca, tetapi tetap deskripsi harga yang sudah lewat.")
def c_ma(d,w,full,wk,pj):
    md=sma(full["c"],20)[-ND:]; mw=sma(wk["c"],20)[-NW:]
    if None in md or None in mw: return None
    vd=d["h"]+d["l"]+md; vw=w["h"]+w["l"]+mw
    if math.log(max(vd)/min(vd))>0.29*0.85 or math.log(max(vw)/min(vw))>0.42*0.85: return None
    return {"ma":(md,mw)}
tambah("MA20 HARIAN DAN MA20 MINGGUAN",B,[(0,90),(60,106),(120,98),(150,110),(214,104)],c_ma,"Angka 20 yang sama mencakup waktu berbeda: MA20 harian = rata-rata sekitar 4 minggu, MA20 mingguan = rata-rata sekitar 100 hari bursa. Garis mingguan jauh lebih halus.",wu=19)
def c_level(d,w,full,wk,pj):
    s,r=hitung_sr(w["h"],w["l"],d["c"][-1],riwayat=NW,maks=2)
    if not s or not r: return None
    lv=[(x[0],f"R{n+1} mingguan") for n,x in enumerate(r)]+[(x[0],f"S{n+1} mingguan") for n,x in enumerate(s)]
    if not all(min(d["l"])*0.97<=x[0]<=max(d["h"])*1.03 for x in lv): return None
    return {"level":lv}
tambah("LEVEL DARI CHART MINGGUAN",B,[(0,100),(25,110),(50,99),(75,111),(100,100),(119,105)],c_level,"Pivot dicari di candle mingguan (jendela 3 minggu), lalu levelnya digambar juga di chart harian. Level mingguan lebih sedikit dan lebih jauh dari harga. Ini contoh cara baca, bukan fitur app.")
def c_libur(d,w,full,wk,pj):
    return {"kotak_d":[(ND-9,ND-6,"4 hari")],"kotak_w":[(NW-2,NW-2,"4 hari")]}
tambah("MINGGU DENGAN LIBUR BURSA",B,[(0,96),(60,104),(118,108)],c_libur,"Minggu yang punya hari libur bursa hanya berisi 4 hari (atau kurang). Candle mingguannya tetap satu, tetapi volumenya bisa lebih kecil karena harinya lebih sedikit. Hari libur mengikuti kalender IDX.",libur=NW-2)
out=[]; lap=[]; seed=80000
for j,w_,f,teks in K:
    (d,wk,r,pd,pw,pj),t=cari(f,seed); seed+=t+1; lap.append((j,t))
    ma=r.get("ma")
    sd=kartu(d,HP=250,HV=44,kotak=r.get("kotak_d",()),label=r.get("label_d",()),level=r.get("level",()),overlay=[(ma[0],B,"",1.6)] if ma else (),
            nama={"overlay":["sma20"]},pemanasan=pd,judulGrafik="Harian · 60 hari terakhir")
    sw=kartu(wk,HP=170,HV=36,SPAN=0.42,kotak=r.get("kotak_w",()),label=r.get("label_w",()),level=[(x[0],x[1]) for x in r.get("level",())],overlay=[(ma[1],Y,"5 3",1.6)] if ma else (),
            nama={"overlay":["sma20"]},pemanasan=pw,judulGrafik="Mingguan · 24 minggu terakhir")
    import dasar_kartu as _dk; _dk._GRAFIK[-1]["hariPerMingguPemanasan"]=pj[0]; _dk._GRAFIK[-1]["hariPerMinggu"]=pj[1]
    _dk._GRAFIK[-2]["sumberLevel"]="grafikMingguan" if r.get("level") else None
    blok=(f'<div class="lg" style="margin-top:6px"><b style="color:#c5d3e3">Harian · 60 hari terakhir</b></div>{sd}'
          f'<div class="lg" style="margin-top:8px"><b style="color:#c5d3e3">Mingguan · 24 minggu terakhir</b></div>{sw}')
    lg=[("MA20 harian",B,False),("MA20 mingguan",Y,True)] if r.get("ma") else None
    out.append(html_kartu(j,w_,blok,teks,legenda=lg))
print(lap)
bukti=("<b>Cara membentuk candle mingguan</b> adalah penggabungan biasa (open pertama, high tertinggi, low terendah, close terakhir, volume dijumlah). Cara ini belum dicocokkan dengan chart mingguan Stockbit atau TradingView, terutama untuk minggu berlibur.<br>"
 "<b>App belum punya chart mingguan.</b> Sub tab ini hanya contoh cara membaca dua rentang waktu. Bila nanti chart mingguan ditambahkan, data harian dari Yahoo perlu digabung di app atau di server (perlu keputusan dan, bila di server, lewat permintaan skema).<br>"
 "Tidak ada angka seberapa sering keadaan searah atau berlawanan diikuti gerak tertentu.")
html=halaman("Tab Teknikal · multi-timeframe","Harian dan mingguan",
 "Semua grafik <b>DATA CONTOH</b>, bukan harga pasar. Tiap kartu memuat dua chart dari harga yang sama: harian (60 hari terakhir) dan mingguan (24 minggu terakhir). Kotak biru menandai bagian yang sama di kedua chart. Rentang harga satu candle mingguan lebih lebar karena memuat lima hari, jadi skala harga chart mingguan dibuat lebih rapat (sama untuk semua kartu) supaya 24 minggu muat. Bukan prediksi dan bukan sinyal beli atau jual.",
 [("Dua rentang waktu",out)],bukti,"Penjelasan ditulis dari pengetahuan umum dan belum diverifikasi ke buku. Hari libur di contoh ini rekaan; kalender sungguhan mengikuti IDX.",2850)
open("Mtf.dc.html","w",encoding="utf-8").write(html); print(len(html))
print("json",tulis_json("contoh_mtf.json","multiTimeframe"))
