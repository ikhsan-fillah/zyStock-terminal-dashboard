# Prompt Claude CLI: app Android zyStock (urutan lengkap)

Untuk Ikhsan. Dikerjakan lewat Claude CLI di laptop. Satu berkas per tahap, dikerjakan berurutan. Setiap tahap: tempel isi berkasnya (di bawah garis `---`) ke Claude CLI yang dibuka di folder `zyStock-terminal-dashboard`.

## Rancangan implementasi (baca dulu)

`rangkuman-implementasi-mobile-2026-12-07.md` memuat arsitektur, struktur folder, data dan cache, notifikasi, isi layar per tab, urutan tahap, keputusan K1 sampai K21 dan R1 sampai R26, serta risiko. Setiap berkas tahap menunjuk bagian yang perlu dibaca. Bila ada beda, `CLAUDE.md` menang, lalu rangkuman, lalu prompt tahap, lalu gambar desain.

## Desain mobile (wajib dilihat)

Kanvas https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4 sudah disalin ke `docs/android/desain/`: 21 artboard sebagai gambar (`png/`) dan HTML/CSS (`sumber/`). Tiap berkas tahap memuat daftar gambar yang harus dibuka sebelum menulis UI. Baca `docs/android/desain/README.md` sekali di awal A1.

## Urutan

| No | Berkas | Isi | Prasyarat |
|---|---|---|---|
| A1 | `prompt-cli-android-a1-fondasi.md` | Platform android, bootstrap bersama, pindah provider bersama, `main_android.dart`, shell tiga tab, login, tema seluler | Persiapan di bawah |
| A2 | `prompt-cli-android-a2-penyimpanan.md` | shared_preferences, cache JSON, perilaku latar belakang, keluar | A1 |
| A3 | `prompt-cli-android-a3-notifikasi.md` | Notifikasi lokal, pemeriksaan latar, ringkasan malam, Pengaturan | A2 |
| A4 | `prompt-cli-android-a4-ihsg.md` | Tab IHSG | A1, A2 |
| A5 | `prompt-cli-android-a5-saring-saham.md` | Widget Saring saham dan layar lengkapnya | A4 |
| A6 | `prompt-cli-android-a6-detail-inti.md` | Detail: kepala, chart sentuh, teknikal ringkas, lembar cari, landscape | A4 |
| A7 | `prompt-cli-android-a7-detail-broker.md` | Detail: chip Broker | A6 |
| A8 | `prompt-cli-android-a8-detail-teknikal-saham.md` | Detail: chip Teknikal saham, termasuk keputusan chip "Tidak ada" | A6 |
| A9 | `prompt-cli-android-a9-analisa.md` | Tab Analisa: daftar dan Rincian analisa | A6 |
| A10 | `prompt-cli-android-a10-jurnal.md` | Segmen Jurnal | A9 |
| A11 | `prompt-cli-android-a11-berita.md` | Berita pasar dan berita per saham | A4, A6 |
| A12 | `prompt-cli-android-a12-broker-flow.md` | Broker flow kumulatif (menunggu keputusan K17) | A7 |
| A13 | `prompt-cli-android-a13-rilis.md` | Ikon, uji tampilan, APK rilis, pasang di HP | semua fase 1 |
| F2 | `prompt-cli-android-f2-fase2.md` | Daftar fase 2, jangan dikerjakan dulu | A13 |

Urutan di dokumen kebutuhan bagian 7: Fondasi, Penyimpanan, Detail, Analisa, IHSG, Notifikasi, Rilis. Bila ingin persis urutan itu, jalankan A1, A2, A6, A7, A8, A9, A10, A4, A5, A11, A3, A13. Urutan tabel di atas (notifikasi lebih awal) sesuai arahan tahap 1-2 terbaru. Pilih salah satu; setiap berkas mandiri.

## Persiapan (Ikhsan sendiri, sekali, sebelum A1)

SDK laptop punya platform sampai 36, sedangkan `flutter_local_notifications` 23.0.4 minta compileSdk 37. `flutter doctor` juga menandai lisensi belum diterima.

