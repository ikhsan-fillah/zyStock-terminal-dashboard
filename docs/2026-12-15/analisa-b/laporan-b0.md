# Laporan B0: pemetaan kode sebelum analisa swing versi B

Dibuat 15 Des 2026. Tidak ada kode aplikasi yang diubah. Rujukan kode dikumpulkan oleh enam pemeta paralel yang hanya membaca, lalu diperiksa verifikator (lihat bagian 9). Label: PUTUSAN = disetujui Ikhsan, USULAN = saran, PERLU DICEK = belum terbukti.

## 1. Cabang dan keadaan kerja

- Cabang sekarang: `fitur/android-ux-20261211` (HEAD `b6de917`). Semua cabang swing (`fitur/swing-status`, `fitur/jurnal-swing`, `fitur/kalibrasi-ml`, `fitur/android`, `fix/swing-baca-analysis-result`) sudah menjadi leluhur HEAD, jadi kode swing terbaru ada di sini.
- Usulan: cabang baru `fitur/analisa-b-20261215` dari HEAD ini. Cabang ini ikut membawa kode HP Android. Aturan proyek memisahkan kode HP dari desktop lewat batas impor (`test/kebijakan/batas_impor_seluler_test.dart`), jadi ini aman, tetapi perlu diketahui.
- Perubahan belum dikomit: tidak ada file terlacak yang berubah. Yang belum terlacak hanya `docs/2026-12-15/` (paket dokumen ini) dan `flutter_01.png` (tidak terkait, tidak ikut dikomit).

## 2. Peta kode yang akan dipakai atau disentuh

### Panel Minta analisa dan tampilan Analisa (desktop)
- `lib/features/swing/panel_minta_analisa.dart:31-64` `TombolSalinSwing`: tempat tombol "Analisa dengan Claude" di samping "Salin permintaan". `:126-178` `PemeriksaanData`.
- `lib/features/swing/pemeriksaan.dart:40-195` `pemeriksaanSwingProvider`: hanya menampilkan chip, tidak menolak. Tidak ada cek 60 bar (G2) dan tidak ada penolakan basi (G1).
- `lib/features/swing/permintaan_swing.dart:10-95` `PermintaanSwingNotifier`: pola Notifier yang ada untuk antrean salin.
- `lib/features/swing/panel_hasil_analisa.dart:35-93` `PanelAnalisa`, `layar_swing.dart:34-107` `LayarSwing`, `panel_swing_ringkas.dart` (tab Detail).
- Pemuat ulang daftar (G16): `lib/features/swing/data_swing.dart:18-58,192-208` (`swingDasarProvider`, `swingStatusDasarProvider`, `swingSemuaProvider`, polling 30 detik).
- Penyusun kalimat lama: `lib/core/swing/kalimat_permintaan.dart:13-83` (memakai rule_version lama `swing-claude-v1` di `:27`).

### Repository swing
- `lib/data/repositories/swing_repository.dart:7-17` interface hanya `semua({batas})` dan `statusSemua()`.
- `lib/data/repositories/swing_repository_live.dart:17-123` select eksplisit 16 kolom (tanpa `rule_version`, `created_at`, `user_id`), parser `dariSwingAnalisa`, `semua` dengan dedupe kunci `ticker|tanggal` (`:102-106`). Tidak ada penanganan `PostgrestException`.
- Model: `lib/data/models/swing_analisa.dart:13-103`; enum: `lib/core/swing/istilah_swing.dart:13-125`.
- Yang ikut terkena bila interface berubah: `SwingRepositoryCache` (HP, `lib/data/seluler/repositori_cache.dart:241-267`), `SwingRepositoryContoh`, dan lima fake di `test/features/seluler/`.
- Pola galat tulis yang bisa ditiru: `lib/data/repositories/watchlist_galat.dart:13-53`, `permintaan_analisa_repository.dart:41-126` (`KirimGagal`).

