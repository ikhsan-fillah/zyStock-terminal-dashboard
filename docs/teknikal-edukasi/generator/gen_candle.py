"""7h · Pola candlestick (DATA CONTOH). Bentuk mengikuti StockCharts ChartSchool, Candlestick Pattern Dictionary (dibaca 27 Nov 2026).
Angka pembentuk (mis. bayangan 3 kali badan) adalah aturan generator ini, bukan ambang baku."""
import math, random
from dasar_kartu import *
NP=11; NS=10; N=NP+NS; SPAN=0.20; U=0.012   # 27 Nov 17.55: pola di tengah, 10 bar SESUDAH pola (permintaan Ikhsan)
TURUN=[(0,112),(10,100),(20,100)]; NAIK=[(0,100),(10,112),(20,112)]; DATAR=[(0,104),(4,107),(8,103),(20,105)]   # 27 Nov 17.55: pola di tengah, 10 bar lanjutan (Ikhsan)
def setb(dd,i,o,h,l,c):
    dd["o"][i],dd["c"][i]=o,c; dd["h"][i]=max(h,o,c); dd["l"][i]=min(l,o,c)
def bar_pola(dd,i0,spec):
    p=dd["c"][i0-1]; rnd=random.Random(i0)
    for k,f in enumerate(spec):
        o,c,ha,lb=f(p,dd,i0+k)
        h=max(o,c)*(1+ha*U); l=min(o,c)*(1-lb*U); setb(dd,i0+k,o,h,l,c); p=c
        dd["v"][i0+k]=dd["v"][i0+k]*1.0
def bar_sesudah(dd,i0,i1,hasil,gap=True):
    """hasil: 'naik' / 'turun' (arah lanjutan sesudah pola) atau 'datar'. i0..i1 = bar pola.
    Bar pertama mengikuti contoh konfirmasi StockCharts (gap atau candle panjang, volume besar);
    bar berikutnya jalan acak dengan arah (drift) supaya tampak seperti harga sungguhan."""
    hh=max(dd["h"][i0:i1+1]); ll=min(dd["l"][i0:i1+1]); p=dd["c"][i1]
    vb=sum(dd["v"][max(0,i0-8):i0])/len(dd["v"][max(0,i0-8):i0])
    rnd=random.Random(int(dd["c"][0]*1e6)); arah={"naik":1,"turun":-1}.get(hasil,0)
    for k in range(NS):
        i=i1+1+k
        if k==0 and arah:
            o=(hh*(1+0.3*U) if arah>0 else ll*(1-0.3*U)) if gap else p
            c=o*(1+arah*2.2*U); ha,lb=0.3,0.3
        else:
            o=p*(1+rnd.gauss(0,0.25)*U)
            c=o*(1+(arah*0.55+rnd.gauss(0,0.95 if arah else 0.6))*U)
            ha,lb=abs(rnd.gauss(0,0.6)),abs(rnd.gauss(0,0.6))
        setb(dd,i,o,max(o,c)*(1+ha*U),min(o,c)*(1-lb*U),c); p=c
        dd["v"][i]=vb*(1.9 if (k==0 and arah) else rnd.uniform(0.7,1.2))
