# Versi lingkungan dan paket

Dicatat 19 Nov 2026 (P0).

## Alat
| Alat | Versi | Catatan |
|---|---|---|
| Flutter | 3.47.5 (stable) | Revisi framework 6a19cca564, 17 Sep 2026. Panduan menyebut dokumentasi merujuk 3.50; tidak diverifikasi bahwa itu rilis stable terbaru. Pakai versi terpasang. |
| Dart | 3.13.4 | Ikut Flutter. DevTools 2.60.0. |
| Windows | 11 (26H2, build 10.0.26300) | |
| Visual Studio | Community 2022 17.12.3 | Windows 10 SDK 10.0.26100.0. Bagian "develop Windows apps" di `flutter doctor` hijau. |
| Claude Code | 2.1.328 | |
| Git | 2.42.0.windows.2 | |

`flutter doctor`: satu peringatan, lisensi Android SDK belum diterima. Saat dicatat target hanya Windows; sejak A1 Android juga target (lihat di bawah).

## Android (dicatat 7 Des 2026, A1)
| Alat | Versi | Catatan |
|---|---|---|
| Android Gradle Plugin | 9.1.1 | Template Flutter menulis 9.1.0; dinaikkan sesuai A1. |
| Gradle | 9.3.1 | Dari template. |
| Kotlin | 2.4.0 | Dari template. |
| Java | 17 | JBR bawaan Android Studio. |
| compileSdk | 37 | Syarat `flutter_local_notifications` 23 (A3). **Platform 37 belum terpasang di laptop ini** dan sebagian lisensi SDK belum diterima, jadi `flutter build apk` dengan konfigurasi terkomit belum pernah dijalankan. |
| minSdk | 24 | Bawaan Flutter 3.47.5. |
| targetSdk | 36 | Bawaan Flutter 3.47.5. |
| applicationId | `id.zystock.zystock` | PUTUSAN Ikhsan 7 Des 2026. |

Build HP: `flutter build apk --debug -t lib/main_android.dart --dart-define-from-file=env/app.json`.

### Fonta app HP
Berkas variabel di `assets/fonts/seluler/` dari github.com/google/fonts (diunduh 7 Des 2026), lisensi SIL OFL 1.1 di `OFL-*.txt` dan ikut terkemas. Keduanya juga ikut terbundel di build desktop karena Flutter tidak punya aset per platform.

| Keluarga | Berkas | Sumber |
|---|---|---|
| BricolageGrotesque | `BricolageGrotesque-Variable.ttf` | `ofl/bricolagegrotesque` |
| PlusJakartaSans | `PlusJakartaSans-Variable.ttf` | `ofl/plusjakartasans` |

## Paket (diisi tiap tahap)
Dicatat di P1 (19 Nov 2026). Dipasang dengan `flutter pub add`; versi di `pubspec.lock`.

| Paket | Versi terpilih | Tahap | Catatan |
|---|---|---|---|
| flutter_riverpod | 3.5.0 | P1 | Seri 3.x (API `Notifier`). Pakai `Provider`/`Notifier`, hindari `StateProvider` lama. |
| go_router | 18.1.4 | P1 | |
| supabase_flutter | 2.18.3 | P1 | **STABLE seri 2.x.** pub.dev: seri 3.x baru prarilis (`3.0.0-dev.1` s.d. `3.0.0-dev.18`), jadi tidak dipakai dan tidak perlu laporan migrasi. Semua akses lewat API tidak bertipe `from('tabel').select(...)` agar tahan terhadap kedua seri. Turunan: supabase 2.16.5, gotrue 2.27.3, postgrest 2.9.1, realtime_client 2.13.2. Format kunci `sb_publishable_` belum diuji ke paket (smoke test di P4). |
| url_launcher | 6.3.3 | P1 | Untuk membuka tautan berita di browser pengguna. |
| flutter_secure_storage | 11.2.0 | P1 | |
| flutter_lints (dev) | 6.0.0 | P1 | |
| mocktail (dev) | 1.0.5 | P1 | |
| pasteboard | 0.6.2 | chat D5 | Gambar dan berkas dari papan klip (U2, 23 Des 2026). Di Windows gambar diberikan sebagai BMP lewat berkas sementara yang langsung dihapus plugin. Hanya diimpor `lib/data/chat/sumber_gambar_chat.dart`. |
| file_selector | 1.1.0 | chat D5 | Dialog "Lampirkan gambar". Diimpor di berkas yang sama. |

`cupertino_icons` dihapus dari pubspec (tidak dipakai).

## Verifikasi P1
- `flutter run --help` di Flutter 3.47.5 memuat `--dart-define-from-file=<.json|.env>`. Perintah `flutter run -d windows --dart-define-from-file=<json> --dart-define=DATA_MODE=sample` dijalankan dan membuka jendela "zyStock".
- Jika `--dart-define` dan file memakai kunci sama, `--dart-define` menang (kata `flutter run --help`).
- Ukuran jendela terukur: awal 1440x900, dipaksa mengecil berhenti di 1100x700 (skala DPI 100%). Sejak 22 Nov 2026 (K9) minimum dinaikkan ke 1280x700 di `windows/runner/main.cpp`; belum diukur ulang di jendela sungguhan.

## Fonta (P2)
Dibundel lokal di `assets/fonts/` (tanpa `google_fonts`), didaftarkan di `pubspec.yaml`. Lisensi SIL OFL 1.1 di `assets/fonts/LICENSE` dan ikut terkemas sebagai aset.

| Keluarga | Berkas | Sumber |
|---|---|---|
| IBMPlexMono | Regular (400), Medium (500), SemiBold (600) `.ttf` | github.com/google/fonts, `ofl/ibmplexmono` |
| IBMPlexSans | Regular (400), Medium (500), SemiBold (600) `.ttf` | github.com/IBM/plex, `packages/plex-sans/fonts/complete/ttf` |

Catatan: panduan menyuruh mengambil dari Google Fonts, tetapi di repo Google Fonts IBM Plex Sans hanya tersedia sebagai fonta variabel (`IBMPlexSans[wdth,wght].ttf`), bukan tiga berkas statis. Sans karena itu diambil dari repo resmi IBM (lisensi dan hak cipta sama, IBM Corp.). Glif bentuk (▲ ▼ ◆ ● ◐ ○ ✓ ✗) yang tidak ada di Plex jatuh ke fonta sistem Windows (Segoe UI Symbol); perlu ditinjau ulang saat macOS dikerjakan.

## Verifikasi P4
- `supabase_flutter` 2.18.3: parameter kunci `publishableKey` (`anonKey` deprecated). Dibaca dari sumber paket di `.pub-cache`.
- Diuji terhadap server asli dengan email palsu (`@contoh.invalid`), bukan akun pengguna: kunci `sb_publishable_` DITERIMA paket (jawaban server `AuthApiException`, kode `invalid_credentials`, status 400; bukan "Invalid API key"), dan klasifikasi galat aplikasi memetakannya ke `kredensialSalah`. `select` ke `price_history` tanpa login mengembalikan 0 baris (RLS membutuhkan login), sesuai catatan "Semua tabel butuh login".
- `flutter_secure_storage` 11.2.0: build Windows (debug) berhasil, plugin ffi, tidak butuh ATL.
- Belum diuji: login dengan akun asli, rute `/cek` terhadap data nyata, pemulihan sesi setelah aplikasi ditutup dan dibuka lagi, dan batas baris server (PERLU DICEK). Semuanya menunggu Ikhsan menjalankan aplikasi mode live.
