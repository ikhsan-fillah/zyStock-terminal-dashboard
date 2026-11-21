# Hasil tes Fase 1 (P15)

Tanggal: 21 Nov 2026. Cabang `fase1/build`.

## Ringkasan
| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` | Bersih, tanpa temuan |
| `flutter test` | 984 uji hijau |
| Cakupan `lib/core/` | 96,9% (716 dari 739 baris); target USULAN > 85% tercapai |
| Cakupan bagian lain (`lib/` selain core) | 92,7% (tanpa target) |
| Pemindaian hasil build rilis | Tidak ada string terlarang (lihat bawah) |
| Acuan indikator Stockbit | BELUM: menunggu data dari Ikhsan (lihat bawah) |

## Uji yang ditambahkan di P15
- `test/kebijakan/tanpa_rahasia_test.dart`: memindai `lib/`, `tool/`, `scripts/`, `windows/`, `pubspec.yaml`, `env/app.example.json`, `test/fixtures/` untuk `service_role`, `sk-ant-`, `AIza…`, `GEMINI_API_KEY`, `ANTHROPIC_API_KEY`, awalan JWT `eyJ…`, dan kata sandi terpampang; domain pemanggilan data langsung di `lib/`; "0,50 = netral" di `lib/features/`; "8 dari 15" di `lib/`; dan memastikan `env/app.json` tidak dilacak git. Pemindai diuji sendiri dengan contoh yang harus tertangkap dan yang harus lolos.
- `test/core/format/aturan_strip_test.dart`: satu uji pusat aturan "-" untuk semua pemformat angka dengan null, NaN, +/− tak hingga, 0, dan angka biasa.
- `test/features/shell/alur_menyeluruh_test.dart`: Utama (IHSG) → BBCA → Detail → salin permintaan swing → Berita, repositori contoh, tanpa exception.
- Uji pelanggaran yang sudah ada tetap jalan: tanpa panggilan luar, hanya membaca, tanpa log rahasia, warna hanya di tema, `lib/core` tanpa Flutter.

## Temuan
| # | Temuan | Keparahan | Status |
|---|---|---|---|
| 1 | Kata `service_role` muncul di 3 komentar/teks di `lib/` (`riwayat.dart`, `supabase_client_provider.dart`, `layar_cek.dart`) sebagai larangan, bukan kunci. Uji kebijakan baru menolak kata itu, jadi teksnya diganti "kunci admin". | Rendah | Diperbaiki |
| 2 | String `sb_secret_` ada di `app.so` hasil build. Asalnya paket `supabase` 2.16.5 (`lib/src/api_key.dart`, `auth_http_client.dart`), yaitu penjaga yang menolak kunci rahasia di klien. Bukan kunci, tidak ada di `lib/` kita. | Informasi | Dijelaskan, bukan kebocoran |
| 3 | Folder `coverage/` belum diabaikan git. | Rendah | Ditambahkan ke `.gitignore` |
| 4 | Acuan indikator independen dari terminal Stockbit belum ada (butuh data dari Ikhsan). | Sedang (kriteria rencana belum terpenuhi) | Terbuka |
| 5 | `lib/core/config/versi_build.dart` 0% cakupan (satu konstanta). | Info | Diterima |

## Pemindaian build rilis
`flutter build windows --release --dart-define-from-file=env/app.json` berhasil (`zystock.exe`, folder Release 30 MB). Pemindaian semua berkas di `build/windows/x64/runner/Release`:
- Tidak ditemukan: `service_role`, `sk-ant-`, `AIza…`, `GEMINI_API_KEY`, `ANTHROPIC_API_KEY`, `eyJ…` (JWT), domain Yahoo, Google News RSS, CNBC RSS, Gemini, Anthropic.
- Ditemukan di `data/app.so`: `sb_publishable_` (kunci publishable, memang diharapkan) dan `sb_secret_` (penjaga di paket supabase, temuan 2). Nilai kunci tidak dicetak.

## Selisih indikator
- Acuan independen yang sudah ada: `test/fixtures/acuan_indikator.json` dari `tool/acuan_indikator.py` (Python murni), diuji di `test/core/indikator/indikator_acuan_test.dart` dengan toleransi 1e-9 dan lulus. Ini membuktikan rumus konsisten dengan implementasi acuan, bukan dengan Stockbit.
- Pembandingan dengan Stockbit (`teknikal_terminal_daily`: macd_line, macd_signal, macd_hist untuk BBCA, CUAN, DOOH, MMIX, 4 sampai 17 Nov 2026) BELUM dikerjakan karena datanya belum ditempel ke `test/fixtures/acuan_stockbit.json`. Tidak ada nilai yang dikarang. Setelah datanya ada: 3 tanggal dibandingkan, selisih dicatat di sini, toleransi tidak dilonggarkan diam-diam.

## Yang tidak diverifikasi
- Frame time asli aplikasi dan tampilan visual di jendela sungguhan.
- Perilaku terhadap Supabase live (uji memakai repositori contoh atau tiruan).
