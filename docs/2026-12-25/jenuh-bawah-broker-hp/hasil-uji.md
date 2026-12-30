# Hasil uji: Jenuh bawah dan Broker di app HP (26 Des 2026)

Cabang `fitur/jenuh-bawah-broker-hp-20261225`, kode sampai `e61060d` (H5). Belum di-push.

**Uji di HP sungguhan dengan data live BELUM dilakukan.** Butuh Ikhsan, HP, dan login. Yang lulus di bawah hanya yang bisa dibuktikan di laptop dengan data contoh.

## Yang sudah diperiksa di laptop

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` | Bersih |
| `flutter test` | 3.986 tes lulus (awal pekerjaan: 3.881) |
| Build APK arm64 rilis | Jadi, 22,9 MB, versi 0.9.0, versionCode 2003, Android 7.0 ke atas |
| Tanda tangan | Sama dengan APK `b6de917` (SHA-256 sertifikat `7e9f059e…89db13`). Konfigurasi tanda tangan tidak diubah |
| Rahasia di isi APK | Dicari `service_role`, JWT, kunci Google, kunci Anthropic, `sb_secret_`: tidak ada yang cocok (409 berkas) |

- APK: `C:\Users\ichsa\zystock-apk\zystock-0.9.0-arm64-kunci-uji-e61060d.apk`
- Simbol debug: `C:\Users\ichsa\zystock-simbol\0.9.0-e61060d`
- APK ini belum dipasang di HP atau emulator.

## Uji di HP sungguhan (Z langkah 2)

| | Yang diuji | Hasil |
|---|---|---|
| a | Detail BBCA: Big player vs ritel dan Net per hari angkanya sama dengan app desktop | Belum diuji |
| b | Jenuh bawah satu saham sama dengan tab di desktop (kondisi, support, tiga syarat) | Belum diuji |
| c | Lama membuka bagian Jenuh bawah pertama kali dan kedua kali | Belum diuji |
| d | Mode pesawat: tidak ada layar kosong atau angka 0 palsu | Belum diuji di HP |
| e | Gulir Detail tetap lancar | Belum diuji |
| f | Jumlah di chip HP sama dengan Pemindai desktop | Belum diuji |

Cara mengisinya:

- **a, b.** Buka BBCA di HP dan desktop pada hari yang sama, sesudah cron sore. Bandingkan angka per baris. Untuk b, pilih juga satu saham yang sedang Pantau atau Berbalik.
- **c.** Ukur dari mengetuk "Jenuh bawah" sampai kartu Kondisi terisi, sekali sesudah app baru dibuka dan sekali lagi sesudah pindah saham lalu kembali.
- **d.** Buka BBCA dengan jaringan, nyalakan mode pesawat, tutup dan buka app. Lalu ulangi pada saham yang belum pernah dibuka.
- **f.** Angka di chip "Jenuh bawah" = Pantau + Berbalik + Batal di Pemindai desktop.

## PERLU DICEK

- JB9: hitungan app (Detail) dan hitungan server (daftar, chip, kartu) bisa berbeda pada tanggal yang sama. Hanya bisa dilihat dengan data live.
- Angka BBCA lawan desktop (uji a) belum pernah dibandingkan.
- Kinerja: membuka Detail sekarang juga memuat daftar harian semua saham (untuk pil jenuh bawah). Dampaknya di HP belum diukur.

## Beda dengan gambar acuan (disengaja)

**H1 sampai H2 (Broker)**

- Tag status dipertahankan di kepala bagian. Di bawah judul Net per hari ada "x dari y hari terisi".
- "net, lot" ditulis di bawah chip bersama rentang tanggal. Catatan kaki ditambah "Hitungan ini terpisah dari tabel BIG dan RITEL."
- Pada teks besar, balok diganti daftar.
- "% transaksi" masih USULAN di server dan di HP tidak diberi label itu. Tanda × hanya di grafik lot.

**H3 sampai H4 (Detail)**

- Kalimat tiga syarat memakai kalimat yang sama dengan desktop, jadi sedikit beda dengan acuan. Tanggal "terpenuhi" memakai tahun.
- Kartu Batal menulis "mulai hari ini".
- Penanda hari mulai (JB14) di chart acuan tidak digambar; hanya garis support (HJ3).
- Legenda menambah "(di luar chart)" bila support di luar rentang harga. Legenda "Support" hanya muncul bila ada kondisi aktif.

**H5 (Saring saham dan Watchlist)**

- "hari ini" hanya ditulis bila tanggal datanya hari bursa terakhir. Selain itu ditulis tanggalnya (pada hari libur bursa yang bukan akhir pekan, mis. 25 Des, yang tampil tanggal).
- Pantau berumur 0 dari server ditulis "hari ini", bukan "mulai hari ini": server tidak membedakan Pantau baru dari yang diperbarui.
- Catatan bawah: "Harga dan kondisi per 23 Des" (acuan: "... asli per 23 Des 2026").
- Di kartu watchlist kuning ("Perlu keputusan"), baris kondisi berlatar gelap dengan tulisan berwarna supaya Pantau tidak melebur.
- Pada teks besar, tiga blok jumlah disusun tegak dan pilihan urutan menjadi pil.
- Baris kondisi server yang tanggalnya beda dengan data harian saham itu tidak dipakai (JB17), jadi dihitung "belum masuk".
