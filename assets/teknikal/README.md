# Aset tab Teknikal: DATA CONTOH

Tiga file di folder ini adalah **DATA CONTOH** untuk kartu edukasi tab Teknikal:

| File | Isi |
|---|---|
| `contoh_chart.json` | 21 kartu bentuk chart dan volume |
| `contoh_stoch_rsi.json` | 14 kartu Stoch RSI 14·14·3·3 |
| `contoh_macd.json` | 11 kartu MACD 12·26·9 |

## Asal data
- Harga dibuat oleh script Python di `docs/teknikal-edukasi/generator/` dengan seed tetap: gerak acak harian yang ditarik ke bentuk pola. Hasilnya selalu sama setiap kali dibuat ulang.
- Harga dan volume **tanpa satuan**. Ini **bukan harga pasar**, bukan data saham mana pun, dan tidak boleh dipakai sebagai harga, sinyal beli atau jual, atau bahan uji strategi.
- Tab Teknikal tidak membaca Supabase dan tidak memanggil layanan luar; hanya file ini.

## Cara membuat ulang
Ikuti `docs/teknikal-edukasi/generator/README.md` (urutan `gen7.py`, `gen_st2.py`, `gen_macd.py`, `tambah_teks.py`), lalu salin `contoh_*.json` dari `docs/teknikal-edukasi/aset-contoh/` ke folder ini.

**Jangan menyunting JSON dengan tangan.** Field `acuan` (nilai indikator acuan Python) dan `lingkaran` (indeks persilangan) dihitung dari harga. Tes paritas (`test/features/teknikal/paritas_indikator_test.dart`) memastikan app menghitung nilai yang sama dengan `stochRsi` dan `macd` di `lib/core/indikator/indikator.dart`.
