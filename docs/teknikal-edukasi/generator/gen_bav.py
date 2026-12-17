"""7j · Bollinger 20·2, ATR 14, volume vs rata-rata 20 (DATA CONTOH). Rumus = bollinger(), atrWilder(), volumeVsRataRata() di app."""
from dasar_kartu import *
N=60; WU=30; NT=N+WU   # 27 Nov: 60 bar supaya lebar candle sama dengan 7f, 7g
K=[]
def tambah(j,w,pts,cek,teks,sig=0.0126,volprof=None,legenda=None,sek="Bollinger Bands 20·2"):
    def f(seed):
        full=build(pts,seed,NT,sig=sig,volprof=volprof,rentang=0.15)
        m,up,lo=bollinger(full["c"]); a=atr(full["h"],full["l"],full["c"]); vr=vol_rasio(full["v"]); vm=sma(full["v"],20)
        dd=potong(full,WU); X=dict(m=m[WU:],up=up[WU:],lo=lo[WU:],atr=a[WU:],vr=vr[WU:],vm=vm[WU:])
        r=cek(dd,X)
        return (dd,X,r,{k:v[:WU] for k,v in full.items()}) if r else None
    K.append((sek,j,w,f,teks,legenda))
def lebar(X): return [(u-l)/m*100 for u,l,m in zip(X["up"],X["lo"],X["m"])]
def pb(dd,X): return [(c-l)/(u-l) for c,u,l in zip(dd["c"],X["up"],X["lo"])]
def muat(dd,X,pita=True):
    v=dd["h"]+dd["l"]+((X["up"]+X["lo"]) if pita else [])
    return math.log(max(v))-math.log(min(v))<=0.29*0.85
LGB=[("pita atas dan bawah",B,False),("SMA 20 (tengah)",Y,True)]
def c_dasar(dd,X): return {"pita":1} if muat(dd,X) else None
tambah("PITA BOLLINGER 20·2",B,[(0,96),(30,104),(N-1+WU,101)],c_dasar,"Garis tengah = SMA 20 dari close. Pita atas dan bawah = SMA 20 ± 2 × simpangan baku 20 close terakhir. App memakai simpangan baku populasi (dibagi 20), sesuai definisi Bollinger.",legenda=LGB)
def c_sempit(dd,X):
    b=lebar(X)
    if not muat(dd,X) or b[-1]>0.45*max(b[:30]): return None
    return {"pita":1,"panel":dict(tinggi=80,min=0,max=max(b)*1.15,judul="BandWidth",deret=[(b,B,"")])}
tambah("PITA MENYEMPIT (SQUEEZE)",Y,[(0,98),(25,106),(45,102),(N-1+WU,103)],c_sempit,"Saat harga tenang, pita menyempit. BandWidth = (pita atas − pita bawah) ÷ tengah × 100. Sumber menyebut periode tenang sering diikuti periode bergejolak, tetapi arahnya tidak diketahui dari pita saja.",sig=[(0,0.0126),(45,0.0126),(65,0.004),(89,0.004)],legenda=LGB)
def c_lebar(dd,X):
    b=lebar(X)
    if not muat(dd,X) or b[-1]<2.0*min(b[:30]): return None
    return {"pita":1,"panel":dict(tinggi=80,min=0,max=max(b)*1.15,judul="BandWidth",deret=[(b,B,"")])}
tambah("PITA MELEBAR",Y,[(0,101),(55,102),(N-1+WU,110)],c_lebar,"Saat harga mulai bergerak besar, simpangan baku naik dan pita melebar. Lebar pita mengukur besarnya gerak, bukan arahnya.",sig=[(0,0.005),(55,0.005),(68,0.0126),(89,0.0126)],legenda=LGB)
def c_pb1(dd,X):
    p=pb(dd,X)
    if not muat(dd,X) or p[-1]<=1.0 or max(p[:-1])>1.0: return None
    return {"pita":1,"panel":dict(tinggi=80,min=-0.3,max=1.4,judul="%B",acuan=[(1,"1"),(0,"0")],deret=[(p,B,"")],lingkar=[(N-1,p[-1])]),"lingkar":[(N-1,dd["c"][-1])]}
