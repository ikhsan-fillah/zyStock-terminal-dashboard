# Laporan D12: Fundamental

Tanggal: 29 Desember 2026. DD89 sampai DD91.

## Selesai

- Bar identitas dan enam angka kunci, tinggi 94 (DD89). Semua keterangan lama (sumber, "dihitung dari penutupan", PERKIRAAN, HARGA BASI) tetap ada.
- "Laba dan pendapatan, 8 kuartal" (melar) | "Valuasi dan profitabilitas" 400, tinggi 424. Perubahan laba setahun memakai rumus `teksYoy` yang sudah ada. Garis margin pindah ke bawah batang, warna aksen.
- Panel Kepemilikan (donat) digabung ke "Pemegang saham di atas 1%" (DD90); enam angka lama tetap ada.
- Panel baru "Kelengkapan laporan" 560 (data yang sudah ada saja).
- Strip "Keterangan data" tetap di bawah (DD91), kalimat "tidak ada label bagus atau mahal, dan tidak ada skor" ditambahkan di Valuasi.
- Rumus dan permintaan data tidak diubah.

## Tabel cocok (1440 px)

| Elemen | Kanvas | App | Hasil |
|---|---|---|---|
| Bar identitas | 1428×94 | sama | sama |
| Grafik · Valuasi | 1022×424 · 400×424 | sama | sama |
| Pemegang · Kelengkapan | 862×350 · 560×350 | sama | sama |

Diuji di `test/desain/fundamental_test.dart`, juga 1080, 1280, dan 1920 tanpa overflow. Gambar: `hasil/D12/`.

## Beda dari kanvas

- Nama perusahaan dan sektor tidak ada di data app, jadi hanya kode yang ditulis.
- Chip saham ber-B dan simulasi status (debug) tetap di atas bar identitas (DD6).
- Sumbu "Rp miliar" tidak ditulis: angka memakai satuan ringkas app (B, T).
- Penanda skala memakai gambar lama (garis dan balok), bukan bilah terisi.
- Di bawah sekitar 1360 px, Pemegang dan Kelengkapan dibagi proporsional (U).

## PERLU DICEK

1. Nama perusahaan dan sektor butuh sumber data baru kalau mau tampil seperti kanvas.
2. Keterangan sumber kuartal pada data contoh berbunyi "- · 2024-Q4 ..." karena data contoh tidak punya nama sumber (bukan perubahan tahap ini).
