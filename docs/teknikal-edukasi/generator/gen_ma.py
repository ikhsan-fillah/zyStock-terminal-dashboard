"""7i · Moving average MA20 dan MA50 (DATA CONTOH). Rumus = sma() dan aturan tag tren di lib/core/teknikal/tren_pasar.dart."""
from dasar_kartu import *
N=60; WU=50; NT=N+WU   # 27 Nov: 60 bar supaya lebar candle sama dengan 7f, 7g
LG=[("MA20",B,False),("MA50",Y,True)]
def siap(pts,seed,**kw):
    pts=[(round(i*(NT-1)/129),p) for i,p in pts]
    full=build(pts,seed,NT,rentang=0.17,**kw); m20=sma(full["c"],20); m50=sma(full["c"],50)
    PEM[0]={k:v[:WU] for k,v in full.items()}
    return potong(full,WU),m20[WU:],m50[WU:]
def muat(dd,*der):
    v=dd["h"]+dd["l"]+[x for d in der for x in d if x is not None]
    return math.log(max(v))-math.log(min(v))<=0.29*0.85
K=[]; PEM=[None]
def kartu_ma(j,w,pts,cek,teks,dua=True,**kw):
    def f(seed):
        dd,m20,m50=siap(pts,seed,**kw)
        if not muat(dd,m20,m50 if dua else []): return None
        r=cek(dd,m20,m50)
        return (dd,m20,m50,r,PEM[0]) if r is not None else None
    K.append((j,w,f,teks,dua))
def frac_atas(dd,m): return sum(1 for c,v in zip(dd["c"][-40:],m[-40:]) if c>v)/40
kartu_ma("MA20 MENGIKUTI HARGA",B,[(0,88),(129,112)],lambda d,a,b: {} if frac_atas(d,a)>=0.8 else None,
 "MA20 = rata-rata close 20 bar terakhir, termasuk bar itu. Garisnya bergerak lebih halus dari harga. Dalam contoh ini harga lebih sering berada di atas MA20.",dua=False)
kartu_ma("HARGA DI BAWAH MA20",B,[(0,112),(129,88)],lambda d,a,b: {} if frac_atas(d,a)<=0.2 else None,
 "Kebalikan kartu sebelumnya: harga lebih sering di bawah MA20. Posisi harga terhadap MA20 menggambarkan arah harga 20 bar terakhir, bukan arah sesudahnya.",dua=False)
def tag(t):
    return lambda d,a,b: {"label":[(N-1,{"NAIK":"NAIK ▲","TURUN":"TURUN ▼","CAMPURAN":"CAMPURAN ◆"}[t],"a" if t!="TURUN" else "b")]} if tren(d["c"][-1],a[-1],b[-1])==t else None
kartu_ma("TAG NAIK",G,[(0,90),(129,113)],tag("NAIK"),"App memberi tag NAIK bila close > MA20 dan MA20 > MA50 pada bar terakhir. Urutan close, MA20, MA50 dari atas ke bawah.")
kartu_ma("TAG TURUN",R,[(0,113),(129,90)],tag("TURUN"),"Tag TURUN bila close < MA20 dan MA20 < MA50. Urutannya terbalik: MA50 di atas, lalu MA20, lalu close.")
kartu_ma("TAG CAMPURAN",Y,[(0,92),(110,112),(129,104)],tag("CAMPURAN"),"Selain dua keadaan tadi, app menulis CAMPURAN. Di sini MA20 masih di atas MA50, tetapi close sudah turun ke bawah MA20.")
def satu_silang(arah):
    def c(d,a,b):
        s=silang(a,b,"semua")
        if len(s)!=1 or not(12<=s[0]<=48): return None
        if (s[0] in silang(a,b,"atas"))!=(arah=="atas"): return None
        return {"lingkar":[(s[0],a[s[0]])]}
    return c