tambah("%B DI ATAS 1",B,[(0,100),(55,103),(N-1+WU,108)],c_pb1,"%B = (close − pita bawah) ÷ (pita atas − pita bawah). Nilai 1 berarti close tepat di pita atas, 0 tepat di pita bawah. Di atas 1 berarti close di luar pita atas (dilingkari).",legenda=LGB)
def c_jalan(dd,X):
    p=pb(dd,X); k=sum(1 for v in p[-35:] if v>=0.8)
    if not muat(dd,X) or k<22: return None
    # Panel 100 px (bukan 80) supaya angka 1 dan 0,8 tidak berdempetan.
    return {"pita":1,"panel":dict(tinggi=100,min=-0.3,max=1.4,judul="%B",acuan=[(1,"1"),(0.8,"0,8"),(0,"0")],deret=[(p,B,"")])}
tambah("BERJALAN DI PITA ATAS",G,[(0,98),(30,99),(N-1+WU,114)],c_jalan,"Dalam kenaikan yang kuat, close bisa berkali-kali berada dekat atau di luar pita atas. Sumber menyebut keadaan ini walking the bands: menyentuh pita atas tidak otomatis berarti harga berbalik.",legenda=LGB)
def c_atrnaik(dd,X):
    a=X["atr"]
    if a[-1]<2.0*min(a[:30]) or not muat(dd,X,False): return None
    return {"panel":dict(tinggi=80,min=0,max=max(a)*1.15,judul="ATR 14",deret=[(a,B,"")])}
tambah("ATR NAIK SAAT RENTANG MELEBAR",Y,[(0,103),(55,102),(N-1+WU,99)],c_atrnaik,"True range = nilai terbesar dari (high − low), |high − close kemarin|, dan |low − close kemarin|. ATR 14 = rata-rata Wilder true range 14 bar. Saat candle makin panjang, ATR naik.",sig=[(0,0.005),(55,0.005),(68,0.0126),(89,0.0126)],sek="ATR 14")
def c_arah(dd,X):
    a=X["atr"]; c=dd["c"]; ip=max(range(N),key=lambda i:c[i])
    if not(20<=ip<=40) or not muat(dd,X,False): return None
    if not(c[ip]/c[0]>1.08 and c[ip]/c[-1]>1.08): return None
    if min(a[ip-5:ip+5])<0.85*max(a[10:]): pass
    return {"panel":dict(tinggi=80,min=0,max=max(a)*1.15,judul="ATR 14",deret=[(a,B,"")]),"vgaris":[(ip,"puncak harga")]}
tambah("ATR TIDAK MEMBERI ARAH",Y,[(0,100),(WU+30,112),(N-1+WU,100)],c_arah,"Harga naik lalu turun dengan kecepatan serupa, dan ATR tetap tinggi di kedua sisi. ATR hanya mengukur besarnya gerak, bukan arahnya.",sek="ATR 14")
def c_satuan(dd,X):
    a=X["atr"][-1]; c=dd["c"][-1]; pr=a/c*100
    if not muat(dd,X,False) or not(1.6<=pr<=2.6): return None
    return {"panel":dict(tinggi=80,min=0,max=max(X["atr"])*1.15,judul="ATR 14",deret=[(X["atr"],B,"")]),
            "label":[(N-1,f"ATR 14 = {a:.2f}".replace(".",",")+f" (≈ {pr:.1f}% dari close)".replace(".",","),"a")]}
tambah("ATR DALAM SATUAN HARGA",B,[(0,100),(40,106),(N-1+WU,104)],c_satuan,"ATR ditulis dalam satuan harga, sama dengan harga sahamnya. Supaya bisa dibandingkan antar saham, ATR bisa dibagi close. App menampilkan baris ATR 14 saja dan tidak memakainya untuk keputusan lain.",sek="ATR 14")
def c_vol2(dd,X):
    vr=X["vr"]; k=[i for i,v in enumerate(vr) if v is not None and v>=2.0]
    if not(1<=len(k)<=3) or not muat(dd,X,False): return None
    return {"volgaris":(X["vm"],Y),"panel":dict(tinggi=80,min=0,max=max(3.2,max(vr)*1.1),judul="volume ÷ rata-rata 20",acuan=[(2,"2,0"),(1,"1,0")],batang=(vr,2.0))}
