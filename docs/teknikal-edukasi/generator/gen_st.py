import random, math
N=110; WARM=60; T=N+WARM
exec('def interp'+open('gen_rsi.py',encoding='utf-8').read().split('def interp')[1].split('def build')[0])
src=open('gen_rsi.py',encoding='utf-8').read()
exec('def rsi'+src.split('def rsi')[1].split('def card')[0])  # rsi + stoch
def build(pts,seed,sig=0.6,phi=0.55):
    rnd=random.Random(seed)
    pts=[(0,pts[0][1])]+[(i+WARM,p) for i,p in pts]
    base=interp(pts,T); e=0; c=[]
    for i in range(T):
        s_=sig*(1.4 if rnd.random()<0.12 else 1.0)   # sesekali hari volatil
        e=phi*e+rnd.gauss(0,s_)
        c.append(base[i]+e)
    o=[c[0]]+[c[i-1]+rnd.gauss(0,sig*0.35) for i in range(1,T)]
    h=[max(a,b)+abs(rnd.gauss(0,sig*0.6)) for a,b in zip(o,c)]
    l=[min(a,b)-abs(rnd.gauss(0,sig*0.6)) for a,b in zip(o,c)]
    return dict(o=o[WARM:],h=h[WARM:],l=l[WARM:],c=c[WARM:]),c
def card(d,K,D,w,hp,hs,dv,cross):
    lo=min(d["l"])-1; hi=max(d["h"])+3
    slot=(w-8)/N; bw=max(1.2,slot*.6); xs=[4+(i+.5)*slot for i in range(N)]
    y=lambda p:(hi-p)/(hi-lo)*hp
    P=[]
    for i in range(N):
        col="#3DDC97" if d["c"][i]>=d["o"][i] else "#FF6B6B"; x=xs[i]
        P.append(f'<line x1="{x:.1f}" x2="{x:.1f}" y1="{y(d["h"][i]):.1f}" y2="{y(d["l"][i]):.1f}" stroke="{col}"/>')
        yt,yb=y(max(d["o"][i],d["c"][i])),y(min(d["o"][i],d["c"][i]))
        P.append(f'<rect x="{x-bw/2:.1f}" y="{yt:.1f}" width="{bw:.1f}" height="{max(1,yb-yt):.1f}" fill="{col}"/>')
    st=hp+10; ys=lambda v:st+(100-v)/100*hs
    P.append(f'<rect x="0" y="{st}" width="{w}" height="{ys(80)-st:.1f}" fill="#FF6B6B" opacity=".10"/>')
    P.append(f'<rect x="0" y="{ys(20):.1f}" width="{w}" height="{st+hs-ys(20):.1f}" fill="#3DDC97" opacity=".10"/>')
    P.append(f'<rect x="0" y="{st}" width="{w}" height="{hs}" fill="none" stroke="#1f2d3f"/>')
    for v in (80,20):
        P.append(f'<line x1="0" x2="{w}" y1="{ys(v):.1f}" y2="{ys(v):.1f}" stroke="#4a5b70" stroke-dasharray="4 3"/>')
        P.append(f'<text x="{w-2}" y="{ys(v)+10 if v==80 else ys(v)-3:.1f}" text-anchor="end" class="ax">{v}</text>')
    for ser,colr,da in ((K,"#5AAEFF",None),(D,"#E8B04B","3 2")):
        pts=" ".join(f"{x:.1f},{ys(v):.1f}" for x,v in zip(xs,ser) if v is not None)
        P.append(f'<polyline points="{pts}" fill="none" stroke="{colr}" stroke-width="1.3"{" stroke-dasharray=%s"%chr(34)+da+chr(34) if da else ""}/>')
    for i0,i1,kind,j0,j1 in dv:
        a=d["h"] if kind=="h" else d["l"]
        P.append(f'<line x1="{xs[i0]:.1f}" x2="{xs[i1]:.1f}" y1="{y(a[i0]):.1f}" y2="{y(a[i1]):.1f}" stroke="#FFFFFF" stroke-width="1.4"/>')
        P.append(f'<line x1="{xs[j0]:.1f}" x2="{xs[j1]:.1f}" y1="{ys(K[j0]):.1f}" y2="{ys(K[j1]):.1f}" stroke="#FFFFFF" stroke-width="1.4"/>')
    for i in cross:
        P.append(f'<circle cx="{xs[i]:.1f}" cy="{ys(K[i]):.1f}" r="4" fill="none" stroke="#E6EDF5" stroke-width="1.2"/>')
    return "".join(P)
def crossings(K,D,up,a,b):
    out=[]
    for i in range(max(a,1),b):
        if None in (K[i],D[i],K[i-1],D[i-1]): continue
        if up and K[i-1]<=D[i-1] and K[i]>D[i]: out.append(i)
        if not up and K[i-1]>=D[i-1] and K[i]<D[i]: out.append(i)
    return out
