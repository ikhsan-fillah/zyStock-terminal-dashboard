import skala
SPAN_KARTU=[None]   # diisi per kartu sebelum digambar
"""Stoch RSI v3: harga random walk (bukan garis + noise) supaya bentuknya mirip chart asli. DATA CONTOH."""
import random, math
N=80; WARM=70; T=N+WARM   # 27 Nov: 120 ke 80 bar supaya candle lebih besar (permintaan Ikhsan)
N_LAMA=120
def _i(i): return round(i*(N-1)/(N_LAMA-1))   # indeks ditulis pada skala 120 bar
src=open('gen_rsi.py',encoding='utf-8').read()
exec('def interp'+src.split('def interp')[1].split('def build')[0])
exec('def rsi'+src.split('def rsi')[1].split('def card')[0])

def build(pts,seed,sig=0.016,kap=0.07):
    """Log-harga mengikuti random walk yang ditarik pelan ke jalur kasar pts.
    kap kecil -> simpangan bertahan lama seperti saham sungguhan. Volatilitas berkelompok."""
    rnd=random.Random(seed)
    pts=[(0,pts[0][1])]+[(_i(i)+WARM,p) for i,p in pts]
    base=[math.log(v) for v in interp(pts,T)]
    lp=base[0]; c=[]; vol=1.0; rets=[]
    for i in range(T):
        vol=0.85*vol+0.15*(0.6+0.8*rnd.random())
        jump=rnd.gauss(0,2.2) if rnd.random()<0.04 else 0
        drift=(base[i]-base[i-1]) if i else 0
        r=drift+kap*(base[i]-lp)+sig*vol*(rnd.gauss(0,1)+jump)
        lp+=r; c.append(math.exp(lp)*60); rets.append(r)
    o=[c[0]]+[c[i-1]*math.exp(rnd.gauss(0,sig*0.25)) for i in range(1,T)]
    h=[max(a,b)*math.exp(abs(rnd.gauss(0,sig*0.45))) for a,b in zip(o,c)]
    l=[min(a,b)*math.exp(-abs(rnd.gauss(0,sig*0.45))) for a,b in zip(o,c)]
    v=[(1+14*abs(r))*math.exp(rnd.gauss(0,0.35)) for r in rets]
    s=slice(WARM,None)
    return dict(o=o[s],h=h[s],l=l[s],c=c[s],v=v[s]),c