### Indikator dan kesegaran
- `lib/core/indikator/indikator.dart`: `sma` (`:12`), `ema` (`:33`), `rsiWilder` (`:65`), `stochRsi` (`:122`), `macd` (`:199`), `supportResist(rendah, tinggi, n)` (`:311`), `volumeVsRataRata` (`:335`). Semua murni Dart.
- `lib/core/teknikal/ringkasan_teknikal.dart:173` `hitungTeknikal`: hanya bar terakhir.
- Kesegaran: enum tunggal `FreshnessStatus` (`lib/core/status/freshness_status.dart:10`), `statusHarga` dan `hariBursaSeharusnya` / `acuanHariBursa` (`lib/core/status/sumber_status.dart:61-129`), `hariKerjaTerakhir` dan `selisihHariBursa` (`lib/core/berita/hari_bursa.dart`), kalender libur `lib/core/berita/libur_bursa.dart` (hanya 2026 dan 2027; 2027 belum final).
- Bar harga: `PriceBar` (`lib/data/models/price_bar.dart:8`, volume dalam LEMBAR); bar 120 terakhir: `barUtamaProvider` (`lib/features/utama/data_utama.dart:12-38`).

### Tick, ML, broker, format
- `lib/core/idx/tick_size.dart:13-44`: `tabelTick`, `tickSize`, `bulatkanKeTick`, `kelipatanTick`. Isinya sama dengan `tick()` di `contoh/uji_swing.dart` (<200:1, <500:2, <2000:5, <5000:10, selebihnya 25). Q11 (tabel resmi BEI) tetap belum diverifikasi.
- ML: `lib/data/models/ml_prediction.dart` (`probUp`, `baseRate`), `lib/data/repositories/ml_repository_live.dart:31` `prediksi(ticker, batas, modelVersion)`, `lib/features/utama/ml/data_ml.dart:59-66`. Aturan proyek (tanpa `select('*')`, tanpa `ml_model.params`) sudah dipatuhi di sana.
- Broker: `lib/data/repositories/broker_repository_live.dart:125-162` (`ringkasan(ticker, {tanggal, rentang, investor})`), `lib/core/broker/top5_kelompok.dart:82` `hitungTop5`, `lib/features/detail/broker/data_broker.dart:27`.
- Format: `lib/core/format/format_angka.dart` (`teksKosong = '-'`, `tandaMinus = '−'`, `formatInt`, `formatDesimal`, `formatLot`), `format_tanggal.dart`.

### Infrastruktur proses dan jendela
- Penutupan jendela: tidak ada penanganannya di `lib/`. `window_manager` tidak ada di `pubspec.yaml`. Runner Windows di `windows/runner/flutter_window.cpp:50-69`. Kandidat tanpa paket baru: `AppLifecycleListener.onExitRequested`.
- Tidak ada pemakaian `Process.run` / `Process.start` di `lib/`. Folder `lib/core` harus bebas Flutter (`test/kebijakan/core_tanpa_flutter_test.dart`).
- Pola Notifier + sealed: `lib/features/shell/muat_harga_controller.dart:37-106`, `lib/bersama/auth_provider.dart:9-69`. Provider repository: `lib/data/repositories/providers.dart:63-270`.
- Sesi login: `lib/data/repositories/auth_repository.dart:5-69` hanya memberi `userId`; tidak ada `refreshSession` (G6). Sesi latar HP punya logika serupa di `lib/data/seluler/sesi_latar.dart:58-181`.
- Desktop tidak punya layar Pengaturan (hanya HP: `lib/features/seluler/layar_pengaturan.dart`). Footer: `lib/features/shell/bar_status.dart:17-117` hanya memuat enam sumber berbasis `StatusSumberAsync`.
- Paket: `timezone` dan `intl` hanya transitive. Tidak ada helper "awal hari WIB"; hanya `tanggalWib` (`hari_bursa.dart:10-12`). WIB = UTC+7 tetap, tanpa DST.
- Tes kebijakan yang akan tersentuh: `test/kebijakan/hanya_membaca_test.dart` (melarang insert ke `swing_analisa`), `tanpa_rahasia_test.dart` (melarang tulisan `ANTHROPIC_API_KEY` di `lib/`), `tanpa_panggilan_luar_test.dart`, `tanpa_log_rahasia_test.dart`.

## 3. Hasil `claude --version` dan `claude --help`

