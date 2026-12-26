# Hasil uji paket Gerak HP (tahap Z)

## Build

| Berkas | Letak | Hasil |
|---|---|---|
| APK arm64 | `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` | Jadi, 23,3 MB, commit `b173d86` |
| Windows | `build/windows/x64/runner/Release/zystock.exe` | Jadi, commit `b173d86` |

- Belum ada yang dijalankan: kedua hasil build belum dibuka.
- Simbol obfuscation APK: `D:\PROJECT\zystock\debug-info-hp\b173d86` (di luar repo).
- APK ditandatangani kunci uji seperti sebelumnya (`android/key.properties` belum ada). Penandatanganan tidak diubah.
- Build sebelumnya disalin lebih dulu: `app-arm64-v8a-release-sebelum-Z.apk` dan folder `Release-sebelum-Z`.

## Uji di HP sungguhan dan laptop, data live

Isi kolom Hasil dengan lulus atau gagal, beserta buktinya (tangkapan layar atau catatan).

| | Yang diuji | Hasil | Bukti |
|---|---|---|---|
| a | Kartu mekar dan mundur, dengan navigasi isyarat dan dengan tiga tombol | Belum diuji | |
| b | Kelancaran mode profile di DevTools: bingkai lebih dari 16 ms saat mekar, judul menyusut, susur chart, gulir dengan dock kaca | Belum diuji | |
| c | Getar sesuai tabel GD5; sakelar Getar mematikan semuanya | Belum diuji | |
| d | "Hapus animasi" di setelan Android menyalakan versi diam | Belum diuji | |
| e | Angka kota malam dan kalender sama dengan IHSG di app desktop untuk 5 tanggal | Belum diuji | |
| f | Analisa di laptop: lima tahap berganti sesuai kenyataan. Naik tinggi: pilih di laptop | Belum diuji | |
| g | Ringkasan malam pada jam pilihan selain 21.45 | Belum diuji | |
| h | Chat: tanya, laptop mati, batal, hentikan, hapus, lanjut di laptop, gambar | Tidak berlaku, chat belum dibuat | |
| i | Format jawaban chat: 5 pertanyaan, catat yang menuruti format CP10 | Tidak berlaku, chat belum dibuat | |
| j | TalkBack: buka Detail, susur chart, kalender, donat | Belum diuji | |

## Cara menguji

- Pasang APK menimpa app yang lama.
- Untuk b: sambungkan HP dengan USB debugging, lalu `flutter run --profile -t lib/main_android.dart --dart-define-from-file=env/app.json`, dan buka DevTools dari tautan yang tampil.
- Untuk f: jalankan `zystock.exe` yang baru di laptop, nyalakan saklar "Terima permintaan analisa dari HP".

## Hal kecil yang sekalian perlu dilihat

- Rasa geser baris untuk analisa ulang (tab Analisa). Tidak ada petunjuk di layar bahwa baris bisa digeser.
- Keping terbang ke tab Analisa sesudah mengirim permintaan.
- Keburaman dock kaca: apakah membuat gulir tersendat.