def card(d,K,D,w,hp,hv,hs,dv,cross):
    slot=(w-8)/N; bw=max(1.4,slot*.62); xs=[4+(i+.5)*slot for i in range(N)]
    y=skala.peta(d["h"]+d["l"],hp,SPAN_KARTU[0])   # 27 Nov: skala log tetap, sama untuk semua kartu (bukan min-max per kartu)
    P=[]
    for i in range(N):
        col="#3DDC97" if d["c"][i]>=d["o"][i] else "#FF6B6B"; x=xs[i]
        P.append(f'<line x1="{x:.1f}" x2="{x:.1f}" y1="{y(d["h"][i]):.1f}" y2="{y(d["l"][i]):.1f}" stroke="{col}"/>')
        yt,yb=y(max(d["o"][i],d["c"][i])),y(min(d["o"][i],d["c"][i]))
        P.append(f'<rect x="{x-bw/2:.1f}" y="{yt:.1f}" width="{bw:.1f}" height="{max(1,yb-yt):.1f}" fill="{col}"/>')
    # volume
    vt=hp+4; vm=max(d["v"])
    for i in range(N):
        col="#3DDC97" if d["c"][i]>=d["o"][i] else "#FF6B6B"; hh=d["v"][i]/vm*hv
        P.append(f'<rect x="{xs[i]-bw/2:.1f}" y="{vt+hv-hh:.1f}" width="{bw:.1f}" height="{hh:.1f}" fill="{col}" opacity=".45"/>')
    st=vt+hv+10; ys=lambda v:st+(100-v)/100*hs
    P.append(f'<line x1="0" x2="{w}" y1="{st-5}" y2="{st-5}" stroke="#1f2d3f"/>')
    for v in (80,20):
        P.append(f'<line x1="0" x2="{w}" y1="{ys(v):.1f}" y2="{ys(v):.1f}" stroke="#6b7d93" stroke-dasharray="4 3"/>')
        P.append(f'<text x="{w-2}" y="{ys(v)-3:.1f}" text-anchor="end" class="ax">{v}</text>')
    for ser,colr,da in ((D,"#E8B04B","4 2"),(K,"#5AAEFF",None)):
        pts=" ".join(f"{x:.1f},{ys(v):.1f}" for x,v in zip(xs,ser) if v is not None)
        P.append(f'<polyline points="{pts}" fill="none" stroke="{colr}" stroke-width="1.5" stroke-linejoin="round"{" stroke-dasharray=%s"%chr(34)+da+chr(34) if da else ""}/>')
    for i0,i1,kind,j0,j1,lp,lk in dv:
        a=d["h"] if kind=="h" else d["l"]; off=-7 if kind=="h" else 14
        P.append(f'<line x1="{xs[i0]:.1f}" x2="{xs[i1]:.1f}" y1="{y(a[i0]):.1f}" y2="{y(a[i1]):.1f}" stroke="#FFFFFF" stroke-width="1.5"/>')
        P.append(f'<text x="{(xs[i0]+xs[i1])/2:.1f}" y="{min(max((y(a[i0])+y(a[i1]))/2+off,10),hp-2):.1f}" text-anchor="middle" class="mk lb">harga: {lp}</text>')
        P.append(f'<line x1="{xs[j0]:.1f}" x2="{xs[j1]:.1f}" y1="{ys(K[j0]):.1f}" y2="{ys(K[j1]):.1f}" stroke="#FFFFFF" stroke-width="1.5"/>')
        ky=(ys(K[j0])+ys(K[j1]))/2; ky=ky-6 if ky>st+hs/2 else ky+13
        P.append(f'<text x="{(xs[j0]+xs[j1])/2:.1f}" y="{ky:.1f}" text-anchor="middle" class="mk lb">%K: {lk}</text>')
    for i in cross:
        P.append(f'<circle cx="{xs[i]:.1f}" cy="{ys(K[i]):.1f}" r="4.5" fill="none" stroke="#E6EDF5" stroke-width="1.3"/>')
    return "".join(P)

def crossings(K,D,up,a,b):
    out=[]
    for i in range(max(a,1),b):
        if None in (K[i],D[i],K[i-1],D[i-1]): continue
        if up and K[i-1]<=D[i-1] and K[i]>D[i]: out.append(i)
        if not up and K[i-1]>=D[i-1] and K[i]<D[i]: out.append(i)
    return out
def frac(K,a,b,f): w=[v for v in K[a:b] if v is not None]; return sum(1 for v in w if f(v))/max(1,len(w))