tambah("VOLUME 2× RATA-RATA",Y,[(0,100),(40,103),(N-1+WU,107)],c_vol2,"Volume tiap bar dibagi rata-rata volume 20 bar yang berakhir di bar itu. Garis kuning di panel volume = rata-rata 20. Batang kuning = 2,0 kali atau lebih. Ambang 2,0 adalah usulan app, bukan aturan baku.",volprof=[(0,1),(59,1),(60,4.5),(61,1),(75,1),(76,3.8),(77,1),(89,1)],sek="Volume vs rata-rata 20")
def c_volrendah(dd,X):
    vr=X["vr"]; k=sum(1 for v in vr[-30:] if v<1)
    if k<25 or not muat(dd,X,False): return None
    return {"volgaris":(X["vm"],Y),"panel":dict(tinggi=80,min=0,max=max(3.2,max(vr)*1.1),judul="volume ÷ rata-rata 20",acuan=[(2,"2,0"),(1,"1,0")],batang=(vr,2.0))}
tambah("VOLUME DI BAWAH RATA-RATA",B,[(0,103),(45,99),(N-1+WU,104)],c_volrendah,"Di 30 bar terakhir volume hampir selalu di bawah rata-rata 20 (rasio di bawah 1,0), padahal harga naik. Rasio volume menggambarkan aktivitas, bukan arah.",volprof=[(0,1.6),(55,1.6),(60,0.6),(89,0.6)],sek="Volume vs rata-rata 20")
seksi={}; lap=[]; seed=60000
for sek,j,w,f,teks,lg in K:
    (dd,X,r,pem),t=cari(f,seed); pn=r.get("panel"); seed+=t+1; lap.append((j,t))
    svg=kartu(dd,pita=(X["up"],X["lo"]) if r.get("pita") else None,overlay=[(X["m"],Y,"5 3",1.4)] if r.get("pita") else (),panel=r.get("panel"),
              label=r.get("label",()),lingkar=r.get("lingkar",()),vgaris=r.get("vgaris",()),volgaris=r.get("volgaris"),
              nama={"pita":"bollinger","overlay":["bollingerTengah"],"volgaris":"rataVolume20","batang":"rasioVolume",
                    "panel":[{"BandWidth":"bandWidth","%B":"persenB","ATR 14":"atr14"}.get(pn["judul"]) for _ in pn.get("deret",[])] if pn else []},pemanasan=pem)
    seksi.setdefault(sek,[]).append(html_kartu(j,w,svg,teks,legenda=lg))
print(lap)
bukti=("<b>TradingView, \"Bollinger Bands %b\"</b> (dibaca 27 Nov 2026): %b = (Current Price − Lower Band) ÷ (Upper Band − Lower Band); di atas 1 berarti di atas pita atas, di bawah 0 berarti di bawah pita bawah. Halaman menyebut keadaan walking the bands, saat keluar pita tidak berarti berbalik.<br>"
 "<b>StockCharts ChartSchool, \"Bollinger BandWidth\"</b> (dibaca 27 Nov 2026): BandWidth = (Upper − Lower) ÷ Middle × 100. Squeeze terjadi saat volatilitas rendah; arah \"depends on the subsequent band break\", dan breakout awal bisa gagal. Nilai BandWidth hanya bermakna dibanding riwayat saham itu sendiri.<br>"
 "<b>Rumus di app</b>: <code>bollinger</code> (SMA 20, simpangan baku populasi, k = 2), <code>atrWilder</code> (ATR 14 Wilder, PUTUSAN 23 Nov), <code>volumeVsRataRata</code> (rata-rata 20 termasuk bar itu, USULAN). Ambang volume 2,0 kali adalah usulan app tanpa sumber.")
html=halaman("Tab Teknikal · Bollinger, ATR, volume","Bollinger Bands, ATR 14, dan volume",
 "Semua grafik <b>DATA CONTOH</b>, bukan harga pasar. Ketiga ukuran ini tampil di panel Teknikal app dan dihitung dengan rumus yang sama, termasuk 30 bar pemanasan. Ketiganya mengukur besar gerak dan aktivitas, bukan arah. Bukan prediksi dan bukan sinyal beli atau jual.",
 [(k,v) for k,v in seksi.items()],bukti,"Penjelasan ditulis ulang dari sumber di panel Bukti dan pengetahuan umum; bagian yang belum diverifikasi ditandai di kartunya.",3260)
open("Bav.dc.html","w",encoding="utf-8").write(html); print(len(html))
print("json",tulis_json("contoh_bav.json","bollingerAtrVolume"))
