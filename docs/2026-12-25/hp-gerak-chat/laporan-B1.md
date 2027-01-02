# Laporan B1 — menu busur

27 Des 2026. Cabang `fitur/chat-hp-20261227` (belum di-push).

## Selesai

- Tahan tombol Tanya 280 ms membuka busur: Cari saham, Minta analisa, Tanya Claude, butir 60 px pada jarak 150 px, tirai 0,7 (BS1). Ketuk biasa tetap membuka chat.
- Jari yang masih menempel bisa meluncur ke butir; yang terdekat dalam 46 px disorot ungu dengan satu getar; lepas di butir menjalankannya, lepas di tempat lain membiarkan busur terbuka (BS2).
- "Cari saham" membuka lembar Cari. "Minta analisa" menggulir Detail ke bagian analisa saham terpilih; bila yang terpilih IHSG, lembar Cari dibuka dulu. "Tanya Claude" membuka chat (BS3).
- Tutup: tirai, tombol kembali, atau tombol Tanya. Pembaca layar: aksi "Buka menu pintas" pada tombol Tanya (BS4).

Berkas baru: `lib/core/seluler/busur.dart`, `lib/features/seluler/menu_busur_hp.dart`. Diubah: tombol Tanya, Detail (`/detail?analisa=1`), router.

## Tes

- `test/core/seluler/busur_test.dart`: letak dan butir tersorot sama dengan `contoh/gerak.json`.
- `test/features/seluler/menu_busur_hp_test.dart` dan `busur_dock_hp_test.dart`: daftar kasus tahap B1.
- Tangkapan layar dibandingkan dengan artboard 46, juga 360 dengan teks 200%.
- `flutter analyze` bersih; tes bagian HP (1.157) lulus. Tes penuh dijalankan sekali di akhir.

## Tidak dikerjakan

- Belum dicoba di HP sungguhan (rasa tahan 280 ms dan getar).

## Beda dari gambar dan tambahan

- Setelah "Cari saham" memilih kode, Detail dibuka (USULAN; batasan hanya menyebut lembar Cari).
- Menu busur hanya ada bila tombol Tanya ada, yaitu bila fitur chat tersedia.

## PERLU DICEK

- "Minta analisa" menggulir sekali saat Detail tampil. Bila data di atas bagian itu baru datang sesudahnya (jaringan lambat), bagiannya bisa bergeser sedikit ke bawah.
