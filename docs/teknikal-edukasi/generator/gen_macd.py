import skala
SPAN_KARTU=[None]   # diisi per kartu sebelum digambar
exec(open('gen_st.py',encoding='utf-8').read().split('G,R,B,Y')[0])
_b2=open('gen_st2.py',encoding='utf-8').read().split('\ndef build')[1].split('\ndef card')[0]
exec('def build'+_b2)
N=60; N_LAMA=110; T=N+WARM   # 27 Nov: 110 ke 60 bar supaya candle lebih besar (permintaan Ikhsan)
def _i(i): return round(i*(N-1)/(N_LAMA-1))   # indeks ditulis pada skala 110 bar
def ema(x,n):
    out=[None]*len(x); run=0; st=None
    for i,v in enumerate(x):
        run=run+1 if v is not None else 0
        if run==n: st=i; break
    k=2/(n+1); out[st]=sum(x[st-n+1:st+1])/n
    for i in range(st+1,len(x)): out[i]=x[i]*k+out[i-1]*(1-k)
    return out
def macd(c):
    a,b=ema(c,12),ema(c,26)
    m=[None if (p is None or q is None) else p-q for p,q in zip(a,b)]
    s=ema(m,9); h=[None if (p is None or q is None) else p-q for p,q in zip(m,s)]
    return m,s,h
def cardm(d,M,S,H,w,hp,hm,dv,marks,zero_marks,honly=False):
    slot=(w-8)/N; bw=max(1.2,slot*.6); xs=[4+(i+.5)*slot for i in range(N)]
    y=skala.peta(d["h"]+d["l"],hp,SPAN_KARTU[0])   # 27 Nov: skala log tetap, sama untuk semua kartu (bukan min-max per kartu)
    P=[]
    for i in range(N):
        col="#3DDC97" if d["c"][i]>=d["o"][i] else "#FF6B6B"; x=xs[i]
        P.append(f'<line x1="{x:.1f}" x2="{x:.1f}" y1="{y(d["h"][i]):.1f}" y2="{y(d["l"][i]):.1f}" stroke="{col}"/>')
        yt,yb=y(max(d["o"][i],d["c"][i])),y(min(d["o"][i],d["c"][i]))
        P.append(f'<rect x="{x-bw/2:.1f}" y="{yt:.1f}" width="{bw:.1f}" height="{max(1,yb-yt):.1f}" fill="{col}"/>')
    vals=[v for v in (H if honly else M+S+H) if v is not None]; mx=max(abs(min(vals)),abs(max(vals)))*1.1
    st=hp+10; ym=lambda v:st+(mx-v)/(2*mx)*hm
    P.append(f'<rect x="0" y="{st}" width="{w}" height="{hm}" fill="none" stroke="#1f2d3f"/>')
    P.append(f'<line x1="0" x2="{w}" y1="{ym(0):.1f}" y2="{ym(0):.1f}" stroke="#4a5b70"/>')
    P.append(f'<text x="{w-2}" y="{ym(0)-3:.1f}" text-anchor="end" class="ax">0</text>')
    for x,v in zip(xs,H):
        col="#3DDC97" if v>=0 else "#FF6B6B"
        P.append(f'<rect x="{x-bw/2:.1f}" y="{min(ym(v),ym(0)):.1f}" width="{bw:.1f}" height="{max(.8,abs(ym(v)-ym(0))):.1f}" fill="{col}" opacity=".55"/>')
    for ser,colr,da in (() if honly else ((M,"#5AAEFF",""),(S,"#E8B04B",' stroke-dasharray="3 2"'))):
        pts=" ".join(f"{x:.1f},{ym(v):.1f}" for x,v in zip(xs,ser))
        P.append(f'<polyline points="{pts}" fill="none" stroke="{colr}" stroke-width="1.3"{da}/>')
    for i0,i1,k,j0,j1 in dv:
        a=d["h"] if k=="h" else d["l"]
        P.append(f'<line x1="{xs[i0]:.1f}" x2="{xs[i1]:.1f}" y1="{y(a[i0]):.1f}" y2="{y(a[i1]):.1f}" stroke="#FFFFFF" stroke-width="1.4"/>')
        P.append(f'<line x1="{xs[j0]:.1f}" x2="{xs[j1]:.1f}" y1="{ym(M[j0]):.1f}" y2="{ym(M[j1]):.1f}" stroke="#FFFFFF" stroke-width="1.4"/>')
    for i in marks:
        P.append(f'<circle cx="{xs[i]:.1f}" cy="{ym(M[i]):.1f}" r="4" fill="none" stroke="#E6EDF5" stroke-width="1.2"/>')
    for k,(i,t) in enumerate(zero_marks):
        left = (len(zero_marks)>1 and k==0) or xs[i]>=w-60
        P.append(f'<line x1="{xs[i]:.1f}" x2="{xs[i]:.1f}" y1="0" y2="{st+hm}" stroke="#E6EDF5" stroke-dasharray="2 3" opacity=".6"/>')
        P.append(f'<text x="{xs[i]-3 if left else xs[i]+3:.1f}" y="10" class="mk" text-anchor="{'end' if left else 'start'}">{t}</text>')
    return "".join(P)
