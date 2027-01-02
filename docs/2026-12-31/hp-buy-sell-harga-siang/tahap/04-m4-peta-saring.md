# M4. Peta panas dan Saring siang

Aturan: MP1 sampai MP5, MR1, MR2. Acuan 04 sampai 04e, 05 sampai 05d.

## Berkas
`data_peta_panas.dart`, `layar_peta_panas.dart`, `panel_peta_panas_ihsg.dart`, `data_saring.dart`, `layar_saring.dart`, `panel_saring_ihsg.dart`, `lib/core/seluler/peta_panas.dart`, `lib/ui/tema_seluler/warna_peta_panas.dart`.

## Langkah
1. Harga siang digabung di `dataPetaPanasProvider`: persen dari `ubahSiang(harga)` bila `pakaiHargaSiang` benar, bila tidak dari penutupan seperti sekarang. Keadaan saham (belum transaksi, belum terambil) dari `keadaanSaham`, atau pakai hasil `gabungPemindai`. Jangan membuat aturan baru.
2. Tambah keadaan pada `KotakPeta` (belum terambil, janggal) dengan nilai bawaan, supaya pemakai lama tidak berubah.
3. Penghitung sembilan batang diletakkan di `warna_peta_panas.dart` atau berkas fitur HP, **bukan** `lib/core`, karena memakai `TingkatPetaPanas`.
4. Saringan tingkat adalah keadaan halaman; ganti daftar melepasnya, dan pencarian tetap jalan bersamanya.
5. Daftar di Peta panas: Broker, Watchlist, Semua dari M2. Bawaannya Semua seperti sekarang (U), tidak mengikuti pilihan Daftar saham. Saringan "Saham B" yang sudah ada dipertahankan.
6. Saring: label dan hitungannya tidak disentuh; hanya harga, persen, dan urutan Naik/Turun memakai harga siang.

## Jebakan
- Ada DUA `enum FilterPeta`: `lib/core/pemindai/pemindai.dart` (desktop) dan `lib/core/seluler/peta_panas.dart` (HP). HP memakai yang kedua.
- `KotakPeta.persenTampil` sudah dibulatkan; hitung naik/turun dari situ supaya sama dengan angka yang terbaca.
- Panel Jenuh bawah dan Kategori broker di halaman Saring tetap ada walaupun tidak ada di gambar.
- Tahan ubin tetap membuka Intip.

## Tes yang ditulis
Jumlah batang + belum ada + janggal = jumlah saham; ketuk, ketuk lagi, ganti daftar; batang 0 tidak bisa diketuk; janggal netral; label Saring tidak berubah saat harga siang berubah; malam sama dengan sebelumnya.
