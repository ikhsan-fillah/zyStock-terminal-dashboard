# Rangkuman: tab BUY SELL, Calon hari ini dan Catatan maju

29 Des 2026. Paket 2 dari 3. Menggantikan `docs/2026-12-28/catatan-maju/`. Kanvas: https://claude.ai/artifact/5eusEmVVVYphToKiGd5cvg (10d BUY SELL siang, 10b Catatan maju, K5, K6).

## Putusan Ikhsan (WIB)
| Waktu | Putusan | Batasan |
|---|---|---|
| 29 Des 15.26 | Paket BUY SELL dan Catatan maju lama diganti, digabung dengan harga siang supaya tidak dikerjakan dua kali; analyze dan tes penuh hanya di akhir tiap paket | semua |
| 29 Des 15.17 | Desain desktop harga siang ("gila mantap") | acuan |
| 29 Des 11.21 | Catatan maju tetap dari penutupan | CM38 |
| 28 Des 10.13 | SQL 030 disetujui, diterapkan 10.16 | CM3 |
| 27 Des 22.09 dan 22.14 | Angka per saham, klik gabungan; di bawah Rp50 tanpa persen | CM9, CM11 |
| 27 Des 21.33 | Pencatatan otomatis, potensi awal tidak hilang, machine learning ditunda tetapi diingatkan | CM14, CM15, CM29 |

USULAN: 15 hari bursa, batas 30 dan 300 catatan, Rp5 miliar, nama rute, dan yang bertanda (U).

## Isi
**Calon hari ini** dibuat langsung dalam bentuk siangnya: "Sementara hari ini" di atas, "Calon tadi malam" di bawah dengan yang gugur dipisah, kartu di kanan. Tanpa harga siang, halaman yang sama kembali ke penutupan. **Catatan maju** tidak berubah dari paket lama dan tidak ikut harga siang.

## SQL 034, sudah diterapkan
"Sementara hari ini" berisi semua saham sekaligus. App tidak memuat riwayat 155 saham, jadi titiknya harus disiapkan server (K3). `calon_harian` tidak cukup, karena baru memuat titik sesudah berumur 1 hari, sedangkan tanda sementara justru titik yang baru berumur 1 hari malam nanti.

`sql/034_titik_siang.sql`: satu tabel kecil, dua fungsi, satu jadwal 21.46 WIB. Hanya membaca `watchlist` dan `price_history`. Pengguna login hanya bisa membaca. **Disetujui dan diterapkan Ikhsan 29 Des 2026.** Isi pertamanya 48 titik untuk 28 Des: 43 saham yang ada di data percobaan muncul semua dengan titik yang sama, 5 lainnya saham yang tidak ada di data percobaan. Tanpa ini halaman tetap jalan; hanya bagian "Sementara hari ini" yang menulis "belum tersedia".

Diuji di Postgres 16 percobaan dengan harga nyata 147 saham, 7 tanggal: 270 titik, semuanya sama dengan hitungan acuan. Sekitar 1 detik per malam. Hak akses: login bisa membaca, tidak bisa mengubah atau memanggil fungsinya; tanpa login ditolak. Jadwal malam pertamanya 29 Des 21.46 WIB, belum terlihat hasilnya saat berkas ini ditulis.

## Beda dari gambar
Kotak Saham terkuat di kanvas menulis bahwa SELL bisa muncul sementara. Daftarnya untuk semua saham butuh hitungan server di jam bursa, jadi SELL sementara hanya tampil di chart Detail dan kalimatnya disesuaikan (CM12).

## Hasil uji yang masih berlaku (SQL 030)
45 malam dibanding hitungan acuan: 649 dari 649 catatan sama; pembanding 419 catatan beda 0. Malam pertama terjadwal 28 Des 21.42 WIB berhasil: 154 saham, 12 catatan lahir. Angka server sebagian berbeda dari contoh desain karena riwayat server mulai November 2021; angka server yang dipakai.

## Belum diuji
Kode app belum ada. Apakah sinyalnya menguntungkan justru yang sedang dicatat; isi `contoh/` adalah hitungan mundur dan tidak boleh dipakai sebagai hasil.