def frac(x,a,b,f): w=[v for v in x[a:b] if v is not None]; return sum(1 for v in w if f(v))/max(1,len(w))
def mean(x): w=[v for v in x if v is not None]; return sum(w)/max(1,len(w))
G,R,B,Y="#3DDC97","#FF6B6B","#5AAEFF","#E8B04B"
CARDS=[
 ("Posisi terhadap nol",[
  ("GARIS DI ATAS NOL",G,[(0,100),(109,124)],{"ok":lambda d,M,S,H:frac(M,0,N,lambda v:v>0)>0.95},"EMA 12 di atas EMA 26, jadi garis MACD positif. Ini terjadi saat harga naik cukup lama."),
  ("GARIS DI BAWAH NOL",R,[(0,124),(109,100)],{"ok":lambda d,M,S,H:frac(M,0,N,lambda v:v<0)>0.95},"EMA 12 di bawah EMA 26, jadi garis MACD negatif. Ini terjadi saat harga turun cukup lama."),
  ("MELINTASI NOL",B,[(0,112),(45,100),(109,116)],{"zero":True,"ok":lambda d,M,S,H:frac(M,0,_i(40),lambda v:v<0)>0.9 and frac(M,_i(65),N,lambda v:v>0)>0.95},"Garis MACD pindah dari negatif ke positif. Artinya EMA 12 baru saja melewati EMA 26."),
 ]),
 ("Persilangan garis dan sinyal",[
  ("MACD MEMOTONG SINYAL KE ATAS",G,[(0,110),(50,100),(109,110)],{"cross":True,"up":True},"Lingkaran: SEMUA titik garis MACD (biru) melewati garis sinyal (kuning) dari bawah. Di tiap titik itu histogram berganti dari merah ke hijau."),
  ("MACD MEMOTONG SINYAL KE BAWAH",R,[(0,100),(50,110),(109,101)],{"cross":True,"up":False},"Lingkaran: SEMUA titik garis MACD melewati garis sinyal dari atas. Di tiap titik itu histogram berganti dari hijau ke merah."),
  ("PASAR DATAR",Y,[(0,100),(109,101)],{"cross":True,"up":None},"Saat harga menyamping, garis sering saling memotong. Britannica menyebut MACD kurang baik saat pasar tidak trending dan bisa memberi sinyal palsu."),
 ]),
 ("Histogram",[
  ("HISTOGRAM MEMBESAR",G,[(0,100),(60,103),(109,122)],{"honly":True,"ok":lambda d,M,S,H:min(H[_i(96):])>0 and mean(H[_i(100):])>1.3*max(abs(v) for v in H[_i(15):_i(85)]) and all(H[i]>=H[i-1]*0.9 for i in range(_i(98),N))},"Panel ini hanya batang histogram. Batang makin tinggi: jarak garis MACD dan sinyal makin lebar. Kenaikan harga makin cepat."),
  ("HISTOGRAM MENGECIL",Y,[(0,100),(50,117),(109,125)],{"honly":True,"ok":lambda d,M,S,H:_i(40)<=max(range(_i(15),N),key=lambda t:H[t])<=_i(70) and min(H[_i(15):N])>-0.15*max(H[_i(15):N]) and max(H[_i(30):_i(80)])>=0.95*max(abs(v) for v in H[_i(15):N]) and min(H[_i(55):N])>-0.3*max(H[_i(30):_i(80)]) and max(H[_i(92):])<0.45*max(H[_i(30):_i(80)]) and d["c"][-1]>d["c"][_i(70)] and d["c"][-1]>=0.97*max(d["c"][_i(70):])},"Panel ini hanya batang histogram. Harga masih naik, tetapi batang makin pendek karena kenaikannya melambat. Ini menggambarkan momentum, bukan arah berikutnya."),
 ]),
 ("Divergensi dan keterbatasan",[
  ("BEARISH DIVERGENCE",R,[(0,100),(30,114),(48,107),(85,116),(109,109)],{"dv":(30,85,"h")},"Garis putih: harga membuat puncak lebih tinggi, garis MACD membuat puncak lebih rendah. Belum diverifikasi ke sumber."),
  ("BULLISH DIVERGENCE",G,[(0,116),(30,102),(48,109),(85,100),(109,107)],{"dv":(30,85,"l")},"Garis putih: harga membuat dasar lebih rendah, garis MACD membuat dasar lebih tinggi. Belum diverifikasi ke sumber."),
  ("TERTINGGAL (LAG)",B,[(0,100),(60,118),(109,104)],{"lag":True},"Garis putus putih kiri: puncak harga. Kanan: garis MACD baru turun ke bawah nol, beberapa hari setelah puncak. Britannica menyebut MACD bisa tertinggal karena berbasis rata-rata data masa lalu."),
 ]),
]
W,HP,HM=428,160,100
# PENGECUALIAN (dilaporkan ke Ikhsan 27 Nov): tidak ketemu contoh yang lulus syarat dan muat di skala tetap
# (2,4 juta seed dicoba dengan jalur dipersempit ke 100-112-118). Memakai skala sendiri yang lebih lebar; candle lebih kecil.
PENGECUALIAN={"HISTOGRAM MENGECIL"}
import ekspor as E
EXP=[]
secs=[]; seed=301; log=[]
for nama,items in CARDS:
    cs=[]
    for j,col,pts,opt,teks in items:
        dv=opt.get("dv")
        for tries in range(80000):
            d,full=build(pts,seed); seed+=1
            if j not in PENGECUALIAN and not skala.muat(d["h"]+d["l"],HP): continue   # 27 Nov: tolak contoh yang tidak muat di skala tetap
            M,S,H=[x[WARM:] for x in macd(full)]
            okf=opt.get("ok")
            if okf:
                if okf(d,M,S,H): break
                continue
            if opt.get("cross"):
                up=opt["up"]; nc=len(crossings(M,S,True,_i(10),_i(105))+crossings(M,S,False,_i(10),_i(105))) if up is None else len(crossings(M,S,up,1,N))
                if (up is None and nc>=6 and max(d["h"])/min(d["l"])<1.12) or (up is not None and nc>=2): break
                continue
            if opt.get("lag"):
                pk=max(range(_i(40),_i(80)),key=lambda t:d["h"][t]); cr=[i for i in range(pk+1,N) if M[i-1]>=0>M[i]]
                if cr and all(d["h"][pk]>=d["h"][t] for t in range(pk-7,min(N,pk+8))): break
                continue
            if not dv: break
            i0,i1,k=dv; i0,i1=_i(i0),_i(i1); a=d["h"] if k=="h" else d["l"]
            pick=(lambda r:max(r,key=lambda t:a[t])) if k=="h" else (lambda r:min(r,key=lambda t:a[t]))
            a0=pick(range(i0-3,i0+4)); a1=pick(range(i1-3,i1+4))
            kx=lambda i:(max if k=="h" else min)(range(i-3,i+4),key=lambda t:M[t])
            m0,m1=M[kx(a0)],M[kx(a1)]
            pok=(a[a1]>a[a0]*1.015) if k=="h" else (a[a1]<a[a0]*0.985)   # beda puncak/lembah harga minimal 1,5%
            loc=lambda i:all((a[i]>=a[t]) if k=="h" else (a[i]<=a[t]) for t in range(max(0,i-6),min(N,i+7)))
            j0,j1=kx(a0),kx(a1)
            mloc=lambda j:all((M[j]>=M[t]) if k=="h" else (M[j]<=M[t]) for t in range(max(0,j-4),min(N,j+5)))
            def tang(arr,i0,i1,up,tol):
                for t in range(i0+1,i1):
                    L=arr[i0]+(arr[i1]-arr[i0])*(t-i0)/(i1-i0)
                    if (up and arr[t]>L+tol) or (not up and arr[t]<L-tol): return False
                return True
            pok=pok and loc(a0) and loc(a1) and mloc(j0) and mloc(j1) and tang(a,a0,a1,k=="h",a[a0]*0.004) and tang(M,j0,j1,k=="h",abs(m0)*0.08)
            if pok and ((k=="h" and m0>0 and m1<m0*0.6) or (k=="l" and m0<0 and m1>m0*0.6)): break
        dv2=[(a0,a1,k,kx(a0),kx(a1))] if dv else []
        marks=[]; zm=[]
        if opt.get("cross"):
            up=opt["up"]
            if up is None: marks=crossings(M,S,True,_i(10),_i(105))+crossings(M,S,False,_i(10),_i(105))
            else: marks=crossings(M,S,up,1,N)
        if opt.get("zero"):
            for i in range(1,N):
                if M[i-1]<0<=M[i]: zm=[(i,"nol")]
        if opt.get("lag"):
            pk=max(range(_i(40),_i(80)),key=lambda t:d["h"][t]); cr=[i for i in range(pk+1,N) if M[i-1]>=0>M[i]]
            zm=[(pk,"puncak harga")]+([(cr[0],"MACD < 0")] if cr else []); log.append((j,pk,cr[:1]))
        log.append((j,tries,len(marks)))
        print(j,tries,flush=True)
        if tries>=79999: raise SystemExit("gagal "+j)
        SPAN_KARTU[0]=skala.span_kartu(d["h"]+d["l"],HP,j in PENGECUALIAN)
        cs.append(f'<div class="card"><div class="top"><span class="bar" style="background:{col}"></span><span class="jd" style="color:{col}">{j}</span></div><svg width="{W}" height="{HP+10+HM}" viewBox="0 0 {W} {HP+10+HM}" style="display:block;margin-top:5px" aria-hidden="true">{cardm(d,M,S,H,W,HP,HM,dv2,marks,zm,opt.get("honly",False))}</svg><div class="teks">{teks}</div></div>')
        fr=[E.r4(x) for x in full]; Mr,Sr,Hr=[x[WARM:] for x in macd(fr)]
        dvj=None
        if dv2:
            a0,a1,kk,j0,j1=dv2[0]; dvj=dict(jenis="puncak" if kk=="h" else "lembah",hargaI0=a0,hargaI1=a1,indI0=j0,indI1=j1,labelHarga=None,labelIndikator=None)
        mk=[]
        if opt.get("cross"):
            up=opt["up"]; mk=crossings(Mr,Sr,True,_i(10),_i(105))+crossings(Mr,Sr,False,_i(10),_i(105)) if up is None else crossings(Mr,Sr,up,1,N)
        EXP.append(dict(id=E.slug(j),kelompok=nama,judul=j,peran=E.PERAN[col],teks=teks,panel="histogram" if opt.get("honly") else "macd",
            arahLingkaran=(("semua" if opt["up"] is None else ("atas" if opt["up"] else "bawah")) if opt.get("cross") else None),
            tutupPemanasan=fr[:WARM],bar=E.bar(d),skalaLog=round(SPAN_KARTU[0],6),tengahLog=round(skala.tengah(d["h"]+d["l"]),6),lingkaran=sorted(mk),garisVertikal=[{"i":i,"label":t} for i,t in zm],divergensi=dvj,
            acuan=dict(garis=[E.r4(x) for x in Mr],sinyal=[E.r4(x) for x in Sr],histogram=[E.r4(x) for x in Hr])))
    secs.append(f'<div class="sec">{nama} · {len(items)}</div><div class="grid">{"".join(cs)}</div>')
