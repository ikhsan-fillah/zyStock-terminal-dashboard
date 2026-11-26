"""Pola chart v3: 21 bentuk, 3 kartu per baris, harga gerak acak harian yang ditarik ke bentuk pola. DATA CONTOH."""
import random, math, re
N=100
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
# ---- model harga ----
def build(pts,seed,spikes=(),gaps=(),vp=None,vup=1.0,sig=0.009,kap=0.3):
    rnd=random.Random(seed)
    base=[math.log(v) for v in interp(pts,N)]
    lp=base[0]; c=[]; rets=[]; vol=1.0
    for i in range(N):
        vol=0.8*vol+0.2*(0.6+0.8*rnd.random())
        dr=(base[i]-base[i-1]) if i else 0
        r=dr+kap*(base[i]-lp-dr*0)+sig*vol*rnd.gauss(0,1)
        if i in gaps: r=dr+0.004
        lp+=r; c.append(math.exp(lp)); rets.append(r)
    o=[c[0]]+[c[i-1]*math.exp(rnd.gauss(0,sig*0.3)) for i in range(1,N)]
    h=[max(a,b)*math.exp(abs(rnd.gauss(0,sig*0.5))) for a,b in zip(o,c)]
    l=[min(a,b)*math.exp(-abs(rnd.gauss(0,sig*0.5))) for a,b in zip(o,c)]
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
        w=range(max(0,i-5),min(N,i+6)); t=f(w,key=lambda t:arr[t])
        if abs(t-i)>3 or abs(arr[t]/pv-1)>tol: return False
    return True
def ext(arr,i,f): return f(range(max(0,i-3),min(N,i+4)),key=lambda t:arr[t])
ANN={}
def svg(dd,w,hp,hv,marks,hlines,slines,pts):
    lo=min(dd["l"]); hi=max(dd["h"]); pad=(hi-lo)*0.10; lo-=pad; hi+=pad*1.4
    slot=(w-8)/N; bw=max(1.6,slot*.62); xs=[4+(i+.5)*slot for i in range(N)]
    y=lambda p:(hi-p)/(hi-lo)*hp
    base=interp(pts,N); P=[]
    # level horizontal disesuaikan ke data: rata-rata puncak/lembah kunci yang dekat dengan level itu
    hl2=[]
    for pv,t in hlines:
        vals=[]
        for k in range(1,len(pts)-1):
            (ia,pa),(i,q),(ib,pb)=pts[k-1],pts[k],pts[k+1]
            if abs(q-pv)>3.2: continue
            if q>pa and q>pb: vals.append(dd["h"][ext(dd["h"],i,max)])
            elif q<pa and q<pb: vals.append(dd["l"][ext(dd["l"],i,min)])
        if t=="resistance" and LVL.get("br"): vals=[max(dd["h"][:LVL["br"]])]
        hl2.append((sum(vals)/len(vals) if vals else pv,t))
    hlines=hl2
    ANN["garisLevel"]=[{"harga":round(pv,4),"label":t} for pv,t in hl2]; ANN["garisMiring"]=[]
    ANN["label"]=[{"i":i,"teks":t,"posisi":"atas" if pos=="a" else "bawah"} for i,t,pos in marks]
    for pv,t in hlines:
        P.append(f'<line x1="0" x2="{w}" y1="{y(pv):.1f}" y2="{y(pv):.1f}" stroke="#E8B04B" stroke-dasharray="4 3"/>')
    for i0,p0,i1,p1 in slines:
        up=base[i0]>=max(base[max(0,i0-3)],base[min(N-1,i0+3)])
        arr,f=(dd["h"],max) if up else (dd["l"],min)
        a,b=ext(arr,i0,f),ext(arr,i1,f); va,vb=arr[a],arr[b]
        if p0==p1: va=vb=f(arr[t] for t in range(a,b+1))   # garis datar: level ekstrem di rentang itu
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
    for pv,t in hlines:
        P.append(f'<text x="3" y="{y(pv)-3:.1f}" class="ax lb">{t}</text>')
    for i,t,pos in marks:
        r=range(max(0,i-4),min(N,i+5))
        if pos=="a": yy=min(y(dd["h"][k]) for k in r)-5
        else: yy=max(y(dd["l"][k]) for k in r)+12
        x=min(max(xs[i],14),w-14)
        P.append(f'<text x="{x:.1f}" y="{yy:.1f}" text-anchor="middle" class="mk lb">{t}</text>')
    return "".join(P)
W,HP,HV=428,150,36
LVL={}
SIG={"FLAG":0.006,"PENNANT":0.005,"RECTANGLE":0.007,"RISING WEDGE":0.007,"FALLING WEDGE":0.007,"SYMMETRICAL TRIANGLE":0.007,"ASCENDING TRIANGLE":0.007,"DESCENDING TRIANGLE":0.007}
import ekspor as E
EXP=[]
seed=1000; sec_html=[]; rep=[]; total=0
for nama,items in GRUP:
    cards=[]
    for s in items:
        ex=EXTRA[s["j"]]; sg=SIG.get(s["j"],0.009); LVL.clear()
        if s["j"]=="BREAKOUT": LVL["br"]=73
        for tries in range(20000):
            dd=build(s["pts"],seed,tuple(s["spikes"])+tuple(ex.get("spikes",())),s["gaps"],ex.get("vp"),ex.get("vup",1.0),sig=sg); seed+=1
            if keyok(s["pts"],dd,0.008 if sg<0.009 else 0.012): break
        else: raise SystemExit("gagal "+s["j"])
        rep.append((s["j"],tries)); total+=1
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
open("Pola.dc.html","w",encoding="utf-8").write(html)
print("ok",len(html)); print("json",E.tulis("contoh_chart.json","chart","21 bentuk chart untuk dipelajari",EXP))
