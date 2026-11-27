# Aset tab Teknikal: DATA CONTOH

Sembilan file di folder ini adalah **DATA CONTOH** untuk kartu edukasi tab Teknikal:

| File | Versi format | Isi |
|---|---|---|
| `contoh_chart.json` | 1 | 21 kartu bentuk chart dan volume |
| `contoh_stoch_rsi.json` | 1 | 14 kartu Stoch RSI 14·14·3·3 |
| `contoh_macd.json` | 1 | 11 kartu MACD 12·26·9 |
| `contoh_candlestick.json` | 2 | 14 kartu pola candlestick |
| `contoh_ma.json` | 2 | 10 kartu MA20 dan MA50 |
| `contoh_bav.json` | 2 | 10 kartu Bollinger, ATR, dan volume |
| `contoh_sr_pivot.json` | 2 | 10 kartu support dan resist pivot |
| `contoh_fibo.json` | 2 | 10 kartu Fibonacci retracement |
| `contoh_mtf.json` | 2 | 8 kartu harian dan mingguan (dua grafik per kartu) |

Format versi 1 dibaca `lib/features/teknikal/model_contoh.dart`, versi 2 oleh `model_contoh_v2.dart`.

## Asal data
- Harga dibuat oleh script Python di `docs/teknikal-edukasi/generator/` dengan seed tetap: gerak acak harian yang ditarik ke bentuk pola. Hasilnya selalu sama setiap kali dibuat ulang.
- Harga dan volume **tanpa satuan**. Ini **bukan harga pasar**, bukan data saham mana pun, dan tidak boleh dipakai sebagai harga, sinyal beli atau jual, atau bahan uji strategi.
- Tab Teknikal tidak membaca Supabase dan tidak memanggil layanan luar; hanya file ini.

## Cara membuat ulang
- Versi 1: ikuti `docs/teknikal-edukasi/generator/README.md` (urutan `gen7.py`, `gen_st2.py`, `gen_macd.py`, `tambah_teks.py`).
- Versi 2: jalankan `gen_sr_fibo.py`, `gen_candle.py`, `gen_ma.py`, `gen_bav.py`, `gen_mtf.py` di folder generator (lihat `docs/teknikal-edukasi/implementasi-sub-tab-baru-2026-11-27.md` bagian 1).

Sesudahnya salin `contoh_*.json` dari `docs/teknikal-edukasi/aset-contoh/` ke folder ini.

**Jangan menyunting JSON dengan tangan.** Field `acuan` (nilai indikator acuan Python) dan `lingkaran` dihitung dari harga. Tes paritas di `test/features/teknikal/` memastikan app menghitung nilai yang sama dengan fungsi di `lib/core/indikator/`.