kartu_ma("MA20 MEMOTONG MA50 KE ATAS",G,[(0,108),(80,94),(129,110)],satu_silang("atas"),"MA20 bergerak dari bawah ke atas MA50 (dilingkari). Sebagian sumber menyebut kejadian ini golden cross, biasanya untuk MA50 dan MA200; app memakai MA20 dan MA50. Belum diverifikasi ke sumber.")
kartu_ma("MA20 MEMOTONG MA50 KE BAWAH",R,[(0,94),(80,108),(129,92)],satu_silang("bawah"),"MA20 bergerak dari atas ke bawah MA50 (dilingkari). Sebagian sumber menyebutnya death cross. Persilangan terjadi setelah harga sudah lama berbalik.")
def datar(d,a,b):
    s=silang(a,b,"semua"); return {"lingkar":[(i,a[i]) for i in s]} if len(s)>=3 else None
kartu_ma("PASAR DATAR",Y,[(0,100),(25,105),(50,99),(75,105),(100,99),(129,103)],datar,"Saat harga mendatar, MA20 dan MA50 saling memotong berkali-kali (dilingkari). Persilangan sering dan tidak menggambarkan arah yang jelas.")
def lag(d,a,b):
    ih=min(range(N),key=lambda i:d["l"][i]); im=min((i for i in range(N) if a[i] is not None),key=lambda i:a[i])
    if not(12<=ih<=38) or im-ih<6: return None
    return {"vgaris":[(ih,"dasar harga"),(im,"dasar MA20")]}
kartu_ma("MA TERTINGGAL",Y,[(0,112),(90,94),(129,113)],lag,"MA dihitung dari harga yang sudah lewat, jadi titik baliknya datang belakangan. Di sini dasar MA20 muncul beberapa bar setelah dasar harga.",dua=False)
def jarak(d,a,b):
    p=(d["c"][-1]/a[-1]-1)*100
    return {"label":[(N-1,f"{angka(p)}% dari MA20","a")]} if 4<=p<=8 else None
kartu_ma("JARAK DARI MA20",B,[(0,96),(110,104),(129,113)],jarak,"Jarak = (close ÷ MA20 − 1) × 100%. Angka ini tampil di Orbit sebagai \"vs MA20\". Jarak besar berarti harga bergerak cepat dibanding rata-ratanya, bukan berarti harga pasti kembali.",dua=False)
cs=[]; lap=[]; seed=40000
for j,w,f,teks,dua in K:
    (dd,m20,m50,r,pem),t=cari(f,seed); seed+=t+1; lap.append((j,t))
    ov=[(m20,B,"",1.6)]+([(m50,Y,"5 3",1.6)] if dua else [])
    svg=kartu(dd,overlay=ov,label=r.get("label",()),lingkar=r.get("lingkar",()),vgaris=r.get("vgaris",()),
             nama={"overlay":["sma20","sma50"]},pemanasan=pem)
    cs.append(html_kartu(j,w,svg,teks,legenda=LG if dua else LG[:1]))
print(lap)
bukti=("<b>Rumus di app</b> (<code>sma</code> di lib/core/indikator/indikator.dart): rata-rata sederhana close n bar terakhir, nilai pertama di bar ke-n. Bar sebelum itu tidak punya MA (tidak digambar, bukan 0).<br>"
 "<b>Tag tren</b> (lib/core/teknikal/tren_pasar.dart): NAIK bila close &gt; MA20 &gt; MA50, TURUN bila close &lt; MA20 &lt; MA50, selain itu CAMPURAN. Aturan ini pilihan app, bukan aturan baku.<br>"
 "Arti persilangan dan istilah golden cross atau death cross belum diverifikasi ke sumber. Belum ada data seberapa sering persilangan MA20 dan MA50 diikuti gerak tertentu di saham IDX.")
html=halaman("Tab Teknikal · moving average","Moving average MA20 dan MA50",
 "Semua grafik <b>DATA CONTOH</b>, bukan harga pasar. MA dihitung dengan rumus yang sama dengan app, termasuk 50 bar pemanasan sebelum bar pertama yang tampil. Garis biru penuh = MA20, garis kuning putus-putus = MA50. MA menggambarkan harga yang sudah lewat, bukan prediksi dan bukan sinyal beli atau jual.",
 [("Moving average",cs)],bukti,"Penjelasan ditulis ulang dari pengetahuan umum; bagian yang belum diverifikasi ditandai di kartunya.",2280)
open("Ma.dc.html","w",encoding="utf-8").write(html); print(len(html))
print("json",tulis_json("contoh_ma.json","ma"))
