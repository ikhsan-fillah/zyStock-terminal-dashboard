# Hasil uji paket harga siang (30 Des 2026)

Cabang `fitur/harga-siang-20261229`. Belum di-push.

## Angka

- `flutter analyze`: bersih.
- `flutter test` penuh: 4.853 tes dijalankan, 13 dilewati, 3 gagal. Ketiganya golden IHSG,
  berubah karena paket ini; gambarnya diperiksa lalu diperbarui, dan folder `test/golden`
  lulus (43).
- Sesudah itu ada satu perbaikan kecil di Fundamental (alasan "-" saat tanpa data, jarak
  panel Valuasi) dengan satu tes baru. Yang dijalankan ulang hanya `test/features/fundamental`,
  `test/features/detail`, dan `test/golden`: 365 lulus. Suite penuh tidak diulang.
- Jumlah tes: perkiraan di laporan-0 4.832, ditambah 22 tes baru paket ini.
- Golden yang diperbarui: `ihsg_segar.png`, `ihsg_kosong.png`, `ihsg_basi.png` (keterangan
  penutupan di angka IHSG, sel "Watchlist bergerak 3%", keterangan asal harga di Pemindai).
- Build release: jadi (30 Des 10.33), `build/windows/x64/runner/Release/zystock.exe`.
  Sel strip baru ada di `data/app.so`. Belum dijalankan.

## Selesai

- H1: tab IHSG memakai harga siang (LS1 sampai LS7).
- H2: halaman Saham bergerak (LS8 sampai LS14).
- H3: rasio harga di Fundamental dan sub tab Detail memakai harga siang (FS1 sampai FS5).

## Yang perlu diketahui

- Tes `harapan_bergerak.json`: daftar Watchlist 39 saham tidak ada di data contoh, jadi
  Watchlist di tes = saham yang disebut berkas harapan. Sisi, urutan, dan batas tiap saham
  diperiksa; saham di luar daftar itu tidak teruji.
- FS2 menyebut HP, analisa B, chat, dan ML memakai `hargaAcuanProvider`. Kenyataannya hanya
  Fundamental desktop yang memakainya.
- Baris "Harga siang" di Status data ikut terbaca oleh chat, karena chat membaca
  `statusDataIhsgProvider`.
- FS7: tata letak Fundamental tidak diubah, hanya ditambah baris keterangan. Sub tab Detail
  tidak dibandingkan per piksel dengan acuan 04.
- Paket ini tidak menaikkan versi.

## Belum diuji

- Data live di aplikasi sungguhan (Z2).
- Lima status Saham bergerak lewat tampilan: hanya `segar` dan `kosong` yang punya tes widget.