```powershell
flutter doctor --android-licenses
```

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\cmdline-tools\latest\bin\sdkmanager.bat" "platforms;android-37.0" "build-tools;37.0.0"
```

Aktifkan USB debugging di HP, lalu cek:

```powershell
flutter devices
```

Semua berkas prompt, kedua rangkuman, dan folder `logo/` (konsep A) sudah ada di `docs/android/` pada repo (belum dikomit). A1 boleh mengomitnya dengan pesan `A1-android: dokumen`.

## Sebelum APK dipasang di HP (keputusan Ikhsan)

1. `docs/kontrak-data.md` bagian 11 mencatat (3 Des, belum diputuskan) bahwa `anon` dan `authenticated` masih punya hak tulis tingkat tabel di `swing_analisa`, termasuk `TRUNCATE` yang tidak dibatasi RLS. Kunci publishable ikut di dalam APK. Putuskan pencabutan haknya lewat SQL di repo ML.
2. Pastikan status RLS Q2: `CLAUDE.md` menulis belum diterapkan, cabang `origin/docs/q2-rls-terapan` menulis sudah.

## Aturan umum (berlaku di semua berkas)

- Baca `CLAUDE.md` lebih dulu; aturan a sampai m berlaku, dengan pengecualian Android di bagian Keputusan.
- Cabang `fitur/android` (sudah ada, dibuat dari `fitur/kalibrasi-ml`). Cek `git branch --show-current`.
- Commit kecil `Ax-android: ringkasan`. `git add` per berkas. Jangan add `env/app.json` atau `flutter_01.png`. Jangan push dan jangan buat PR kecuali Ikhsan minta.
- Desktop tidak boleh berubah perilaku. Akhir tahap: `flutter analyze` bersih dan `flutter test` seluruh suite hijau (aturan l). Jangan menghapus atau melonggarkan tes.
- Entry point Android `lib/main_android.dart`; UI di `lib/features/seluler/` dan `lib/ui/tema_seluler/`. Jangan menyebar `Platform.isAndroid`. `lib/features/seluler/` tidak mengimpor `lib/features/shell/`; provider bersama dipindah ke `lib/bersama/` di A1 (USULAN). `lib/core/` tetap tanpa Flutter.
- Pakai ulang `lib/core/*`, `lib/data/*`, dan provider `lib/features/*/data_*.dart`. Bila provider mengimpor widget desktop, pindahkan bagian datanya, jangan menyalin.
- Hanya membaca Supabase. Tidak ada insert, update, delete, upsert, atau rpc tulis. Tidak ada rahasia di repo.
- Nama tabel dan kolom hanya dari `docs/kontrak-data.md`, `docs/permintaan-skema.md`, dan repositori live yang ada. Kalau tidak ada: tandai PERLU DICEK, berhenti, tanyakan. Skema baru hanya lewat `docs/permintaan-skema.md` (aturan k).
- Aturan d: nilai ada dan nol ditulis "0"; tidak ada data ditulis "-". Format angka Indonesia (aturan g).
- Setiap panel baru punya tampilan untuk lima status (segar, sebagian, basi, kosong, dimatikan).
- Aksesibilitas: area sentuh minimal 48 x 48 dp (USULAN, kanvas menulis 44 px; K20 terbuka), teks ikut ukuran sistem, tidak ada informasi hanya lewat warna.
- Teks antarmuka dan komentar dalam Bahasa Indonesia.

## Keputusan yang dipakai

PUTUSAN Ikhsan 6 Des 2026:
- K1 Android target resmi (tiga tab). K2 enum status satu-satunya; view database tidak diubah. K3 watchlist baca saja. K4 level swing tidak diedit/disimpan. K5 cache berkas JSON, tanpa Drift. K6 tema gelap saja. K7 notifikasi lokal + WorkManager, tanpa FCM. K9 satu ringkasan malam sekitar 22.00 WIB. K10 APK manual, HP Ikhsan saja. K11 chip Detail: Broker dan Teknikal saham. K12 Peta panas dan Pemindai di fase 2. K13 logo konsep A. K14 cabang dari kerja yang sudah dikomit. K15 tanpa kunci app.
- Tema HP terpisah dari ZyColors/IBM Plex.
- ▲▼ di Android diganti ikon garis tren naik/turun (SVG) berlabel pembaca layar "naik"/"turun"; tanda +/− tetap, ◆ netral tetap.
- Rekomendasi R1 sampai R4, R7, R9, R10, R12 sampai R19, R21 sampai R25 diambil. R5, R11, R20 ditunda. R6, R8, R26 dibuang.

PUTUSAN 7 Des 2026:
- Ikon `basi` ◔ (sudah di desktop). Ikon `sebagian` ◐, `kosong` ○.
- Teknikal saham: "Tidak ada" punya chip sendiri, tidak dihitung netral, juga di Android.

Masih TERBUKA, jangan dianggap final: K16 berita bersentimen, K17 broker flow kumulatif, K18 rentang Latest/7D/1M/3M, K19 filter sektor, K20 ukuran sentuh, K21 chip Sinyal naik/turun, ikon `dimatikan` (kanvas ⊘, kode ○).

USULAN yang dipakai prompt dan boleh Ikhsan ganti: pindah provider bersama ke `lib/bersama/`; `applicationId` `id.zystock.zystock`; kartu teknikal di Detail mengikuti kanvas (ringkasan 9 kategori), bukan "10 baris" di dokumen kebutuhan.

## Sumber

- Dokumen kebutuhan: https://claude.ai/artifact/DjrrhhZUeCRkyVeiJEa4vd
- Kanvas mobile (21 artboard): https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4. CLI memakai salinan di `docs/android/desain/`, jadi tidak perlu membuka tautan. Bila kanvas diubah lagi, salinan itu perlu diperbarui.
- Versi paket diperiksa di pub.dev 7 Des 2026: shared_preferences 2.5.6, flutter_secure_storage 11.2.0, supabase_flutter 2.18.3, path_provider 2.1.6, flutter_local_notifications 23.0.4, workmanager 0.10.10.