# syarat tiap kartu, supaya gambar sesuai judul (dicek, bukan diasumsikan)
def ok_side(d,K,D): return frac(K,0,N,lambda v:v>80)>0.12 and frac(K,0,N,lambda v:v<20)>0.12 and max(d["c"])/min(d["c"])<1.12
def ok_up(d,K,D): return frac(K,0,_i(70),lambda v:v>80)<0.2 and all(v>80 for v in K[_i(110):N])
def ok_dn(d,K,D): return frac(K,0,_i(70),lambda v:v<20)<0.2 and all(v<20 for v in K[_i(110):N])
def ok_hold(d,K,D): return frac(K,_i(20),N,lambda v:v>80)>0.5 and d["c"][-1]>d["c"][0]*1.25
G,R,B,Y="#3DDC97","#FF6B6B","#5AAEFF","#E8B04B"
CARDS=[
 ("Zona",[
  ("BOLAK-BALIK PENUH",B,[(0,100),(40,103),(80,99),(119,101)],dict(ok=ok_side),"Harga menyamping, tetapi %K tetap bolak-balik dari bawah 20 ke atas 80. Stoch RSI sangat peka, jadi masuk zona tidak berarti harga bergerak jauh."),
  ("MASUK DI ATAS 80",R,[(0,100),(85,101),(112,112),(119,114)],dict(ok=ok_up),"Kenaikan beberapa hari mendorong %K dan %D ke atas 80. Ini kondisi, bukan arah berikutnya."),
  ("MASUK DI BAWAH 20",G,[(0,114),(85,113),(112,102),(119,100)],dict(ok=ok_dn),"Penurunan beberapa hari mendorong %K dan %D ke bawah 20. Ini kondisi, bukan arah berikutnya."),
  ("BERTAHAN DI ATAS 80",Y,[(0,94),(119,134)],dict(ok=ok_hold),"Saat tren naik kuat, Stoch RSI bisa lama menempel di dekat 100 dan berkali-kali kembali ke atas 80. Ini keterbatasan zona."),
 ]),
 ("Persilangan %K dan %D",[
  ("%K MEMOTONG %D KE ATAS",G,[(0,110),(55,100),(119,108)],dict(cross=True,up=True),"Lingkaran putih: SEMUA titik %K (biru) melewati %D (kuning) dari bawah. Persilangan terjadi berkali-kali, dan banyak yang tidak diikuti gerakan harga berarti."),
  ("%K MEMOTONG %D KE BAWAH",R,[(0,100),(55,110),(119,102)],dict(cross=True,up=False),"Lingkaran putih: SEMUA titik %K melewati %D dari atas. Persilangan ke arah sebaliknya sengaja tidak dilingkari supaya mudah dibedakan."),
 ]),
 ("Divergensi (penggolongan dari cheat sheet HowToTrade)",[
  ("BULLISH KUAT",G,[(0,114),(45,102),(65,109),(85,100),(119,106)],dict(dv=("l","lower","higher","dasar lebih rendah","dasar lebih tinggi")),"Harga: dasar lebih rendah. %K: dasar lebih tinggi. Ini bentuk divergensi bullish yang paling sering dibahas."),
  ("BEARISH KUAT",R,[(0,100),(45,112),(65,105),(85,114),(119,108)],dict(dv=("h","higher","lower","puncak lebih tinggi","puncak lebih rendah")),"Harga: puncak lebih tinggi. %K: puncak lebih rendah. Cheat sheet menulis \"lower low\" untuk indikator di sini; yang dimaksud puncak lebih rendah."),
  ("BULLISH SEDANG",G,[(0,114),(45,102),(65,109),(85,102),(119,107)],dict(dv=("l","equal","higher","dasar setara","dasar lebih tinggi")),"Harga: dua dasar hampir sama. %K: dasar lebih tinggi."),
  ("BEARISH SEDANG",R,[(0,100),(45,112),(65,105),(85,112),(119,107)],dict(dv=("h","equal","lower","puncak setara","puncak lebih rendah")),"Harga: dua puncak hampir sama. %K: puncak lebih rendah."),
  ("BULLISH LEMAH",G,[(0,114),(45,102),(65,109),(85,100),(119,106)],dict(dv=("l","lower","equal","dasar lebih rendah","dasar setara")),"Harga: dasar lebih rendah. %K: dua dasar hampir sama. Di Stoch RSI dasar sering sama-sama di dekat 0, jadi bentuk ini mudah muncul."),
  ("BEARISH LEMAH",R,[(0,100),(45,112),(65,105),(85,114),(119,108)],dict(dv=("h","higher","equal","puncak lebih tinggi","puncak setara")),"Harga: puncak lebih tinggi. %K: dua puncak hampir sama. Di Stoch RSI puncak sering sama-sama di dekat 100."),
  ("BULLISH TERSEMBUNYI (HIDDEN)",G,[(0,104),(45,100),(65,109),(85,104),(119,112)],dict(dv=("l","higher","lower","dasar lebih tinggi","dasar lebih rendah")),"Harga: dasar lebih tinggi (tren naik). %K: dasar lebih rendah. Kebalikan dari divergensi biasa."),
  ("BEARISH TERSEMBUNYI (HIDDEN)",R,[(0,110),(45,114),(65,105),(85,110),(119,102)],dict(dv=("h","lower","higher","puncak lebih rendah","puncak lebih tinggi")),"Harga: puncak lebih rendah (tren turun). %K: puncak lebih tinggi. Kebalikan dari divergensi biasa."),
 ]),
]
W,HP,HV,HS=664,170,30,78
# PENGECUALIAN (dilaporkan ke Ikhsan 27 Nov): syarat kartu ini (tutup akhir > 1,25 x awal) tidak bisa muat di skala
# tetap (rentang log 0,17). Kartu ini memakai skala sendiri yang lebih lebar, jadi candle-nya lebih kecil.
PENGECUALIAN={"BERTAHAN DI ATAS 80"}
import ekspor as E
EXP=[]
secs=[]; seed=500; rep=[]
for nama,items in CARDS:
    cs=[]
    for j,col,pts,opt in [(a,b,c,d) for a,b,c,d,_ in items]:
        teks=[t for a,_,_,_,t in items if a==j][0]
        dv=opt.get("dv",[]); okf=opt.get("ok")
        for tries in range(60000):
            d,full=build(pts,seed); seed+=1
            if j not in PENGECUALIAN and not skala.muat(d["h"]+d["l"],HP): continue   # 27 Nov: tolak contoh yang tidak muat di skala tetap
            K,D=stoch(rsi(full)); K=K[WARM:]; D=D[WARM:]
            if okf: 
                if okf(d,K,D): break
                continue
            if opt.get("cross"):
                cr=crossings(K,D,opt["up"],_i(45),_i(110))
                if 2<=len(cr): break
                continue
            if not dv: break
            k,pr,kr,_,_=dv; a=d["h"] if k=="h" else d["l"]
            ext=lambda i:(max if k=="h" else min)(range(i-4,i+5),key=lambda t:a[t])
            a0,a1=ext(_i(45)),ext(_i(85))
            loc=lambda i:all((a[i]>=a[t]) if k=="h" else (a[i]<=a[t]) for t in range(i-6,min(N,i+7)))
            if not(loc(a0) and loc(a1)): continue
            kx=lambda i:(max if k=="h" else min)(range(i-3,i+4),key=lambda t:K[t])
            j0,j1=kx(a0),kx(a1)
            # titik %K juga harus ekstrem lokal
            kloc=lambda j:all((K[j]>=K[t]) if k=="h" else (K[j]<=K[t]) for t in range(j-4,min(N,j+5)))
            if not(kloc(j0) and kloc(j1)): continue
            rp=a[a1]/a[a0]-1; rk=K[j1]-K[j0]
            okp={"higher":rp>0.015,"lower":rp<-0.015,"equal":abs(rp)<0.008}[pr]
            okk={"higher":rk>20,"lower":rk<-20,"equal":abs(rk)<5}[kr]
            # tinggi/rendah %K masuk akal: bukan di tengah semua
            # garis harus menyinggung, tidak menembus candle atau %K di antaranya
            def tang(arr,i0,i1,up,tol):
                for t in range(i0+1,i1):
                    L=arr[i0]+(arr[i1]-arr[i0])*(t-i0)/(i1-i0)
                    if (up and arr[t]>L+tol) or (not up and arr[t]<L-tol): return False
                return True
            if okp and okk and tang(a,a0,a1,k=="h",a[a0]*0.004) and tang(K,j0,j1,k=="h",6): break
        else: raise SystemExit("gagal "+j)
        rep.append((j,tries))
        print(j,tries,flush=True)
        dv2=[]
        if dv:
            k=dv[0]; a=d["h"] if k=="h" else d["l"]
            ext=lambda i:(max if k=="h" else min)(range(i-4,i+5),key=lambda t:a[t])
            a0,a1=ext(_i(45)),ext(_i(85))
            kx=lambda i:(max if k=="h" else min)(range(i-3,i+4),key=lambda t:K[t])
            dv2=[(a0,a1,k,kx(a0),kx(a1),dv[3],dv[4])]; rep.append((j,round(a[a1]/a[a0]*100-100,1),round(K[kx(a0)]),round(K[kx(a1)])))
        cr=crossings(K,D,opt.get("up",True),1,N) if opt.get("cross") else []
        H=HP+4+HV+10+HS
        SPAN_KARTU[0]=skala.span_kartu(d["h"]+d["l"],HP,j in PENGECUALIAN)
        cs.append(f'<div class="card"><div class="top"><span class="bar" style="background:{col}"></span><span class="jd" style="color:{col}">{j}</span></div><svg width="{W}" height="{H}" viewBox="0 0 {W} {H}" style="display:block;margin-top:5px" aria-hidden="true">{card(d,K,D,W,HP,HV,HS,dv2,cr)}</svg><div class="teks">{teks}</div></div>')
        fr=[E.r4(x) for x in full]; Kr,Dr=stoch(rsi(fr)); Kr=Kr[WARM:]; Dr=Dr[WARM:]
        dvj=None
        if dv2:
            a0,a1,kk,j0,j1,lp,lk=dv2[0]; dvj=dict(jenis="puncak" if kk=="h" else "lembah",hargaI0=a0,hargaI1=a1,indI0=j0,indI1=j1,labelHarga=lp,labelIndikator=lk)
        crr=crossings(Kr,Dr,opt.get("up",True),1,N) if opt.get("cross") else []
        EXP.append(dict(id=E.slug(j),kelompok=nama,judul=j,peran=E.PERAN[col],teks=teks,panel="stochRsi",arahLingkaran=("atas" if opt.get("up",True) else "bawah") if opt.get("cross") else None,
            tutupPemanasan=fr[:WARM],bar=E.bar(d),skalaLog=round(SPAN_KARTU[0],6),tengahLog=round(skala.tengah(d["h"]+d["l"]),6),lingkaran=crr,divergensi=dvj,acuan=dict(k=[E.r4(x) for x in Kr],d=[E.r4(x) for x in Dr])))
    secs.append(f'<div class="sec">{nama} · {len(items)}</div><div class="grid">{"".join(cs)}</div>')