POLA=[
 ("Satu candle",[
  ("DOJI",B,DATAR,[lambda p,d,i:(p*1.001,p*1.0013,2.0,2.0)],"Open dan close hampir sama, sehingga badan nyaris berupa garis. Bentuk ini dibaca sebagai keadaan ragu: pembeli dan penjual sama kuat pada hari itu."),
  ("SPINNING TOP",B,DATAR,[lambda p,d,i:(p,p*1.004,1.6,1.6)],"Badan kecil dengan bayangan atas dan bawah lebih panjang dari badannya. Sama seperti doji, dibaca sebagai keadaan ragu."),
  ("MARUBOZU",G,DATAR,[lambda p,d,i:(p,p*(1+3.2*U),0,0)],"Candle tanpa bayangan: open di low dan close di high (atau sebaliknya untuk marubozu turun). Satu pihak menguasai hari itu dari awal sampai akhir."),
  ("HAMMER",G,TURUN,[lambda p,d,i:(p*0.997,p*0.997*1.005,0.1,3.2)],"Muncul saat harga sedang turun. Harga sempat turun jauh setelah open, lalu naik dan menutup dekat high, sehingga bayangan bawah panjang dan badan kecil di atas."),
  ("HANGING MAN",R,NAIK,[lambda p,d,i:(p*1.003,p*1.003*0.996,0.1,3.2)],"Bentuknya sama dengan hammer, tetapi muncul saat harga sedang naik. Namanya berbeda karena konteks trennya berbeda."),
  ("INVERTED HAMMER",G,TURUN,[lambda p,d,i:(p*0.997,p*0.997*1.004,3.2,0.1)],"Muncul saat harga turun. Harga naik jauh setelah open, tetapi menutup dekat open, sehingga bayangan atas panjang dan badan kecil di bawah."),
  ("SHOOTING STAR",R,NAIK,[lambda p,d,i:(p*1.004,p*1.004*0.996,3.2,0.1)],"Bentuknya mirip inverted hammer, tetapi muncul saat harga naik. Harga sempat naik jauh lalu menutup dekat open."),
 ]),
 ("Dua dan tiga candle",[
  ("BULLISH ENGULFING",G,TURUN,[lambda p,d,i:(p,p*(1-1.2*U),0.3,0.3),lambda p,d,i:(p*0.997,d["o"][i-1]*(1+0.7*U),0.3,0.3)],"Di akhir penurunan, badan candle naik hari kedua menelan seluruh badan candle turun hari pertama. Yang ditelan cukup open dan close, tidak harus seluruh rentang."),
  ("BEARISH ENGULFING",R,NAIK,[lambda p,d,i:(p,p*(1+1.2*U),0.3,0.3),lambda p,d,i:(p*1.003,d["o"][i-1]*(1-0.7*U),0.3,0.3)],"Kebalikan bullish engulfing: di akhir kenaikan, badan candle turun hari kedua menelan seluruh badan candle naik hari pertama."),
  ("HARAMI",G,TURUN,[lambda p,d,i:(p,p*(1-3.2*U),0.3,0.3),lambda p,d,i:(p*(1+0.9*U),p*(1+1.9*U),0.4,0.4)],"Hari kedua berbadan kecil, seluruhnya berada di dalam badan hari pertama, dan warnanya berlawanan. Contoh ini muncul setelah penurunan."),
  ("MORNING STAR",G,TURUN,[lambda p,d,i:(p,p*(1-3.0*U),0.3,0.3),lambda p,d,i:(p*(1-0.8*U),p*(1-1.0*U),0.6,0.6),lambda p,d,i:(p*(1+0.9*U),d["o"][i-2]-0.25*(d["o"][i-2]-d["c"][i-2]),0.3,0.3)],"Tiga hari: candle turun panjang, candle berbadan kecil yang membuka lebih rendah (gap), lalu candle naik panjang yang menutup di atas titik tengah badan hari pertama."),
  ("EVENING STAR",R,NAIK,[lambda p,d,i:(p,p*(1+3.0*U),0.3,0.3),lambda p,d,i:(p*(1+0.8*U),p*(1+1.0*U),0.6,0.6),lambda p,d,i:(p*(1-0.9*U),d["o"][i-2]+0.25*(d["c"][i-2]-d["o"][i-2]),0.3,0.3)],"Kebalikan morning star: candle naik panjang, candle kecil yang membuka lebih tinggi, lalu candle turun panjang yang menutup di bawah titik tengah badan hari pertama."),
  ("THREE WHITE SOLDIERS",G,TURUN,[lambda p,d,i:(p*0.998,p*(1+2.4*U),0.2,0.3)]+[lambda p,d,i:(d["c"][i-1]*(1-1.0*U),d["c"][i-1]*(1+1.6*U),0.2,0.3)]*2,"Tiga candle naik berbadan panjang berturut-turut. Tiap candle membuka di dalam badan candle sebelumnya dan menutup dekat high-nya."),
  ("THREE BLACK CROWS",R,NAIK,[lambda p,d,i:(p*1.002,p*(1-2.4*U),0.3,0.2)]+[lambda p,d,i:(d["c"][i-1]*(1+1.0*U),d["c"][i-1]*(1-1.6*U),0.3,0.2)]*2,"Tiga candle turun berbadan panjang berturut-turut. Tiap candle membuka di dalam badan candle sebelumnya dan menutup dekat low-nya."),
 ]),
]
ARTI={'DOJI': ('Arti menurut StockCharts: ragu; sendirian doji netral dan butuh konfirmasi lebih lanjut.', 'datar'), 'SPINNING TOP': ('Arti menurut StockCharts: ragu (indecision). Sumber tidak menyebut arah.', 'datar'), 'MARUBOZU': ('StockCharts hanya mendefinisikan bentuknya, tanpa menyebut arah sesudahnya.', 'datar'), 'HAMMER': ('Arti menurut StockCharts: calon pembalikan naik. Butuh konfirmasi naik, mis. gap naik atau candle naik panjang, sebaiknya dengan volume besar.', 'naik'), 'HANGING MAN': ('Arti menurut StockCharts: calon pembalikan turun. Butuh konfirmasi turun, mis. gap turun atau candle turun panjang dengan volume besar.', 'naik'), 'INVERTED HAMMER': ('Arti menurut StockCharts: calon pembalikan naik. Konfirmasi: gap naik atau candle naik panjang dengan volume besar.', 'turun'), 'SHOOTING STAR': ('Arti menurut StockCharts: calon pembalikan turun. Konfirmasi: gap turun atau candle turun panjang dengan volume besar.', 'turun'), 'BULLISH ENGULFING': ('Arti menurut StockCharts: pola pembalikan naik yang butuh konfirmasi naik.', 'naik'), 'BEARISH ENGULFING': ('Arti menurut StockCharts: pola pembalikan turun yang butuh konfirmasi turun.', 'naik'), 'HARAMI': ('StockCharts mendefinisikan bentuknya tanpa menyebut arah.', 'datar'), 'MORNING STAR': ('Arti menurut StockCharts: pola pembalikan naik tiga hari. Sumber tidak menyebut langkah konfirmasi terpisah.', 'naik'), 'EVENING STAR': ('Arti menurut StockCharts: pola pembalikan turun tiga hari. Sumber tidak menyebut langkah konfirmasi terpisah.', 'naik'), 'THREE WHITE SOLDIERS': ('Arti menurut StockCharts: pola pembalikan naik.', 'naik'), 'THREE BLACK CROWS': ('Arti menurut StockCharts: pola pembalikan turun.', 'naik')}
def coba(nama,ctx,spec):
    def f(seed):
        hasil=ARTI[nama][1]; lanjut=(ctx is NAIK and hasil=="naik") or (ctx is TURUN and hasil=="turun")
        dd=build(ctx,seed,N,rentang=0.08 if lanjut else 0.11)
        i0=NP-len(spec); bar_pola(dd,i0,spec); bar_sesudah(dd,i0,NP-1,hasil,gap=not lanjut)
        c=dd["c"]
        if ctx is TURUN and not(c[i0-1]<c[max(0,i0-12)]*0.95): return None
        if ctx is NAIK and not(c[i0-1]>c[max(0,i0-12)]*1.05): return None
        if math.log(max(dd["h"]))-math.log(min(dd["l"]))>SPAN*0.85: return None
        akhir=c[-1]/c[NP-1]-1   # lanjutan harus benar-benar sesuai label
        if hasil=="naik" and akhir<0.04: return None
        if hasil=="turun" and akhir>-0.04: return None
        if hasil=="datar" and abs(akhir)>0.015: return None
        # pola tidak boleh tertutup candle sebelumnya: pola harus di sisi luar harga terakhir
        return dd
    return f