- Versi terpasang: `2.1.347 (Claude Code)`. Letak: `C:\Users\ichsa\.local\bin\claude.exe` (juga ditemukan `where.exe claude`). Uji sebelumnya memakai v2.1.259, jadi perilakunya perlu diuji ulang di versi ini.
- `ANTHROPIC_API_KEY` tidak terisi di shell ini (hanya diperiksa di sesi ini; app harus tetap menyaring env, G7).
- Flag G8 yang tercantum di `claude --help`: `-p/--print`, `--model`, `--output-format`, `--json-schema`, `--tools` ("" = tanpa alat), `--strict-mcp-config`, `--disallowedTools`, `--no-session-persistence`, `--permission-prompts` (`host` atau `none`).
- **`--system-prompt-file` TIDAK tercantum di `claude --help`** (hanya muncul sebagai `--system-prompt[-file]` di teks `--bare`). Saya mengujinya langsung tanpa memanggil model: `claude -p --system-prompt-file <file tidak ada>` menjawab "System prompt file not found", jadi flag diterima, hanya tersembunyi dari bantuan. Ini berbeda dari prompt B0 ("pastikan setiap flag muncul di `claude --help`"). Perlu keputusan: terima (diuji di B3) atau ganti memakai `--system-prompt` dengan isi file.
- `--bare` tidak dipakai (sesuai G8).

## 4. Perbedaan desain dengan kode, dan antar dokumen

1. Belum ada kode B sama sekali (tidak ada `analisa_b`, `PenjalanClaude`, `simpanAnalisaB`, `swing-claude-cli`). Komentar `swing_repository.dart:3-6` ("PERLU SKEMA (Q6)", "aplikasi tidak menulis hasil swing") akan usang.
2. CLAUDE.md aturan b hanya memuat pengecualian 14 Des (`permintaan_analisa`); pengecualian 15 Des 13.39 (insert `swing_analisa`) belum ada. `docs/kontrak-data.md:155-161` masih "hanya select". `docs/fase1/keputusan-implementasi.md` bagian 6 masih menulis "[TERBUKA] Menjalankan Claude Code dari tombol ... ketentuan layanannya belum diperiksa". Itu sama dengan Batasan A.7 yang masih PERLU DICEK.
3. **Tanggal acuan.** Dokumen (G1/G15): tanggal bar terakhir saham itu. Kode panel sekarang: `tanggalPenutupan` dari `kesegaranProvider.refDate` (acuan global), bukan bar terakhir saham itu. Bila saham tertinggal, kalimat memakai tanggal yang tidak punya bar.
4. **G1 (basi)** bukan satu fungsi: ada `hariBursaSeharusnya` (jam HP, ambang 20:00 WIB, kalender libur 2026 dan 2027) dan `acuanHariBursa` (memakai `ref_date` server). Keduanya dipakai di app. Libur dadakan hanya tertangkap lewat `ref_date`.
5. **Aturan arah MA20 (G14, USULAN)** tidak punya dasar di kode: tidak ada kemiringan MA20, tidak ada "MA20 5 bar sebelumnya", tidak ada ambang sideways. Yang ada hanya `trenIhsg` dan arah kategori MA (posisi harga).
6. **Tabel "Indikator 15 bar"** dan ringkasan di `contoh/prompt_BBCA.txt` belum ada penyusunnya: perlu deret per bar (MA20, MA50, MACD, signal, hist, RSI14, StochK/D, vol lot, VMA20 lot), VMA20 mutlak (kode hanya punya `volumeRasio`), tertinggi/terendah 20/60/120 bar (bisa dari `supportResist(n)`, tetapi `null` bila bar kurang dari n).
7. **Broker 7D di prompt** (net beli total, net jual total, selisih per kelompok, investor Semua dan Asing): tidak ada fungsi agregasi seperti itu (hanya `hitungTop5`). `BrokerRingkasan` tidak memuat `quality`, dan `_dariBatch` tidak memfilter `range_end` untuk rentang bukan Latest. CLAUDE.md (22 Nov) menyebut 7D belum ada, sedangkan contoh prompt 14 Des memuat 7D. Keadaan database tidak bisa saya periksa (tanpa Supabase).
8. **Dedupe `ticker|tanggal` di `SwingRepositoryLive.semua`** menyembunyikan baris B bila ada baris lain di ticker dan tanggal yang sama (versi A atau lama), padahal G3 hanya menolak duplikat versi B.
9. Antar dokumen paket: batas waktu 3 menit (PUTUSAN) vs 6 menit di `uji_swing.dart` dan rangkuman bagian lama; G8 mewajibkan `--tools ""` tetapi `uji_swing.dart` mengulang tanpa `--tools` bila `structured_output` kosong; rangkuman masih berlabel "USULAN desain"; rujukan "folder sama" ke dokumen 13 Des sebenarnya di `docs/2026-12-13`; teks pengecualian (13.39) menulis "SL < zona < TP1 < TP2" sedangkan G14 menulis `sl < zona_bawah <= zona_atas < tp1 < tp2`.
10. **Berkas yang dijanjikan dokumen tetapi tidak ada**: `contoh/hasil-uji/` hanya memuat enam hasil Uji 4 (Sonnet dan Opus); tiga hasil Uji 4b (dasar G8) tidak ada; `jalankan_uji4.ps1` dan paket zip yang dirujuk `uji-claude-p` tidak ada.
11. **Kunci `mentah` kosong (`null`) di keenam berkas hasil uji** (sudah saya periksa langsung). Padahal prompt B2 mensyaratkan: `baca_keluaran` dari `mentah` harus menghasilkan `structured_output` yang sama. Tes itu tidak bisa dibuat sesuai petunjuk. Bukti nyata stdout `claude --output-format json` yang utuh belum ada di repo.
12. Prompt B2 menyebut "6 file contoh" sedangkan G-tes menyebut "9 JSON hasil uji". Yang ada: 6 (Uji 4).
13. Ketentuan langganan untuk pemakaian otomatis `claude -p` belum diverifikasi (Batasan A.7). Cara kirim SIGINT di Windows belum diuji. Pola pesan batas kuota ("langganan") belum punya contoh stdout.
14. Status G19 (apakah `evaluasi_swing_status` menangani `menggantikan_id`) belum bisa diperiksa dari sini; itu pekerjaan ML-B1 butir 5.

