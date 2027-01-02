# A1: Fondasi app Android

Tempel semua di bawah garis ke Claude CLI di folder repo.

---

Kamu bekerja di repo zyStock-terminal-dashboard, cabang `fitur/android`. Baca `CLAUDE.md` sampai habis, lalu `docs/2026-12-06/rangkuman-kanvas-mobile-2026-12-06.md`. Tidak ada push. Commit `A1-android: ...`.

## Rancangan: baca dulu
Baca `docs/2026-12-07/rangkuman-implementasi-mobile-2026-12-07.md` bagian 2 (arsitektur), 3 (tampilan dasar), 7 (konfigurasi), dan 9 (keputusan). Bila prompt ini berbeda dengan rangkuman, ikuti `CLAUDE.md` lalu rangkuman, dan laporkan bedanya.

## Desain: lihat dulu sebelum menulis UI
Sebelum membuat atau mengubah widget apa pun, buka SEMUA gambar ini dengan alat Read dan jelaskan singkat apa yang kamu lihat:
- `docs/android/desain/png/01-login.png`
- `docs/android/desain/png/02-main-bagian1.png`
- `docs/android/desain/png/02-main-bagian2.png`
- `docs/android/desain/png/02-main-bagian3.png`
- `docs/android/desain/png/12-logo-bagian1.png`
- `docs/android/desain/png/12-logo-bagian2.png`
- `docs/android/desain/png/16-pertama-bagian1.png`
- `docs/android/desain/png/16-pertama-bagian2.png`
Ukuran, warna, dan jarak persisnya ada di HTML/CSS artboard yang sama di `docs/android/desain/sumber/`. Aturan bila berbeda ada di `docs/android/desain/README.md`.
Setelah layar jadi, ambil tangkapan layar app (`adb exec-out screencap -p`), bandingkan dengan gambar di atas, dan laporkan bedanya.

## Tujuan
App Android bisa dibangun, dipasang di HP, masuk (login), dan menampilkan shell tiga tab (IHSG, Detail, Analisa) dengan tema seluler. Isi tab masih kerangka. Desktop tidak berubah.

## Aturan yang ditekankan
Hanya membaca Supabase (b). Tidak ada rahasia di repo (c); `env/app.json` tetap di luar git. Teks Bahasa Indonesia. Jangan menyebar `Platform.isAndroid`. `lib/features/seluler/` tidak mengimpor `lib/features/shell/`.

## Persiapan
1. `git status` bersih (kecuali berkas tak terlacak lama), cabang `fitur/android`.
2. `flutter doctor`: lisensi Android sudah diterima dan platform 37 ada. Bila belum, berhenti dan minta Ikhsan menjalankan perintah di README persiapan.
3. `flutter analyze` dan `flutter test` hijau sebelum mengubah apa pun. Catat jumlah tes.

## Langkah

**A1.1 Platform.** `flutter create --platforms=android --org id.zystock --project-name zystock .` (applicationId `id.zystock.zystock`, USULAN; tanyakan Ikhsan bila ia ingin nama lain sebelum APK pertama, karena mengubahnya sesudah terpasang berarti app baru). Periksa `git diff`: hanya folder `android/` dan `.metadata` yang boleh baru; jangan menimpa berkas lib yang ada.

**A1.2 Konfigurasi Android.** `android:allowBackup="false"` di manifest (syarat flutter_secure_storage). Izin hanya INTERNET (izin notifikasi ditambah di A3). Label app "zyStock". `compileSdk 37`, Java 17, AGP 9.1.1 atau lebih baru (periksa dengan halaman paket flutter_local_notifications). Orientasi tidak dikunci.

**A1.3 Bootstrap bersama.** Buat `lib/bootstrap.dart`: pindahkan isi `lib/main.dart` (init Supabase, baca preferences zoom, override ProviderScope, galat bootstrap tanpa membocorkan konfigurasi). `main.dart` dan `main_android.dart` memakainya. Perilaku desktop harus identik; jalankan `test/app_smoke_test.dart`.

**A1.3b Provider bersama (USULAN, commit tersendiri).** Pindahkan `auth_provider.dart`, `login_controller.dart`, `saham_terpilih.dart`, `data_status.dart`, dan `pembaru_live.dart` dari `lib/features/shell/` ke `lib/bersama/` dengan `git mv`. Hanya ubah impor, tanpa mengubah perilaku. Alasannya: `data_jurnal.dart` dan `data_teknikal_saham.dart` mengimpor `shell/data_status.dart`. Jalankan `flutter analyze` dan `flutter test` sebelum lanjut. Bila ada yang ternyata menarik widget desktop, berhenti dan laporkan.

