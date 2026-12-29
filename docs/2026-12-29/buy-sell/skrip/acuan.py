"""Hitungan acuan untuk app: Titik balik (TB) dan Saham terkuat (ST). Loop biasa supaya mudah dicocokkan dengan Dart.
Masukan: bar terlama dulu. Hasil None = belum bisa dihitung."""
import math
PT={1:[[26,42,54,67,79,89],[29,44,60,73,83,91],[31,49,62,75,84,94],[33,53,67,80,87,95],[30,57,73,81,91,97],[33,61,78,87,95,98],[44,65,83,93,97,99],[46,75,90,96,98,100],[62,88,97,99,100,100]],
 0:[[25,37,52,62,75,88],[25,42,56,69,81,90],[27,43,60,71,84,94],[34,47,63,75,87,97],[35,53,66,79,91,98],[36,57,74,84,93,98],[43,64,80,90,95,99],[46,75,85,94,98,100],[58,84,94,98,99,100]]}
MULAI=260;SISI=10
def sma(x,n):
    r=[None]*len(x)
    for i in range(n-1,len(x)):
        w=x[i-n+1:i+1]
        if all(v is not None for v in w):r[i]=sum(w)/n
    return r
def ema(x,n):
    r=[None]*len(x);a=next((i for i,v in enumerate(x) if v is not None),len(x))
    if len(x)-a<n:return r
    s=sum(x[a:a+n])/n;r[a+n-1]=s;k=2/(n+1)
    for i in range(a+n,len(x)):s=x[i]*k+s*(1-k);r[i]=s
    return r
def rsi(c,n=14):
    r=[None]*len(c)
    if len(c)<=n:return r
    u=t=0.
    for i in range(1,len(c)):
        d=c[i]-c[i-1];g,b=max(d,0),max(-d,0)
        if i<=n:u+=g/n;t+=b/n
        else:u=(u*(n-1)+g)/n;t=(t*(n-1)+b)/n
        if i>=n:r[i]=(None if u==0 else 100.) if t==0 else 100-100/(1+u/t)
    return r
def stoch(c):
    R=rsi(c);m=[None]*len(c)
    for i in range(13,len(c)):
        w=R[i-13:i+1]
        if None not in w and max(w)>min(w):m[i]=100*(R[i]-min(w))/(max(w)-min(w))
    k=[None if x is None else round(x,6) for x in sma(m,3)];return k,[None if x is None else round(x,6) for x in sma(k,3)]
def hist(c):
    a,b=ema(c,12),ema(c,26);m=[None if y is None else x-y for x,y in zip(a,b)];s=ema(m,9);return [None if y is None else x-y for x,y in zip(m,s)]
def atr(h,l,c,n=14):
    r=[None]*len(c)
    if len(c)<=n:return r
    s=0.
    for i in range(1,len(c)):
        t=max(h[i]-l[i],abs(h[i]-c[i-1]),abs(l[i]-c[i-1]))
        if i<=n:s+=t/n
        else:s=(s*(n-1)+t)/n
        if i>=n:r[i]=s
    return r
def potong(B):
    """1.300 bar terbaru, lalu hanya bar SESUDAH lonjakan tutup > 36% yang terakhir (hari lonjakan ikut)."""
    B=B[-1300:];a=0
    for i in range(1,len(B)):
        if B[i-1][4]<=0 or abs(B[i][4]/B[i-1][4]-1)>.36:a=i
    return B[a:]
