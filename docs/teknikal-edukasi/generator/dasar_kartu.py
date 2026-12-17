"""Bantuan bersama artboard Teknikal 7h sampai 7k. DATA CONTOH. Skala harga tetap (log) per artboard supaya candle sama besar."""
import random, math, json
G,R,B,Y,P="#3DDC97","#FF6B6B","#5AAEFF","#E8B04B","#B48CFF"
MU,TX="#8aa0b8","#E6EDF5"
src=open('gen6.py',encoding='utf-8').read()
CSS0=src.split('CSS = """')[1].split('"""')[0]
def interp(points,n):
    out=[]
    for i in range(n):
        for (i0,p0),(i1,p1) in zip(points,points[1:]):
            if i0<=i<=i1: out.append(p0+(p1-p0)*(i-i0)/(i1-i0)); break
    return out
def build(pts,seed,n,sig=0.0126,kap=0.3,volprof=None,rentang=None):
    if rentang:   # rentang log jalur disamakan (seperti RENTANG di gen7.py) supaya grafik mengisi panel
        lg=[math.log(p) for _,p in pts]; m=sum(lg)/len(lg); a=max(lg)-min(lg)
        if a>0: pts=[(i,math.exp(m+(math.log(p)-m)*rentang/a)) for i,p in pts]
    rnd=random.Random(seed); base=[math.log(v) for v in interp(pts,n)]
    lp=base[0]; c=[]; rets=[]; vol=1.0
    sigs=interp(sig,n) if isinstance(sig,list) else [sig]*n
    for i in range(n):
        vol=0.8*vol+0.2*(0.6+0.8*rnd.random()); dr=(base[i]-base[i-1]) if i else 0
        r=dr+kap*(base[i]-dr-lp)+sigs[i]*vol*rnd.gauss(0,1); lp+=r; c.append(math.exp(lp)); rets.append(r)
    o=[c[0]]+[c[i-1]*math.exp(rnd.gauss(0,sigs[i]*0.3)) for i in range(1,n)]
    h=[max(a,b)*math.exp(abs(rnd.gauss(0,sigs[i]*0.7))) for i,(a,b) in enumerate(zip(o,c))]
    l=[min(a,b)*math.exp(-abs(rnd.gauss(0,sigs[i]*0.7))) for i,(a,b) in enumerate(zip(o,c))]
    prof=interp(volprof,n) if volprof else [1.0]*n
    v=[math.exp(rnd.gauss(0,0.25))*prof[i]*(1+25*abs(rets[i])) for i in range(n)]
    return dict(o=o,h=h,l=l,c=c,v=v)
def potong(dd,a): return {k:v[a:] for k,v in dd.items()}
# ---- indikator (salinan aturan lib/core/indikator/indikator.dart) ----
def sma(x,n):
    out=[None]*len(x)
    for i in range(n-1,len(x)): out[i]=sum(x[i-n+1:i+1])/n
    return out
def bollinger(x,n=20,k=2):
    m=sma(x,n); up=[None]*len(x); lo=[None]*len(x)
    for i in range(n-1,len(x)):
        w=x[i-n+1:i+1]; sd=math.sqrt(sum((v-m[i])**2 for v in w)/n)   # simpangan baku POPULASI
        up[i]=m[i]+k*sd; lo[i]=m[i]-k*sd
    return m,up,lo
def atr(h,l,c,n=14):
    tr=[None]+[max(h[i]-l[i],abs(h[i]-c[i-1]),abs(l[i]-c[i-1])) for i in range(1,len(c))]
    out=[None]*len(c)
    if len(c)<=n: return out
    a=sum(tr[1:n+1])/n; out[n]=a
    for i in range(n+1,len(c)): a=(a*(n-1)+tr[i])/n; out[i]=a
    return out
def vol_rasio(v,n=20):
    m=sma(v,n); return [None if m[i] is None or m[i]==0 else v[i]/m[i] for i in range(len(v))]
def tren(c,m20,m50):
    if None in (m20,m50): return None
    if c>m20 and m20>m50: return "NAIK"
    if c<m20 and m20<m50: return "TURUN"
    return "CAMPURAN"