G,R,B,Y="#3DDC97","#FF6B6B","#5AAEFF","#E8B04B"
CARDS=[
 ("Zona",[
  ("BERGERAK DI TENGAH",B,[(0,100),(40,103),(75,99),(109,101)],dict(),"Harga menyamping. %K dan %D naik-turun melewati tengah tanpa lama di atas 80 atau di bawah 20."),
  ("MASUK DI ATAS 80",R,[(0,100),(70,102),(95,114),(109,112)],dict(),"Kenaikan beberapa hari mendorong %K dan %D ke atas 80. Ini kondisi, bukan arah berikutnya."),
  ("MASUK DI BAWAH 20",G,[(0,114),(70,112),(95,100),(109,102)],dict(),"Penurunan beberapa hari mendorong %K dan %D ke bawah 20. Ini kondisi, bukan arah berikutnya."),
  ("BERTAHAN DI ATAS 80",Y,[(0,96),(109,130)],dict(),"Saat tren naik kuat, Stoch RSI bisa lama di atas 80 dan sering kembali ke sana. Ini keterbatasan zona."),
 ]),
 ("Persilangan %K dan %D",[
  ("%K MEMOTONG %D KE ATAS",G,[(0,110),(50,100),(109,108)],dict(cross=True,up=True),"Lingkaran putih: %K (biru) melewati %D (kuning) dari bawah. Persilangan sering terjadi dan banyak yang tidak diikuti gerakan berarti."),
  ("%K MEMOTONG %D KE BAWAH",R,[(0,100),(50,110),(109,102)],dict(cross=True,up=False),"Lingkaran putih: %K melewati %D dari atas. Persilangan di tengah pita biasanya kurang bermakna dibanding di dekat 80 atau 20."),
 ]),
 ("Divergensi",[
  ("BEARISH DIVERGENCE",R,[(0,100),(30,113),(45,106),(80,115),(109,108)],dict(dv=[(30,80,"h")]),"Garis putih: harga membuat puncak lebih tinggi, %K membuat puncak lebih rendah. Pada Stoch RSI divergensi lebih sering muncul dan lebih sering keliru dibanding pada RSI."),
  ("BULLISH DIVERGENCE",G,[(0,115),(30,102),(45,109),(80,100),(109,107)],dict(dv=[(30,80,"l")]),"Garis putih: harga membuat dasar lebih rendah, %K membuat dasar lebih tinggi. Belum diverifikasi ke sumber."),
 ]),
]
W,HP,HS=318,84,96
secs=[]; seed=101; rep=[]
for nama,items in CARDS:
    cs=[]
    for j,col,pts,opt,teks in items:
        dv=opt.get("dv",[])
        for tries in range(400):
            d,full=build(pts,seed); seed+=1
            K,D=stoch(rsi(full)); K=K[WARM:]; D=D[WARM:]
            if not dv: break
            i0,i1,k=dv[0]
            a=d["h"] if k=="h" else d["l"]
            pick=(lambda r:max(r,key=lambda t:a[t])) if k=="h" else (lambda r:min(r,key=lambda t:a[t]))
            a0=pick(range(i0-4,i0+5)); a1=pick(range(i1-4,i1+5))
            k0=max(K[a0-3:a0+4]) if k=="h" else min(K[a0-3:a0+4]); k1=max(K[a1-3:a1+4]) if k=="h" else min(K[a1-3:a1+4])
            pok=(a[a1]>a[a0]) if k=="h" else (a[a1]<a[a0])
            if k=="h" and pok and k0>=75 and k0-k1>=25: break
            if k=="l" and pok and k0<=25 and k1-k0>=25: break
        rep.append((j,tries))
        # snap divergence points to local extreme of K near index
        dv2=[]
        for i0,i1,k in dv:
            def ext(i):
                rng=range(max(0,i-4),min(N,i+5))
                a=d["h"] if k=="h" else d["l"]
                return max(rng,key=lambda t:a[t]) if k=="h" else min(rng,key=lambda t:a[t])
            a0,a1=ext(i0),ext(i1)
            kx=lambda i:(max if k=="h" else min)(range(i-3,i+4),key=lambda t:K[t])
            dv2.append((a0,a1,k,kx(a0),kx(a1))); rep.append((j,round(K[kx(a0)]),round(K[kx(a1)])))
        cr=crossings(K,D,opt.get("up",True),40,100)[:3] if opt.get("cross") else []
        cs.append(f'<div class="card"><div class="top"><span class="bar" style="background:{col}"></span><span class="jd" style="color:{col}">{j}</span></div><svg width="{W}" height="{HP+10+HS}" viewBox="0 0 {W} {HP+10+HS}" style="display:block;margin-top:5px" aria-hidden="true">{card(d,K,D,W,HP,HS,dv2,cr)}</svg><div class="teks">{teks}</div></div>')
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
.grid{{grid-template-columns:repeat(4,1fr)!important;gap:10px!important}}
</style>
</helmet>
<div class="root">
<div class="lbl">Tab Teknikal · bentuk indikator</div>
<div style="font-size:20px;font-weight:600;margin-top:3px">Bentuk Stoch RSI 14·14·3·3 untuk dipelajari</div>
<div style="font-size:11.5px;color:#c5d3e3;margin-top:4px">Atas: harga. Bawah: Stoch RSI, %K garis biru penuh dan %D garis kuning putus-putus, pita 80 dan 20. Semua grafik <b>DATA CONTOH</b>: harga dibuat dengan gerak acak yang saling terkait antarhari supaya mirip saham, lalu Stoch RSI dihitung dengan rumus yang sama seperti app. Bentuk ini deskripsi, bukan sinyal beli atau jual.</div>
{''.join(secs)}
<div class="bukti"><div class="lbl" style="margin-bottom:6px">Sumber</div>
<b>TradingView, halaman Stochastic RSI</b> (dibaca 26 Nov 2026): Stoch RSI = (RSI − RSI terendah) / (RSI tertinggi − RSI terendah); default K dan D = 3. %K dan %D di sini rata-rata sederhana seperti kode app; jenis rata-rata di TradingView belum terverifikasi.<br>
Belum diverifikasi ke sumber: arti persilangan %K dan %D, dan divergensi pada Stoch RSI. Ditulis dari pengetahuan umum.</div>
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":1440,"height":1000}}}}'>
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
