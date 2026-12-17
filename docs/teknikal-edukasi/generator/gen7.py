"""Pola chart v3: 21 bentuk, 3 kartu per baris, harga gerak acak harian yang ditarik ke bentuk pola. DATA CONTOH."""
import random, math, re
N=60      # 27 Nov: dari 100 ke 60 bar supaya candle lebih besar (permintaan Ikhsan)
N_LAMA=100; RENTANG=0.15; AMP=1.0   # indeks pola ditulis pada skala 100 bar; rentang harga tiap pola disamakan sekitar 15% supaya candle sama besar
src=open('gen6.py',encoding='utf-8').read()
def interp(points,n):
    out=[]
    for i in range(n):
        for (i0,p0),(i1,p1) in zip(points,points[1:]):
            if i0<=i<=i1: out.append(p0+(p1-p0)*(i-i0)/(i1-i0)); break
    return out
def S(j,w,pts,teks,marks=(),hl=(),sl=(),spikes=(),gaps=()):
    return dict(j=j,w=w,pts=pts,teks=teks,marks=[(m[0],m[1],m[2] if len(m)>2 else "a") for m in marks],hl=list(hl),sl=list(sl),spikes=spikes,gaps=gaps)
ns={'S':S}
exec(src.split('G, R, B, Y =')[0].split('def S(')[0].split('def svg')[0][:0]+'G, R, B, Y ='+src.split('G, R, B, Y =')[1].split('seed = 1')[0],ns)
GRUP,EXTRA=ns['GRUP'],ns['EXTRA']
CSS0=src.split('CSS = """')[1].split('"""')[0]
BUKTI=src.split('<div class="bukti">')[1].split('</x-dc>')[0]
# ---- revisi isi ----
GRUP[0]=(GRUP[0][0],[s for s in GRUP[0][1] if s["j"]!="BASE / KONSOLIDASI"])
def find(j):
    for _,it in GRUP:
        for s in it:
            if s["j"]==j: return s
u=find("UPTREND"); u["marks"]=[(20,"HH","a"),(50,"HH","a"),(80,"HH","a"),(30,"HL","b"),(60,"HL","b")]
d=find("DOWNTREND"); d["marks"]=[(30,"LH","a"),(60,"LH","a"),(20,"LL","b"),(50,"LL","b"),(80,"LL","b")]
p=find("PULLBACK"); p["marks"]=[(65,"uji","b")]
c=find("CUP AND HANDLE")
c["pts"]=[(0,104),(14,121),(32,104),(46,101),(60,105),(74,120),(81,114),(88,116),(93,121),(99,126)]
c["marks"]=[(46,"cangkir","b"),(81,"pegangan","b"),(7,"tren naik","b")]; c["hl"]=[(121,"bibir")]
c["teks"]="Setelah tren naik, harga membentuk lembah membulat (cangkir), lalu turun sedikit (pegangan) sebelum kembali ke bibir cangkir."
EXTRA["CUP AND HANDLE"]["vp"]=[(0,1.2),(14,1.2),(46,0.5),(74,1.2),(81,0.7),(93,1.5),(99,1.3)]
find("ROUNDING BOTTOM")["marks"]=[(50,"dasar","b")]
# 27 Nov: puncak/lembah tengah wedge diletakkan tepat di dalam garis, supaya garis tidak menembus candle
rw=find("RISING WEDGE"); rw["pts"]=[(0,100),(12,110),(22,106),(34,113.8),(44,112),(56,117.9),(64,117),(72,121),(80,115),(99,105)]
fw=find("FALLING WEDGE"); fw["pts"]=[(0,122),(12,112),(22,116),(34,108.3),(44,110),(56,104.3),(64,105.6),(72,101),(80,108),(99,118)]
fw["sl"]=[(22,116,64,105.6),(12,112,72,101)]
# 27 Nov (skala tetap): tiang Flag dipendekkan supaya ayunan bendera tidak tenggelam di gerak harian yang sama
fl=find("FLAG"); fl["pts"]=[(0,112),(20,125),(28,121),(34,124),(42,119),(48,122),(56,117),(62,120),(75,128),(99,131)]
# ---- skala ulang: indeks 0..99 -> 0..N-1, harga ditarik ke tengah pola (AMP) ----
def _i(i): return round(i*(N-1)/(N_LAMA-1))
for _,it in GRUP:
    for s in it:
        ps=[p for _,p in s["pts"]]; s["amp"]=min(1.0,math.log(1+RENTANG)/math.log(max(ps)/min(ps)))
        m=sum(ps)/len(ps); _p=lambda p,m=m,k=s["amp"]: m*math.exp(k*math.log(p/m))   # rapatkan di skala log
        peta={}; prev=-1
        for i,_ in s["pts"]:
            k=max(_i(i),prev+1); peta[i]=k; prev=k   # indeks titik pola tetap berurutan
        M=lambda i,peta=peta: peta.get(i,_i(i))
        s["pts"]=[(M(i),_p(p)) for i,p in s["pts"]]
        s["marks"]=[(M(i),t,pos) for i,t,pos in s["marks"]]
        s["hl"]=[(_p(v),t) for v,t in s["hl"]]
        s["sl"]=[(M(a),_p(pa),M(b),_p(pb)) for a,pa,b,pb in s["sl"]]
        s["spikes"]=tuple(sorted({M(i) for i in s["spikes"]})); s["gaps"]=tuple(M(i) for i in s["gaps"])
        ex=EXTRA[s["j"]]
        if "spikes" in ex: ex["spikes"]=tuple(sorted({M(i) for i in ex["spikes"]}))
        if "vp" in ex: ex["vp"]=[(_i(i),v) for i,v in ex["vp"]]
