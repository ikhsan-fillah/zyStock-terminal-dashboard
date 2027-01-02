# A13: Ikon, uji tampilan, APK rilis, pasang di HP

---

Repo zyStock-terminal-dashboard, cabang `fitur/android`. Baca `CLAUDE.md`. Semua tahap fase 1 yang dipilih hijau. Commit `A13-android: ...`. Tidak push.

## Rancangan: baca dulu
Baca `docs/2026-12-07/rangkuman-implementasi-mobile-2026-12-07.md` bagian 7 (konfigurasi), 8 (urutan), dan 10 (risiko). Bila prompt ini berbeda dengan rangkuman, ikuti `CLAUDE.md` lalu rangkuman, dan laporkan bedanya.

## Desain: lihat dulu sebelum menulis UI
Sebelum membuat atau mengubah widget apa pun, buka SEMUA gambar ini dengan alat Read dan jelaskan singkat apa yang kamu lihat:
- `docs/android/desain/png/12-logo-bagian1.png`
- `docs/android/desain/png/12-logo-bagian2.png`
- `docs/android/desain/png/17-teks200.png`
Ukuran, warna, dan jarak persisnya ada di HTML/CSS artboard yang sama di `docs/android/desain/sumber/`. Aturan bila berbeda ada di `docs/android/desain/README.md`.
Setelah layar jadi, ambil tangkapan layar app (`adb exec-out screencap -p`), bandingkan dengan gambar di atas, dan laporkan bedanya.

## Pemeriksaan sebelum APK dipasang
- Hak tulis tingkat tabel pada `swing_analisa` (termasuk `TRUNCATE`, `docs/kontrak-data.md` bagian 11) sudah diputuskan Ikhsan. Bila belum, berhenti dan tanyakan.
- RLS baca-saja (Q2) sudah dipastikan. Kunci publishable ada di dalam APK, yang melindungi data hanya RLS.
- `env/app.json` tidak di git; tidak ada `service_role`, kunci AI, atau token di repo dan APK.
- `allowBackup="false"` masih ada di manifest gabungan.

## Ikon (K13)
Konsep A "Z yang naik": adaptive icon dengan lapisan depan terpisah dan zona aman, latar lavender #B8B2FF, ikon monokrom untuk Android 13 bila mudah. Jangan memakai PNG 1:1 apa adanya. Sumber di `docs/android/logo/`.

## Uji tampilan
Golden untuk 360x800 dan 412x915 pada skala teks 1,0, 1,3, 2,0 (artboard 17, R23). Tidak ada overflow, angka penting tidak terpotong. Test batas impor (R24). TalkBack: tiap ikon arah dan tag dibaca ("naik 1,2 persen").

## Keystore dan versi
Keystore dibuat dan disimpan Ikhsan di luar repo (aturan c), dipakai sama tiap rilis. Kata sandi keystore tidak ditulis ke repo; `key.properties` di `.gitignore`. Naikkan `version` di pubspec tiap rilis dan sesuaikan `lib/core/config/versi_build.dart` (tes versi memeriksanya). Layar Pengaturan menampilkan versi, tanggal build, commit (R25).

## Build
`flutter build apk --release --split-per-abi --obfuscate --split-debug-info=<folder di luar repo> -t lib/main_android.dart --dart-define-from-file=env/app.json`
Simpan simbol debug di laptop. Pasang manual (APK arm64 untuk HP modern). Tidak ada pemeriksa pembaruan otomatis.

## Uji di HP (satu minggu)
Login bertahan; sesi bertahan setelah pasang pembaruan di atas versi lama; offline; notifikasi jam 22.00; pemakaian baterai dan data; uji teks besar. Catat hasil di `docs/android/hasil-uji-hp.md`, tandai mana yang benar-benar diuji dan mana belum.

## Selesai bila
APK rilis terpasang, daftar uji terisi jujur, tidak ada push.