## 5. Pertanyaan yang memerlukan keputusan Ikhsan (dengan saran bawaan)

Saran bawaan dipakai bila Ikhsan tidak menjawab, dan ditandai USULAN di komentar kode (aturan m).

| # | Pertanyaan | Saran bawaan |
|---|---|---|
| 1 | Tanggal acuan = tanggal bar terakhir saham itu (G1/G15) atau `ref_date` global? | Bar terakhir saham itu untuk `tanggal`; "basi" diputuskan dengan `acuanHariBursa` memakai `ref_date` (tahan libur dadakan). |
| 2 | Rumus arah MA20 untuk G14: jendela 5 bar? ambang sideways berapa persen? | Fungsi disediakan tetapi pemeriksaan arah MA20 NONAKTIF sampai Ikhsan menetapkan ambang; sisa G14 aktif. |
| 3 | Metode baru taruh di `SwingRepository` (menyentuh cache HP dan lima fake) atau interface terpisah `AnalisaBRepository` khusus desktop? | Interface terpisah; jalur HP tidak berubah. |
| 4 | Dedupe `ticker\|tanggal`: baris B menang atas baris lain di tanggal yang sama, atau kunci ditambah `rule_version`? | Tambah `rule_version` ke kunci dan ke select (perlu menambah field ke model). |
| 5 | Boleh mengubah `hanya_membaca_test.dart` dan `tanpa_rahasia_test.dart` (tes penjaga aturan) untuk pengecualian B? Cara menyaring `ANTHROPIC_API_KEY` tanpa menulis namanya di `lib/`: hapus semua variabel berawalan `ANTHROPIC_` dari env anak. | Ya untuk pengecualian satu berkas repository dan penyaringan berawalan; setiap perubahan tes ditampilkan ke Ikhsan. |
| 6 | Penutupan jendela: `AppLifecycleListener.onExitRequested` (tanpa paket baru, perlu diuji di `.exe`) atau paket `window_manager`? | Coba `onExitRequested` dulu; paket hanya bila terbukti tidak jalan. |
| 7 | Letak pengaturan path `claude.exe` karena desktop tidak punya layar Pengaturan. | `SharedPreferences` seperti zoom, diisi lewat dialog kecil di panel Analisa. |
| 8 | Bagian broker di prompt: agregasi baru 7D seperti contoh, atau net top-5 per kelompok? Bila batch 7D tidak berakhir di tanggal acuan: ditulis "-"? | Agregasi baru, dan "-" bila batch tidak berakhir di tanggal acuan. |
| 9 | ML tidak ada untuk tanggal acuan: tolak atau lanjut dengan bagian ML "-"? | Lanjut dengan "-" (contoh prompt menyebut ML pendukung minor). |
| 10 | `--system-prompt-file` tersembunyi dari `--help` tetapi berfungsi: terima? | Terima, dengan uji langsung di B3 dan catatan versi `2.1.347`. |
| 11 | Ulang saat `structured_output` null: pakai flag G8 yang sama, atau seperti `uji_swing.dart` (ulang tanpa `--tools`)? | Flag G8 yang sama (G8 wajib). |
| 12 | Fixture nyata: boleh saya jalankan satu `claude -p` pendek di laptop ini (memakai kuota langganan, sekitar 10 ribu token) untuk mendapat stdout mentah asli, atau Ikhsan menyalin stdout mentah dan hasil 4b ke `contoh/hasil-uji/`? | Sampai ada fixture, tes `baca_keluaran` memakai bentuk yang terdokumentasi di dokumen headless dan ditandai PERLU DICEK. |
| 13 | Tambahan teks di aturan c/b: "app menjalankan `claude.exe` lokal milik pengguna dan tidak memanggil API Anthropic" agar tidak bertentangan dengan larangan memanggil Anthropic dari kode. Teks pengecualian 13.39 disalin persis. | Salin persis, lalu tambah satu kalimat penjelas terpisah, ditandai USULAN. |
| 14 | Sebelum 20:00 WIB bila bar hari itu sudah ada: boleh jalan? | Boleh (acuan = bar terakhir, G15). |

