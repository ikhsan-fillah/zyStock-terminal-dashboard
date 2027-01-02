# Laporan D7: Detail saham, baris 1

Tanggal: 28 Desember 2026. Cabang `fitur/desain-desktop-20261228`. DD60 sampai DD66.

## Selesai

- Baris 1 setinggi 559 (592 dikurangi `tinggiBarisTanda` = 33 di `layar_detail.dart`; paket BUY SELL tinggal mengembalikannya). Kolom 280 | chart melar | 370.
- Perbesar/Kecilkan menambah 190 px; panel saham bisa ditutup dan chart melebar menjadi 1052.
- Toolbar chart satu baris 39 px; di lebar sempit deretan indikator digulir mendatar, tombol ujung tetap.
- Nilai B T R P, volume, dan MA satu baris di atas grafik. Saat kursor di grafik, MA mengikuti hari itu dan kiri berganti nilai Stoch RSI dan MACD (O H L C-nya ada di keterangan kursor).
- Panel kanan bertab Teknikal dan Broker summary, diingat selama app terbuka. Sel Sinyal di bar saham membuka tab Teknikal. Isi Broker summary tidak diubah.
- Panel saham: tinggi baris 32, kolom Kode, Label, 20 hari, Tutup, Ubah, ★, B.

## Tabel cocok (1440 px, zoom 100%)

| Elemen | Kanvas | App | Hasil |
|---|---|---|---|
| Panel saham | x6 y138 280×592 | x6 y138 280×559 | sama (DD60) |
| Panel chart | x292 766×592 | x292 766×559 | sama (DD60) |
| Panel kanan | x1064 370×592 | x1064 370×559 | sama (DD60) |
| Perbesar (06b) | tinggi 782 | 749 | sama (DD60) |
| Panel saham tertutup (06h) | chart 1052 | 1052 | sama |
| Toolbar | 39; 30H sampai MACD, Perbesar | 39; ditambah **Gap** sesudah Fibo | beda: Gap tidak digambar, dipertahankan (DD6). Jarak antar-chip 3 (kanvas 4) dan pemisah 5 (kanvas 8) supaya semua muat |
| Baris "Tanda" 33 px | ada | tidak ada | milik paket BUY SELL (DD60) |
| Baris nilai | B T R P Vol, MA20, MA50 | ditambah BB, "n hari bursa", tag HARGA, sumber · tanggal · EOD | beda (DD6). Yang tidak muat di baris disembunyikan utuh, bukan terpotong |
| Tinggi area grafik | 494 | 494 (478 bila baris nilai dua baris) | sama |
| Judul panel saham | "Watchlist · 12 saham · Broker 4/10" | "Saham" + "+ Tambah", chip Semua, Watchlist, Broker | beda: DD62 (hasil paket Watchlist) |
| Isian Kode di panel saham | selalu tampil | dibuka lewat "+ Tambah" | tidak diubah (DD62) |
| Kolom panel saham | Kode, Label, 20 hari, Tutup, Ubah, B | 36, 33, 38, melar, 62, ★ 20, B 22 | beda: ★ (WL7); Ubah dan Label memakai 11 px |
| Tab panel kanan | Teknikal, Broker summary | sama, ditambah tag HARGA dan tombol Tanya di kanan | sama |
| Sinyal dan komponen | tag, dua kolom baris 22 | sama | sama |
| Indikator | baris 33 | baris 33; kata penjelas ("di bawah MA20") tetap ada | beda: DD6 |
| MA20 / MA50 | nilai "5.935 / 5.557" | sama | sama |
| Support dan resist | dua baris "5.575 ×4" | sama | sama |

Gambar: `hasil/D7/`.

## Tempat baru (DD99)

| Elemen | Dulu | Sekarang |
|---|---|---|
| Tombol Tanya saham | kepala panel Chart | kepala panel kanan |
| Tag jenuh bawah | di samping harga | awal baris nilai di atas grafik |
| Tag status harga | kepala Chart dan Teknikal | kepala panel kanan (tab Teknikal) dan baris nilai |
| Pemilih keadaan broker (debug) | di atas baris 1 | dasar halaman, kiri (kanan tertutup tombol chat) |
| "< Watchlist" | teks di judul chart | tombol ikon di ujung kiri toolbar |

## Tes

- Baru: `test/desain/detail_test.dart` (17 tes: letak 06, 06b, 06h; 1080 sampai 1920; toolbar; hover dan zoom; tab kanan; keadaan gagal, sedikit bar, harga enam digit).
- Diperbarui mengikuti tata letak baru: `layar_detail`, `panel_saham`, `watchlist_jenuh`, `kepala_chart_sempit`, `panel_status`, `tombol_tanya`, `alur_menyeluruh`, `bar_saham`.
- `kepala_chart_sempit_test` sebenarnya sudah gagal sejak D5 (mencari judul harga di halaman IHSG). Folder `test/features/detail` tidak saya jalankan di D5 dan D6.
- Golden `detail_segar`, `detail_basi`, `detail_kosong` diperbarui.
- `flutter analyze` bersih; golden, `test/desain`, `test/features/{detail,shell,utama,watchlist,chat,orbit}` hijau.

## Tidak dikerjakan

- Baris "Tanda" dan BUY/SELL di chart (paket BUY SELL).

## PERLU DICEK

1. Di tab Broker summary, tag status harga tidak ada di kepala panel (tetap ada di baris nilai bila bukan segar, dan di bar status).
2. USULAN: tombol × saham backfill kini di kolom Ubah (saham backfill tidak punya angka ubah).
3. Kolom Label memuat ▲ ▼ Big player, ↗ ↘, lalu simbol jenuh (▲ ▼ tidak digambar di kanvas).
