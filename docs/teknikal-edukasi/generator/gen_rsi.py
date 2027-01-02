import random
N=100; WARM=30; T=N+WARM
def interp(pts,n):
    out=[]
    for i in range(n):
        for (i0,p0),(i1,p1) in zip(pts,pts[1:]):
            if i0<=i<=i1: out.append(p0+(p1-p0)*(i-i0)/(i1-i0)); break
    return out
def build(pts,seed,noise=0.45):
    rnd=random.Random(seed)
    pts=[(0,pts[0][1])]+[(i+WARM,p) for i,p in pts]
    base=interp(pts,T)
    # warmup: gentle wiggle
    c=[v+rnd.gauss(0,noise) for v in base]
    for i in range(WARM): c[i]=base[i]+ (1.2 if i%2 else -1.2)+rnd.gauss(0,.3)
    o=[c[0]]+c[:-1]
    h=[max(a,b)+abs(rnd.gauss(0,noise*.6)) for a,b in zip(o,c)]
    l=[min(a,b)-abs(rnd.gauss(0,noise*.6)) for a,b in zip(o,c)]
    return dict(o=o[WARM:],h=h[WARM:],l=l[WARM:],c=c[WARM:]),c
def rsi(x,n=14):
    out=[None]*len(x);g=[0]*len(x);l=[0]*len(x)
    for i in range(1,len(x)):
        d=x[i]-x[i-1]; g[i]=max(d,0); l[i]=max(-d,0)
    ag=sum(g[1:n+1])/n; al=sum(l[1:n+1])/n
    f=lambda a,b:100-100/(1+a/b) if b>0 else 100.0
    out[n]=f(ag,al)
    for i in range(n+1,len(x)):
        ag=(ag*(n-1)+g[i])/n; al=(al*(n-1)+l[i])/n; out[i]=f(ag,al)
    return out
def stoch(r,n=14,k=3,dd=3):
    raw=[None]*len(r)
    for i in range(len(r)):
        w=r[max(0,i-n+1):i+1]
        if i<n-1 or any(v is None for v in w): continue
        hi,lo=max(w),min(w)
        raw[i]=None if hi==lo else 100*(r[i]-lo)/(hi-lo)
    def sm(x,m):
        o=[None]*len(x)
        for i in range(m-1,len(x)):
            w=x[i-m+1:i+1]
            if all(v is not None for v in w): o[i]=sum(w)/m
        return o
    K=sm(raw,k); return K,sm(K,dd)