## 6. Dampak ke rencana tahap

- **ML-B1** (repo lain, SQL): belum dikerjakan dari sini. Harus selesai dan diverifikasi sebelum uji nyata B4/B6; tanpa itu insert dijawab 42501.
- **B1**: bisa langsung. Termasuk perubahan CLAUDE.md dan `keputusan-implementasi.md` (teks persis 13.39 dan putusan 14.33, 14.35, 14.55).
- **B2, B3, B4**: menyentuh berkas terpisah dan bisa paralel setelah B1, kecuali B4 menunggu jawaban pertanyaan 3 dan 4, dan B2 menunggu pertanyaan 1, 2, dan 12 untuk bagian terkait.
- **B5**: menunggu B2 sampai B4. Butuh jawaban 6 dan 7.
- **B6**: uji nyata, hanya setelah ML-B1 diterapkan dan diverifikasi serta Ikhsan hadir.

## 7. Risiko

- Tes penjaga (`hanya_membaca_test`, `tanpa_rahasia_test`) akan gagal begitu kode B ditulis; ini disengaja dan perlu pengecualian sempit yang disetujui.
- Ketentuan langganan untuk pemakaian otomatis belum diverifikasi; bila ternyata tidak diizinkan, seluruh fitur B bergantung pada keputusan itu.
- Kalender libur 2027 belum final; setelah itu G1 bergantung pada `ref_date`.
- Tabel tick (Q11) belum diverifikasi resmi.

## 8. Yang sudah dikerjakan di B0

- Memeriksa cabang dan keadaan kerja; memetakan kode; menjalankan `claude --version` dan `claude --help`; menguji keberadaan `--system-prompt-file` tanpa memanggil model; memeriksa fixture hasil uji.
- Tidak ada perubahan ke Supabase, kode aplikasi, `CLAUDE.md`, atau pubspec.

## 9. Verifikasi rujukan

Verifikator terpisah memeriksa 159 klaim path dan simbol dari pemeta: 158 benar, 1 salah. Yang salah: nama `PermintaanHpNotifier` tidak ada. Kelas yang benar adalah `PermintaanNotifier` (`lib/features/seluler/data_permintaan_hp.dart:71`, `AsyncNotifier<List<PermintaanAnalisa>>`); metode `muat()` di baris 138 dan pola G16 (`ref.invalidate(swingDasarProvider)` dan `swingStatusDasarProvider`) ada di baris 155-166. Nama yang salah itu tidak dipakai di bagian 2 laporan ini.