# ---- model harga ----
def build(pts,seed,spikes=(),gaps=(),vp=None,vup=1.0,sig=0.009,kap=0.3):
    rnd=random.Random(seed)
    base=[math.log(v) for v in interp(pts,N)]
    lp=base[0]; c=[]; rets=[]; vol=1.0
    for i in range(N):
        vol=0.8*vol+0.2*(0.6+0.8*rnd.random())
        dr=(base[i]-base[i-1]) if i else 0
        r=dr+kap*(base[i]-dr-lp)+sig*vol*rnd.gauss(0,1)   # tarik ke jalur hari sebelumnya (tanpa bias satu hari)
        if i in gaps: r=dr+0.004
        lp+=r; c.append(math.exp(lp)); rets.append(r)
    o=[c[0]]+[c[i-1]*math.exp(rnd.gauss(0,sig*0.3)) for i in range(1,N)]
    h=[max(a,b)*math.exp(abs(rnd.gauss(0,sig*0.7))) for a,b in zip(o,c)]
    l=[min(a,b)*math.exp(-abs(rnd.gauss(0,sig*0.7))) for a,b in zip(o,c)]
    for g in gaps:   # celah sungguhan: rendah hari gap di atas tinggi hari sebelumnya
        o[g]=max(o[g],h[g-1]*1.012); l[g]=min(o[g],c[g])*0.998; h[g]=max(h[g],o[g],c[g])
        if l[g]<=h[g-1]: l[g]=h[g-1]*1.004
    prof=interp(vp,N) if vp else [1.0]*N
    v=[]
    for i in range(N):
        m=math.exp(rnd.gauss(0,0.25))*prof[i]*(1+25*abs(rets[i]))*(3 if i in spikes else 1)
        if vup>1 and c[i]>=o[i]: m*=vup
        if vup<1 and c[i]<o[i]: m/=vup
        v.append(m)
    return dict(o=o,h=h,l=l,c=c,v=v)
def keyok(pts,d,tol):
    """Tiap titik puncak/lembah di jalur kasar harus muncul di data: ekstrem lokal dekat indeksnya, nilainya dekat."""
    for k in range(1,len(pts)-1):
        (ia,pa),(i,pv),(ib,pb)=pts[k-1],pts[k],pts[k+1]
        if pv>pa and pv>pb: arr,f=d["h"],max
        elif pv<pa and pv<pb: arr,f=d["l"],min
        else: continue
        w=range(max(0,i-3),min(N,i+4)); t=f(w,key=lambda t:arr[t])
        if abs(arr[t]/pv-1)>tol: return False
        ayun=min(abs(pv/pa-1),abs(pv/pb-1))   # ayunan kecil (dekat ujung segitiga/wedge) cukup dicek nilainya
        if ayun>=1.5*tol and abs(t-i)>2: return False
    return True
def ext(arr,i,f): return f(range(max(0,i-2),min(N,i+3)),key=lambda t:arr[t])
def garis(dd,base,i0,p0,i1,p1):
    """Garis tren yang ditempel ke data: ujungnya puncak (garis atas) atau lembah (garis bawah) terdekat."""
    up=base[i0]>=max(base[max(0,i0-3)],base[min(N-1,i0+3)])
    arr,f=(dd["h"],max) if up else (dd["l"],min)
    a,b=ext(arr,i0,f),ext(arr,i1,f); va,vb=arr[a],arr[b]
    if p0==p1: va=vb=f(arr[t] for t in range(min(a,i0),min(b,i1)+1))   # garis datar: level ekstrem di rentang itu
    return a,va,b,vb
