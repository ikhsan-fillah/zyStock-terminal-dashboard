# Hasil uji paket Gerak & chat HP

## Build

| Berkas | Letak | Hasil |
|---|---|---|
| APK arm64 | `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` | Jadi, 23,7 MB, commit `3405b3e` (sampai C5) |
| Windows | `build/windows/x64/runner/Release/zystock.exe` | Jadi, commit `3405b3e` |

- Belum ada yang dijalankan: kedua hasil build belum dibuka.
- Izin di manifest APK sama dengan build sebelum C5 (`image_picker` tidak menambah izin). Kuncian cadangan `image_picker_android` tidak diperlukan.
- Simbol obfuscation APK: `D:\PROJECT\zystock\debug-info-hp\3405b3e` (di luar repo).
- APK ditandatangani kunci uji seperti sebelumnya (`android/key.properties` belum ada). Penandatanganan tidak diubah.
- Build sebelumnya disalin lebih dulu: `app-arm64-v8a-release-sebelum-C5.apk` dan folder `Release-sebelum-C5` (juga masih ada salinan `sebelum-Z`).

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
| h | Chat: tanya, laptop mati, batal, hentikan, hapus, lanjut di laptop, gambar | Belum diuji | |
| i | Format jawaban chat: 5 pertanyaan, catat yang menuruti format CP10 | Belum diuji | |
| j | TalkBack: buka Detail, susur chart, kalender, donat | Belum diuji | |

## Cara menguji

- Pasang APK menimpa app yang lama.
- Untuk b: sambungkan HP dengan USB debugging, lalu `flutter run --profile -t lib/main_android.dart --dart-define-from-file=env/app.json`, dan buka DevTools dari tautan yang tampil.
- Untuk f: jalankan `zystock.exe` yang baru di laptop, nyalakan saklar "Terima permintaan analisa dari HP".

- Untuk h dan i: jalankan `zystock.exe` yang baru di laptop, masuk, lalu di dialog Claude Code nyalakan saklar "Terima permintaan analisa dari HP" (saklar yang sama menyalakan chat; di HP ia disebut "Terima permintaan dari HP"). Chat memakai langganan Claude kamu.

### Rincian uji h

| | Langkah | Yang seharusnya terjadi |
|---|---|---|
| h1 | Tanya dari tombol Tanya saat membuka BBCA | HP, Laptop, Claude berganti; jawaban muncul; tombol menampilkan "Proses" lalu "Siap" |
| h2 | Tutup app laptop, tanya lagi | "Belum diambil laptop" dan kartu "Laptop belum menjawab" |
| h3 | Batalkan sebelum diambil | Pertanyaan kembali ke kotak tulis |
| h4 | Hentikan selagi menulis | Berhenti, tidak ada jawaban baru |
| h5 | Riwayat: hapus satu lalu "Urungkan", hapus satu tanpa urungkan, hapus semua | Yang diurungkan tetap ada |
| h6 | Buka chat dari HP di app laptop dan lanjutkan | Percakapannya terbaca; lanjutan dari laptop tidak muncul di HP |
| h7 | Lampirkan dari Galeri, sakelar data mati | Terunggah, dijawab, bertag "Dari gambar" |
| h8 | Lampirkan dari Kamera, sakelar data hidup | Sama; app tidak tertutup saat kamera dibuka (kalau tertutup, gambarnya muncul saat chat dibuka lagi) |
| h9 | Sesudah h7, lihat Storage bucket `chat-hp-gambar` di dasbor Supabase | Folder akunmu kosong |
| h10 | Kirim gambar dengan data seluler dimatikan di tengah unggah | "Gambar gagal terkirim", lalu "Kirim ulang" berhasil |

## Hal kecil yang sekalian perlu dilihat

- Rasa geser baris untuk analisa ulang (tab Analisa). Tidak ada petunjuk di layar bahwa baris bisa digeser.
- Keping terbang ke tab Analisa sesudah mengirim permintaan.
- Keburaman dock kaca: apakah membuat gulir tersendat.