def silang(a,b,arah):
    out=[]
    for i in range(1,len(a)):
        if None in (a[i-1],b[i-1],a[i],b[i]): continue
        if arah in("atas","semua") and a[i-1]<=b[i-1] and a[i]>b[i]: out.append(i)
        if arah in("bawah","semua") and a[i-1]>=b[i-1] and a[i]<b[i]: out.append(i)
    return out
def angka(x,d=1):
    s=f"{abs(x):.{d}f}".replace(".",","); return ("−" if x<0 else "+")+s
# ---- gambar kartu ----
CSS=CSS0+""".grid{grid-template-columns:repeat(2,1fr)!important;gap:12px!important}
.card{padding:10px 12px!important}.jd{font-size:12px!important}
.teks{font-size:11.5px!important;line-height:1.45!important}.vol{font-size:11px!important}
.ax{font-size:11px!important}.mk{font-size:11px!important}
.lb{paint-order:stroke;stroke:#111a26;stroke-width:4px;stroke-linejoin:round}
.lg{font-size:10.5px;color:#9fb3c8;margin-top:3px;display:flex;gap:12px;flex-wrap:wrap}
.lg i{display:inline-block;width:14px;height:0;border-top:2px solid;vertical-align:middle;margin-right:4px}
"""
def kartu(dd,*,W=664,HP=250,HV=44,SPAN=0.29,overlay=(),pita=None,level=(),miring=(),label=(),kotak=(),volgaris=None,panel=None,lingkar=(),vgaris=(),nama=None,pemanasan=None,judulGrafik=None):
    """overlay: [(deret,warna,putus,lebar)]; pita: (atas,bawah); level: [(harga,teks,sisi?)]; kotak: [(i0,i1,teks)];
    volgaris: (deret, warna) di panel volume; panel: dict(tinggi,deret=[(d,warna,putus)],min,max,acuan=[(nilai,teks)],judul,batang=None); lingkar: [(i,harga)] di panel harga; vgaris: [(i,teks)]"""
    n=len(dd["c"]); slot=(W-8)/n; bw=max(1.6,slot*.62); xs=[4+(i+.5)*slot for i in range(n)]
    semua=dd["h"]+dd["l"]+[x[0] for x in level]+[v for d,*_ in overlay for v in d if v is not None]
    if pita: semua+=[v for v in pita[0]+pita[1] if v is not None]
    a0,a1=math.log(min(semua)),math.log(max(semua)); mid=(a0+a1)/2+0.012
    y=lambda p:HP/2-(math.log(p)-mid)/SPAN*HP
    PH=panel["tinggi"] if panel else 0; tot=HP+HV+(PH+8 if panel else 0)
    S=[]; ann={}
    for k_,(i,t) in enumerate(sorted(vgaris)):
        S.append(f'<line x1="{xs[i]:.1f}" x2="{xs[i]:.1f}" y1="14" y2="{tot}" stroke="{TX}" stroke-opacity=".5" stroke-dasharray="2 3"/>')
        kanan=(k_==0 and len(vgaris)>1) or xs[i]>W-90
        S.append(f'<text x="{xs[i]+(-4 if kanan else 4):.1f}" y="11" text-anchor="{"end" if kanan else "start"}" class="mk lb">{t}</text>')
    for k_,(i0,i1,t) in enumerate(kotak):
        hh=max(dd["h"][i0:i1+1]); ll=min(dd["l"][i0:i1+1])
        S.append(f'<rect x="{xs[i0]-slot*0.55:.1f}" y="{y(hh)-6:.1f}" width="{xs[i1]-xs[i0]+slot*1.1:.1f}" height="{y(ll)-y(hh)+12:.1f}" fill="{B}" fill-opacity=".10" stroke="{B}" stroke-opacity=".7" stroke-dasharray="3 2" rx="3"/>')
        xr=xs[i1]+slot*0.55; ytk=13+12*k_   # label pola di baris paling atas, tidak menimpa candle
        S.append(f'<text x="{xr:.1f}" y="{ytk:.1f}" text-anchor="end" class="mk lb">{t}</text>')
    if pita:
        pts=[(xs[i],y(pita[0][i])) for i in range(n) if pita[0][i] is not None]+[(xs[i],y(pita[1][i])) for i in reversed(range(n)) if pita[1][i] is not None]
        S.append('<polygon points="'+" ".join(f"{a:.1f},{b:.1f}" for a,b in pts)+f'" fill="{B}" fill-opacity=".08"/>')
    for pv,t,*_ in level: S.append(f'<line x1="0" x2="{W}" y1="{y(pv):.1f}" y2="{y(pv):.1f}" stroke="{Y}" stroke-width="1.3" stroke-dasharray="5 3"/>')
    for a,va,b,vb in miring: S.append(f'<line x1="{xs[a]:.1f}" x2="{xs[b]:.1f}" y1="{y(va):.1f}" y2="{y(vb):.1f}" stroke="{Y}" stroke-width="1.5" stroke-dasharray="5 3"/>')
    for i in range(n):
        col=G if dd["c"][i]>=dd["o"][i] else R; x=xs[i]
        S.append(f'<line x1="{x:.1f}" x2="{x:.1f}" y1="{y(dd["h"][i]):.1f}" y2="{y(dd["l"][i]):.1f}" stroke="{col}"/>')
        yt,yb=y(max(dd["o"][i],dd["c"][i])),y(min(dd["o"][i],dd["c"][i]))
        S.append(f'<rect x="{x-bw/2:.1f}" y="{yt:.1f}" width="{bw:.1f}" height="{max(1,yb-yt):.1f}" fill="{col}"/>')
    def garis(d,yf,warna,putus,lebar):
        seg=[];cur=[]
        for i,v in enumerate(d):
            if v is None:
                if cur: seg.append(cur); cur=[]
            else: cur.append(f"{xs[i]:.1f},{yf(v):.1f}")
        if cur: seg.append(cur)
        da=f' stroke-dasharray="{putus}"' if putus else ''
        return "".join(f'<polyline points="{" ".join(s)}" fill="none" stroke="{warna}" stroke-width="{lebar}"{da}/>' for s in seg if len(s)>1)
    if pita:
        S.append(garis(pita[0],y,B,"",1.2)); S.append(garis(pita[1],y,B,"",1.2))
    for d,warna,putus,lebar in overlay: S.append(garis(d,y,warna,putus,lebar))
    for i,hv in lingkar: S.append(f'<circle cx="{xs[i]:.1f}" cy="{y(hv):.1f}" r="6" fill="none" stroke="{TX}" stroke-width="1.5"/>')
    vm=max(dd["v"]); vt=HP+6
    if volgaris: vm=max(vm,max(v for v in volgaris[0] if v is not None))
    for i in range(n):
        hh=dd["v"][i]/vm*(HV-6); col=G if dd["c"][i]>=dd["o"][i] else R
        S.append(f'<rect x="{xs[i]-bw/2:.1f}" y="{vt+HV-6-hh:.1f}" width="{bw:.1f}" height="{hh:.1f}" fill="{col}" opacity=".45"/>')
    if volgaris: S.append(garis(volgaris[0],lambda v:vt+HV-6-v/vm*(HV-6),volgaris[1],"3 2",1.3))
    k=max(8,n//5)
    sudah=[]
    for pv,t,*paksa in level:
        yl=y(pv)-3
        def ruang(rr): return min((0 if y(dd["h"][i])-8<=yl<=y(dd["l"][i])+2 else min(abs(y(dd["h"][i])-yl),abs(y(dd["l"][i])-yl))) for i in rr)
        sisi=paksa[0] if paksa else ("kanan" if ruang(range(n-k,n))>ruang(range(0,k)) else "kiri")
        if not paksa and any(s_==sisi and abs(y_-yl)<12 for s_,y_ in sudah): sisi="kiri" if sisi=="kanan" else "kanan"   # label level berdekatan: pindah sisi
        sudah.append((sisi,yl))
        anc=' text-anchor="end"' if sisi=="kanan" else ""
        S.append(f'<text x="{W-3 if sisi=="kanan" else 3}" y="{yl:.1f}"{anc} class="ax lb">{t}</text>')
    for i,t,pos in label:
        lb=len(t)*6.8/2+4   # setengah lebar teks kira-kira (font mono 11 px)
        if xs[i]>W-lb: xt,anc,xa,xb=W-2,"end",W-2-2*lb,W
        elif xs[i]<lb: xt,anc,xa,xb=2,"start",0,2+2*lb
        else: xt,anc,xa,xb=xs[i],"middle",xs[i]-lb,xs[i]+lb
        r=[q for q in range(n) if xa-slot<=xs[q]<=xb+slot] or [i]   # semua candle di bawah atau di atas teks
        yy=min(y(dd["h"][q]) for q in r)-6 if pos=="a" else max(y(dd["l"][q]) for q in r)+14
        S.append(f'<text x="{xt:.1f}" y="{yy:.1f}" text-anchor="{anc}" class="mk lb">{t}</text>')
    if panel:
        top=HP+HV+8; ph=PH; mn,mx=panel["min"],panel["max"]
        yp=lambda v:top+(mx-v)/(mx-mn)*ph
        S.append(f'<rect x="0" y="{top}" width="{W}" height="{ph}" fill="#0f1722"/>')
        for v,t in panel.get("acuan",[]):
            S.append(f'<line x1="0" x2="{W}" y1="{yp(v):.1f}" y2="{yp(v):.1f}" stroke="{MU}" stroke-dasharray="3 3"/>')
            S.append(f'<text x="{W-3}" y="{yp(v)-2:.1f}" text-anchor="end" class="ax" style="fill:{MU}">{t}</text>')
        if panel.get("batang"):
            d,ambang=panel["batang"]
            for i,v in enumerate(d):
                if v is None: continue
                col=Y if v>=ambang else "#5b6f86"; y0=yp(0); y1=yp(min(v,mx))
                S.append(f'<rect x="{xs[i]-bw/2:.1f}" y="{y1:.1f}" width="{bw:.1f}" height="{max(1,y0-y1):.1f}" fill="{col}" opacity=".85"/>')
        for d,warna,putus in panel.get("deret",[]): S.append(garis(d,yp,warna,putus,1.5))
        for i,v in panel.get("lingkar",[]): S.append(f'<circle cx="{xs[i]:.1f}" cy="{yp(v):.1f}" r="5" fill="none" stroke="{TX}" stroke-width="1.4"/>')
        S.append(f'<text x="4" y="{top+12}" class="ax" style="fill:{MU}">{panel["judul"]}</text>')
    _rekam(dd,locals())
    return f'<svg width="{W}" height="{tot}" viewBox="0 0 {W} {tot}" style="display:block;margin-top:6px" aria-hidden="true">{"".join(S)}</svg>'
def html_kartu(judul,warna,svg,teks,vol=None,legenda=None):
    _kartu(judul,warna,teks,vol,legenda)
    def _item(t,w,p):
        gaya="border-top-style:dashed;" if p else ""
        return f'<span><i style="border-color:{w};{gaya}"></i>{t}</span>'
    lg='<div class="lg">'+"".join(_item(t,w,p) for t,w,p in legenda)+'</div>' if legenda else ""
    vv=f'<div class="vol"><b>Volume.</b> {vol}</div>' if vol else ""
    return f'''<div class="card"><div class="top"><span class="bar" style="background:{warna}"></span><span class="jd" style="color:{warna}">{judul}</span></div>
{svg}{lg}<div class="teks">{teks}</div>{vv}</div>'''
def halaman(label,judul,pengantar,seksi,bukti,kaki,tinggi):
    _halaman(label,judul,pengantar,seksi,bukti,kaki)
    sec="".join(f'<div class="sec">{nama} · {len(cs)}</div><div class="grid">{"".join(cs)}</div>' for nama,cs in seksi)
    return f"""<!doctype html>
<html lang="id">
<head>
<meta charset="utf-8">
<title>{judul}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Sans:wght@400;500;600&amp;family=IBM+Plex+Mono:wght@400;500&amp;display=swap" rel="stylesheet">
<style>
body{{margin:0}}
{CSS}
</style>
</helmet>
<div class="root">
<div class="lbl">{label}</div>
<div style="font-size:20px;font-weight:600;margin-top:3px">{judul}</div>
<div style="font-size:11.5px;color:#c5d3e3;margin-top:4px">{pengantar}</div>
{sec}
<div class="bukti"><div class="lbl" style="margin-bottom:6px">Bukti · baca dengan hati-hati</div>{bukti}</div>
<div style="font-size:10px;color:#8aa0b8;margin-top:10px">{kaki}</div>
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":1440,"height":{tinggi}}}}}'>
class Component extends DCLogic {{
renderVals() {{
return {{}};
}}
}}
</script>
</body>
</html>
"""
def cari(f,seed0,maks=300000):
    s=seed0
    for t in range(maks):
        r=f(s); s+=1
        if r: return r,t
    raise SystemExit(f"gagal {f.__name__}")

# ---- salinan aturan sr_fibo.dart ----
def cari_pivot(h,l,j=3,mulai=0):
    out=[]
    for i in range(j,len(h)-j):
        if i<mulai: continue
        pt=all(not(h[i]<=h[i-k] or h[i]<h[i+k]) for k in range(1,j+1))
        pr=all(not(l[i]>=l[i-k] or l[i]>l[i+k]) for k in range(1,j+1))
        if pt: out.append((i,h[i],True))
        if pr: out.append((i,l[i],False))
    return out
def gabung(hs,jarak=0.01):
    kel=[]
    for x in sorted(hs):
        if kel:
            m=sum(kel[-1])/len(kel[-1])
            if abs(x-m)<=jarak*abs(m): kel[-1].append(x); continue
        kel.append([x])
    return [(sum(k)/len(k),len(k)) for k in kel]
def hitung_sr(h,l,acuan,riwayat=150,maks=3,sertakan=False):
    mulai=len(h)-riwayat; pv=cari_pivot(h,l,mulai=mulai); hs=[p[1] for p in pv]
    if sertakan:
        d=max(0,mulai); it=max(range(d,len(h)),key=lambda i:(h[i],-i)); ir=min(range(d,len(h)),key=lambda i:(l[i],i))
        if not any(p[2] and p[1]==h[it] for p in pv): hs.append(h[it])
        if not any((not p[2]) and p[1]==l[ir] for p in pv): hs.append(l[ir])
    lv=gabung(hs)
    s=sorted([x for x in lv if x[0]<acuan],key=lambda x:-x[0])[:maks]
    r=sorted([x for x in lv if x[0]>acuan],key=lambda x:x[0])[:maks]
    return s,r

# ---- ekspor JSON versi 2 untuk aset app (DATA CONTOH) ----
# Semua yang digambar direkam sebagai angka. Deret indikator diberi nama (kwarg nama) supaya app menghitung
# ulang dengan fungsi di lib/core/indikator dan membandingkannya dengan `acuan` (tes paritas).
import json as _json, re as _re
TOKEN={G:"up",R:"down",B:"accent",Y:"warn",P:"ml",TX:"text",MU:"mute","#5b6f86":"mute"}
PERAN={G:"naik",R:"turun",B:"netral",Y:"perhatian"}
_GRAFIK=[]; _KARTU=[]; _HAL={}
def _r(x,d=4): return None if x is None else round(x,d)
def _deret(d): return [_r(v) for v in d]
def _bar(dd): return [[_r(dd["o"][i]),_r(dd["h"][i]),_r(dd["l"][i]),_r(dd["c"][i]),round(dd["v"][i],3)] for i in range(len(dd["c"]))]
def _rekam(dd,L):
    nm=L["nama"] or {}; n=len(dd["c"])
    g={"judul":L["judulGrafik"],"tinggiHarga":L["HP"],"tinggiVolume":L["HV"],"skalaLog":L["SPAN"],"tengahLog":round(L["mid"],6),
       "barPemanasan":_bar(L["pemanasan"]) if L["pemanasan"] else [],"bar":_bar(dd)}
    on=nm.get("overlay",[])
    g["garis"]=[{"indikator":on[k] if k<len(on) else None,"warna":TOKEN[w],"putus":p or None,"tebal":lb,"acuan":_deret(d)} for k,(d,w,p,lb) in enumerate(L["overlay"])]
    if L["pita"]: g["pita"]={"indikator":nm.get("pita"),"atas":_deret(L["pita"][0]),"bawah":_deret(L["pita"][1])}
    if L["volgaris"]: g["garisVolume"]={"indikator":nm.get("volgaris"),"warna":TOKEN[L["volgaris"][1]],"acuan":_deret(L["volgaris"][0])}
    g["garisLevel"]=[{"harga":_r(pv),"label":t,"sisiLabel":si} for (pv,t,*_),(si,_y) in zip(L["level"],L["sudah"])]
    g["garisMiring"]=[{"i0":a,"h0":_r(va),"i1":b,"h1":_r(vb)} for a,va,b,vb in L["miring"]]
    g["label"]=[{"i":i,"teks":t,"posisi":"atas" if pos=="a" else "bawah"} for i,t,pos in L["label"]]
    g["kotak"]=[{"i0":a,"i1":b,"teks":t} for a,b,t in L["kotak"]]
    g["lingkaran"]=[{"i":i,"harga":_r(v)} for i,v in L["lingkar"]]
    g["garisVertikal"]=[{"i":i,"label":t} for i,t in sorted(L["vgaris"])]
    pn=L["panel"]
    if pn:
        dn=nm.get("panel",[])
        g["panelBawah"]={"judul":pn["judul"],"tinggi":pn["tinggi"],"min":_r(pn["min"]),"maks":_r(pn["max"]),
            "acuanGaris":[{"nilai":v,"teks":t} for v,t in pn.get("acuan",[])],
            "deret":[{"indikator":dn[k] if k<len(dn) else None,"warna":TOKEN[w],"putus":p or None,"acuan":_deret(d)} for k,(d,w,p) in enumerate(pn.get("deret",[]))],
            "batang":({"indikator":nm.get("batang"),"ambang":pn["batang"][1],"acuan":_deret(pn["batang"][0])} if pn.get("batang") else None),
            "lingkaran":[{"i":i,"nilai":_r(v)} for i,v in pn.get("lingkar",[])]}
    _GRAFIK.append(g)
def _polos(t): return _re.sub(r"<[^>]+>","",t).replace("&gt;",">").replace("&lt;","<").replace("&amp;","&")
def _kartu(judul,warna,teks,vol,legenda):
    global _GRAFIK
    k={"judul":judul,"peran":PERAN.get(warna,"netral"),"teks":_polos(teks),"teksVolume":_polos(vol) if vol else None,
       "legenda":[{"teks":t,"warna":TOKEN[w],"putus":bool(p)} for t,w,p in (legenda or [])],"grafik":_GRAFIK}
    _GRAFIK=[]; _KARTU.append(k)
def _halaman(label,judul,pengantar,seksi,bukti,kaki):
    _HAL.update(label=label,judul=judul,pengantar=_polos(pengantar),bukti=bukti,kaki=kaki,seksi=[(nm,len(cs)) for nm,cs in seksi])
def slug(j): return _re.sub(r'[^a-z0-9]+','-',j.lower()).strip('-')
def tulis_json(path,sub_tab):
    """Tulis JSON versi 2. Urutan kartu = urutan html_kartu dipanggil; kelompok dari seksi halaman."""
    kel=[nm for nm,jml in _HAL["seksi"] for _ in range(jml)]
    # html_kartu dipanggil per seksi berurutan kecuali generator mengumpulkan seksi lewat dict; urutan seksi = urutan pertama muncul
    assert len(kel)==len(_KARTU),(len(kel),len(_KARTU))
    kartu=[dict(id=slug(k["judul"]),kelompok=kel_,**k) for k,kel_ in zip(_URUT(),kel)]
    ids=[k["id"] for k in kartu]; assert len(set(ids))==len(ids),"id ganda"
    sumber=[{"judul":None,"isi":_polos(b)} for b in _HAL["bukti"].split("<br>") if b.strip()]
    out={"versi":2,"subTab":sub_tab,"judul":_HAL["judul"],"label":_HAL["label"],
         "catatan":"DATA CONTOH acak-tetap dari script generator. Bukan harga pasar, bukan sinyal. Harga tanpa satuan, jangan diberi label sumbu atau dibulatkan ke tick IDX.",
         "pengantar":_HAL["pengantar"],"judulPanelSumber":"Bukti · baca dengan hati-hati","sumber":sumber,"catatanKaki":_HAL["kaki"],"kartu":kartu}
    _json.dump(out,open(path,"w",encoding="utf-8"),ensure_ascii=False,separators=(",",":"))
    return len(kartu)
URUT_KUSTOM=None
def _URUT(): return URUT_KUSTOM(_KARTU) if URUT_KUSTOM else _KARTU
