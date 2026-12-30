# Laporan G15: geser analisa ulang

26 Desember 2026, cabang `fitur/hp-gerak-chat-20261225`. Belum di-push. Tidak ada SQL, tidak ada paket baru (tanpa `Dismissible` atau `flutter_slidable`).

## Selesai

- **GB1.** Komponen `GeserBaris`: ditarik ke kiri, ikon dan label di belakangnya membesar; jadi bila lewat 42% lebar atau dijentik lebih dari 900 px per detik; ke kanan hanya karet 30 px; satu getar `jadi` saat lewat ambang.
- **GB3.** Baris "Perlu keputusan": panel lavender "Analisa ulang", baris kembali ke tempatnya, lalu lembar konfirmasi server. Sesudah terkirim: "Analisa ulang MMIX dikirim". Selagi permintaan saham itu berjalan, barisnya tidak bisa digeser.
- **GB4.** Hanya satu baris terbuka. Watchlist tidak dipasangi isyarat.
- **GB5.** Pembaca layar mendapat aksi "Analisa ulang". Tombol "Analisa ulang" di bawah tiap baris dihapus, sesuai artboard 23a; tombol di Detail tetap ada.
- **GB6.** Gulir tegak tidak membuka baris.

## Tes

- `geser_baris_hp_test.dart` (8 tes), `geser_baris_test.dart` (rumus).
- `flutter analyze` bersih, `flutter test` penuh: 4.214 lulus.

## Beda dari gambar

- Judul bagian tetap "Lihat semua N", tanpa keterangan "geser untuk ulang" (itu teks halaman contoh 47; artboard 23a tidak punya).
- Panel "Hapus" dan baris yang keluar lalu menutup (GB2) dikerjakan bersama riwayat chat (C4).
- Isyarat tidak dipasang di lembar "Lihat semua".

## PERLU DICEK

- Tanpa tombol di bawah baris, tidak ada petunjuk di layar bahwa baris bisa digeser. Bila ingin ada, bilang teksnya.
- GB5 menyebut "tombol yang sudah ada di Rincian", tetapi layar Rincian tidak punya tombol analisa ulang (ketukan baris membuka Rincian). Sekarang tombolnya hanya ada di tab Detail. Mau saya tambah di Rincian?
- Rasa geser dan getarnya belum dicoba di HP sungguhan.