def card(d,r,w,hp,hr,mk,dv,zone=(70,30),K=None,D=None,hs=62):
    lo=min(d["l"])-1; hi=max(d["h"])+4
    slot=(w-8)/N; bw=max(1.3,slot*.6); xs=[4+(i+.5)*slot for i in range(N)]
    y=lambda p:(hi-p)/(hi-lo)*hp
    top=hp+8; yr=lambda v:top+(100-v)/100*hr
    P=[]
    for i in range(N):
        col="#3DDC97" if d["c"][i]>=d["o"][i] else "#FF6B6B"; x=xs[i]
        P.append(f'<line x1="{x:.1f}" x2="{x:.1f}" y1="{y(d["h"][i]):.1f}" y2="{y(d["l"][i]):.1f}" stroke="{col}"/>')
        yt,yb=y(max(d["o"][i],d["c"][i])),y(min(d["o"][i],d["c"][i]))
        P.append(f'<rect x="{x-bw/2:.1f}" y="{yt:.1f}" width="{bw:.1f}" height="{max(1,yb-yt):.1f}" fill="{col}"/>')
    up,dn=zone
    P.append(f'<rect x="0" y="{top:.1f}" width="{w}" height="{yr(up)-top:.1f}" fill="#FF6B6B" opacity=".10"/>')
    P.append(f'<rect x="0" y="{yr(dn):.1f}" width="{w}" height="{top+hr-yr(dn):.1f}" fill="#3DDC97" opacity=".10"/>')
    P.append(f'<rect x="0" y="{top:.1f}" width="{w}" height="{hr}" fill="none" stroke="#1f2d3f"/>')
    for v in (up,50,dn):
        P.append(f'<line x1="0" x2="{w}" y1="{yr(v):.1f}" y2="{yr(v):.1f}" stroke="#4a5b70" stroke-dasharray="{"2 3" if v==50 else "4 3"}"/>')
        P.append(f'<text x="{w-2}" y="{yr(v)-2:.1f}" text-anchor="end" class="ax">{v}</text>')
    pts=" ".join(f"{x:.1f},{yr(v):.1f}" for x,v in zip(xs,r))
    P.append(f'<polyline points="{pts}" fill="none" stroke="#5AAEFF" stroke-width="1.4"/>')
    for i0,i1,kind in dv:  # kind: 'h' highs or 'l' lows
        a=d["h"] if kind=="h" else d["l"]
        P.append(f'<line x1="{xs[i0]:.1f}" x2="{xs[i1]:.1f}" y1="{y(a[i0]):.1f}" y2="{y(a[i1]):.1f}" stroke="#E8B04B" stroke-width="1.3"/>')
        P.append(f'<line x1="{xs[i0]:.1f}" x2="{xs[i1]:.1f}" y1="{yr(r[i0]):.1f}" y2="{yr(r[i1]):.1f}" stroke="#E8B04B" stroke-width="1.3"/>')
    for i,t in mk:
        P.append(f'<text x="{xs[i]:.1f}" y="{yr(r[i])-5 if r[i]<85 else yr(r[i])+11:.1f}" text-anchor="middle" class="mk">{t}</text>')
    st=top+hr+8; ys=lambda v:st+(100-v)/100*hs
    P.append(f'<rect x="0" y="{st:.1f}" width="{w}" height="{ys(80)-st:.1f}" fill="#FF6B6B" opacity=".10"/>')
    P.append(f'<rect x="0" y="{ys(20):.1f}" width="{w}" height="{st+hs-ys(20):.1f}" fill="#3DDC97" opacity=".10"/>')
    P.append(f'<rect x="0" y="{st:.1f}" width="{w}" height="{hs}" fill="none" stroke="#1f2d3f"/>')
    for v in (80,20):
        P.append(f'<line x1="0" x2="{w}" y1="{ys(v):.1f}" y2="{ys(v):.1f}" stroke="#4a5b70" stroke-dasharray="4 3"/>')
        P.append(f'<text x="{w-2}" y="{ys(v)-2:.1f}" text-anchor="end" class="ax">{v}</text>')
    P.append(f'<text x="3" y="{st+9:.1f}" class="ax" style="fill:#8aa0b8">Stoch RSI 14·14·3·3</text>')
    P.append(f'<text x="3" y="{top+9:.1f}" class="ax" style="fill:#8aa0b8">RSI 14</text>')
    for ser,colr,da in ((K,"#5AAEFF",None),(D,"#E8B04B","3 2")):
        pts=" ".join(f"{x:.1f},{ys(v):.1f}" for x,v in zip(xs,ser) if v is not None)
        dash=f' stroke-dasharray="{da}"' if da else ""
        P.append(f'<polyline points="{pts}" fill="none" stroke="{colr}" stroke-width="1.3"{dash}/>')
    return "".join(P)