print(rep)
CSS=open('gen6.py',encoding='utf-8').read().split('CSS = """')[1].split('"""')[0]
html=f"""<!doctype html>
<html lang="id">
<head>
<meta charset="utf-8">
<title>Bentuk Stoch RSI · edukasi</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Sans:wght@400;500;600&family=IBM+Plex+Mono:wght@400;500&display=swap" rel="stylesheet">
<style>
body{{margin:0}}
{CSS}
.grid{{grid-template-columns:repeat(2,1fr)!important;gap:12px!important}}
.teks{{min-height:0!important;font-size:11.5px!important;line-height:1.45!important}}
.card{{padding:10px 12px!important}}
.jd{{font-size:12px!important}}
.lb{{paint-order:stroke;stroke:#111a26;stroke-width:4px;stroke-linejoin:round}}
</style>
</helmet>
<div class="root">
<div class="lbl">Tab Teknikal · bentuk indikator</div>
<div style="font-size:20px;font-weight:600;margin-top:3px">Bentuk Stoch RSI 14·14·3·3 untuk dipelajari</div>
<div style="font-size:11.5px;color:#c5d3e3;margin-top:4px">Atas: harga harian 80 bar. Tengah: volume. Bawah: Stoch RSI, %K garis biru penuh dan %D garis kuning putus-putus, garis 80 dan 20. Semua grafik <b>DATA CONTOH</b>: harga dibuat sebagai gerak acak harian (seperti saham sungguhan, tiap hari melanjutkan hari sebelumnya), lalu Stoch RSI dihitung dengan rumus yang sama seperti app. Bentuk ini deskripsi, bukan sinyal beli atau jual.</div>
{''.join(secs)}
<div class="bukti"><div class="lbl" style="margin-bottom:6px">Sumber</div>
<b>TradingView, halaman Stochastic RSI</b> (dibaca 26 Nov 2026): Stoch RSI = (RSI − RSI terendah) / (RSI tertinggi − RSI terendah); default K dan D = 3. %K dan %D di sini rata-rata sederhana seperti kode app; jenis rata-rata di TradingView belum terverifikasi.<br>
<b>HowToTrade, "RSI Divergence Cheat Sheet"</b> (gambar dari Ikhsan, 27 Nov 2026): penggolongan kuat, sedang, lemah, dan tersembunyi. Cheat sheet itu untuk RSI; di sini bentuk yang sama diterapkan ke %K Stoch RSI. Pada baris bearish kuat dan sedang, cheat sheet menulis "lower low" untuk indikator; menurut definisinya sendiri seharusnya puncak lebih rendah (lower high).<br>
Belum diverifikasi ke sumber primer: arti persilangan %K dan %D, arti tiap jenis divergensi, dan apakah golongan "kuat" benar-benar lebih andal. Tidak ada angka keberhasilan di kartu.</div>
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":1440,"height":2970}}}}'>
class Component extends DCLogic {{
renderVals() {{
return {{}};
}}
}}
</script>
</body>
</html>
"""
open("Rsi.dc.html","w",encoding="utf-8").write(html)
print("json",E.tulis("contoh_stoch_rsi.json","stochRsi","Bentuk Stoch RSI 14·14·3·3 untuk dipelajari",EXP))