print(log)
CSS=open('gen6.py',encoding='utf-8').read().split('CSS = """')[1].split('"""')[0]
html=f"""<!doctype html>
<html lang="id">
<head>
<meta charset="utf-8">
<title>Bentuk MACD · edukasi</title>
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
.grid{{grid-template-columns:repeat(3,1fr)!important;gap:10px!important}}
.card{{padding:10px 12px!important}}
.jd{{font-size:12px!important}}
.teks{{font-size:11.5px!important;line-height:1.45!important}}
</style>
</helmet>
<div class="root">
<div class="lbl">Tab Teknikal · bentuk indikator</div>
<div style="font-size:20px;font-weight:600;margin-top:3px">Bentuk MACD 12·26·9 untuk dipelajari</div>
<div style="font-size:11.5px;color:#c5d3e3;margin-top:4px">Atas: harga. Bawah: garis MACD (biru penuh) = EMA 12 − EMA 26, garis sinyal (kuning putus-putus) = EMA 9 dari garis MACD, batang = garis MACD − sinyal. Semua grafik <b>DATA CONTOH</b> dengan harga gerak acak harian seperti di kartu Stoch RSI; MACD dihitung dengan rumus yang sama seperti app. Bentuk ini deskripsi, bukan sinyal beli atau jual.</div>
{''.join(secs)}
<div class="bukti"><div class="lbl" style="margin-bottom:6px">Sumber</div>
<b>Britannica Money, MACD</b> (dibaca 26 Nov 2026): garis MACD = EMA 12 − EMA 26; garis sinyal = EMA 9 dari garis MACD; batang histogram menunjukkan seberapa jauh garis MACD di atas atau di bawah sinyal; dikembangkan Gerald Appel akhir 1970-an; bisa tertinggal karena berbasis data masa lalu; kurang baik saat pasar tidak trending dan bisa memberi sinyal palsu.<br>
Belum diverifikasi ke sumber: divergensi MACD dan arti histogram membesar atau mengecil. Nilai awal EMA di sini memakai rata-rata sederhana seperti kode app.</div>
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":1440,"height":1830}}}}'>
class Component extends DCLogic {{
renderVals() {{
return {{}};
}}
}}
</script>
</body>
</html>
"""
open("Macd.dc.html","w",encoding="utf-8").write(html)
print("json",E.tulis("contoh_macd.json","macd","Bentuk MACD 12·26·9 untuk dipelajari",EXP))