ATURAN_RP1="2026-09-28"                                         # harga terendah saham turun dari Rp50 menjadi Rp1
def sel_jarak(j):return 0 if j<=.5 else 1 if j<=1 else 2 if j<=1.5 else 3 if j<=2 else 4 if j<=3 else 5
def _g(s,u,q):return min(.995,max(.005,PT[s][u-1][q]/100))
def amati(h,l,c,v,tgl,s,harga=None,batas=5e9):
    """Contoh dari saham itu sendiri: [(p, E, W, bertahan)] untuk tiap titik yang nasibnya sudah pasti (p+10 ada).
    E = jumlah (nyata - tabel gabungan), W = jumlah g(1-g), dari umur 1..9 selama titik belum ditembus. harga = harga titik rupiah."""
    n=len(c);A=atr(h,l,c);z=[-x for x in l] if s else h;harga=harga or (l if s else h);r=[];nil=[0.]*n
    for i in range(19,n):nil[i]=sum(c[j]*v[j] for j in range(i-19,i+1))/20
    for p in range(SISI,n-SISI):
        if z[p]<max(z[p-SISI:p+1]) or nil[p]<batas:continue      # hari sepi: harga sering diam, contohnya menyesatkan
        if tgl[p]<ATURAN_RP1 and harga[p]<=60:continue           # dulu ditahan lantai Rp50, tidak berlaku lagi
        y=1. if z[p]>=max(z[p:p+SISI+1]) else 0.;E=W=0.
        for u in range(1,10):
            i=p+u
            if z[p]<z[i]:break
            if not A[i] or (min(l[p-SISI:i+1])==l[p] and max(h[p-SISI:i+1])==h[p]):continue
            g=_g(s,u,sel_jarak(abs(c[i]-(l[p] if s else h[p]))/A[i]));E+=y-g;W+=g*(1-g)
        if W>0:r.append((p,E,W,y))
    return r
def rekam(obs,e):
    """Rekam jejak saham itu pada malam bar e: hanya titik yang sudah pasti malam itu, dari 1.200 bar terakhir."""
    x=[o for o in obs if e-1189<=o[0]<=e-SISI];return dict(titik=len(x),bertahan=int(sum(o[3] for o in x)),E=sum(o[1] for o in x),W=sum(o[2] for o in x))
def geser(p,R):return 1/(1+math.exp(-(math.log(p/(1-p))+R["E"]/(R["W"]+30))))
def persen_saham(s,u,q,R,harga):
    """(persen, sumber): sumber "saham", "gabungan" (contoh saham itu < 20 titik), atau None bila harga titik < Rp50."""
    if q is None or harga<50:return None,None
    if R["titik"]<20:return PT[s][u-1][q],"gabungan"
    return min(99,max(1,math.floor(100*geser(_g(s,u,q),R)+.5))),"saham"
