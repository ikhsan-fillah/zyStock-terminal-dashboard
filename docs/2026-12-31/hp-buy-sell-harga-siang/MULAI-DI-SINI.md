# Mulai di sini

Paket BUY SELL, harga siang, dan notifikasi untuk app HP. 31 Des 2026.

## Cara menjalankan
1. Pastikan folder ini ada di `zyStock-terminal-dashboard\docs\2026-12-31\hp-buy-sell-harga-siang\`. Dari zip: ekstrak di folder `zyStock-terminal-dashboard`, letaknya sudah benar.
2. Buka Claude Code di folder `zyStock-terminal-dashboard`, sesi baru.
3. Tekan Shift+Tab sampai mode terima suntingan otomatis menyala, supaya tidak berhenti di tiap perubahan berkas. Perintah terminal tertentu masih bisa meminta izin.
4. Tempel prompt awal di bawah. Cukup sekali.

## Prompt awal
```
Kerjakan paket di docs/2026-12-31/hp-buy-sell-harga-siang/ sampai selesai.
Baca dulu aturan-umum.md di folder itu, lalu MULAI-DI-SINI.md untuk urutan tahapnya. Kerjakan berkas di
tahap/ berurutan dari 00-persiapan.md sampai 13-z2-perbaikan.md.
Jangan berhenti di tahap 0 atau di antara tahap, dan jangan meminta persetujuan tiap tahap: sesudah satu
tahap dikomit dan dicatat di progres.md, langsung buka tahap berikutnya.
Jangan menjalankan analyze, tes, atau build sebelum semua fitur M1 sampai M11 selesai. Semuanya
dijalankan di Z1, diperbaiki di Z2.
Hal yang meragukan jangan ditebak: catat di progres.md bagian PERLU DICEK, lewati bagian kecil itu, lalu
lanjut. Tetap dilarang: SQL, menulis ke Supabase, push, dan menambah paket.
Berhenti sesudah Z2 dengan laporan akhir.
```

## Bila sesi terputus
```
Lanjutkan paket di docs/2026-12-31/hp-buy-sell-harga-siang/. Baca aturan-umum.md dan progres.md, periksa
git log dan git status, lalu lanjut dari tahap yang belum selesai sampai Z2 tanpa berhenti.
```

## Sesudah Z2, dengan HP tersambung
```
Kerjakan docs/2026-12-31/hp-buy-sell-harga-siang/tahap/14-z3-hp.md bersama saya.
```

## Urutan tahap
| Berkas di `tahap/` | Isi | Acuan | Aturan |
|---|---|---|---|
| `00-persiapan.md` | Cabang, progres, cek nama | - | - |
| `01-m1-harga-siang.md` | Harga siang hidup di HP, logika murni | - | MU, MS, MD4, MD5, MN4 sampai MN8 |
| `02-m2-daftar-saham.md` | Daftar saham dan Ganti saham | 03 | MD |
| `03-m3-tab-ihsg.md` | Tab IHSG malam dan siang | 01, 02 | MI |
| `04-m4-peta-saring.md` | Peta panas dan Saring siang | 04, 05 | MP, MR |
| `05-m5-chart.md` | Delapan indikator, rentang, horizontal | 06, 06b, 07 | MC |
| `06-m6-tanda-neon.md` | Tanda BUY SELL dan neon | 06, 06b, 06c, 07 | MT |
| `07-m7-detail-fundamental.md` | Detail siang dan Fundamental | 06, 07 | ME |
| `08-m8-buy-sell.md` | BUY SELL dan Cara membaca | 08, 11 | MH, MJ |
| `09-m9-kartu-catatan.md` | Kartu potensi dan Catatan maju | 09, 10 | MK, MM |
| `10-m10-bergerak.md` | Saham bergerak | 12 | MG |
| `11-m11-notifikasi.md` | Notifikasi dan pengaturannya | 13, 14 | MN, MX |
| `12-z1-uji.md` | Analyze dan semua tes, dicatat | - | - |
| `13-z2-perbaikan.md` | Perbaikan, golden, build | semua | - |
| `14-z3-hp.md` | Uji di HP, bersama Ikhsan | - | - |

## Isi folder
| Berkas | Isi |
|---|---|
| `aturan-umum.md` | Aturan kerja semua tahap |
| `batasan-logika-…md` | Aturan bernomor: hitungan, teks, status |
| `rangkuman-…md` | Putusan, usulan, tautan artboard, keterbatasan |
| `peta-kode.md` | Nama dan letak fungsi yang sudah ada |
| `acuan/`, `potongan/`, `ukuran/` | Gambar, potongan gambar panjang, ukuran dan warna |
| `contoh/harapan_notifikasi.json` | Hasil yang diharapkan untuk tes notifikasi |

Aturan dan data contoh desktop yang dirujuk sudah ada di repo (`docs/2026-12-29/`, `docs/2026-12-30/`) setelah cabang dibuat dari `main`. Tidak ada SQL, paket Flutter, atau kunci baru.
