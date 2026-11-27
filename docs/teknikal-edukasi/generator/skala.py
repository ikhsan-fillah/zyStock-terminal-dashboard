"""Skala harga log tetap untuk panel harga (27 Nov, sama dengan 7f dan 7g di gen_sr_fibo.py).

Semua kartu dalam satu artboard memakai piksel per persen harga yang sama, jadi ukuran candle
sama di semua kartu. SPAN = lebar rentang log harga yang mengisi tinggi panel harga.
Acuan 7f/7g: SPAN 0,29 untuk panel 250 px, jadi SPAN = 0,29 x tinggi_panel / 250."""
import math
def span(hp): return 0.29*hp/250
def rentang(harga): return math.log(max(harga))-math.log(min(harga))
def tengah(harga):
    a0=math.log(min(harga)); a1=math.log(max(harga))
    return (a0+a1)/2+0.012   # sedikit lebih lapang di atas untuk label
def span_kartu(harga,hp,khusus=False):
    """SPAN kartu: sama untuk semua kartu, kecuali kartu PENGECUALIAN yang tidak muat (skalanya dilebarkan
    secukupnya, jadi candle-nya lebih kecil; dilaporkan ke Ikhsan)."""
    return max(span(hp),rentang(harga)/0.86) if khusus else span(hp)
def peta(harga,hp,s=None):
    """Fungsi y(p) untuk panel setinggi hp. harga = semua yang digambar di panel harga."""
    mid=tengah(harga); s=s or span(hp)
    return lambda p:hp/2-(math.log(p)-mid)/s*hp
def muat(harga,hp): return rentang(harga)<=span(hp)*0.86
