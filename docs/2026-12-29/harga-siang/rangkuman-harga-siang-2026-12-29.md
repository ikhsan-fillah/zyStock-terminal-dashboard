# Rangkuman: harga siang di IHSG, Saham bergerak, dan Fundamental

29 Des 2026. Paket 3 dari 3. Kanvas: https://claude.ai/artifact/5eusEmVVVYphToKiGd5cvg (1d IHSG siang, 1e Saham bergerak, 6b Fundamental siang, 2b tab Fundamental).

Data, status, dan jam harga sudah dibuat paket `buy-sell`. Paket ini hanya memasangnya di halaman yang tersisa dan menambah satu halaman.

## Putusan Ikhsan (WIB)
| Waktu | Putusan | Batasan |
|---|---|---|
| 29 Des 15.26 | Paket BUY SELL dan Catatan maju lama diganti, digabung dengan harga siang supaya tidak dikerjakan dua kali; analyze dan tes penuh hanya di akhir tiap paket | semua |
| 29 Des 15.17 | Desain desktop harga siang ("gila mantap") | acuan |
| 29 Des 15.19 | Fundamental mengikuti app terbaru | FS1 sampai FS7 |
| 29 Des 14.25 | PBV, PER, kapitalisasi, dividend yield ikut harga siang; ROE, DER, margin, EPS, BVPS, Jenuh bawah, peringkat, ML tetap | FS1, LS1 |
| 29 Des 13.38 | Batas 3%; isi per arah | LS9, LS10 |
| 29 Des 11.47 | Satu halaman berisi saham yang bergerak dengan pilihan persen; 2, 5, 10% | LS8 sampai LS11 |

Halaman Fundamental (6b) digambar sesudah pujian 15.17 WIB dan belum dikomentari Ikhsan. Dianggap ikut disetujui dari pesan 15.26 WIB.

## SQL 035, sudah diterapkan
Pencatat harga siang semula hanya mengambil saham, sehingga IHSG tidak punya harga siang, padahal gambar menampilkannya. `sql/035_ihsg_siang.sql` menambah satu permintaan `^JKSE` per putaran dengan mengganti isi dua fungsi pencatat. **Disetujui dan diterapkan Ikhsan 29 Des 2026.** Tanpa ini angka dan chart IHSG tetap "Penutupan 28 Des", sedangkan saham-sahamnya tetap siang.

Diuji di Postgres 16 percobaan dengan tiruan `pg_net`: IHSG tersimpan dengan persen yang benar, saham lain tidak berubah, simbol salah ditolak, hak akses tetap.

## Tidak termasuk
Notifikasi dan pengaturan di HP, serta desain HP. Tulisan "batas notifikasi HP" pada tombol 3% belum dibuat.

## Yang perlu diketahui
Saham bergerak menunjukkan gerak, bukan sinyal. Pada uji, sesudah naik melewati batas alarm harga rata-rata justru turun 0,5% sampai 1% sampai tutup.

## Belum diuji
Kode app belum ada. `contoh/harapan_bergerak.json` dibuat dari harga nyata 29 Des 13.38 WIB dan jumlahnya sama dengan kanvas.