def rentang_saham(rt,persen,sumber,R):
    """Rentang tabel gabungan digeser sama, dibulatkan 5, tidak pernah lebih sempit dari persennya."""
    if sumber is None:return None
    if sumber=="gabungan":return rt
    f=lambda x:x if x in(0,100) else 5*math.floor(20*geser(x/100,R)+.5)
    a,b=f(rt[0]),f(rt[1]);return [min(a,5*(persen//5)),max(b,5*-(-persen//5))]
def titik_balik(h,l,c):
    """[(indeks, sisi 1 BUY/0 SELL, pasti)], calon punya persen."""
    n=len(c);P=[];cari=True;bl=sh=0.
    for i in range(SISI,n-1):
        a,b=i-SISI,min(n-1,i+SISI);lo=min(l[a:b+1])==l[i];hi=max(h[a:b+1])==h[i]
        if lo and hi:continue                                   # harga datar 21 hari: bukan dasar atau puncak
        if lo and (cari or l[i]<bl):P.append((i,1));cari=False;bl=l[i]
        elif hi and P and (not cari or h[i]>sh):P.append((i,0));cari=True;sh=h[i]
    A=atr(h,l,c);out=[]
    for i,s in P:
        u=n-1-i
        if u>=SISI:out.append(dict(i=i,sisi=s,pasti=True,umur=u,sel=None,persen=None));continue
        at=A[n-1];j=abs(c[n-1]-(l[i] if s else h[i]))/at if at else None
        q=None if j is None else sel_jarak(j)
        out.append(dict(i=i,sisi=s,pasti=False,umur=u,sel=q,persen=None if q is None else PT[s][u-1][q]))
    return out
def potensi_harian(h,l,c,i,s):
    """Potensi titik i pada tiap malam umur 1..9, memakai bar sampai malam itu saja: [(umur, sel, persen)]. Yang pertama = potensi awal."""
    A=atr(h,l,c);r=[]
    for u in range(1,min(9,len(c)-1-i)+1):
        e=i+u;at=A[e];j=abs(c[e]-(l[i] if s else h[i]))/at if at else None
        q=None if j is None else sel_jarak(j)
        r.append((u,q,None if q is None else PT[s][u-1][q]))
    return r
def lengkapi(T,h,l,c,v,tgl,RT):
    """Isi tiap titik: gabungan (persen tabel), persen + sumber + rentang (saham), rekam jejak, dan nilai per malam umur 1..9."""
    O={s:amati(h,l,c,v,tgl,s) for s in(1,0)};n=len(c)
    for x in T:
        i,s=x["i"],x["sisi"];hg=l[i] if s else h[i]
        def isi(u,q):
            R=rekam(O[s],i+u);p,sm=persen_saham(s,u,q,R,hg);rt=None if q is None else RT[str(s)][u-1][q]
            return dict(persen=p,sumber=sm,rentang=rentang_saham(rt,p,sm,R),gabungan=None if q is None or hg<50 else PT[s][u-1][q],titik_saham=R["titik"],titik_bertahan=R["bertahan"])
        x["kelompok"]="1-24" if hg<25 else "25-49" if hg<50 else "50-99" if hg<100 else ">=100"
        x["harian"]=[dict(umur=u)|isi(u,q) for u,q,_ in potensi_harian(h,l,c,i,s)]
        x.update(dict(persen=None,sumber=None,rentang=None,gabungan=None) if x["pasti"] else {k:v for k,v in x["harian"][-1].items() if k!="umur"})
    return T
LAB=("S","J","K","JP","D","P","KT","JS")
def terkuat(o,h,l,c,v,rk):
    """rk[i] = peringkat 0..1 atau None. Hasil: aktif/mulai tiap label, beli, sell, patah."""
    n=len(c);k,d=stoch(c);H=hist(c);m20,m50,m200=sma(c,20),sma(c,50),sma(c,200);L={q:[False]*n for q in LAB}
    lowx=lambda i,p:min(l[i-p:i]);highx=lambda i,p:max(h[i-p:i]);rata=lambda i,p:sum(v[i-p:i])/p
    nil=[sum(c[j]*v[j] for j in range(i-19,i+1))/20 if i>=19 else None for i in range(n)]
    jual=[False]*n;patah=[False]*n;V=[False]*n;T=[False]*n;U=[False]*n;ok=[False]*n
    for i in range(25,n):patah[i]=c[i]<lowx(i,10)
    pt=[False]*n
    for i in range(1,n):pt[i]=None not in(k[i],d[i],k[i-1],d[i-1]) and k[i]<d[i] and k[i-1]>=d[i-1] and None not in k[i-4:i+1] and max(k[i-4:i+1])>=80
    jp=[False]*n
    for b in range(MULAI,n):
        s=min(l[b-25:b-5])
        if c[b]<s and c[b-1]>=s:
            for t in range(b+1,min(n,b+6)):
                if c[t]>=s and c[t]>o[t]:jp[t]=True;break
    for i in range(MULAI,n):
        if min(v[i-24:i+1])<=0:continue                       # ada hari tanpa transaksi dalam 25 hari
        a=None not in(k[i],d[i],k[i-1],d[i-1]);s20=lowx(i,20)
        naik=a and k[i]>d[i] and k[i-1]<=d[i-1];turun=a and k[i]<d[i] and k[i-1]>=d[i-1];k3=k[i-2:i+1]
        L["S"][i]=s20<=c[i]<=1.03*s20
        L["J"][i]=k[i] is not None and k[i]<20
        L["K"][i]=naik and None not in k3 and min(k3)<20
        L["JP"][i]=jp[i]
        w=l[i-30:i-4];m=i-30+w.index(min(w));L["D"][i]=H[i]<0 and l[i]<l[m] and H[i]>H[m]
        ex=lambda f:any(h[j]>=f*m20[j] for j in range(i-3,i+1))
        L["P"][i]=max(h[i-3:i+1])>=max(h[i-19:i+1]) and ex(1.15) and c[i]<l[i-1]
        L["KT"][i]=turun and None not in k3 and max(k3)>80
        L["JS"][i]=c[i]<s20 and c[i-1]>=lowx(i-1,20)
        r=h[i]-l[i];lemah=c[i]<o[i] or (r>0 and c[i]-o[i]<.5*r and h[i]-c[i]>=o[i]-l[i])
        jual[i]=any(pt[i-2:i+1]) and a and k[i]<d[i] and lemah and ex(1.10)
        h20=highx(i,20);nk=sum(v[j] for j in range(i-19,i+1) if c[j]>c[j-1])/sum(v[i-19:i+1])
        V[i]=rata(i+1,5)>=2*rata(i+1,60) and nk>=.6 and c[i]>h20
        T[i]=c[i]>h20 and v[i]>=1.5*rata(i,20) and c[i]>m50[i]
        U[i]=naik and not any(patah[i-9:i+1]) and c[i]>m20[i] and max(h[i-19:i+1])>=1.1*m50[i] and c[i]>m50[i]
        ok[i]=c[i]>m50[i]>m200[i] and m50[i]>m50[i-20] and rk[i] is not None and rk[i]>=.8
    baru=lambda x:[x[i] and not any(x[max(0,i-5):i]) for i in range(n)]
    VT=baru([(V[i] or T[i]) and ok[i] for i in range(n)]);beli=[];pos=None;keluar=[];jb=baru(jual);sell=[i for i in range(n) if jb[i] and nil[i]>=20e9];sudah=False
    for i in range(MULAI,n):
        if pos is not None:
            if jual[i] and not sudah:sudah=True;sell.append(i)
            if patah[i]:keluar.append((pos,i));pos=None
        elif (VT[i] or (U[i] and ok[i])) and nil[i]>=20e9 and c[i]>=100 and not patah[i]:
            beli.append((i,"volume" if V[i] else "tembus" if T[i] else "lanjut"));pos=i;sudah=False
    return dict(label=L,mulai={q:baru(x) for q,x in L.items()},beli=beli,sell=sorted(set(sell)),patah=[j for _,j in keluar],buka=pos,k=k,d=d,nilai=nil)
def persentil(w,p):
    x=sorted(w);q=p*(len(x)-1);a=int(q);return x[a]+(x[min(a+1,len(x)-1)]-x[a])*(q-a)
def macd_status(c):
    """0 biasa | 1 jenuh (merah dalam) | 2 jenuh dan memudar | 3 StochRSI jenuh sambil sideways"""
    n=len(c);H=hist(c);k,_=stoch(c);hp=[None if H[i] is None else H[i]/c[i] for i in range(n)];r=[0]*n
    for i in range(10,n):
        w=hp[i-9:i+1];b=[x for x in hp[max(0,i-250):i] if x is not None]
        if None in w:continue
        dalam=len(b)>=200 and min(w)<=persentil(b,.1);m=[x for x in b if x<0];dangkal=len(m)>=60 and min(w)>persentil(m,.5)
        if k[i] is not None and k[i]<20 and dangkal:r[i]=3
        if dalam and H[i]<0:r[i]=2 if H[i]>H[i-1] else 1
    return r
def dimainkan(h,l,c,v):
    """True bila dalam 20 bar terakhir pernah: nilai >= Rp20 M, ATR14 >= 4% tutup, volume 5 hari >= 1,5x 60 hari sebelumnya"""
    n=len(c);A=atr(h,l,c);x=[False]*n
    for i in range(65,n):
        nil=sum(c[j]*v[j] for j in range(i-19,i+1))/20;d=sum(v[i-64:i-4])/60
        x[i]=c[i]>=100 and nil>=20e9 and A[i]>=.04*c[i] and d>0 and sum(v[i-4:i+1])/5>=1.5*d
    return [any(x[max(0,i-19):i+1]) for i in range(n)]
def cek_calon(o,h,l,c,j,sisi):
    """Tiga centang untuk calon di indeks j (BUY) atau dua (SELL)."""
    n=len(c);k,d=stoch(c);H=hist(c);a=lambda i:i>0 and None not in(k[i],d[i],k[i-1],d[i-1])
    if sisi:
        st=any(a(i) and k[i]>d[i] and k[i-1]<=d[i-1] and min(x for x in k[max(0,i-3):i+1] if x is not None)<20 for i in range(j,n))
        ca=any(c[i]>o[i] and h[i]>l[i] and ((c[i]-o[i])/(h[i]-l[i])>=.75 or (h[i]-c[i])/(h[i]-l[i])<=.1) for i in range(j,n))
        return dict(stoch=st,candle=ca,macd=2 in macd_status(c)[j:])
    st=any(a(i) and k[i]<d[i] and k[i-1]>=d[i-1] and max(x for x in k[max(0,i-4):i+1] if x is not None)>=80 for i in range(max(1,j),n))
    return dict(stoch=st,macd=H[-1] is not None and H[-2] is not None and 0<H[-1]<H[-2])
