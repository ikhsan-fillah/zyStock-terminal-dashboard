"""S/R pivot dan Fibonacci retracement: 2 artboard (7f, 7g) + 2 JSON. DATA CONTOH, bentuk sama dengan sub tab Chart (gen7.py).
Level dihitung dengan salinan Python aturan lib/core/indikator/sr_fibo.dart (pivot ±3, gabung 1%, Fibo minimal 4%, 3 gerakan terakhir)."""
import random, math, json
import ekspor as E
N=60
G,R,B,Y="#3DDC97","#FF6B6B","#5AAEFF","#E8B04B"
src=open('gen6.py',encoding='utf-8').read()
CSS0=src.split('CSS = """')[1].split('"""')[0]
def interp(points,n):
    out=[]
    for i in range(n):
        for (i0,p0),(i1,p1) in zip(points,points[1:]):
            if i0<=i<=i1: out.append(p0+(p1-p0)*(i-i0)/(i1-i0)); break
    return out
def build(pts,seed,sig=0.0126,kap=0.3):
    rnd=random.Random(seed); base=[math.log(v) for v in interp(pts,N)]
    lp=base[0]; c=[]; rets=[]; vol=1.0
    for i in range(N):
        vol=0.8*vol+0.2*(0.6+0.8*rnd.random()); dr=(base[i]-base[i-1]) if i else 0
        r=dr+kap*(base[i]-dr-lp)+sig*vol*rnd.gauss(0,1); lp+=r; c.append(math.exp(lp)); rets.append(r)
    o=[c[0]]+[c[i-1]*math.exp(rnd.gauss(0,sig*0.3)) for i in range(1,N)]
    h=[max(a,b)*math.exp(abs(rnd.gauss(0,sig*0.7))) for a,b in zip(o,c)]
    l=[min(a,b)*math.exp(-abs(rnd.gauss(0,sig*0.7))) for a,b in zip(o,c)]
    v=[math.exp(rnd.gauss(0,0.25))*(1+25*abs(rets[i])) for i in range(N)]
    return dict(o=o,h=h,l=l,c=c,v=v)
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
LEVEL=[0,23.6,38.2,50,61.8,78.6,100]
def susun(ia,ib,a,b,dp): return dict(ia=ia,ib=ib,awal=a,akhir=b,dariPivot=dp,level=[(p,b-p/100*(b-a)) for p in LEVEL])
def urut_pivot(h,l,mulai=0):
    pv=sorted(cari_pivot(h,l,mulai=mulai),key=lambda p:(p[0],0 if p[2] else 1)); u=[]
    for p in pv:
        if u and u[-1][2]==p[2]:
            if (p[1]>u[-1][1]) if p[2] else (p[1]<u[-1][1]): u[-1]=p
        else: u.append(p)
    return u
def hitung_fibo(h,l,riwayat=150,gerak=0.04):
    if len(h)<2: return None
    mulai=len(h)-riwayat if len(h)>riwayat else 0; u=urut_pivot(h,l,mulai)
    g=[]
    for i in range(max(1,len(u)-3),len(u)):
        a,b=u[i-1],u[i]
        if abs(b[1]-a[1])/min(a[1],b[1])>=gerak: g.append((a,b))
    if g:
        t=g[0]
        for x in g:
            if abs(x[1][1]-x[0][1])>abs(t[1][1]-t[0][1]): t=x
        return susun(t[0][0],t[1][0],t[0][1],t[1][1],True)
    it=mulai; ir=mulai
    for i in range(mulai,len(h)):
        if h[i]>h[it]: it=i
        if l[i]<l[ir]: ir=i
    if h[it]==l[ir]: return None
    return susun(ir,it,l[ir],h[it],False) if ir<it else susun(it,ir,h[it],l[ir],False)
def pf(p): return (f"{p:.1f}".replace(".",",").replace(",0","") )+"%"
# ---- gambar (sama dengan painter Chart) ----
W,HP,HV=664,250,44   # 27 Nov: 2 kartu per baris dan candle lebih besar (permintaan Ikhsan)
SPAN=0.29   # 27 Nov: skala tetap (lebar rentang log harga per tinggi grafik) supaya ukuran candle sama di semua kartu
def rentang_isi(dd,lv):
    return math.log(max(dd["h"]+[x[0] for x in lv]))-math.log(min(dd["l"]+[x[0] for x in lv]))
