import sys,os,json,datetime as dt
sys.path[:0]=['/mnt/project-files/zystock/desktop/2026-12-27/paket-buy-sell/skrip','/home/user/w/data'];os.chdir('/home/user/w/data')
import acuan as A, siang as S
H='2026-12-29';D=json.load(open('siang.json'));WL=json.load(open('wl.json'));CAP='13:38'
iso=lambda j:f'{H}T{j}:00+07:00'
def g(x):return None if x is None else round(x,6)
def potret(k):
    r=[];h=l=None;v=0
    for t,o,hi,lo,c,vv in D[k]['M']:
        if t>CAP or vv==0 and h is None:continue
        h=hi if h is None else max(h,hi);l=lo if l is None else min(l,lo);v+=int(vv);r.append(dict(kode=k,waktu_harga=iso(t),tinggi=h,rendah=l,harga=c,volume=v))
    return r
HS=[];PT={}
for k,x in D.items():
    PT[k]=potret(k);s=x['S']
    if s:
        p=PT[k]; 
        t,l=s[2],s[3]
        HS.append(dict(kode=k,tanggal=H,waktu_harga=iso(x['jam']),buka=s[1],tinggi=t,rendah=l,harga=s[4],volume=int(s[5]),tutup_kemarin=x['pc'],persen=round((s[4]/x['pc']-1)*100,2),janggal=False,diambil=f'{H}T13:51:04+07:00'))
        # potret terakhir disamakan dengan baris harga_siang (tinggi dan rendah harian Yahoo)
        if p and p[-1]['waktu_harga']<iso(x['jam']):p.append(dict(kode=k,waktu_harga=iso(x['jam']),tinggi=t,rendah=l,harga=s[4],volume=int(s[5])))
        elif p:p[-1].update(tinggi=t,rendah=l,harga=s[4],volume=int(s[5]))
def P0(h,l,c):
    n=len(c);P=[];cari=True;bl=sh=0.
    for i in range(10,n-1):
        a,b=i-10,min(n-1,i+10);lo=min(l[a:b+1])==l[i];hi=max(h[a:b+1])==h[i]
        if lo and hi:continue
        if lo and (cari or l[i]<bl):P.append((i,1));cari=False;bl=l[i]
        elif hi and P and (not cari or h[i]>sh):P.append((i,0));cari=True;sh=h[i]
    return P
def jam_gugur(k,s,hg):
    return next((p['waktu_harga'][11:16].replace(':','.') for p in PT[k] if (p['rendah']<hg if s else p['tinggi']>hg)),None)
def sejak_buka(k,s,hg):return bool(PT[k]) and (PT[k][0]['rendah']<hg if s else PT[k][0]['tinggi']>hg)
def tanda(B,k):
    d,o,h,l,c,v=map(list,zip(*B));n=len(c);at=A.atr(h,l,c)[-1];q=D[k]['S'];r=[]
    if not q:return []
    E=[(i,s,1) for i,s in P0(h+[c[-1]],l+[c[-1]],c+[c[-1]]) if i==n-1]+[(x['i'],x['sisi'],0) for x in A.titik_balik(h,l,c) if not x['pasti']]
    for i,s,baru in E:
        hg=l[i] if s else h[i]
        if baru and sejak_buka(k,s,hg):continue            # sudah ditembus sejak harga pertama: tidak pernah tampil
        gg=q[3]<hg if s else q[2]>hg
        ck=A.cek_calon(o+[q[1]],h+[q[2]],l+[q[3]],c+[q[4]],i,s);R=A.rekam(A.amati(h,l,c,v,d,s),n-1)
        r.append(dict(sisi='BUY' if s else 'SELL',tanggal_titik=d[i],harga_titik=hg,baru=bool(baru),gugur=bool(gg),jam_gugur=jam_gugur(k,s,hg) if gg else None,
          jarak_gerak_wajar=g((q[4]-hg)/at*(1 if s else -1)),atr_penutupan=g(at),cek=[bool(ck[z]) for z in(('stoch','candle','macd') if s else('stoch','macd'))],titik=R['titik'],bertahan=R['bertahan']))
    return r
def indik(B):
    d,o,h,l,c,v=map(list,zip(*B));k,dd=A.stoch(c);e1,e2=A.ema(c,12),A.ema(c,26);m=[None if y is None else x-y for x,y in zip(e1,e2)];sg=A.ema(m,9);m20=A.sma(c,20)[-1];w=c[-20:];sd=(sum((x-m20)**2 for x in w)/20)**.5
    return dict(rsi14=g(A.rsi(c)[-1]),ma20=g(m20),ma50=g(A.sma(c,50)[-1]),stoch_k=g(k[-1]),stoch_d=g(dd[-1]),macd=g(m[-1]),sinyal=g(sg[-1]),histogram=g(m[-1]-sg[-1]),bollinger_atas=g(m20+2*sd),bollinger_bawah=g(m20-2*sd),atr14=g(A.atr(h,l,c)[-1]))
O='/tmp/ct/hitung';os.makedirs(O,exist_ok=True);RK=json.load(open('rk.json')) if os.path.exists('rk.json') else {}
allB={};TS=[]
for k in D:
    B=A.potong(S.panjang(k,S.baca(k)[0]));allB[k]=[b for b in B if b[0]<H]
for k in D:
    B=allB[k];q=D[k]['S']
    if len(B)<300 or not q:continue
    X=[list(q)] and B+[q]
    d,o,h,l,c,v=map(list,zip(*X));T=A.terkuat(o,h,l,c,v,[None]*len(c))
    if T['sell'] and T['sell'][-1]==len(c)-1:TS.append(k)
