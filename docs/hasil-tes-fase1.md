# Hasil tes Fase 1 (P15)

Tanggal: 21 Nov 2026. Dibuat di cabang `fase1/build` (sudah di `main`). Angka di tabel ringkasan adalah keadaan P15; setelah P17 jumlah uji menjadi 1.000 hijau.

## Ringkasan
| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` | Bersih, tanpa temuan |
| `flutter test` | 995 uji hijau saat P15; 1.000 setelah P17 |
| Cakupan `lib/core/` | 96,9% (716 dari 739 baris); target USULAN > 85% tercapai |
| Cakupan bagian lain (`lib/` selain core) | 92,7% (tanpa target) |
| Pemindaian hasil build rilis | Tidak ada string terlarang (lihat bawah) |
| Acuan indikator Stockbit | MACD BBCA cocok untuk 9 tanggal (selisih ≤ 0,005, batas pembulatan acuan); hanya MACD, RSI belum (lihat bawah) |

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
| 4 | Acuan Stockbit untuk MACD BBCA sudah dibandingkan dan cocok (lihat Selisih indikator). Cakupan terbatas: satu saham, hanya MACD. | Rendah | Sebagian tertutup |
| 5 | `lib/core/config/versi_build.dart` 0% cakupan (satu konstanta). | Info | Diterima |

## Pemindaian build rilis
`flutter build windows --release --dart-define-from-file=env/app.json` berhasil (`zystock.exe`, folder Release 30 MB). Pemindaian semua berkas di `build/windows/x64/runner/Release`:
- Tidak ditemukan: `service_role`, `sk-ant-`, `AIza…`, `GEMINI_API_KEY`, `ANTHROPIC_API_KEY`, `eyJ…` (JWT), domain Yahoo, Google News RSS, CNBC RSS, Gemini, Anthropic.
- Ditemukan di `data/app.so`: `sb_publishable_` (kunci publishable, memang diharapkan) dan `sb_secret_` (penjaga di paket supabase, temuan 2). Nilai kunci tidak dicetak.

## Selisih indikator
- Acuan independen yang sudah ada: `test/fixtures/acuan_indikator.json` dari `tool/acuan_indikator.py` (Python murni), diuji di `test/core/indikator/indikator_acuan_test.dart` dengan toleransi 1e-9 dan lulus. Ini membuktikan rumus konsisten dengan implementasi acuan, bukan dengan Stockbit.
- Pembandingan dengan Stockbit (P15 tugas 3), `test/core/indikator/acuan_stockbit_test.dart`:
  - Masukan: `test/fixtures/harga_bbca.json`, 1.212 penutupan BBCA dari `price_history` (1 Nov 2021 sampai 17 Nov 2026, urut, tanpa duplikat, tanpa null), hasil satu kueri baca-saja yang diizinkan. Acuan: `test/fixtures/acuan_stockbit.json` (`macd_line`, `macd_signal`, `macd_hist`, dibulatkan 2 desimal oleh Stockbit).
  - Hasil: `macd()` P3 dengan riwayat penuh cocok pada ke-9 tanggal (4, 6, 9, 10, 11, 12, 13, 16, 17 Nov 2026) untuk ketiga nilai. Kriteria 3 tanggal (10, 13, 17 Nov) termasuk di dalamnya. Selisih terbesar yang teramati sebatas pembulatan 2 desimal; uji meminta selisih ≤ 0,005 (setengah satuan desimal terakhir acuan), bukan toleransi yang dilonggarkan.
  - `close_price` Stockbit untuk 10 sampai 17 Nov sama persis dengan `price_history`; untuk 4, 6, 9 Nov acuan null jadi tidak diperiksa.
  - Pengamatan sampingan (uji sementara, tidak disimpan): dengan riwayat dipotong menjadi 150 bar, satu nilai (hist 13 Nov) menyimpang 0,01 (95,33 vs 95,32); dengan 300 bar ke atas semua cocok. Ini konsisten dengan benih EMA yang belum konvergen pada riwayat pendek, tetapi hanya satu titik data, jadi bukan kesimpulan. Aplikasi sebaiknya tetap memuat riwayat panjang untuk indikator.
  - Keterbatasan: satu saham (BBCA) dan hanya MACD. Stockbit tidak dibandingkan untuk RSI, Bollinger, ATR, dan tidak untuk CUAN, DOOH, MMIX. Tanpa penyesuaian split/dividen (Q12) data tetap cocok untuk BBCA pada rentang ini, tetapi itu tidak membuktikan hal yang sama untuk saham yang pernah split. Rumus yang sama dipakai pihak lain, jadi kecocokan membuktikan konvensi EMA (benih SMA, k = 2/(n+1)) sama, bukan akurasi data.

## P17: Stoch RSI menggantikan RSI di chart
Permintaan Ikhsan (21 Nov 2026) setelah membandingkan dengan TradingView: area RSI di chart Utama ditampilkan sebagai Stoch RSI 14/14/3/3 (dua garis %K dan %D, pita 20 sampai 80), bukan RSI 14 satu garis. Fungsi `stochRsi` di `lib/core/indikator` mengikuti rumus Pine bawaan TradingView (RSI Wilder, stokastik 14 bar, SMA 3 untuk %K, SMA 3 untuk %D); jendela RSI datar menghasilkan null, bukan 0. RSI 14 biasa tetap ada di panel Teknikal, pemindai, dan Detail.
- Diuji: panjang sejajar, indeks pertama (29 untuk %K, 31 untuk %D), kecocokan dengan hitung ulang dari `rsiWilder`, rentang 0 sampai 100, kasus datar, dan data pendek. 1.000 uji hijau.
- Sudah dibandingkan Ikhsan dengan TradingView (21 Nov 2026): cocok (laporan Ikhsan, tanpa rincian angka). Nilai hitungan app untuk BBCA (harga `price_history`) sebagai rujukan: 17 Nov 2026 %K 94,90, %D 98,30; 16 Nov %K 100,00, %D 99,63.

## Yang tidak diverifikasi
- Frame time asli aplikasi (Ikhsan menguji kelancaran di jendela sungguhan, 21 Nov 2026, secara manual tanpa pengukuran).
- Perilaku aplikasi terhadap Supabase live sesudah RLS baca-saja (21 Nov 2026): kebijakan sudah diverifikasi lewat `pg_policy`, tetapi pengecekan di app (panel terbaca, watchlist tambah dan nonaktifkan) menunggu Ikhsan. Uji otomatis memakai repositori contoh atau tiruan.
