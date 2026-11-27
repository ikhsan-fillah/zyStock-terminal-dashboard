"""7h · Pola candlestick (DATA CONTOH). Bentuk mengikuti StockCharts ChartSchool, Candlestick Pattern Dictionary (dibaca 27 Nov 2026).
Angka pembentuk (mis. bayangan 3 kali badan) adalah aturan generator ini, bukan ambang baku."""
import math, random
from dasar_kartu import *
N=30; SPAN=0.20; U=0.012
TURUN=[(0,112),(29,100)]; NAIK=[(0,100),(29,112)]; DATAR=[(0,104),(10,107),(20,103),(29,105)]
def setb(dd,i,o,h,l,c):
    dd["o"][i],dd["c"][i]=o,c; dd["h"][i]=max(h,o,c); dd["l"][i]=min(l,o,c)
def bar_pola(dd,i0,spec):
    p=dd["c"][i0-1]; rnd=random.Random(i0)
    for k,f in enumerate(spec):
        o,c,ha,lb=f(p,dd,i0+k)
        h=max(o,c)*(1+ha*U); l=min(o,c)*(1-lb*U); setb(dd,i0+k,o,h,l,c); p=c
        dd["v"][i0+k]=dd["v"][i0+k]*1.0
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
def coba(nama,ctx,spec):
    def f(seed):
        dd=build(ctx,seed,N,rentang=0.11)
        i0=N-len(spec); bar_pola(dd,i0,spec)
        c=dd["c"]
        if ctx is TURUN and not(c[i0-1]<c[max(0,i0-12)]*0.95): return None
        if ctx is NAIK and not(c[i0-1]>c[max(0,i0-12)]*1.05): return None
        if math.log(max(dd["h"]))-math.log(min(dd["l"]))>SPAN*0.85: return None
        # pola tidak boleh tertutup candle sebelumnya: pola harus di sisi luar harga terakhir
        return dd
    return f
seksi=[]; laporan=[]; seed=20000
for nama,items in POLA:
    cs=[]
    for j,w,ctx,spec,teks in items:
        dd,t=cari(coba(j,ctx,spec),seed); seed+=t+1; laporan.append((j,t))
        i0=N-len(spec)
        svg=kartu(dd,SPAN=SPAN,kotak=[(i0,N-1,j.title())])
        konteks={"TURUN":"Konteks: harga turun sebelum pola.","NAIK":"Konteks: harga naik sebelum pola.","DATAR":"Konteks: harga mendatar."}[ "TURUN" if ctx is TURUN else "NAIK" if ctx is NAIK else "DATAR"]
        cs.append(html_kartu(j,w,svg,teks+" "+konteks+" Apa yang terjadi sesudahnya sengaja tidak ditampilkan."))
    seksi.append((nama,cs))
print(laporan)
bukti=("<b>StockCharts ChartSchool, Candlestick Pattern Dictionary</b> (dibaca 27 Nov 2026): definisi bentuk semua pola di halaman ini. Halaman mendefinisikan pola dari bentuk dan urutan candle, dan menyebut hammer dan hanging man sebagai bentuk yang sama dengan nama berbeda menurut tren sebelumnya.<br>"
 "<b>Wikipedia, \"Candlestick pattern\"</b> (dibaca 27 Nov 2026): pengenalan pola \"is subjective\", dan ada perdebatan akademis apakah pola candlestick punya daya prediksi. Halaman merujuk Tao dkk. (2017) tanpa merangkum hasilnya.<br>"
 "Belum ada angka seberapa sering tiap pola diikuti gerak tertentu, baik untuk saham IDX maupun pasar lain. Karena itu kartu tidak menunjukkan apa yang terjadi sesudah pola.")
html=halaman("Tab Teknikal · pola candlestick","Pola candlestick",
 "Semua grafik <b>DATA CONTOH</b>, bukan harga pasar. Tiap kartu berisi harga sebelum pola (konteks), lalu pola di bar paling kanan, ditandai kotak biru. Bentuk pola mengikuti kamus StockCharts. Ukuran pembentuk (mis. bayangan sekitar tiga kali badan) dibuat generator dan bukan ambang baku. Pola adalah deskripsi bentuk, bukan prediksi dan bukan sinyal beli atau jual.",
 seksi,bukti,"Penjelasan ditulis ulang dari StockCharts ChartSchool. Hijau = candle naik (close ≥ open), merah = candle turun.",3480)
open("Candle.dc.html","w",encoding="utf-8").write(html); print(len(html))
print("json",tulis_json("contoh_candlestick.json","candlestick"))