print('SELL terkuat sementara',TS)
for k in ['UNVR','OASA','COIN','WIFI','BRPT','ADRO','MMIX','WIIM','SCMA']+TS[:2]:
    B=allB[k];q=D[k]['S']
    x=dict(kode=k,catatan='Bar sampai 28 Des 2026, harga_siang 29 Des 2026 pukul 13.38 WIB dari Yahoo.',bar=B[-1300:],harga_siang=next((z for z in HS if z['kode']==k),None),potret=PT[k] if q else [],
      harapan=dict(tanda=tanda(B,k),indikator=indik(B+[q]) if q else None,sell_terkuat_sementara=k in TS))
    json.dump(x,open(f'{O}/{k}.json','w'),separators=(',',':'));print(k,len(B),x['harapan']['tanda'][:3])
# SELL Saham terkuat pada hari berjalan: bar 4 Des 2026 dipakai seolah-olah harga siang
B0=allB['WIFI'];e=next(i for i,b in enumerate(B0) if b[0]=='2026-12-04');X=B0[:e+1];d,o,h,l,c,v=map(list,zip(*X));T=A.terkuat(o,h,l,c,v,[None]*len(c));b=X[-1]
print('WIFI 4 Des',T['sell'][-1]==e, A.terkuat(*(a[:e] for a in(o,h,l,c,v)),[None]*e)['sell'][-1:])
json.dump(dict(kode='WIFI',catatan='Bar sampai 3 Des 2026. harga_siang memakai bar harian 4 Des 2026, bukan harga siang sungguhan.',bar=X[:-1],harga_siang=dict(kode='WIFI',tanggal=b[0],waktu_harga=b[0]+'T14:30:00+07:00',buka=b[1],tinggi=b[2],rendah=b[3],harga=b[4],volume=int(b[5]),tutup_kemarin=X[-2][4],persen=round((b[4]/X[-2][4]-1)*100,2),janggal=False,diambil=b[0]+'T14:41:00+07:00'),potret=[],harapan=dict(indikator=indik(X),sell_terkuat_sementara=T['sell'][-1]==e)),open(f'{O}/WIFI_sell_terkuat.json','w'),separators=(',',':'))
# contoh balasan Supabase untuk halaman
C=json.load(open('/tmp/ct/siang/calon_harian.json'));TT=json.load(open('/tmp/ct/siang/titik_siang.json'));Q={z['kode']:z for z in HS}
perlu=set(WL)|{z['kode'] for z in TT}|{z['kode'] for z in C if z['kode'] in Q and (Q[z['kode']]['rendah']<z['harga_titik'] if z['sisi']=='BUY' else Q[z['kode']]['tinggi']>z['harga_titik'])}
J=lambda n,x:json.dump(x,open('/tmp/ct/siang/'+n,'w'),separators=(',',':'),ensure_ascii=False)
J('harga_siang.json',HS);J('harga_siang_potret.json',[p for k in sorted(perlu) if k in Q for p in PT[k]])
PR=[];m=9*60+10;i=1
while m<=13*60+50:
    if m<=735 or m>=820:
        se=m%10==0;PR.append(dict(id=i,dikirim=iso(f'{m//60:02d}:{m%60:02d}'),diolah=iso(f'{(m+1)//60:02d}:{(m+1)%60:02d}'),diminta=147 if se else 39,berhasil=147 if se else 39,hari_ini=146 if se else 39,gagal=0,belum=[k for k in D if not D[k]['S']] if se else [],lingkup='semua' if se else 'watchlist'));i+=1
    m+=5
J('harga_siang_putaran.json',PR)
def bd(z):
    s=z['sisi']=='BUY';q=Q.get(z['kode'])
    if not q:return None
    gg=q['rendah']<z['harga_titik'] if s else q['tinggi']>z['harga_titik'];return dict(kode=z['kode'],sisi=z['sisi'],harga_titik=z['harga_titik'],gugur=gg,jam_gugur=jam_gugur(z['kode'],int(s),z['harga_titik']) if gg else None)
harap=dict(sementara=[dict(bd(z),jarak_gerak_wajar=g((Q[z['kode']]['harga']-z['harga_titik'])/z['atr']*(1 if z['sisi']=='BUY' else -1))) for z in TT if z['kode'] in Q and not sejak_buka(z['kode'],z['sisi']=='BUY',z['harga_titik'])],calon_gugur=[y for z in C if (y:=bd(z)) and y['gugur']])
J('harapan.json',harap)
GR={}
for b in (2,3,5,10):
    GR[str(b)]={}
    for nm,u in(('naik',1),('turun',-1)):
        ki=[];sm=[]
        for k in WL:
            z=Q.get(k)
            if not z:continue
            f=lambda x:(x/z['tutup_kemarin']-1)*100*u
            if f(z['harga'])>=b-1e-9:ki.append([k,g(f(z['harga'])*u)])
            elif f(z['tinggi'] if u>0 else z['rendah'])>=b-1e-9:sm.append([k,g(f(z['tinggi'] if u>0 else z['rendah'])*u)])
        ki.sort(key=lambda x:-abs(x[1]));sm.sort(key=lambda x:-abs(x[1]));GR[str(b)][nm]=dict(sekarang=ki,sempat=sm)
J('harapan_bergerak.json',GR)
wl=set(WL);a=[x for x in harap['sementara'] if x['kode'] in wl];print('WL',len(a),[ (x['kode'],x['jam_gugur']) for x in a]);print('gugur WL',[(x['kode'],x['jam_gugur']) for x in harap['calon_gugur'] if x['kode'] in wl])
print({b:{q:(len(v['sekarang']),len(v['sempat'])) for q,v in x.items()} for b,x in GR.items()})
