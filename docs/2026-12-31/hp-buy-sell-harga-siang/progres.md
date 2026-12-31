# Progres
Cabang: `fitur/hp-buy-sell-harga-siang-20261231` (dari `origin/main` 9270b8d) | Folder kerja: repo utama | Tes sebelum paket: 4.853 dijalankan, 13 dilewati, 3 golden IHSG gagal saat itu lalu dibetulkan (`docs/2026-12-29/harga-siang/hasil-uji.md`)

| Tahap | Status | Commit | Tes yang ditulis (belum dijalankan) |
|---|---|---|---|
| 0 | selesai | (commit ini) | - |
| M1 | selesai | `git log --grep "^m1:"` | daftar_saham_test, notifikasi_bursa_test, harga_siang_hp_test |
| M2 | selesai | `git log --grep "^m2:"` | daftar_saham_hp_test (tes lama yang mencari 'Watchlist saya'/'saham pilihan' disesuaikan di Z2) |

## Keputusan kecil yang saya ambil
- 0: peta-kode.md diperiksa dengan skrip, 443 nama masih ada.
- Tinjauan memakai pemeriksaan diri (aturan-umum 7), tanpa subagen.
- M1: MN13: saat batas diganti, pasangan lama tetap tercatat dan yang sudah lewat batas baru ditambahkan tanpa dikirim.
- M1: MN10: gugur sendirian berjudul 'BUY/SELL sementara gugur' (dua sisi: 'Tanda sementara gugur'); bila berbarengan dengan gerak, judul gerak dipakai.
- M1: Tarik untuk menyegarkan dan akhir sesi juga membuang provider data BUY SELL.
- M2: Halaman Daftar saham dibuat sebagai rute /ihsg/saham (sesuai tabel berkas tahap), bukan lembar; tombol tutup di kanan atas seperti gambar 03.
- M2: Malam: urutan dan ringkasan memakai ubah penutupan server (v_orbit_harian) untuk semua saham; harga dan persen di baris dari kartuSahamProvider supaya bar hanya dibaca baris yang terlihat.
- M2: Ganti saham: hanya bagian chip 'Watchlist saya' yang diganti segmen dan chip daftar; Disematkan, daftar watchlist, dan universe dibiarkan.
- M2: Keanggotaan di bawah kode: 'Broker' atau 'Watchlist', yang bukan daftar yang sedang dibuka.

## PERLU DICEK

## Belum dikerjakan dan alasannya