def svg(dd,lv,sl,marks):
    a0=math.log(min(dd["l"]+[x[0] for x in lv])); a1=math.log(max(dd["h"]+[x[0] for x in lv]))
    mid=(a0+a1)/2+0.012   # sedikit lebih lapang di atas untuk label
    y=lambda p:HP/2-(math.log(p)-mid)/SPAN*HP
    slot=(W-8)/N; bw=max(1.6,slot*.62); xs=[4+(i+.5)*slot for i in range(N)]
    P=[]; ann=dict(garisLevel=[],garisMiring=[],label=[])
    for pv,t,*_ in lv: P.append(f'<line x1="0" x2="{W}" y1="{y(pv):.1f}" y2="{y(pv):.1f}" stroke="{Y}" stroke-width="1.3" stroke-dasharray="5 3"/>')
    for a,va,b,vb in sl:
        ann["garisMiring"].append({"i0":a,"h0":round(va,4),"i1":b,"h1":round(vb,4)})
        P.append(f'<line x1="{xs[a]:.1f}" x2="{xs[b]:.1f}" y1="{y(va):.1f}" y2="{y(vb):.1f}" stroke="{Y}" stroke-width="1.5" stroke-dasharray="5 3"/>')
    for i in range(N):
        col=G if dd["c"][i]>=dd["o"][i] else R; x=xs[i]
        P.append(f'<line x1="{x:.1f}" x2="{x:.1f}" y1="{y(dd["h"][i]):.1f}" y2="{y(dd["l"][i]):.1f}" stroke="{col}"/>')
        yt,yb=y(max(dd["o"][i],dd["c"][i])),y(min(dd["o"][i],dd["c"][i]))
        P.append(f'<rect x="{x-bw/2:.1f}" y="{yt:.1f}" width="{bw:.1f}" height="{max(1,yb-yt):.1f}" fill="{col}"/>')
    vm=max(dd["v"]); vt=HP+6
    for i in range(N):
        hh=dd["v"][i]/vm*(HV-6); col=G if dd["c"][i]>=dd["o"][i] else R
        P.append(f'<rect x="{xs[i]-bw/2:.1f}" y="{vt+HV-6-hh:.1f}" width="{bw:.1f}" height="{hh:.1f}" fill="{col}" opacity=".45"/>')
    k=max(8,N//5)
    sudah=[]
    for pv,t,*paksa in lv:
        yl=y(pv)-3
        def ruang(rr): return min((0 if y(dd["h"][i])-8<=yl<=y(dd["l"][i])+2 else min(abs(y(dd["h"][i])-yl),abs(y(dd["l"][i])-yl))) for i in rr)
        kiri=ruang(range(0,k))-(20 if any(m[0]<k for m in marks) else 0); kanan=ruang(range(N-k,N)); sisi=paksa[0] if paksa else ("kanan" if kanan>kiri else "kiri")
        if not paksa and any(s_==sisi and abs(y_-yl)<11 for s_,y_ in sudah): sisi="kiri" if sisi=="kanan" else "kanan"   # label level berdekatan (< tinggi teks 11 px): pindah sisi
        sudah.append((sisi,yl))
        ann["garisLevel"].append({"harga":round(pv,4),"label":t,"sisiLabel":sisi})
        if sisi=="kanan": P.append(f'<text x="{W-3}" y="{yl:.1f}" text-anchor="end" class="ax lb">{t}</text>')
        else: P.append(f'<text x="3" y="{yl:.1f}" class="ax lb">{t}</text>')
    for i,t,pos in marks:
        ann["label"].append({"i":i,"teks":t,"posisi":"atas" if pos=="a" else "bawah"})
        r=range(max(0,i-4),min(N,i+5))
        yy=min(y(dd["h"][q]) for q in r)-5 if pos=="a" else max(y(dd["l"][q]) for q in r)+12
        x=min(max(xs[i],14),W-14)
        P.append(f'<text x="{x:.1f}" y="{yy:.1f}" text-anchor="middle" class="mk lb">{t}</text>')
    ann["tengahLog"]=round(mid,6)
    return "".join(P),ann
# ---- kartu S/R ----
def lab_pivot(pv,maks=None): return [(i,"PT" if t else "PR","a" if t else "b") for i,_,t in pv][:maks]
def k_pivot(dd):
    pv=cari_pivot(dd["h"],dd["l"]); nt=sum(p[2] for p in pv)
    if not(3<=nt<=5 and 3<=len(pv)-nt<=5): return None
    return [],[],lab_pivot(pv)
def k_terlambat(dd):
    h=dd["h"]; im=max(range(N),key=lambda i:h[i])
    if im<N-3: return None
    pv=cari_pivot(dd["h"],dd["l"])
    if not(2<=len([p for p in pv if p[2]])<=4): return None
    return [],[],[m for m in lab_pivot(pv) if m[1]=="PT"]+[(im,"belum pivot","a")]
def k_gabung(dd):
    pv=cari_pivot(dd["h"],dd["l"]); pt=[p for p in pv if p[2] and p[0]>4]
    if len(pt)<3: return None
    top=sorted(pt,key=lambda p:-p[1])[:3]; hs=[p[1] for p in top]
    lv=gabung(hs)
    if len(lv)!=1 or max(hs)/min(hs)-1<0.004: return None
    if max(dd["h"])>max(hs)*1.0001: return None
    s,r=hitung_sr(dd["h"],dd["l"],dd["c"][-1])
    if not r or abs(r[0][0]-lv[0][0])>1e-9 and not any(abs(x[0]-lv[0][0])<1e-9 for x in r): return None
    lvl=[x for x in r if abs(x[0]-lv[0][0])<1e-9][0]
    return [(lvl[0],f"R · {lvl[1]} pivot jadi 1 level")],[],[(p[0],"PT","a") for p in top]
def k_sentuhan(dd):
    s,r=hitung_sr(dd["h"],dd["l"],dd["c"][-1],maks=5)
    a=[x for x in r if x[1]==2]; b=[x for x in s if x[1]==3]
    if not a or not b: return None
    if any(x[1]>=3 for x in r) or any(x[1]>3 for x in s): return None
    return [(a[0][0],"2 sentuhan"),(b[0][0],"3 sentuhan")],[],[]
def k_terdekat(dd):
    s,r=hitung_sr(dd["h"],dd["l"],dd["c"][-1])
    if len(s)<3 or len(r)<3: return None
    ys=sorted([x[0] for x in s+r])
    if min(b/a-1 for a,b in zip(ys,ys[1:]))<0.025: return None
    lv=[(x[0],f"R{n+1} · {x[1]}") for n,x in enumerate(r)]+[(x[0],f"S{n+1} · {x[1]}") for n,x in enumerate(s)]
    return lv,[],[(N-1,"acuan","b")]
def k_jendela(dd):
    h,l,c=dd["h"],dd["l"],dd["c"]
    s1,r1=hitung_sr(h,l,c[-1],riwayat=N,maks=5,sertakan=True)
    s2,r2=hitung_sr(h[30:],l[30:],c[-1],riwayat=30,maks=5,sertakan=True)
    if not r1 or not r2: return None
    jauh=[x for x in r1 if all(abs(x[0]/y[0]-1)>0.01 for y in r2)]
    sama=[x for x in r1 if any(abs(x[0]-y[0])<1e-9 for y in r2)]
    if not jauh or not sama or max(x[0] for x in jauh)<max(h[30:])*1.05: return None
    j=max(jauh,key=lambda x:x[0]); sm=sama[0]
    return [(j[0],"hanya di jendela 60 bar"),(sm[0],"di jendela 60 dan 30 bar")],[],[(30,"30 bar terakhir →","b")]
# ---- kartu Fibo ----
def lv_fibo(f,ujung="ujung",awal="awal"):
    return [(p,f"0% ({ujung})" if q==0 else (f"100% ({awal})" if q==100 else pf(q))) for q,p in [(a,b) for a,b in f["level"]]]
def k_fnaik(dd,turun=False):
    f=hitung_fibo(dd["h"],dd["l"],riwayat=N)
    if not f or not f["dariPivot"] or (f["akhir"]>f["awal"])==turun: return None
    if not(f["ia"]<=12 and 24<=f["ib"]<=36): return None
    lo=min(dd["l"][f["ib"]:]) if not turun else max(dd["h"][f["ib"]:])
    rng=abs(f["akhir"]-f["awal"]); ret=abs(f["akhir"]-lo)/rng
    if not(0.45<=ret<=0.68): return None
    return lv_fibo(f),[(f["ia"],f["awal"],f["ib"],f["akhir"])],[]
def k_fturun(dd): return k_fnaik(dd,True)
def k_pilih(dd):
    h,l=dd["h"],dd["l"]; u=urut_pivot(h,l); f=hitung_fibo(h,l,riwayat=N)
    if not f or not f["dariPivot"] or len(u)<4: return None
    A,Bq,C,D=u[-4:]
    if (f["ia"],f["ib"])!=(Bq[0],C[0]): return None
    if not(16<=A[0]<=28 and 28<=Bq[0]<=38 and 38<=C[0]<=48 and 46<=D[0]<=56): return None
    gs=[abs(b[1]-a[1])/min(a[1],b[1]) for a,b in [(A,Bq),(Bq,C),(C,D)]]
    if min(gs)<0.04: return None
    mk=[(p[0],n,"a" if p[2] else "b") for p,n in zip((A,Bq,C,D),"ABCD")]
    return lv_fibo(f),[(f["ia"],f["awal"],f["ib"],f["akhir"])],mk
def k_tanpa(dd):
    f=hitung_fibo(dd["h"],dd["l"],riwayat=N)
    if not f or f["dariPivot"]: return None
    if max(dd["h"])/min(dd["l"])-1<0.03: return None
    return lv_fibo(f,"high" if f["akhir"]>f["awal"] else "low","low" if f["akhir"]>f["awal"] else "high"),[],[]
def k_datar(dd):
    f=hitung_fibo(dd["h"],dd["l"],riwayat=N)
    if not f or not f["dariPivot"] or f["ia"]<30: return None
    m=[p for q,p in f["level"] if q==50][0]; c=dd["c"]
    silang=sum(1 for a,b in zip(c,c[1:]) if (a-m)*(b-m)<0)
    if silang<6: return None
    return lv_fibo(f),[(f["ia"],f["awal"],f["ib"],f["akhir"])],[]
def k_lewat(dd):
    f=hitung_fibo(dd["h"],dd["l"],riwayat=N)
    if not f or not f["dariPivot"] or f["akhir"]<f["awal"] or not(18<=f["ib"]<=34): return None
    rng=f["akhir"]-f["awal"]; lo=min(dd["l"][f["ib"]:])
    if not(0.86<=(f["akhir"]-lo)/rng<=0.97): return None
    return lv_fibo(f),[(f["ia"],f["awal"],f["ib"],f["akhir"])],[]

def k_ditembus(dd):
    h,l,c=dd["h"],dd["l"],dd["c"]; pv=cari_pivot(h,l)
    lama=[p for p in pv if p[2] and p[0]<32]
    s,r=hitung_sr(h,l,c[-1],maks=5)
    for lvl,n in s:
        isi=[p for p in lama if abs(p[1]/lvl-1)<=0.011]
        if n>=2 and len(isi)>=2 and c[-1]>lvl*1.03 and max(h[:34])<=lvl*1.012:
            return [(lvl,f"dulu resist · {n} sentuhan, kini di bawah harga","kanan")],[],[(p[0],"PT","a") for p in isi]+[(N-1,"acuan","b")]
    return None
def k_area(dd):
    pv=cari_pivot(dd["h"],dd["l"]); pt=[p for p in pv if p[2] and p[0]>4]
    if len(pt)<3: return None
    top=sorted(pt,key=lambda p:-p[1])[:3]; hs=[p[1] for p in top]
    if len(gabung(hs))!=1 or max(hs)/min(hs)-1<0.012 or max(dd["h"])>max(hs)*1.0001: return None
    m=sum(hs)/3; tembus=sum(1 for i in range(N) if dd["h"][i]>m and dd["c"][i]<m)
    if tembus<3: return None
    return [(max(hs),"tepi atas area","kiri"),(min(hs),"tepi bawah area","kanan")],[],[(p[0],"PT","a") for p in top]
def k_klasik(dd):
    h,l,c=dd["h"],dd["l"],dd["c"]; H,L,C=max(h[:40]),min(l[:40]),c[39]
    P=(H+L+C)/3; r1,s1,r2,s2=2*P-L,2*P-H,P+(H-L),P-(H-L)
    if not(min(l[40:])>s2 and max(h[40:])<r2): return None
    if abs(P/((H+L)/2)-1)<0.005: return None
    return [(r2,"R2"),(r1,"R1"),(P,"P"),(s1,"S1"),(s2,"S2")],[],[(40,"periode baru →","b")]
def k_kosong(dd):
    h,l,c=dd["h"],dd["l"],dd["c"]; s,r=hitung_sr(h,l,c[-1])
    if r or len(s)<2 or max(range(N),key=lambda i:h[i])<N-3: return None
    return [(x[0],f"S{n+1} · {x[1]}") for n,x in enumerate(s)],[],[(N-1,"resist: -","a")]
def k_fret(dd,lo_,hi_):
    f=hitung_fibo(dd["h"],dd["l"],riwayat=N)
    if not f or not f["dariPivot"] or f["akhir"]<f["awal"] or not(f["ia"]<=12 and 24<=f["ib"]<=38): return None
    rng=f["akhir"]-f["awal"]; ret=(f["akhir"]-min(dd["l"][f["ib"]:]))/rng
    if not(lo_<=ret<=hi_): return None
    return lv_fibo(f),[(f["ia"],f["awal"],f["ib"],f["akhir"])],[]
def k_dangkal(dd): return k_fret(dd,0.20,0.40)
def k_dalam(dd): return k_fret(dd,0.72,0.86)
def k_ganti(dd):
    h,l=dd["h"],dd["l"]; u=urut_pivot(h,l); f=hitung_fibo(h,l,riwayat=N)
    if not f or not f["dariPivot"] or f["akhir"]>f["awal"] or not(16<=f["ia"]<=28 and f["ib"]>=44): return None
    lama=[(a,b) for a,b in zip(u,u[1:]) if b[0]==f["ia"] and not a[2]]
    if not lama: return None
    a,b=lama[0]
    if (b[1]-a[1])/a[1]<0.08 or a[0]>8: return None
    return lv_fibo(f),[(a[0],a[1],b[0],b[1]),(f["ia"],f["awal"],f["ib"],f["akhir"])],[(a[0]+(b[0]-a[0])//2,"gerakan lama","a"),(f["ia"]+(f["ib"]-f["ia"])//2+3,"gerakan baru (dipakai)","b")]
def k_fjendela(dd):
    h,l=dd["h"],dd["l"]; f60=hitung_fibo(h,l,riwayat=N); f30=hitung_fibo(h[30:],l[30:],riwayat=30)
    if not f60 or not f30 or not f60["dariPivot"] or not f30["dariPivot"]: return None
    if f60["ib"]>=30 or abs(f30["akhir"]-f30["awal"])>0.6*abs(f60["akhir"]-f60["awal"]): return None
    f=dict(f30); f["ia"]+=30; f["ib"]+=30
    return lv_fibo(f),[(f["ia"],f["awal"],f["ib"],f["akhir"])],[(30,"jendela 30 bar →","a"),(f60["ib"],"gerakan besar (di luar jendela)","a" if f60["akhir"]>f60["awal"] else "b")]
SR=("Support dan resist dari pivot",[
 dict(j="PIVOT: SWING HIGH DAN LOW",w=B,f=k_pivot,pts=[(0,100),(8,108),(16,102),(25,111),(33,104),(42,113),(50,106),(56,110),(59,108)],
  teks="PT = pivot tinggi: high bar itu lebih tinggi dari 3 bar di kiri dan 3 bar di kanannya. PR = pivot rendah, kebalikannya. Angka 3 adalah pilihan app, bukan aturan baku.",
  vol="Volume tidak dipakai dalam definisi pivot di app ini."),
 dict(j="PIVOT TERLAMBAT 3 BAR",w=Y,f=k_terlambat,pts=[(0,100),(12,108),(22,102),(34,110),(44,104),(58,115),(59,114.5)],
  teks="High tertinggi ada di bar paling kanan, tetapi belum jadi pivot karena belum ada 3 bar sesudahnya. Pivot selalu baru terlihat beberapa bar setelah kejadiannya.",
  vol="Lonjakan volume di bar terakhir tidak mengubah aturan ini; pivot tetap menunggu 3 bar."),
 dict(j="PENGGABUNGAN DALAM 1%",w=B,f=k_gabung,pts=[(0,100),(10,110),(18,103),(28,110.4),(36,103),(46,109.8),(54,104),(59,105)],
  teks="Tiga pivot tinggi berjarak kurang dari 1% digabung jadi satu level. Harga level = rata-rata ketiganya. Angka 1% adalah pilihan app.",
  vol="Volume di tiap puncak tidak ikut dihitung; yang digabung hanya harga."),
 dict(j="SENTUHAN",w=B,f=k_sentuhan,pts=[(0,104),(6,100),(14,110),(22,100.3),(30,109.7),(38,100.1),(46,105.5),(52,102.5),(59,104.5)],
  teks="Sentuhan = jumlah pivot yang digabung ke satu level. Ini bukan jumlah kali harga menyentuh level, dan tidak menyatakan level itu lebih kuat.",
  vol="Sentuhan tidak memakai volume. Volume besar di dekat level hanya bisa dilihat sendiri di batang bawah."),
 dict(j="SUPPORT DAN RESIST TERDEKAT",w=B,f=k_terdekat,pts=[(0,124),(7,128),(14,118),(20,123),(27,112),(33,117),(40,106),(46,111),(53,101),(59,108)],
  teks="Acuan = close bar terakhir. Level di bawahnya disebut support (S1 terdekat), di atasnya resist (R1 terdekat). Angka di label = sentuhan. Detail menampilkan 3 per sisi, chart Utama 5.",
  vol="Volume tidak dipakai untuk mengurutkan level; urutannya hanya jarak ke acuan."),
 dict(j="LEVEL DITEMBUS",w=Y,f=k_ditembus,pts=[(0,100),(10,108),(18,102),(28,108.2),(36,103),(46,116),(52,112),(59,114.5)],
  teks="Dua pivot tinggi lama membentuk resist. Setelah harga menutup jauh di atasnya, level yang sama sekarang berada di bawah acuan, sehingga app menyebutnya support. Anggapan bahwa level lama berganti peran belum diverifikasi ke sumber.",
  vol="Volume saat harga melewati level sering diamati, tetapi app tidak memakainya."),
 dict(j="AREA, BUKAN GARIS",w=B,f=k_area,pts=[(0,100),(10,110),(18,103),(28,111),(36,103),(46,109.4),(54,104),(59,105)],
  teks="Tiga puncak tidak sama persis, selisihnya sampai sekitar 1%. App menggambar satu level di rata-ratanya, tetapi harga sempat naik di atas level itu lalu menutup di bawahnya. Baca level sebagai area antara tepi bawah dan tepi atas.",
  vol="Sumbu (wick) yang menembus area sering dicatat bersama volumenya, bukan hanya harga penutupan."),
 dict(j="TIDAK ADA RESIST",w=Y,f=k_kosong,pts=[(0,100),(10,106),(16,102),(28,110),(34,106),(46,114),(52,111),(59,119)],
  teks="Harga berada di puncak tertinggi jendela, jadi tidak ada pivot di atasnya. Panel Teknikal menulis resist sebagai \"-\", bukan 0, karena levelnya memang tidak ada.",
  vol="Volume tidak mengisi level yang kosong; resist tetap \"-\" sampai ada pivot di atas harga."),
 dict(j="PIVOT POINT KLASIK (BUKAN YANG DIPAKAI APP)",w=B,f=k_klasik,pts=[(0,104),(12,108.5),(24,101),(39,105),(48,107.5),(59,103.5)],
  teks="Rumus lain yang juga disebut pivot: P = (H + L + C) / 3 dari periode sebelumnya, R1 = 2P − L, S1 = 2P − H, R2 = P + (H − L), S2 = P − (H − L). Di sini periode sebelumnya = 40 bar pertama. App tidak memakai rumus ini.",
  vol="Rumus ini tidak memakai volume sama sekali."),
 dict(j="LEVEL IKUT JENDELA",w=Y,f=k_jendela,pts=[(0,108),(9,120),(18,106),(26,111),(34,102),(42,108),(50,101),(59,105)],
  teks="Chart Utama menghitung level dari candle yang terlihat. Di jendela 60 bar, puncak lama ikut jadi level. Di jendela 30 bar, puncak itu hilang. Level berubah saat zoom.",
  vol="Rentang volume juga berubah saat zoom, karena tinggi batang relatif terhadap volume terbesar di jendela."),
])
FB=("Fibonacci retracement",[
 dict(j="RETRACEMENT GERAKAN NAIK",w=G,f=k_fnaik,pts=[(0,101),(6,98),(30,121),(46,109),(59,111.5)],
  teks="Gerakan naik dari pivot rendah (awal, 100%) ke pivot tinggi (ujung, 0%). Level = ujung dikurangi persen × panjang gerakan. Harga lalu turun kembali ke area 50% sampai 61,8%.",
  vol="Volume sering diamati lebih kecil saat harga turun kembali daripada saat gerakan naik."),
 dict(j="RETRACEMENT GERAKAN TURUN",w=R,f=k_fturun,pts=[(0,119),(6,122),(30,100),(46,111),(59,108.5)],
  teks="Kebalikan kartu sebelumnya: awal di pivot tinggi (100%), ujung di pivot rendah (0%). Harga lalu naik kembali ke area 50% sampai 61,8%.",
  vol="Volume sering diamati lebih kecil saat harga naik kembali daripada saat gerakan turun."),
 dict(j="RETRACEMENT DANGKAL",w=G,f=k_dangkal,pts=[(0,101),(6,98),(30,121),(42,114.5),(59,119)],
  teks="Setelah gerakan naik, harga hanya turun kembali sampai area 23,6% sampai 38,2%, lalu bergerak lagi. Seberapa dalam harga kembali tidak bisa diketahui di awal.",
  vol="Volume sering diamati mengecil saat harga turun kembali sedikit."),
 dict(j="RETRACEMENT DALAM (78,6%)",w=Y,f=k_dalam,pts=[(0,101),(6,98),(30,121),(46,103),(59,106)],
  teks="Harga turun kembali sampai sekitar 78,6%, hampir ke awal gerakan. Level 78,6% hanya disebut di satu dari dua sumber yang dibaca.",
  vol="Volume yang membesar saat harga turun dalam sering dicatat bersama kejadian ini."),
 dict(j="GERAKAN BARU MENGGANTI YANG LAMA",w=Y,f=k_ganti,pts=[(0,100),(4,98),(22,113),(50,92),(59,95)],
  teks="Gerakan turun yang baru lebih besar dari gerakan naik sebelumnya, jadi app memakai gerakan baru. Level Fibo berpindah setiap kali ada gerakan yang lebih besar di antara 3 gerakan terakhir.",
  vol="Volume tidak ikut menentukan gerakan mana yang dipakai."),
 dict(j="LEVEL IKUT JENDELA",w=Y,f=k_fjendela,pts=[(0,98),(14,120),(30,108),(38,113),(46,107),(53,112),(59,110)],
  teks="Di jendela 60 bar, gerakan besar di kiri yang dipakai. Saat chart di-zoom ke 30 bar terakhir, gerakan itu keluar dari jendela dan level dihitung dari gerakan kecil di kanan.",
  vol="Rentang volume juga berubah saat zoom."),
 dict(j="MEMILIH GERAKAN",w=B,f=k_pilih,pts=[(0,104),(10,99),(22,112),(33,104),(43,119),(52,109),(59,111)],
  teks="Tiga gerakan terakhir: A ke B, B ke C, dan C ke D. App memakai yang selisih harganya paling besar (B ke C), asalkan sedikitnya 4%. Angka 4% adalah pilihan app.",
  vol="Volume tidak ikut menentukan gerakan mana yang dipakai."),
 dict(j="TANPA GERAKAN 4%",w=Y,f=k_tanpa,pts=[(0,100),(15,101.5),(30,100.2),(45,101.8),(59,100.8)],sig=0.0126,kap=0.85,
  teks="Tidak ada gerakan antar pivot yang mencapai 4%. App lalu memakai high dan low seluruh rentang. Level seperti ini hanya membagi rentang, bukan hasil gerakan yang jelas.",
  vol="Di pasar sempit seperti ini volume biasanya rata, tanpa lonjakan yang menonjol."),
 dict(j="PASAR DATAR",w=Y,f=k_datar,pts=[(0,100),(8,106),(16,100.5),(24,106.5),(32,100),(42,107),(50,101),(59,104)],
  teks="Harga bolak-balik di rentang yang sama dan melewati level 50% berkali-kali. Sumber menyebut retracement dirancang untuk pasar trending, bukan pasar mendatar.",
  vol="Volume tidak memberi pola yang jelas di pasar mendatar."),
 dict(j="SEMUA LEVEL DILEWATI",w=Y,f=k_lewat,pts=[(0,101),(5,98),(27,120),(50,100.6),(59,102.5)],
  teks="Setelah naik, harga turun melewati 23,6% sampai 78,6% tanpa berhenti lama di satu level. Level adalah area yang diamati, bukan batas yang pasti ditahan.",
  vol="Volume yang membesar saat harga turun melewati level sering dicatat sebagai bagian dari kejadian ini."),
])
CSS=CSS0+""".grid{grid-template-columns:repeat(2,1fr)!important;gap:12px!important}
.card{padding:10px 12px!important}.jd{font-size:12px!important}
.teks{font-size:11.5px!important;line-height:1.45!important}.vol{font-size:11px!important}
.ax{font-size:11px!important}.mk{font-size:11px!important}
.lb{paint-order:stroke;stroke:#111a26;stroke-width:4px;stroke-linejoin:round}
"""
def halaman(grup,label,judul,pengantar,bukti,kaki,nama_html,nama_json,sub,tinggi,seed0):
    nama,items=grup; cards=[]; EXP=[]; seed=seed0; rep=[]
    for s in items:
        for t in range(400000):
            dd=build(s["pts"],seed,sig=s.get("sig",0.0126),kap=s.get("kap",0.3)); seed+=1
            hasil=s["f"](dd)
            if hasil and rentang_isi(dd,hasil[0])<=SPAN*0.86: break
        else: raise SystemExit("gagal "+s["j"])
        rep.append((s["j"],t)); lv,sl,mk=hasil
        g,ann=svg(dd,lv,sl,mk)
        cards.append(f'''<div class="card"><div class="top"><span class="bar" style="background:{s["w"]}"></span><span class="jd" style="color:{s["w"]}">{s["j"]}</span></div>
<svg width="{W}" height="{HP+HV}" viewBox="0 0 {W} {HP+HV}" style="display:block;margin-top:6px" aria-hidden="true">{g}</svg>
<div class="teks">{s["teks"]}</div><div class="vol"><b>Volume.</b> {s["vol"]}</div></div>''')
        g=dict(judul=None,tinggiHarga=HP,tinggiVolume=HV,skalaLog=SPAN,tengahLog=ann["tengahLog"],barPemanasan=[],bar=E.bar(dd),garis=[],
               garisLevel=ann["garisLevel"],garisMiring=ann["garisMiring"],label=ann["label"],kotak=[],lingkaran=[],garisVertikal=[])
        EXP.append(dict(id=E.slug(s["j"]),kelompok=nama,judul=s["j"],peran=E.PERAN[s["w"]],teks=s["teks"],teksVolume=s["vol"],legenda=[],grafik=[g]))
    print(rep)
    html=f"""<!doctype html>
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
<div class="sec">{nama} · {len(items)}</div><div class="grid">{"".join(cards)}</div>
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
    open(nama_html,"w",encoding="utf-8").write(html)
    out={"versi":2,"subTab":sub,"judul":judul,"label":label,"catatan":"DATA CONTOH acak-tetap dari script generator. Bukan harga pasar, bukan sinyal. Harga tanpa satuan, jangan diberi label sumbu atau dibulatkan ke tick IDX.",
         "pengantar":pengantar.replace("<b>","").replace("</b>",""),"judulPanelSumber":"Bukti · baca dengan hati-hati","sumber":BUKTI_JSON[sub],"catatanKaki":kaki,"kartu":EXP}
    json.dump(out,open(nama_json,"w",encoding="utf-8"),ensure_ascii=False,separators=(",",":"))
BUKTI_JSON={
 "srPivot":[{"judul":"Pivot di app ini bukan pivot point klasik.","isi":"Wikipedia, \"Pivot point (stock market)\" (dibaca 27 Nov 2026), menulis rumus lain: P = (H + L + C) / 3, R1 = 2P − L, S1 = 2P − H, dari periode sebelumnya. App tidak memakai rumus itu. App memakai swing pivot (jendela 3 bar)."},
  {"judul":"Angka 3 bar, 1%, dan batas 3 atau 5 level","isi":"adalah pilihan desain app (K10, 23 Nov 2026), bukan aturan dari sumber. Belum ada data seberapa sering harga bereaksi di level ini untuk saham IDX."}],
 "fibo":[{"judul":"Investing.com, \"How to use Fibonacci retracements\"","isi":"(dibaca 27 Nov 2026): level 23,6, 38,2, 50, 61,8, dan 78,6%; 50% \"not a true Fibonacci ratio\"; level hanya \"a potential support or resistance area\"; dirancang untuk pasar trending; \"not perfect and will occasionally fail\". Halaman tidak menyertakan data uji."},
  {"judul":"Wikipedia, \"Fibonacci retracement\"","isi":"(dibaca 27 Nov 2026): signifikansi level \"could not be confirmed by examining the data\"; uji pada ribuan saham menemukan 38%, 50%, dan 62% tidak lebih sering muncul dari nilai retracement lain. 78,6% tidak disebut di halaman ini."},
  {"judul":"Label 0% dan 100%","isi":"Wikipedia menyebut 0% sebagai awal retracement (ujung gerakan), sama dengan app. Investing.com menaruh 0% di awal gerakan. Harga level sama, hanya labelnya terbalik. Belum diverifikasi ke TradingView."}]}
def bukti_html(sub): return "<br>".join(f"<b>{x['judul']}</b> {x['isi']}" for x in BUKTI_JSON[sub])
halaman(SR,"Tab Teknikal · support dan resist","Support dan resist dari pivot",
 "Semua grafik <b>DATA CONTOH</b>, bukan harga pasar. Level dihitung dengan aturan yang sama dengan app: pivot dengan jendela 3 bar, pivot berjarak kurang dari 1% digabung, acuan close bar terakhir. Level adalah area yang diamati di masa lalu, bukan prediksi dan bukan sinyal beli atau jual. PT = pivot tinggi, PR = pivot rendah. Garis kuning putus-putus = level. Batang di bawah chart = volume.",
 bukti_html("srPivot"),"Aturan level mengikuti lib/core/indikator/sr_fibo.dart. Penjelasan dan catatan volume ditulis ulang dari pengetahuan umum dan belum diverifikasi ke buku.",
 "SrPivot.dc.html","contoh_sr_pivot.json","srPivot",2320,5000)
halaman(FB,"Tab Teknikal · Fibonacci","Fibonacci retracement",
 "Semua grafik <b>DATA CONTOH</b>, bukan harga pasar. Gerakan dan level dihitung dengan aturan yang sama dengan app: dari 3 gerakan terakhir antar pivot, dipakai yang terbesar dan sedikitnya 4%; tanpa gerakan seperti itu, dipakai high dan low rentang. 0% di ujung gerakan, 100% di awalnya. Level adalah area yang diamati, bukan prediksi dan bukan sinyal beli atau jual. Garis kuning miring = gerakan yang dipakai.",
 bukti_html("fibo"),"Aturan gerakan dan level mengikuti lib/core/indikator/sr_fibo.dart. Penjelasan dan catatan volume ditulis ulang dari pengetahuan umum dan belum diverifikasi ke buku.",
 "Fibo.dc.html","contoh_fibo.json","fibo",2350,9000)