seksi=[]; laporan=[]; seed=20000
for nama,items in POLA:
    cs=[]
    for j,w,ctx,spec,teks in items:
        dd,t=cari(coba(j,ctx,spec),seed); seed+=t+1; laporan.append((j,t))
        i0=NP-len(spec); arti,hasil=ARTI[j]
        konteks={"TURUN":"Konteks: harga turun sebelum pola.","NAIK":"Konteks: harga naik sebelum pola.","DATAR":"Konteks: harga mendatar."}[ "TURUN" if ctx is TURUN else "NAIK" if ctx is NAIK else "DATAR"]
        arah_pola={"naik":1,"turun":-1}.get({"HAMMER":"naik","INVERTED HAMMER":"naik","BULLISH ENGULFING":"naik","MORNING STAR":"naik","THREE WHITE SOLDIERS":"naik",
                   "HANGING MAN":"turun","SHOOTING STAR":"turun","BEARISH ENGULFING":"turun","EVENING STAR":"turun","THREE BLACK CROWS":"turun"}.get(j),0)
        ket="sesudah: datar" if arah_pola==0 else ("sesudah: "+hasil+" · "+("konfirmasi" if (arah_pola>0)==(hasil=="naik") else "gagal"))
        svg=kartu(dd,SPAN=SPAN,kotak=[(i0,NP-1,j.title()),(NP,N-1,ket)])
        if arah_pola==0: nasib="Sepuluh bar sesudahnya di contoh ini bergerak datar; pola ini tidak memberi arah."
        elif (arah_pola>0)==(hasil=="naik"): nasib="Sepuluh bar sesudahnya di contoh ini <b>searah</b> dengan arti pola (konfirmasi)."
        else: nasib="Sepuluh bar sesudahnya di contoh ini <b>berlawanan</b> dengan arti pola (pola gagal). Ini juga bisa terjadi."
        cs.append(html_kartu(j,w,svg,teks+" "+konteks+" "+arti+" "+nasib))
    seksi.append((nama,cs))
