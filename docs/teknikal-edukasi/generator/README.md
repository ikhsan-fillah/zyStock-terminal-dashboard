# Generator data contoh tab Teknikal

Script Python (3.10+, tanpa paket tambahan) yang membuat grafik contoh di kanvas desain sekaligus file JSON di `../aset-contoh/`.
Semua data adalah **DATA CONTOH** dengan seed tetap, bukan harga pasar.

Urutan menjalankan (dari folder ini):

```
python3 gen7.py        # Chart, 21 kartu   -> Pola.dc.html + contoh_chart.json
python3 gen_st2.py     # Stoch RSI, 14     -> Rsi.dc.html + contoh_stoch_rsi.json
python3 gen_macd.py    # MACD, 11          -> Macd.dc.html + contoh_macd.json
python3 tambah_teks.py # salin pengantar, panel Sumber, catatan kaki dari HTML ke JSON
```

Lalu `python3 gen_tab.py`: menulis artboard 7e `TabTeknikal.dc.html` dan artboard 7b, 7c, 7d yang sudah dibungkus kerangka app ke `keluaran/` (Pola, Rsi, Macd). File Pola/Rsi/Macd.dc.html di folder ini tetap mentah karena menjadi masukan `gen_tab.py` dan `tambah_teks.py`.

Lalu salin `contoh_*.json` ke `assets/teknikal/`. `gen_st2.py` butuh ±1 menit karena mencari contoh divergensi yang memenuhi syarat.
File pendukung: `gen6.py` (daftar bentuk dan teks), `gen_rsi.py` dan `gen_st.py` (fungsi RSI, Stoch RSI, dan bantuan), `ekspor.py` (format JSON), `gen_tab.py` (artboard gabungan 7e, tidak dibutuhkan app), `silang.py` (crosshair per kartu di artboard 7b sampai 7e, dipanggil `gen_tab.py`), dan `skala.py` (skala harga log tetap, sama untuk semua kartu; nilainya ditulis ke JSON sebagai `skalaLog` dan `tengahLog`).

Jangan menyunting JSON dengan tangan. Field `acuan` dan `lingkaran` dihitung dari harga, jadi isi kartu diubah lewat script.