def garis_ok(dd,pts,sl,sg=0.006):
    """Garis tidak boleh menembus candle di antara ujungnya, dan arahnya harus sama dengan jalur pola."""
    base=interp(pts,N)
    for i0,p0,i1,p1 in sl:
        a,va,b,vb=garis(dd,base,i0,p0,i1,p1)
        if b-a<4: return False
        if p0!=p1 and (vb-va)*(p1-p0)<=0: return False
        if p0!=p1 and abs(vb/va-1)<0.25*abs(p1/p0-1): return False
        up=base[i0]>=max(base[max(0,i0-3)],base[min(N-1,i0+3)])
        for t in range(a+1,b):
            L=va+(vb-va)*(t-a)/(b-a)
            badanAtas=max(dd["o"][t],dd["c"][t]); badanBawah=min(dd["o"][t],dd["c"][t])
            # badan candle tidak boleh menembus garis; sumbu (wick) boleh lewat sedikit, seperti garis tren di chart sungguhan
            if up and (badanAtas>L*1.002 or dd["h"][t]>L*(1+0.8*sg)): return False
            if not up and (badanBawah<L*0.998 or dd["l"][t]<L*(1-0.8*sg)): return False
    return True
def kotak_ok(dd,pts):
    """Rectangle: candle di dalam kotak tidak boleh menembus resistance atau support (rata-rata puncak/lembah kotak)."""
    atas=[ext(dd["h"],i,max) for (ia,pa),(i,q),(ib,pb) in zip(pts,pts[1:],pts[2:]) if q>pa and q>pb][:3]
    bawah=[ext(dd["l"],i,min) for (ia,pa),(i,q),(ib,pb) in zip(pts,pts[1:],pts[2:]) if q<pa and q<pb]
    if len(atas)<3 or len(bawah)<2: return False
    r=sum(dd["h"][t] for t in atas)/len(atas); su=sum(dd["l"][t] for t in bawah)/len(bawah)
    a,b=min(atas+bawah),max(atas+bawah)
    return all(dd["h"][t]<=r*1.004 and dd["l"][t]>=su*0.996 for t in range(a,b+1))
ANN={}
def anotasi(dd,hlines,slines,pts):
    """Level horizontal dan garis miring yang ditempel ke data (dipakai svg dan cek muat)."""
    base=interp(pts,N)
    # level horizontal disesuaikan ke data: rata-rata puncak/lembah kunci yang dekat dengan level itu
    hl2=[]
    for pv,t in hlines:
        vals=[]
        for k in range(1,len(pts)-1):
            (ia,pa),(i,q),(ib,pb)=pts[k-1],pts[k],pts[k+1]
            if abs(q-pv)>3.2*AMP: continue
            if q>pa and q>pb: vals.append(dd["h"][ext(dd["h"],i,max)])
            elif q<pa and q<pb: vals.append(dd["l"][ext(dd["l"],i,min)])
        if t=="resistance" and LVL.get("br"): vals=[max(dd["h"][:LVL["br"]])]
        hl2.append((sum(vals)/len(vals) if vals else pv,t))
    sl2=[garis(dd,base,i0,p0,i1,p1) for i0,p0,i1,p1 in slines]
    return hl2,sl2
def isi_harga(dd,hl2,sl2):
    """Semua harga yang digambar di panel harga: high, low, level, ujung garis miring."""
    return dd["h"]+dd["l"]+[pv for pv,_ in hl2]+[v for _,va,_,vb in sl2 for v in (va,vb)]