print(laporan)
bukti=("<b>StockCharts ChartSchool, Candlestick Pattern Dictionary</b> (dibaca 27 Nov 2026): definisi bentuk semua pola di halaman ini. Halaman mendefinisikan pola dari bentuk dan urutan candle, dan menyebut hammer dan hanging man sebagai bentuk yang sama dengan nama berbeda menurut tren sebelumnya.<br>"
 "<b>Wikipedia, \"Candlestick pattern\"</b> (dibaca 27 Nov 2026): pengenalan pola \"is subjective\", dan ada perdebatan akademis apakah pola candlestick punya daya prediksi. Halaman merujuk Tao dkk. (2017) tanpa merangkum hasilnya.<br>"
 "<b>StockCharts ChartSchool, Introduction to Candlesticks</b> (dibaca 27 Nov 2026): hammer dan hanging man, seperti kebanyakan pola satu dan dua candle, butuh konfirmasi sebelum ditindaklanjuti; doji sendirian netral; pembalikan naik butuh tren turun sebelumnya dan sebaliknya; candlestick bersifat jangka pendek. Halaman tidak memberi angka keberhasilan.<br>"
 "<b>Sepuluh bar sesudah pola adalah rekaan generator.</b> Lima kartu dibuat searah dengan arti pola, lima dibuat berlawanan, empat datar. Perbandingan 5 banding 5 ini pilihan contoh, BUKAN peluang. Belum ada angka seberapa sering tiap pola diikuti gerak tertentu untuk saham IDX.")
html=halaman("Tab Teknikal · pola candlestick","Pola candlestick",
 "Semua grafik <b>DATA CONTOH</b>, bukan harga pasar. Tiap kartu berisi harga sebelum pola (konteks), pola (kotak biru pertama), lalu sepuluh bar sesudahnya (kotak kedua). Sebagian contoh dibuat searah dengan arti pola dan sebagian berlawanan, supaya terlihat bahwa pola bisa gagal. Bentuk pola mengikuti kamus StockCharts. Ukuran pembentuk (mis. bayangan sekitar tiga kali badan) dibuat generator dan bukan ambang baku. Pola adalah deskripsi bentuk, bukan prediksi dan bukan sinyal beli atau jual.",
 seksi,bukti,"Penjelasan ditulis ulang dari StockCharts ChartSchool. Hijau = candle naik (close ≥ open), merah = candle turun.",3660)
open("Candle.dc.html","w",encoding="utf-8").write(html); print(len(html))
print("json",tulis_json("contoh_candlestick.json","candlestick"))
