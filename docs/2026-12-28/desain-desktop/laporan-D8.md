# Laporan D8: Detail saham, sub tab

Tanggal: 28 Desember 2026. Cabang `fitur/desain-desktop-20261228`. DD67 sampai DD73.

## Selesai

- Bilah sub tab 38 px (DD67), huruf 13, garis bawah 2 px pada tab aktif. Keterangan Jenuh bawah diberi ", bukan sinyal beli" (DD68).
- Broker (DD69): tata letak sudah cocok; judul Big player dan Net per hari memuat kode saham; jarak Net per hari disetel sehingga panel 539.
- Analisa (DD70): panel Analisa swing disusun seperti kanvas (tanggal, arah dan hasil, empat level, keyakinan, R:R, donat, tombol). Di lebar sempit, Analisa swing dan ML menyempit sebanding supaya Berita tetap 320 px (sebelumnya meluap di 1080).
- Fundamental (DD71): angka di sel bergaris. Bilah gulir tak perlu di dua panel ringkas diperbaiki (penyebabnya judul 33 px sejak D1).
- Teknikal saham (DD72): baris ringkasan 46 px, sembilan kartu 272 px dalam tiga kolom; dua kolom di bawah jendela 1280. Tiap kartu punya "Rincian" untuk isi lengkap.
- Jenuh bawah (DD73): lebar 392 | 544 | 480 di 1440 sudah cocok; logika JB dan HJ tidak disentuh.

## Tabel cocok (1440 px; y dikurangi 33 seperti D7)

| Elemen | Kanvas (x, y, ukuran) | App | Hasil |
|---|---|---|---|
| Bilah sub tab | 6, 736, 1428×38 | sama | sama |
| Big player · Flow · Net | 500×420 · 922×420 · 1428×539 | sama | sama |
| Analisa swing · ML · Berita | 480 · 420 · 516, tinggi 420 | sama | sama |
| Fundamental · Profil | 862 · 560 | sama | sama |
| Ringkasan teknikal | 1428×46 | sama | sama |
| Kartu teknikal | 472×272, tiga kolom | sama | sama |
| Kondisi · Syarat · Riwayat | 392 · 544 · 480 | sama | sama |

Diuji di `test/desain/sub_tab_test.dart` (juga 1080, 1280, 1920 tanpa overflow). Gambar: `hasil/D8/`.

## Beda dari kanvas, dengan alasan

- Kartu teknikal: tiga baris diambil dari data yang sudah ada (ukuran kondisi pertama, lalu "Juga"), bukan baris seperti di kanvas, karena angka itu (mis. "Posisi terhadap nol") tidak dihitung app (DD8).
- Grafik kartu memakai painter yang sama, diciutkan ke 154 px; harga dan volume tetap digambar di kartu Stoch RSI dan MACD; legenda ada di "Rincian".
- Ringkasan teknikal menambah "? Data kurang", "Rincian kondisi", tanggal dan status data; peringatan EDUKATIF tetap di bawah (DD6).
- Analisa swing: tag MANUAL, donat, tautan kalimat permintaan, dan keterangan tombol salin tetap ada (DD6). Kalimat catatan hasil seperti contoh kanvas tidak ada datanya.
- Label angka Fundamental tetap huruf biasa (sama dengan halaman Fundamental).
- ML dan Berita tetap menulis kode di judul sebagai "· BBCA".

## Tes

- Baru: `test/desain/sub_tab_test.dart`.
- Diperbarui: `halaman_teknikal_saham_test` (tata letak baru), `layar_swing_test` (panel ringkas), `layar_detail_test` (bilah 38, tinggi tab), `tab_jenuh_bawah_test` (satu baris keterangan).
- Golden `detail_*` diperbarui. `flutter analyze` bersih.

## PERLU DICEK

1. Perintah D8 meminta tes JB lama tetap hijau tanpa diubah, tetapi DD68 mengubah keterangan tab. Saya ikuti DD68 dan mengubah satu baris di `tab_jenuh_bawah_test`.
2. USULAN: tombol "Analisa dengan Claude" kini juga ada di sub tab Analisa. Sesudah ditekan, halaman Analisa swing terbuka supaya konfirmasinya terlihat. Claude tidak berjalan tanpa konfirmasi.
3. USULAN: kalimat permintaan disembunyikan di balik "Lihat kalimat permintaan" supaya panel tetap 420.
4. USULAN: Berita minimal 320 px di lebar sempit.
5. Jenuh bawah: di selain 1440, app melebarkan Syarat (Riwayat tetap 480); DD73 menulis Riwayat yang melar. Tidak saya ubah karena tes JB mengunci 480.