def svg(dd,w,hp,hv,marks,hlines,slines,pts):
    hl2,sl2=anotasi(dd,hlines,slines,pts)
    harga=isi_harga(dd,hl2,sl2)
    y=skala.peta(harga,hp)   # 27 Nov: skala log tetap, sama untuk semua kartu (bukan min-max per kartu)
    slot=(w-8)/N; bw=max(1.6,slot*.62); xs=[4+(i+.5)*slot for i in range(N)]
    P=[]
    hlines=hl2
    ANN["skalaLog"]=round(skala.span(hp),6); ANN["tengahLog"]=round(skala.tengah(harga),6)
    ANN["garisLevel"]=[{"harga":round(pv,4),"label":t} for pv,t in hl2]; ANN["garisMiring"]=[]
    ANN["label"]=[{"i":i,"teks":t,"posisi":"atas" if pos=="a" else "bawah"} for i,t,pos in marks]
    for pv,t in hlines:
        P.append(f'<line x1="0" x2="{w}" y1="{y(pv):.1f}" y2="{y(pv):.1f}" stroke="#E8B04B" stroke-dasharray="4 3"/>')
    for a,va,b,vb in sl2:
        ANN["garisMiring"].append({"i0":a,"h0":round(va,4),"i1":b,"h1":round(vb,4)})
        P.append(f'<line x1="{xs[a]:.1f}" x2="{xs[b]:.1f}" y1="{y(va):.1f}" y2="{y(vb):.1f}" stroke="#E8B04B" stroke-dasharray="4 3"/>')
    for i in range(N):
        col="#3DDC97" if dd["c"][i]>=dd["o"][i] else "#FF6B6B"; x=xs[i]
        P.append(f'<line x1="{x:.1f}" x2="{x:.1f}" y1="{y(dd["h"][i]):.1f}" y2="{y(dd["l"][i]):.1f}" stroke="{col}"/>')
        yt,yb=y(max(dd["o"][i],dd["c"][i])),y(min(dd["o"][i],dd["c"][i]))
        P.append(f'<rect x="{x-bw/2:.1f}" y="{yt:.1f}" width="{bw:.1f}" height="{max(1,yb-yt):.1f}" fill="{col}"/>')
    vm=max(dd["v"]); vt=hp+6
    for i in range(N):
        hh=dd["v"][i]/vm*(hv-6); col="#3DDC97" if dd["c"][i]>=dd["o"][i] else "#FF6B6B"
        P.append(f'<rect x="{xs[i]-bw/2:.1f}" y="{vt+hv-6-hh:.1f}" width="{bw:.1f}" height="{hh:.1f}" fill="{col}" opacity=".45"/>')
    for n,(pv,t) in enumerate(hlines):
        # label level di sisi yang paling lapang (kiri atau kanan), supaya tidak menimpa candle atau label lain
        yl=y(pv)-3; k=max(6,N//6)
        def ruang(rr):
            return min(min(abs(y(dd["h"][i])-yl),abs(y(dd["l"][i])-yl)) if not (y(dd["h"][i])-8<=yl<=y(dd["l"][i])+2) else 0 for i in rr)
        kiri=ruang(range(0,k)) - (20 if any(m[0]<k for m in marks) else 0); kanan=ruang(range(N-k,N))
        ANN["garisLevel"][n]["sisiLabel"]="kanan" if kanan>kiri else "kiri"
        if kanan>kiri: P.append(f'<text x="{w-3}" y="{yl:.1f}" text-anchor="end" class="ax lb">{t}</text>')
        else: P.append(f'<text x="3" y="{yl:.1f}" class="ax lb">{t}</text>')
    for i,t,pos in marks:
        r=range(max(0,i-4),min(N,i+5))
        if pos=="a": yy=min(y(dd["h"][k]) for k in r)-5
        else: yy=max(y(dd["l"][k]) for k in r)+12
        x=min(max(xs[i],14),w-14)
        P.append(f'<text x="{x:.1f}" y="{yy:.1f}" text-anchor="middle" class="mk lb">{t}</text>')
    return "".join(P)
W,HP,HV=428,170,36
LVL={}
SKALA_SIG=1.4   # 27 Nov: gerak harian diperbesar supaya badan candle lebih tinggi (permintaan Ikhsan)
SIG_SAMA=0.009*SKALA_SIG   # 0,0126, sama dengan 7f dan 7g
KAP={"FLAG":1.0}   # tarikan ke jalur per bentuk (bawaan 0,3)
# PENGECUALIAN (dilaporkan ke Ikhsan 27 Nov): Pennant tidak pernah lulus cek titik kunci dengan sig 0,0126 dan
# toleransi lamanya (1,4%), juga setelah panji dilebarkan. Sementara memakai sig lamanya; candle-nya lebih kecil.
SIG_KHUSUS={"PENNANT":0.005*1.4}
MAKS_COBA=250000
SIG={"FLAG":0.006,"PENNANT":0.005,"RECTANGLE":0.006,"RISING WEDGE":0.007,"FALLING WEDGE":0.007,"SYMMETRICAL TRIANGLE":0.007,"ASCENDING TRIANGLE":0.007,"DESCENDING TRIANGLE":0.007}
import ekspor as E, skala
EXP=[]
seed=1000; sec_html=[]; rep=[]; total=0
for nama,items in GRUP:
    cards=[]
    for s in items:
        ex=EXTRA[s["j"]]; LVL.clear(); AMP=s["amp"]
        # 27 Nov: gerak harian SAMA untuk semua kartu (SIG_SAMA). Toleransi cek bentuk tetap memakai sig lama
        # per bentuk (tidak dilonggarkan); bentuk yang perlu tenang ditarik lebih kuat ke jalur (KAP lebih besar).
        sg=SIG_KHUSUS.get(s["j"],SIG_SAMA); tl=SIG.get(s["j"],0.009)*SKALA_SIG; kp=KAP.get(s["j"],0.3)
        if s["j"]=="BREAKOUT": LVL["br"]=_i(73)
        for tries in range(MAKS_COBA):
            dd=build(s["pts"],seed,tuple(s["spikes"])+tuple(ex.get("spikes",())),s["gaps"],ex.get("vp"),ex.get("vup",1.0),sig=sg,kap=kp); seed+=1
            if keyok(s["pts"],dd,max(0.012,2.0*tl)) and garis_ok(dd,s["pts"],s["sl"],tl) and (s["j"]!="RECTANGLE" or kotak_ok(dd,s["pts"])) \
               and skala.muat(isi_harga(dd,*anotasi(dd,s["hl"],s["sl"],s["pts"])),HP): break
        else: raise SystemExit("gagal "+s["j"])
        rep.append((s["j"],tries)); total+=1; print(s["j"],tries,flush=True)
        cards.append(f'''<div class="card"><div class="top"><span class="bar" style="background:{s["w"]}"></span><span class="jd" style="color:{s["w"]}">{s["j"]}</span></div>
<svg width="{W}" height="{HP+HV}" viewBox="0 0 {W} {HP+HV}" style="display:block;margin-top:6px" aria-hidden="true">{svg(dd,W,HP,HV,s["marks"],s["hl"],s["sl"],s["pts"])}</svg>
<div class="teks">{s["teks"]}</div><div class="vol"><b>Volume.</b> {ex["vol"]}</div></div>''')
        EXP.append(dict(id=E.slug(s["j"]),kelompok=nama,judul=s["j"],peran=E.PERAN[s["w"]],teks=s["teks"],teksVolume=ex["vol"],panel="volume",tutupPemanasan=[],bar=E.bar(dd),**ANN))
    sec_html.append(f'<div class="sec">{nama} · {len(items)}</div><div class="grid">{"".join(cards)}</div>')
print(rep)
CSS=CSS0+""".grid{grid-template-columns:repeat(3,1fr)!important;gap:10px!important}
.card{padding:10px 12px!important}
.jd{font-size:12px!important}
.teks{font-size:11.5px!important;line-height:1.45!important}
.vol{font-size:11px!important}
.ax{font-size:9.5px!important}
.mk{font-size:10px!important}
.lb{paint-order:stroke;stroke:#111a26;stroke-width:4px;stroke-linejoin:round}
"""
html=f"""<!doctype html>
<html lang="id">
<head>
<meta charset="utf-8">
<title>Pola chart · edukasi</title>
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
</style>
</helmet>
<div class="root">
<div class="lbl">Tab Teknikal · bentuk chart</div>
<div style="font-size:20px;font-weight:600;margin-top:3px">{total} bentuk chart untuk dipelajari</div>
<div style="font-size:11.5px;color:#c5d3e3;margin-top:4px">Semua grafik <b>DATA CONTOH</b>, bukan harga pasar: harga dibuat sebagai gerak acak harian yang ditarik ke bentuk pola, dan tiap puncak atau lembah kunci dicek muncul di tempatnya. Bentuk ini deskripsi kejadian di masa lalu, bukan prediksi dan bukan sinyal beli atau jual. Garis kuning putus-putus = level atau garis tren yang digambar. Batang di bawah chart = volume.</div>
{''.join(sec_html)}
<div class="bukti">{BUKTI.replace('ditambah Downtrend, Gap,','ditambah Downtrend, Gap,').replace('Daftar bentuk dari slide kelas','Daftar bentuk dari slide kelas (Base/Konsolidasi dihapus 27 Nov karena sama dengan Rectangle)')}
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":1440,"height":3020}}}}'>
class Component extends DCLogic {{
renderVals() {{
return {{}};
}}
}}
</script>
</body>
</html>
"""
open("Pola.dc.html","w",encoding="utf-8").write(html)
print("ok",len(html)); print("json",E.tulis("contoh_chart.json","chart","21 bentuk chart untuk dipelajari",EXP))