G,R,B,Y="#3DDC97","#FF6B6B","#5AAEFF","#E8B04B"
C=[
 ("Zona dan level",[
  ("ZONA NETRAL 30 SAMPAI 70",B,[(0,100),(25,104),(50,99),(75,103),(99,100)],[],[],(70,30),
   "Harga menyamping, RSI bergerak di antara 30 dan 70. Wilder menyebut rentang ini netral."),
  ("MASUK ZONA DI ATAS 70",R,[(0,100),(60,103),(80,116),(99,113)],[],[],(70,30),
   "Kenaikan cepat mendorong RSI melewati 70 (overbought menurut Wilder). Ini kondisi, bukan arah berikutnya."),
  ("MASUK ZONA DI BAWAH 30",G,[(0,115),(60,112),(80,99),(99,102)],[],[],(70,30),
   "Penurunan cepat mendorong RSI ke bawah 30 (oversold menurut Wilder). Ini kondisi, bukan arah berikutnya."),
  ("BERTAHAN DI ZONA EKSTREM",Y,[(0,100),(99,150)],[],[],(70,30),
   "Saat tren kuat, RSI bisa lama di atas 70 sementara harga terus naik. Ini keterbatasan zona."),
  ("MELINTASI 50",B,[(0,108),(40,100),(99,112)],[],[],(70,30),
   "RSI berpindah dari bawah 50 ke atas 50 saat harga berbalik naik. Sekitar 50 disebut tanpa tren."),
  ("BATAS 80 DAN 20",B,[(0,100),(30,108),(55,99),(80,110),(99,104)],[],[],(80,20),
   "Sebagian pengguna memakai 80 dan 20 sebagai batas. Ini pilihan pengguna, bukan aturan baku."),
 ]),
 ("Divergensi",[
  ("BEARISH DIVERGENCE",R,[(0,100),(25,117),(45,109),(85,119),(99,112)],[],[(25,85,"h")],(70,30),
   "Harga membuat puncak lebih tinggi, RSI membuat puncak lebih rendah. Momentum kenaikan melemah."),
  ("BULLISH DIVERGENCE",G,[(0,118),(30,102),(45,110),(60,106),(75,100),(99,108)],[],[(30,75,"l")],(70,30),
   "Harga membuat dasar lebih rendah, RSI membuat dasar lebih tinggi. Momentum penurunan melemah."),
  ("HIDDEN BULLISH DIVERGENCE",G,[(0,100),(25,104),(30,103),(50,114),(68,107),(80,112),(99,120)],[],[(30,68,"l")],(70,30),
   "Dalam tren naik: harga membuat dasar lebih tinggi, RSI membuat dasar lebih rendah."),
  ("HIDDEN BEARISH DIVERGENCE",R,[(0,120),(25,116),(30,117),(50,106),(68,113),(80,108),(99,100)],[],[(30,68,"h")],(70,30),
   "Dalam tren turun: harga membuat puncak lebih rendah, RSI membuat puncak lebih tinggi."),
 ]),
 ("Failure swing (Wilder)",[
  ("FAILURE SWING TOP",R,[(0,100),(25,118),(35,112),(55,116),(70,108),(99,104)],[(25,"A"),(35,"B"),(55,"C"),(66,"tembus")],[],(70,30),
   "RSI di atas 70, turun, naik lagi tanpa melewati 70, lalu menembus dasar B. Dijelaskan oleh Wilder; belum dicek ke bukunya."),
  ("FAILURE SWING BOTTOM",G,[(0,118),(25,100),(35,106),(55,102),(70,110),(99,114)],[(25,"A"),(35,"B"),(55,"C"),(66,"tembus")],[],(70,30),
   "Cermin failure swing top: RSI di bawah 30, naik, turun lagi tanpa ke bawah 30, lalu menembus puncak B."),
 ]),
]
W,HP,HR,HS=248,60,96,62
secs=[];seed=11;report=[]
for nama,items in C:
    cards=[]
    for j,col,pts,mk,dv,zone,teks in items:
        d,full=build(pts,seed); seed+=1
        rf=rsi(full); Kf,Df=stoch(rf); r=rf[WARM:]; K=Kf[WARM:]; D=Df[WARM:]
        for i0,i1,k in dv: report.append((j,round(r[i0],1),round(r[i1],1)))
        report.append((j,"min",round(min(r),1),"max",round(max(r),1)))
        cards.append(f'<div class="card"><div class="top"><span class="bar" style="background:{col}"></span><span class="jd" style="color:{col}">{j}</span></div><svg width="{W}" height="{HP+8+HR+8+HS}" viewBox="0 0 {W} {HP+8+HR+8+HS}" style="display:block;margin-top:5px" aria-hidden="true">{card(d,r,W,HP,HR,mk,dv,zone,K,D,HS)}</svg><div class="teks">{teks}</div></div>')
    secs.append(f'<div class="sec">{nama} · {len(items)}</div><div class="grid">{"".join(cards)}</div>')
for x in report: print(x)
CSS=open('gen6.py',encoding='utf-8').read().split('CSS = """')[1].split('"""')[0]
html=f"""<!doctype html>
<html lang="id">
<head>
<meta charset="utf-8">
<title>Bentuk RSI · edukasi</title>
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
.grid{{grid-template-columns:repeat(5,1fr)!important;gap:8px!important}}
</style>
</helmet>
<div class="root">
<div class="lbl">Tab Teknikal · bentuk indikator</div>
<div style="font-size:20px;font-weight:600;margin-top:3px">Bentuk RSI 14 untuk dipelajari</div>
<div style="font-size:11.5px;color:#c5d3e3;margin-top:4px">Atas: harga. Bawah: RSI 14 (garis biru), zona merah di atas batas atas, hijau di bawah batas bawah. Garis kuning = perbandingan puncak atau dasar. Paling bawah: Stoch RSI 14·14·3·3, %K garis biru penuh dan %D garis kuning putus-putus, pita 80 dan 20. Semua grafik <b>DATA CONTOH</b>, RSI dihitung dengan rumus Wilder dari harga contoh itu. Bentuk ini deskripsi, bukan sinyal beli atau jual.</div>
{''.join(secs)}
<div class="bukti"><div class="lbl" style="margin-bottom:6px">Sumber</div>
<b>TradingView, halaman RSI</b> (dibaca 26 Nov 2026): rumus RSI = 100 − 100 / (1 + RS), periode bawaan 14, batas 70 dan 30 menurut Wilder, 30 sampai 70 netral, sekitar 50 tanpa tren, batas 80 dan 20 sebagai pilihan pengguna. Wilder memperkenalkan RSI di <i>New Concepts in Technical Trading Systems</i> (1978).<br>
<b>Stoch RSI</b>: rumus dasar dan default K dan D = 3 dari halaman TradingView Stochastic RSI; %K dan %D di sini rata-rata sederhana seperti kode app (jenis rata-rata belum terverifikasi).<br>Belum diverifikasi ke sumber: definisi divergensi, hidden divergence, dan failure swing. Ditulis dari pengetahuan umum.</div>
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
