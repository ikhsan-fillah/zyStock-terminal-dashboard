"""Membuat nilai acuan indikator untuk uji Dart (test/core/indikator).

Cara membuat ulang (dari akar repo):

    python tool/acuan_indikator.py

Keluaran: test/fixtures/acuan_indikator.json. Berkas itu DIKOMIT; jalankan ulang
hanya bila rumus atau deret masukan sengaja berubah.

Mengapa independen: skrip ini menghitung dari rumus di Python (pandas untuk
jendela bergulir, perulangan polos untuk EMA/Wilder), tanpa memakai kode Dart.
Deret masukan dibangkitkan dengan numpy berbenih tetap, bukan dari generator
Dart. Tidak ada nilai yang disalin dari sumber luar.

Definisi (harus sama dengan lib/core/indikator/indikator.dart):
- SMA(n): rata-rata n bar, hasil pertama di indeks n-1.
- EMA(n): k = 2/(n+1); benih = SMA n bar pertama di indeks n-1 (gaya TA-Lib).
- RSI Wilder(n): rata untung/rugi awal = rata-rata sederhana n perubahan
  pertama (hasil pertama di indeks n), lalu rata = (rata*(n-1)+sekarang)/n.
  Untung dan rugi sama-sama 0 -> kosong (null).
- MACD(12,26,9): garis = EMA12-EMA26; sinyal = EMA9 dari garis (benih SMA 9
  nilai garis pertama); histogram = garis-sinyal.
- ATR Wilder(n): TR bar i>=1 = max(h-l, |h-c_prev|, |l-c_prev|); ATR pertama =
  rata-rata TR bar 1..n di indeks n; lalu (atr*(n-1)+tr)/n.
- Bollinger(20,2): tengah = SMA20; simpangan baku POPULASI (ddof=0).
- Support/Resist 20: min(low) dan max(high) dari 20 bar terakhir.
- Volume vs rata-rata 20: volume[i] / rata-rata volume 20 bar berakhir di i.
"""

import json
import math
from pathlib import Path

import numpy as np
import pandas as pd

AKAR = Path(__file__).resolve().parent.parent
KELUARAN = AKAR / "test" / "fixtures" / "acuan_indikator.json"


def bersih(deret):
    """Daftar float; NaN menjadi None (null di JSON)."""
    return [None if (x is None or (isinstance(x, float) and math.isnan(x))) else float(x)
            for x in deret]


def sma(nilai, n):
    return pd.Series(nilai).rolling(n).mean().tolist()


def ema_dari(nilai, n):
    """EMA dengan benih SMA; nilai boleh diawali NaN."""
    hasil = [math.nan] * len(nilai)
    awal = next((i for i, v in enumerate(nilai) if not math.isnan(v)), None)
    if awal is None or len(nilai) - awal < n:
        return hasil
    k = 2 / (n + 1)
    sebelumnya = sum(nilai[awal:awal + n]) / n
    hasil[awal + n - 1] = sebelumnya
    for i in range(awal + n, len(nilai)):
        sebelumnya = nilai[i] * k + sebelumnya * (1 - k)
        hasil[i] = sebelumnya
    return hasil


def rsi_wilder(nilai, n):
    hasil = [math.nan] * len(nilai)
    if len(nilai) <= n:
        return hasil
    d = np.diff(nilai)
    untung = np.where(d > 0, d, 0.0)
    rugi = np.where(d < 0, -d, 0.0)
    au, ar = untung[:n].mean(), rugi[:n].mean()

    def rsi(a, b):
        if a == 0 and b == 0:
            return math.nan
        if b == 0:
            return 100.0
        return 100 - 100 / (1 + a / b)

    hasil[n] = rsi(au, ar)
    for i in range(n + 1, len(nilai)):
        au = (au * (n - 1) + untung[i - 1]) / n
        ar = (ar * (n - 1) + rugi[i - 1]) / n
        hasil[i] = rsi(au, ar)
    return hasil


def atr_wilder(tinggi, rendah, tutup, n):
    hasil = [math.nan] * len(tutup)
    if len(tutup) <= n:
        return hasil
    tr = [math.nan] + [
        max(tinggi[i] - rendah[i], abs(tinggi[i] - tutup[i - 1]), abs(rendah[i] - tutup[i - 1]))
        for i in range(1, len(tutup))
    ]
    atr = sum(tr[1:n + 1]) / n
    hasil[n] = atr
    for i in range(n + 1, len(tutup)):
        atr = (atr * (n - 1) + tr[i]) / n
        hasil[i] = atr
    return hasil


def main():
    rng = np.random.default_rng(20261117)
    jumlah = 120
    tutup = 5000 * np.exp(np.cumsum(rng.normal(0.0005, 0.018, jumlah)))
    buka = tutup * np.exp(rng.normal(0, 0.004, jumlah))
    tinggi = np.maximum(buka, tutup) * (1 + np.abs(rng.normal(0, 0.006, jumlah)))
    rendah = np.minimum(buka, tutup) * (1 - np.abs(rng.normal(0, 0.006, jumlah)))
    volume = np.round(rng.lognormal(16, 0.5, jumlah) / 100) * 100

    t = tutup.tolist()
    e12, e26 = ema_dari(t, 12), ema_dari(t, 26)
    garis = [math.nan if (math.isnan(a) or math.isnan(b)) else a - b for a, b in zip(e12, e26)]
    sinyal = ema_dari(garis, 9)
    histogram = [math.nan if (math.isnan(g) or math.isnan(s)) else g - s
                 for g, s in zip(garis, sinyal)]

    tengah = pd.Series(t).rolling(20).mean()
    sd = pd.Series(t).rolling(20).std(ddof=0)
    vol_rata = pd.Series(volume).rolling(20).mean()

    data = {
        "_cara_membuat": "python tool/acuan_indikator.py (lihat docstring skrip)",
        "masukan": {
            "tutup": bersih(t),
            "tinggi": bersih(tinggi.tolist()),
            "rendah": bersih(rendah.tolist()),
            "volume": bersih(volume.tolist()),
        },
        "sma5": bersih(sma(t, 5)),
        "sma20": bersih(sma(t, 20)),
        "ema12": bersih(e12),
        "ema26": bersih(e26),
        "rsi14": bersih(rsi_wilder(t, 14)),
        "macd_garis": bersih(garis),
        "macd_sinyal": bersih(sinyal),
        "macd_histogram": bersih(histogram),
        "atr14": bersih(atr_wilder(tinggi.tolist(), rendah.tolist(), t, 14)),
        "bb_tengah": bersih(tengah.tolist()),
        "bb_atas": bersih((tengah + 2 * sd).tolist()),
        "bb_bawah": bersih((tengah - 2 * sd).tolist()),
        "support20": float(rendah[-20:].min()),
        "resist20": float(tinggi[-20:].max()),
        "vol_vs_rata20": bersih((pd.Series(volume) / vol_rata).tolist()),
    }
    KELUARAN.parent.mkdir(parents=True, exist_ok=True)
    KELUARAN.write_text(json.dumps(data, indent=1), encoding="utf-8")
    print(f"Ditulis {KELUARAN} ({jumlah} bar)")


if __name__ == "__main__":
    main()