**A1.4 Entry point dan app seluler.** `lib/main_android.dart` dan `lib/features/seluler/app_seluler.dart`: layar galat env yang jelas bila konfigurasi kosong atau koneksi gagal (seperti `lib/app.dart`). Router go_router sendiri: `/login`, `/ihsg` (awal), `/detail`, `/analisa`. Tanpa Orbit, bar perintah, zoom. App selalu dibuka di IHSG.

**A1.5 Login.** Baca `lib/bersama/auth_provider.dart`, `lib/bersama/login_controller.dart`, lalu `lib/features/shell/login_page.dart` dan `pengalihan.dart` sebagai rujukan perilaku (jangan diimpor). Pakai ulang controller dan repositori auth; tulis layar baru bergaya seluler (artboard 1 "Masuk"). Sesi memakai `SecureLocalStorage` yang sudah ada. Jangan menulis token atau kata sandi ke log.

**A1.6 Tema.** `lib/ui/tema_seluler/`: token warna, bukan `ZyColors`.
- Dasar #0E1220, permukaan #171D31, #20273F, #2A3250, garis #262D47.
- Teks #EEF0F8, teks 2 #A9B0C8, teks 3 #98A0BA.
- Lavender #B8B2FF (hero, pilihan aktif), kunyit #F5C451 (perlu perhatian), naik #4BE3A0, turun #FF7A8A.
- Skala huruf 12/13/15/17/20/24/32/44/64/96/120. Radius hero 32, kartu 24, dalam 16. Jarak antarbagian 28. Tanpa label huruf kapital.
- Fonta Bricolage Grotesque (judul, angka besar) dan Plus Jakarta Sans (isi, tabular figures), dibundel di `assets/`, tidak diunduh saat jalan. Sebelum menambah berkas fonta, periksa lisensinya (harus OFL atau sejenis) dan sertakan berkas LICENSE. Bila berkas fonta tidak tersedia, pakai fonta sistem, beri komentar PERLU DICEK, dan laporkan.
- Karena lavender mirip warna ML di desktop (#B49CFF), tanda ML di HP harus punya teks/ikon selain warna.

**A1.7 Ikon arah.** Widget penanda arah: ikon garis tren naik atau turun (CustomPainter atau SVG tanpa paket baru), tanda +/−, label Semantics "naik"/"turun". Netral tetap ◆.

**A1.8 Shell tiga tab.** Dock pil mengambang berisi IHSG, Detail, Analisa (ikon + teks). Pindah tab hanya lewat dock, tidak dengan geser (R18). Bar atas: judul tab, kode saham terpilih (Detail dan Analisa), tombol cari (A6), lonceng ringkasan malam (A3), roda pengaturan (A3), tag status kesegaran. Tombol yang belum berfungsi tidak ditampilkan sampai tahapnya. Tombol back: Detail/Analisa kembali ke IHSG; IHSG keluar app. Tarik untuk menyegarkan disiapkan sebagai fungsi kosong yang jelas diberi komentar.

**A1.9 Dokumen.** Perbarui `CLAUDE.md` aturan a (Android target resmi, tiga tab; PUTUSAN K1 6 Des) dan aturan f (tambahkan pengecualian Android: ikon garis tren). Perbarui `docs/versi.md` (target Android, versi SDK).

## Tes
- Widget test shell: tiga label tab tampil, awal di IHSG, back dari Detail ke IHSG.
- Test batas impor: tidak ada berkas di `lib/features/seluler/` yang mengimpor `features/shell`; `lib/bersama/` tidak mengimpor widget desktop; `lib/core` tidak mengimpor Flutter.
- Test lebar HP 360 x 800 dan 412 x 915 tanpa overflow.
- Mode sample: `--dart-define=DATA_MODE=sample` menampilkan shell tanpa jaringan.

## Cara uji di HP
`flutter build apk --debug -t lib/main_android.dart --dart-define-from-file=env/app.json`, pasang, masuk, tutup dan buka lagi: sesi harus bertahan. Sebelum menyambung data live, coba juga build `DATA_MODE=sample` di HP sungguhan (R22).

## Selesai bila
analyze bersih, seluruh tes hijau, APK debug terpasang, login dan sesi bertahan, desktop sama seperti sebelumnya. Laporkan apa yang belum bisa diuji. Tidak push.
