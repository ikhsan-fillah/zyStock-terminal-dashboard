# Hasil ukur di HP, 13 Desember 2026

Diisi oleh Ikhsan. Catat angka apa adanya. Jangan dibulatkan ke angka yang lebih enak.

Sumber langkah: bagian 8 `docs/2026-12-09/rangkuman-revisi-2026-12-09.md`.

## Keterangan uji

| Butir | Isi |
|---|---|
| Tanggal dan jam ukur | |
| HP dan versi Android | |
| Versi app dan commit APK yang dipakai | |
| Jaringan (WiFi atau seluler) | |

Catatan: APK yang tercatat di rangkuman 9 Des (0.2.0, commit `86569cb`) dibuat SEBELUM REV1 sampai REV12 dan UX1 sampai UX5. Angka dari APK itu tidak menggambarkan keadaan cabang sekarang.

## Hasil

| Uji | Cara | Catat | Hasil |
|---|---|---|---|
| Muat pertama | Tutup app dari recents, buka lagi, hitung dari layar pembuka sampai tag harga muncul | Detik | |
| Muat kedua | Buka lagi tanpa menutup app dan tanpa jaringan berubah | Detik | |
| Mode pesawat | Setelah data pernah tampil, aktifkan mode pesawat, buka app | Apakah data lama tampil dan banner apa yang muncul | |
| 504 | Catat jam saat app gagal, lalu cek log Supabase di jam itu | Jam, status, pesan | |
| Coba lagi | Tekan "Coba lagi" saat OFFLINE | Berubah atau tidak | |

## Catatan untuk uji mode pesawat

Hasilnya bisa berbeda menurut umur token login (umumnya berlaku 1 jam; pengaturan proyek belum dicek). Ukur dua kali: segera sesudah app dipakai dengan jaringan, dan sesudah app tidak dibuka lebih dari 1 jam. Tulis keduanya di kolom Hasil, termasuk banner mana yang muncul (OFFLINE atau GAGAL MEMPERBARUI) dan sesudah berapa detik.
