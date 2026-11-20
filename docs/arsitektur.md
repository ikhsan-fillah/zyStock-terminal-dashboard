# Arsitektur zyStock Terminal Dashboard

Tiga lapis. Arah ketergantungan satu arah: UI → provider → repositori.

```
UI (lib/features/*, lib/ui/*)
  │  hanya membaca/menonton provider Riverpod
  ▼
Provider Riverpod (di tiap fitur, plus lib/data/repositories/providers.dart)
  │  hanya memanggil antarmuka repositori (abstract class)
  ▼
Repositori (lib/data/repositories)
  ├─ antarmuka            XxxRepository            (abstract interface class)
  ├─ implementasi live    XxxRepositoryLive        (Supabase, HANYA membaca)
  └─ implementasi contoh  XxxRepositoryContoh      (data lokal, tanpa jaringan)
```

## Aturan lapis
- UI tidak mengimpor `supabase_flutter` dan tidak mengimpor `lib/data/supabase/`. Uji pemindai di `test/kebijakan/` (P15) menjaganya.
- Provider tidak tahu apakah repositori live atau contoh. Pemilihan implementasi terjadi di satu tempat saja (composition root): `sumberDataRepositoryProvider` di `lib/data/repositories/providers.dart`, berdasarkan `AppConfig.mode`.
- Hanya lapis live yang menyentuh Supabase. Semua baca (CLAUDE.md aturan b); satu-satunya tulis adalah tabel `watchlist`.
- `lib/core/*` murni Dart: tanpa UI, tanpa Supabase. Mudah diuji.

## Peta folder
| Folder | Isi |
|---|---|
| `lib/core/config` | Pembaca env (`AppConfig`, `ModeData`), versi build |
| `lib/core/format` | Format angka Indonesia, tanggal, "-" untuk data kosong |
| `lib/core/chart` | Peta koordinat, tata letak, rentang, dan label sumbu chart (murni Dart, P8) |
| `lib/core/broker` | Keadaan panel broker dan hari bursa tertinggal (P11) |
| `lib/core/idx` | Kode saham, tick size IDX |
| `lib/core/indikator` | Indikator teknikal murni |
| `lib/core/ml` | Pemilihan model produksi, rekam jejak (Wilson), status prediksi (P10) |
| `lib/core/teknikal` | Ringkasan teknikal murni dan penanda aksi korporasi (P9) |
| `lib/core/status` | Enum `FreshnessStatus` (segar, sebagian, basi, kosong, dimatikan), dengan label dan ikon bentuk ● ◐ ○ |
| `lib/core/swing` | Logika analisa swing murni |
| `lib/data/supabase` | Inisialisasi klien (P4) |
| `lib/data/models` | Model bertipe dari kontrak data |
| `lib/data/repositories` | Antarmuka, implementasi live, implementasi contoh, provider |
| `lib/features/{shell,utama,watchlist,detail,swing,berita}` | Layar dan provider per fitur |
| `lib/ui/tema`, `lib/ui/komponen` | Token (`ZyColors`, `ZyText`), `buatTemaZy()`, `ZyScrollBehavior`; komponen bersama `Zy*` (lihat bagian Design system) |
| `test/` | Cermin `lib/`, plus `test/kebijakan/` untuk pemindai kode |
| `tool/`, `scripts/` | Skrip pendukung |

## Konfigurasi dan mode data
- Nilai env masuk saat kompilasi: `--dart-define-from-file=env/app.json` (USULAN dari panduan 2.2, terverifikasi didukung Flutter 3.47.5). Dibaca lewat `String.fromEnvironment` di `AppConfig.dariLingkungan()`.
- `DATA_MODE` = `live` (bawaan bila kosong) atau `sample`.
  - `live` butuh `SUPABASE_URL` dan `SUPABASE_PUBLISHABLE_KEY`. Jika kosong, `ZyStockApp` menampilkan layar galat "env/app.json belum diisi" (`LayarGalatEnv`), bukan crash.
  - `sample` tidak menyentuh jaringan sehingga tidak butuh kunci.
- Layar galat dan `toString()` hanya memuat NAMA variabel, tidak pernah nilainya. Tidak ada kode yang mencetak kunci ke log.
- Uji menimpa konfigurasi lewat `appConfigProvider.overrideWithValue(...)`.

## Jendela Windows
`windows/runner/main.cpp`: judul "zyStock", ukuran awal 1440x900, minimum 1100x700 (piksel logis, dikalikan skala DPI).
Perubahan C++: `main.cpp` memberi judul dan ukuran awal baru lalu memanggil `SetMinimumSize(1100, 700)`. Di `win32_window.{h,cpp}` ditambah metode itu plus penanganan `WM_GETMINMAXINFO` yang menaruh ukuran minimum (dikalikan DPI jendela) ke `ptMinTrackSize` sehingga pengguna tidak bisa menyusutkan jendela lebih kecil. Ukuran dihitung sebagai ukuran luar jendela, sama dengan perilaku ukuran awal bawaan template.

## Design system (P2)
- **Token**: `ZyColors` (`lib/ui/tema/zy_colors.dart`) adalah satu-satunya berkas yang boleh memuat nilai hex; uji `test/kebijakan/warna_hanya_di_tema_test.dart` menjaganya. `ZyText` memuat skala tipografi Lampiran C.2: IBM Plex Sans untuk teks, IBM Plex Mono dengan angka tabular untuk angka dan kode.
- **Tema**: `buatTemaZy()` (gelap). Ripple dan overlay dimatikan. Fokus keyboard digambar komponen sebagai cincin aksen 2 px (`ZyFocusable`).
- **Scrollbar**: `ZyScrollBehavior` dipasang di `MaterialApp`; tanpa scrollbar, area tetap bisa digulir dengan mouse, wheel, drag (aturan h).
- **Komponen** (`lib/ui/komponen/`, satu berkas masing-masing): `ZyPanel`, `ZyTag` (12 varian), `ZyStatusTag` (dari `FreshnessStatus`), `ZyKvRow`, `ZyChangeText`, `ZyButton`, `ZyIconButton`, `ZyToggleGroup`, `ZyHonestWarning`, `ZyEmptyState`, `ZyCommandBar`, plus pembungkus dasar `ZyFocusable` (hover, fokus, Enter/Spasi, target minimum 20 px).
- **ZyChangeText** menerima arah (`ZyArah`) dan besaran mutlak yang SUDAH diformat; format angka Indonesia ada di `core/format` (P3). Selalu ada simbol (▲ ▼ ◆) dan tanda (+ atau − U+2212); data kosong "-".
- **Galeri**: rute debug `/galeri` dibuat di P2 dan DIBUANG di p07a (di luar shell, tanpa jalan kembali; Ikhsan setuju dihapus). Komponen tetap diuji lewat uji widget masing-masing.
- Lebar komponen mengikuti isi. Jangan memakai `Container(alignment: ...)` untuk membungkus tombol/tag karena ia mengembang ke lebar maksimum (pernah menjadi cacat di P2).

## Fungsi inti `lib/core/` (P3)
Murni Dart: tanpa Flutter, tanpa Supabase (dijaga `test/kebijakan/core_tanpa_flutter_test.dart`).

| Berkas | Isi |
|---|---|
| `format/format_angka.dart` | `adaNilai`, `formatInt`, `formatDesimal`, `formatTanda`, `formatPersen` (satuan persen, bukan pecahan), `formatHarga`, `formatHargaKode` (indeks 2 desimal), `formatLot` (dari LEMBAR, floor). Null, NaN, tak hingga menjadi "-"; 0 tetap "0". Hasil yang membulat ke nol tidak diberi minus. |
| `format/format_tanggal.dart` | "17 Nov 2026", "Sel 17 Nov 2026", "Penutupan Sel 17 Nov 2026", "20:00 WIB" (konversi UTC+7 dari instan), `tanggalDariIso`. Tanggal bursa = tanggal kalender tanpa konversi zona. |
| `idx/kode_saham.dart` | `validasiKode` (4 huruf, hasil sealed `KodeValid`/`KodeTidakValid`), `pesanTidakAdaData`, `kodeIhsgYahoo`, `labelIhsg`, `isIndeks`. |
| `idx/tick_size.dart` | `tabelTick` (PERLU DICEK ke BEI, Q11), `tickSize`, `bulatkanKeTick` (seri ke atas), `kelipatanTick`. |
| `status/freshness_status.dart` | Enum `FreshnessStatus` + `dariViewHarga` (pemetaan USULAN dari `v_price_freshness`). |
| `indikator/indikator.dart` | `sma`, `ema` (benih SMA), `rsiWilder` (datar = null), `macd`, `atrWilder`, `bollinger` (simpangan baku populasi), `supportResist`, `volumeVsRataRata`. Keluaran sejajar masukan, null untuk bar yang belum cukup. |
| `swing/hitung_rr.dart` | `hitungRR` (sealed `RRValid`/`RRGalat`), teks "1:1,5 / 1:2,5". |
| `swing/kalimat_permintaan.dart` | `bangunKalimatPermintaan`, konstanta `targetSimpanSwing` (Q7). |
| `swing/wilson.dart` | `wilsonInterval` (95%, rumus di komentar). |
| `data_contoh/bar_contoh.dart` | `buatBarContoh(kode)`: OHLCV harian deterministik (FNV-1a + mulberry32 buatan sendiri), 1300 bar, hari kerja mundur dari 17 Nov 2026, kelipatan tick. Kalender libur tidak dimodelkan. |

### Acuan indikator
`tool/acuan_indikator.py` (pandas + numpy, rumus ditulis ulang di Python, deret masukan berbenih tetap) menghasilkan `test/fixtures/acuan_indikator.json` (120 bar). `test/core/indikator/indikator_acuan_test.dart` membandingkannya dengan toleransi 1e-9. Buat ulang: `python tool/acuan_indikator.py`. Tidak ada nilai yang disalin dari sumber luar.

## Supabase, login, dan sesi (P4)
- **Inisialisasi** (`lib/data/supabase/supabase_client_provider.dart`): `Supabase.initialize(url:, publishableKey:, ...)`. Di supabase_flutter 2.18.3 parameter kunci bernama `publishableKey`; `anonKey` sudah deprecated. `debug: false` (paket tidak menulis log auth), `detectSessionInUri: false` (tanpa OAuth, pengamat deep link tidak dijalankan).
- **Composition root** `main()`: di mode live, `inisialisasiSupabase` dijalankan sebelum `runApp`, kliennya dipasang lewat `supabaseClientProvider.overrideWithValue`. Bila gagal, aplikasi menampilkan layar galat "Gagal menyiapkan koneksi ke Supabase" tanpa detail (bisa memuat konfigurasi). Mode sample tidak menyentuh Supabase.
- **Sesi aman**: `SecureLocalStorage` (turunan `LocalStorage` milik paket) menyimpan sesi di `flutter_secure_storage` (Windows: terenkripsi), bukan SharedPreferences (berkas JSON teks biasa). Verifier PKCE juga dialihkan ke penyimpanan aman (`SecureGotrueAsyncStorage`). Build Windows dengan `flutter_secure_storage` 11.2.0 berhasil tanpa komponen tambahan (tidak butuh ATL).
- **Pemulihan sesi**: begitu `Supabase.initialize` selesai, sesi tersimpan sudah terpasang sebagai `currentSession` (`setInitialSession`). Pembaruan token yang gagal memancarkan `signedOut`. Karena itu status auth hanya dua keadaan, `AuthMasuk` dan `AuthKeluar`, tanpa layar "memuat".
- **Tiga lapis auth**: `AuthRepository` (antarmuka; hanya `SesiPengguna(userId)`, tanpa token/email), `AuthRepositoryLive`, `AuthRepositoryContoh`; `AuthNotifier` (`authProvider`) dan `LoginController` di `features/shell`. Pesan galat login (Bahasa Indonesia): kredensial salah, tidak ada jaringan, tak terduga. Pengelompokan galat memeriksa jenis dan kode (`invalid_credentials`), tidak pernah membaca pesan. Email dan kata sandi tidak disimpan di state dan tidak dicatat.
- **Router**: belum masuk dialihkan ke `/login`, sudah masuk dari `/login` ke `/` (fungsi murni `tentukanPengalihan`). Rute debug `/cek` hanya ada di `kDebugMode` (`/galeri` sudah dibuang di p07a).
- **Mode sample**: tanpa Supabase dan tanpa login; bar atas sementara menampilkan tag amber "DATA CONTOH · MOCKUP". Tombol Keluar (live saja) hanya placeholder sampai P6.
- **`ambilBerhalaman`** (`lib/data/supabase/ambil_berhalaman.dart`): menggabungkan halaman `range()`. Karena batas baris server belum terverifikasi (PERLU DICEK), ia tidak menganggap halaman pendek sebagai akhir; ia berhenti pada halaman kosong (satu permintaan tambahan). Ada pagar `batasHalaman`.
- **Kebijakan hanya-membaca** (`test/kebijakan/hanya_membaca_test.dart`): `.from('tabel')` hanya di `lib/data/repositories/`; `.rpc(` dan `.upsert(` dilarang; rantai `.from(...)` dengan insert/update/upsert/delete dilarang; kecuali `lib/data/repositories/watchlist_*` (P7). Pemindai membaca rantai pemanggilan, bukan nama metode saja, sehingga `List.insert`, `Map.update`, dan `FlutterSecureStorage.delete` tidak ikut terhitung. `test/kebijakan/tanpa_log_rahasia_test.dart` melarang `print`, `debugPrint`, `dart:developer`, dan paket logging di `lib/`.
- **Risiko yang diketahui**: `Supabase.initialize` memanggil `setInitialSession` dengan sesi tersimpan walau token sudah kedaluwarsa; selama pemulihan token berjalan, kueri pertama bisa gagal sesaat sebelum `signedOut` atau token baru tiba.

## Model data dan repositori (P5)
- **Model** (`lib/data/models/`): tak-berubah (`final`, `const`), `fromJson`, dan `kolomSelect` (daftar kolom untuk `select`, satu per satu; tidak pernah `select('*')`; `ml_model.params` dan `user_id` tidak termuat). Model: `PriceBar`, `FreshnessRow`, `WatchlistItem`, `MlPrediction` (+`MlDriver`, `SinyalMl`), `MlModelInfo`, `MlCycle` (+`StatusRevisi`), `MarketSignal`, `AnalysisResult`, `NewsItem` (+`SentimenLabel`), `BrokerRow`/`BrokerRingkasan` (USULAN, Q5), `SwingAnalisa` (PERLU SKEMA, Q6).
- **Parsing defensif** (`json_helper.dart`): `toDoubleOrNull` menerima int, double, String; `PembacaJson` membedakan kolom WAJIB (kunci/identitas: hilang atau null melempar `ParsingGalat` bertabel dan berkolom) dan OPSIONAL (hilang, null, atau string kosong menjadi null). Nilai yang ada tetapi sampah ("abc") tetap melempar, tidak diam-diam menjadi null. Kolom ekstra diabaikan. Galat tidak memuat nilai data. 0 sungguhan tetap 0.
- **`prob_up`** didokumentasikan di `MlPrediction` sebagai peluang menyentuh batas ATAS lebih dulu, bukan peluang naik; bandingkan dengan `base_rate`.
- **Kolom yang SENGAJA tidak dimuat** karena namanya tidak tercatat di kontrak (aturan i): `ml_cycle.out5_*`/`out10_*`, kolom saham `ml_cycle`, `market_signal.news_*`. Daftar lengkap di `docs/permintaan-skema.md`.
- **Antarmuka** (`abstract interface class`): `HargaRepository`, `WatchlistRepository`, `MlRepository`, `BrokerRepository`, `SwingRepository`, `BeritaRepository`, masing-masing dengan implementasi live dan contoh. Harga dan Watchlist sudah lengkap (live baca-saja, contoh dari generator deterministik). ML, Broker, Swing, Berita berupa kerangka yang melempar `UnimplementedError` menyebut tahapnya (`repository_belum_dibuat.dart`). Penamaan seragam `XxxRepository` (disamakan di p07b; sebelumnya repositori P1/P4 memakai awalan `Repositori…`: `AuthRepository`, `CekKoneksiRepository`, `SumberDataRepository` dulunya `RepositoriAuth`, `RepositoriCekKoneksi`, `RepositoriSumberData`). Berkas mengikuti pola `xxx_repository[_live|_contoh].dart`.
- **Harga live**: `HargaRepositoryLive.muatBar` mengambil terbaru dulu (`order('trade_date', ascending: false)`), berhalaman dan dibatasi `jumlah` (bawaan 1.300), lalu membalik ke urutan naik di Dart. `ascending:` ditulis eksplisit pada setiap `order()`. `ambilBerhalaman` kini punya `maksBaris`: permintaan terakhir diperkecil dan tidak ada permintaan tambahan setelah batas tercapai.
- **Provider** di `lib/data/repositories/providers.dart`: `hargaRepositoryProvider`, `watchlistRepositoryProvider`, `mlRepositoryProvider`, `brokerRepositoryProvider`, `swingRepositoryProvider`, `beritaRepositoryProvider`.
- **/cek**: ditambah kartu "d. HargaRepository" dengan tombol "Muat 5 tahun BBCA" yang menampilkan jumlah bar, tanggal awal-akhir, `n_bars` dari `v_price_freshness`, kecocokannya, dan apakah lebih dari 1.000 bar.
- **Pemindai hanya-membaca diperketat**: kini mengenali `.from(...)` pada klien walau argumennya konstanta (`.from(PriceBar.tabel)`), bukan hanya literal string.

## Shell dan layar Utama (P6)
- **Shell** (`lib/features/shell/shell_page.dart`, `ShellRoute` di `router.dart`): bar perintah 40, tab halaman 30, isi halaman, bar status 26. Login dan `/cek` berada di luar shell. Halaman Detail, Analisa swing, dan Berita berupa `LayarFase` (status kosong + tag FASE BERIKUTNYA) sampai tahapnya.
- **Lebar minimum tata letak 1080** (bukan 1100): jendela minimum 1100 adalah ukuran LUAR, area klien ±1084 px di Windows. Di bawah 1080 isi digulir horizontal. Pada jendela minimum seluruh Utama muat tanpa gulir.
- **Bar perintah** menampilkan tanggal penutupan dari `ref_date` `v_price_freshness` baris IHSG (bukan jam komputer). Mode sample menampilkan tag amber "DATA CONTOH · MOCKUP" dan menyembunyikan Keluar.
- **Tata bahasa perintah: USULAN** (belum diputuskan Ikhsan; `lib/core/perintah/perintah.dart`): `KODE` (juga `IHSG`) memilih saham dan membuka Utama; `DETAIL KODE`, `SWING KODE`, `NEWS KODE` membuka halaman terkait. Kode tidak valid: "Kode IDX harus 4 huruf."; kode valid tanpa data harga: `pesanTidakAdaData` (diperiksa lewat `HargaRepository.bar(kode, jumlah: 1)`). `NEWS` sendirian dibaca kode saham "NEWS". "BBCA GP" (dari placeholder kanvas) tidak dikenal. Tombol "/" memfokuskan bar perintah, kecuali fokus sedang di kolom teks.
- **Saham terpilih**: `sahamTerpilihProvider` (awalnya `^JKSE`, tampil "IHSG"). Semua panel di Utama mengikuti.
- **Data Utama** (`features/utama/data_utama.dart`): `barUtamaProvider` (120 bar per saham, satu permintaan dipakai bersama judul harga dan baris watchlist), `kesegaranProvider`, `watchlistProvider`, `tanggalAcuanProvider`. Tanpa pengulangan otomatis.
- **Utama** (PUTUSAN, uji dimensi di `layar_utama_test.dart`): baris 1 tinggi 580 (watchlist 290 | chart fleksibel | analisa swing 370), baris 2 tinggi 340 (ringkasan teknikal 290 | ML 560 | berita fleksibel), baris 3 pemindai watchlist. IHSG disematkan paling atas watchlist, hanya di aplikasi, tidak dihitung di header "N saham + IHSG" dan tidak ada di pemindai.
- **Yang sudah berisi nyata**: watchlist (kode, grafik mini 20 hari, tutup, ubah), judul harga chart (kode, tutup, ▲▼ perubahan, B T R P Vol, tag kesegaran, "Yahoo · tanggal · EOD"), kolom Kode/Tutup/Ubah di pemindai, dan status Harga di bar status. Kolom pemindai lain (RSI, MA20, MACD, Vol, Skor ML, Broker, Analisa swing) ditulis "-" sampai tahap pengisinya (P9 sampai P12). Panel chart, swing, teknikal, ML, dan berita berstatus kosong dengan alasan spesifik. Penanda B di watchlist "-" (Q3), "Broker -/7".
- **Bar status**: hanya Harga yang punya status nyata (dari `v_price_freshness` saham terpilih, pemetaan USULAN); ML, Broker, Berita, Analisa Claude jujur KOSONG sampai P14.
- **Arah panah mengikuti angka yang tampil**: `RingkasanHarga.perubahanTampil` membulatkan ke 2 digit sebelum `ZyArah.dari`, sehingga -0,001% tampil "◆ 0,00%", bukan "▼ 0,00%". Q10 (USULAN): volume 0 pada indeks ditulis "-" (`formatVolumeLot`), saham tetap "0".
- **Uji memuat fonta asli** (`test/flutter_test_config.dart`): tanpa itu uji widget memakai fonta Ahem (selebar 1 em) dan overflow tidak mencerminkan tampilan sebenarnya.

## Watchlist input manual (P7)
- **Penulisan** hanya di `lib/data/repositories/watchlist_repository_live.dart`: `insert {ticker, is_active: true}` (tanpa `user_id`, diisi `auth.uid()` oleh database) dan `update is_active`. Pembaruan memakai `ticker`, bukan `id` (tipe `id` belum tercatat, A4). Tidak ada delete, upsert, atau rpc. Uji kebijakan `hanya_membaca_test.dart` memeriksa rantai `.from(...)`: di `watchlist_*` hanya `insert`/`update` pada `'watchlist'` atau `WatchlistItem.tabel` yang lolos.
- **Validasi tambah** (`features/watchlist/tambah_watchlist.dart`, fungsi murni yang diuji dengan repositori tiruan), berurutan: 4 huruf, belum aktif di watchlist, bukan IHSG, punya bar di `price_history` (`HargaRepository.bar(kode, jumlah: 1)`), baru tulis. Baris lama `is_active=false` diaktifkan lagi, bukan insert ganda. Galat jaringan, RLS, dan sesi dipetakan ke pesan Indonesia oleh `WatchlistGalat.dari` (penyebab asli disimpan) dan ditampilkan di bawah kolom input.
- **Keluarkan = nonaktifkan** (`is_active=false`) dengan konfirmasi satu klik; baris di database tetap ada, riwayat utuh, cron berhenti meng-ingest.
- **Status riwayat**: `n_bars` dari `v_price_freshness` (atau jumlah bar yang dimuat bila view tak punya baris) kurang dari 60 berarti backfill (`core/watchlist/riwayat.dart`). Baris tampil "backfill" amber dengan "-" untuk harga dan ubah; panel Chart dan ML menampilkan "BELUM ADA RIWAYAT" dan tombol yang menyalin kalimat permintaan backfill. Aplikasi tidak memanggil ingest.
- **Penanda B (Q3)**: tombol nonaktif dengan tooltip bila `broker_collect` tidak ada di baris yang dibaca. `WatchlistItem.kolomSelect` sengaja belum memuat kolom itu (memilih kolom yang tidak ada menggagalkan seluruh permintaan). "Broker n/7" dihitung dari data; "-/7" bila kolom belum ada. Kebutuhan kolom ada di `permintaan-skema.md` B5.
- **Mode sample**: `WatchlistRepositoryContoh` kini menyimpan perubahan di memori. Kode `ZZZZ` tidak punya data (ditolak), kode `BARU` hanya 12 bar (backfill).

## Chart candlestick (P8)
- **Tanpa paket chart**: semua digambar dengan `CustomPainter` supaya candlestick, tag harga terakhir, dan (nanti) garis level analisa terkendali penuh.
- **Pembagian lapis**. `lib/core/chart/` (murni Dart, diuji): `PetaX` (indeks ke x dan sebaliknya), `PetaHarga` (harga ke y, jarak 5% atas-bawah, `nilaiGrid`), `PetaSimetris` (MACD), `TataLetakChart` (bobot artboard harga 236, volume 40, RSI 56, MACD 68, jarak antararea 14, label tanggal 22; area yang dimatikan dibagi ulang), `RentangChart` dan `KonfigChart`, `label_sumbu.dart`. `lib/features/utama/chart/`: `DataChart` (bar + indikator), `SceneChart` (jendela siap gambar), painter per area, `PainterCrosshair`, dan widget `ChartHarga`.
- **Data**. `dataChartProvider(kode)` memuat sampai 1.300 bar lewat `hargaRepositoryProvider` (beda dengan `barUtamaProvider` yang 120 bar untuk judul dan watchlist) dan menghitung SEMUA indikator (MA20, MA50, RSI 14, MACD 12/26/9, Bollinger 20/2) sekali di seluruh bar. Bar yang OHLC-nya tidak lengkap dibuang; tidak ada angka pengganti. Ganti rentang hanya memotong jendela (`RentangChart.jendela`), jadi MA50 dan MACD benar juga di tepi kiri jendela. Tanpa pengulangan otomatis; galat punya tombol "Coba lagi" (`ref.invalidate`).
- **Satu peta untuk gambar dan hover**. `SceneChart` menyimpan jendela, tata letak, dan semua objek peta. Painter dan hit-test hover membaca objek yang sama, jadi gambar dan penunjuk tidak bisa berbeda. `SceneChart` bernilai (`==` atas data identik, jendela, konfigurasi, ukuran), sehingga `shouldRepaint` hanya membandingkan scene.
- **Dua lapisan**. Lapisan statis (grid, candle, MA, volume, RSI, MACD, label tanggal) ada di satu `RepaintBoundary`. Crosshair, tag harga di sumbu, dan tooltip ada di `RepaintBoundary` terpisah yang hanya mendengarkan `ValueNotifier<int?>` (indeks bar) dan `ValueNotifier<Offset?>` (posisi mouse). Gerak mouse tidak membangun ulang pohon widget dan tidak menggambar ulang candle. Legenda mendengarkan notifier indeks saja.
- **Tampilan**. Candle hijau bila tutup > buka, merah bila lebih kecil, abu bila sama. Warna bukan satu-satunya penanda: tooltip memuat Tanggal, B/T/R/P, Vol lot, dan perubahan dengan ▲ ▼ ◆ serta tanda +/− (U+2212); kolom legenda memuat nama dan angka indikator. MA20 amber (`ZyColors.warn`), MA50 biru (`accent`), RSI ungu (`ml`, pita 30 sampai 70), MACD biru dengan sinyal amber dan histogram `volUp`/`volDown`. Label harga IBM Plex Mono 10: saham dibulatkan ke tick IDX (tabel tick masih PERLU DICEK, Q11), IHSG 2 desimal. Tag harga terakhir 60x16 berwarna menurut arah terhadap tutup sebelumnya.
- **Keadaan**: memuat (kerangka setinggi chart), kosong ("BELUM ADA RIWAYAT" bila tidak ada bar berOHLC lengkap), galat (pesan + coba lagi), dan data kurang (indikator yang belum punya nilai di bar terakhir tidak digambar, legenda menulis "-", dan ada catatan "Riwayat N bar belum cukup untuk …"). Saham dengan riwayat di bawah 60 bar tetap ditangani panel (P7) sebelum chart dibuat.
- **Tinggi tetap 392 px** (`tinggiChart`) karena panel chart dibungkus `ZyPanel` yang menggulir.
- **PUTUSAN (disetujui Ikhsan setelah P8)**: rentang 1Y = 250 bar (hari bursa, bukan kalender); rentang bawaan 120H; rentang harga jendela ikut menyertakan nilai MA agar garis tidak terpotong. Catatan: Bollinger disiapkan di kode (`KonfigChart.bollinger`) tetapi tidak ada tombolnya di Utama (tampil di Detail, P11).

### Mengukur performa (belum terukur di lingkungan pengembangan)
Frame time asli (raster dan GPU) BELUM terukur: lingkungan pengembangan tidak punya DevTools dan layar. Yang ada hanya uji mikro CPU di `test/features/utama/chart/performa_chart_test.dart` (batas longgar): hitung semua indikator atas 1.300 bar sekitar 1,6 ms, paint statis 1Y (250 bar, lima area) sekitar 5 ms, paint crosshair dan tooltip sekitar 0,7 ms, bangun scene untuk empat rentang sekitar 0,3 ms (angka satu mesin, bukan jaminan).

Langkah ukur untuk Ikhsan:
1. `flutter run --profile -d windows --dart-define-from-file=env/app.json` (atau `--dart-define=DATA_MODE=sample`).
2. Buka DevTools dari URL yang dicetak (tab Performance). Aktifkan "Track widget builds" bila perlu, jangan aktifkan overlay lain.
3. Buka BBCA (ketik `BBCA`), pilih rentang 1Y, lalu gerakkan mouse melintasi chart selama sekitar 10 detik. Ulangi dengan menekan 60H, 90H, 120H, 1Y bergantian.
4. Lihat grafik frame: UI thread dan raster thread keduanya sebaiknya di bawah 16 ms (60 fps). Catat nilai terburuk dan rata-rata, dan apakah ada frame merah.
5. Bandingkan dengan "mouse diam": gerak mouse tidak boleh menaikkan jumlah build widget (hanya crosshair yang digambar ulang).

## Ringkasan teknikal, aturan "-", dan pemindai (P9)
- **Inti murni** (`lib/core/teknikal/ringkasan_teknikal.dart`): `hitungTeknikal` menerima deret sejajar (tutup, tinggi, rendah, volume) dan memakai fungsi P3 apa adanya (`sma`, `rsiWilder`, `macd`, `atrWilder`, `supportResist`, `volumeVsRataRata`, `bollinger`). Hasil `RingkasanTeknikal` bernilai null untuk indikator yang barnya belum cukup (RSI dan ATR 15 bar, MA20/support/resist/volume 20, MA50 50, MACD sinyal 34; konstanta `ButuhBar`). Tidak ada nilai pengganti dan tidak ada 0 untuk "tidak ada data".
- **Format** (`features/utama/teknikal/format_teknikal.dart`): satu fungsi per baris (`selTutupVsMa20`, `selMa20VsMa50`, `selRsi`, `selMacd`, `selAtr`, `selVolume`, `selSupportResist`) yang mengembalikan `SelTeknikal` (teks, arah, kata, warna). Dipakai bersama panel dan pemindai supaya angkanya tidak bisa berbeda. Kosong: "-" berwarna netral dengan keterangan "butuh N bar".
- **Warna dan simbol**: arah selalu ▲ ▼ ◆ dengan tanda +/− (U+2212) dan kata ("di atas MA20", "MA20 di bawah MA50"). Arah mengikuti angka yang TAMPIL (selisih yang membulat ke 0,00 tampil ◆). RSI di atas 70 atau di bawah 30 memakai kata "jenuh beli"/"jenuh jual" dan warna amber; batas dibandingkan pada angka 1 desimal yang tampil. Volume vs rata² memakai ▲ ▼ tetapi warna netral (volume tinggi bukan baik atau buruk).
- **Satu fungsi aturan volume (Q10, USULAN)**: `volumeBermakna(kode, lembar)` di `core/format/perubahan.dart`; indeks dengan volume 0 menjadi null (tampil "-"), saham tetap 0. `formatVolumeLot` dan perhitungan teknikal memakainya. Volume yang kosong di salah satu dari 20 bar terakhir membuat rasio null (rata-ratanya tidak ditebak).
- **Aksi korporasi (Q12, USULAN)**: `cariLonjakanHarga` menandai loncatan tutup lebih dari 40% antardua bar berurutan dalam 250 bar terakhir (jendela juga USULAN supaya split lama tidak menandai saham selamanya). Panel menampilkan tag "CEK AKSI KORPORASI" dengan tanggalnya. Harga TIDAK disesuaikan.
- **Dua sumber bar**. Panel Ringkasan teknikal membaca `dataChartProvider` (sampai 1.300 bar, bar dan fungsi yang sama dengan chart), jadi RSI di legenda chart sama persis dengan panel (diuji). Pemindai memakai `barPemindaiProvider` (150 bar, sesuai panduan, agar ringan). Akibatnya RSI, MACD, dan histogram di pemindai bisa berbeda sangat kecil dari panel karena benih EMA/Wilder: pada data contoh selisih maksimum RSI 4,7e-4 dan histogram MACD 2,4e-3, tidak ada teks yang berbeda. Pada data live satu digit terakhir bisa sesekali berbeda.
- **Status panel (aturan e)**: tag "HARGA <status>" dari `v_price_freshness` di header. Basi: isi diredupkan (bukan disembunyikan). Tidak ada bar sama sekali: kotak status kosong. Galat: kotak galat dengan tag GAGAL DIBACA. Memuat: pesan sementara. Segar dan sebagian tanpa perlakuan tambahan selain tag; `dimatikan` ikut tag yang sama bila muncul.
- **Pemindai**: kolom RSI 14, Tutup vs MA20, MACD (histogram), dan Vol / rata² kini terisi; Skor ML, Broker, Analisa swing tetap "-" sampai P10 sampai P12 (repositori ML, Broker, Swing masih kerangka). Saham backfill (< 60 bar) tampil "backfill" amber dan "-" di semua kolom nilai. Header memuat tag "FUNDAMENTAL: DITUNDA" dan keterangan "kolom teknikal dihitung dari harga harian · klik baris untuk memilih saham" (kata "kolom teknikal" menggantikan "semua kolom" karena Skor ML, Broker, dan Analisa swing bukan dari harga harian).
- **IHSG tidak ada di pemindai** (keputusan P6, diuji). Panduan P9 menulis "IHSG di paling atas"; perbedaan ini dilaporkan ke Ikhsan dan belum diubah.
- **Model untuk Detail (P11)** sudah tersedia di `RingkasanTeknikal`: MACD garis dan sinyal, Bollinger %B (`persenB`), support dan resist terpisah. Fungsi tampilnya dibuat di P11.

## Panel ML (P10)
- **Kontrak, bukan kanvas.** `prob_up` = peluang menyentuh batas ATAS lebih dulu daripada batas bawah dalam `horizon_days` hari bursa, bukan peluang naik. Pembandingnya `base_rate` (sekitar 0,27), bukan 0,5. Kalimat panel: "Peluang menyentuh batas atas lebih dulu: 0,357 vs base 0,272". Label sinyal memakai istilah kontrak dengan simbol dan kata: ▲ PELUANG, ◆ NETRAL, ▼ RISIKO. Tidak ada "0,50 = netral" dan tidak ada "CONDONG NAIK/TURUN" (dijaga `test/kebijakan/ml_klaim_test.dart`, yang juga melarang klaim model "akurat").
- **Skor tidak pernah tampil tanpa base rate.** `teksSkor` mengembalikan null bila base rate kosong; kartu lalu menulis "Skor: - (base rate kosong, ...)" dan tidak menampilkan angka maupun label sinyal. Skor, rekam jejak, peringatan "Bukan saran investasi.", dan model lain selalu satu panel.
- **Model produksi** dipilih satu fungsi (`core/ml/model_produksi.dart`, `pilihModelProduksi`): model AKTIF, versi berawalan `ml-logit-ta-tb10` pada batas segmen (`ml-logit-ta-tb100` bukan), bukan `-cand`; bila ada beberapa, versi terbaru. Bukan sekadar horizon 10 (ml-rev10 juga horizon 10). Tidak ketemu: kotak "Model produksi tidak ditemukan", aplikasi tidak menebak model lain. `kelompokkanModel` memisahkan produksi, model aktif lain, dan kandidat (tidak aktif atau `-cand`; `is_active` null dianggap tidak aktif).
- **Rekam jejak live** (`core/ml/rekam_jejak.dart`) dihitung dari `ml_prediction` model produksi untuk SEMUA saham milik pengguna dengan `outcome_win` tidak null (`MlRepository.prediksiSelesai`, hanya kolom `ticker, trade_date, model_version, outcome_date, outcome_ret_net, outcome_win`, berhalaman, urut deterministik): selesai, menang, persen, dan interval Wilson 95% (`wilsonInterval` P3). Jumlah tidak pernah ditulis tetap. Teks via `ZyHonestWarning`; N di bawah 30 (USULAN, `ambangSampelKecil`) ditambah "terlalu sedikit"; N = 0 menjadi "Rekam jejak live: -.". Bila interval 95% tidak mencakup 50%, kalimat "belum bisa disimpulkan ... dari tebakan" diganti kalimat yang tetap tidak mengklaim apa pun (sampel kecil, antarprediksi tidak saling bebas, biaya ikut menentukan). Definisi "menang" = kolom `outcome_win` dari ML; keterangan "hasil bersih setelah biaya 0,4% di atas 0" ditandai USULAN (Q9).
- **Status panel (aturan e)**: `statusPrediksi` membandingkan `trade_date` prediksi terbaru dengan `ref_date` harga: kosong (tidak ada prediksi), basi (tertinggal), segar (sama atau lebih baru), tanpa tag selama `ref_date` belum diketahui. Tag "PREDIKSI <status>" di header. Saham baru (riwayat < 60 bar) tetap "BELUM ADA RIWAYAT" (P7); selama jumlah bar belum diketahui panel menunggu dan tidak meminta prediksi.
- **IHSG**: `market_signal` kosong, jadi tag "MODEL: -", semua angka "-", dan "Belum ada model IHSG yang lolos gate". Bila suatu hari tabel itu terisi, panel menulis jumlah barisnya dan menyatakan tampilannya belum dibuat, bukan mengarang tampilan.
- **Batas atas dan bawah**: nilai mutlak `upper_pct`/`lower_pct` dalam persen ("+6,12%" dan "−5,81%"), karena tanda `lower_pct` belum tercatat (permintaan-skema A8).
- **Pendorong skor** (`BarPendorong`): 4 fitur dengan kontribusi log-odds sebagai batang dari garis tengah (kanan menaikkan skor, kiri menurunkannya), dengan nama fitur apa adanya dari data dan nilai ▲ +0,31 / ▼ −0,22. Kontribusi kosong tidak digambar dan ditulis "-".
- **Model lain dan kandidat**: model aktif selain produksi bertag MODEL AKTIF; kandidat bertag KANDIDAT dengan keterangan "Aktivasi kandidat manual lewat repo, bukan dari aplikasi ini." `ml-rev10` diberi "* perkiraan mekanis dari jalur harga 5 hari, bukan akurasi model" dan angka AUC-nya tidak ditampilkan. Tag GAGAL GATE TIDAK ditampilkan karena bentuk `metrics.gate` belum diketahui (permintaan-skema A7): kandidat yang punya `metrics.gate` hanya diberi "gate: PERLU DICEK", dan di mode debug JSON mentahnya muncul ("debug metrics.gate: ...").
- **Riwayat prediksi untuk Detail (P11)**: `TabelRiwayatPrediksi` (6 baris: Tanggal, Skor / base, Arah, Hasil 10H) sudah dibuat dan diuji, belum dipasang di Utama (kanvas menaruhnya di Detail). Baris yang belum selesai tertulis "berjalan", bukan menang atau kalah; keterangan definisi hasil ada di bawah tabel.
- **Repositori**: `MlRepositoryLive` (HANYA select; kolom satu per satu; tanpa `ml_model.params`; `siklus` tetap belum bisa karena nama kolom saham di `ml_cycle` belum tercatat, A1) dan `MlRepositoryContoh` (prediksi deterministik dari bar contoh, BUKAN keluaran model; nama fitur "fitur_contoh_*"; hasil nyata dihitung dari bar contoh sesudahnya sehingga hanya 2 prediksi tertua per saham yang selesai, jadi rekam jejak contoh kecil: 3 dari 8, "terlalu sedikit"; contoh tidak mengarang `metrics.gate`).

## Detail saham dan broker summary (P11)
- **Halaman** (`lib/features/detail/layar_detail.dart`, rute `/detail`): kolom "Cari kode" + tombol "Buka" dan tab cepat (IHSG + watchlist) di atas; baris 1 tinggi 860: chart besar (tinggi gambar 700) | kolom kanan 396 (Teknikal 268, lalu Broker summary); baris 2 tinggi 330: Berita (fleksibel) | ML riwayat prediksi 420 | Broker net 10 hari 420 (uji dimensi di `layar_detail_test.dart`). Rute memakai saham terpilih global, bukan `/detail/:kode` seperti di panduan, supaya Utama, Detail, dan bar perintah tetap mengikuti satu saham terpilih (PUTUSAN P6); perintah `DETAIL KODE` dan tab sudah membuka halaman ini dengan saham itu.
- **Aturan buka** (`PerintahService.pilihKode`): 4 huruf atau "IHSG"; kode tanpa data harga ditolak dengan `pesanTidakAdaData`; semua saham yang punya data bisa dibuka, termasuk bukan watchlist (PUTUSAN).
- **Chart**: `PanelChart(tinggiChart:, denganBollinger: true)` memakai `ChartHarga` yang sama dengan Utama. Di Detail ada tombol dan legenda BB (20, 2), menyala sejak awal; di Utama tidak ada (PUTUSAN).
- **Teknikal 10 baris** memakai `RingkasanTeknikal` yang sama dengan Utama (`teknikalProvider`), tampil satu baris per indikator (`BarisTeknikal(ringkas: true)`): Tutup vs MA20, MA20 / MA50, RSI 14, MACD / sinyal, Histogram, Bollinger %B, ATR 14, Volume vs rata² 20h, Support 20h, Resist 20h. Aturan "-" dan "butuh N bar", basi (diredupkan), dan tag aksi korporasi sama dengan Utama.
- **ML riwayat prediksi**: `TabelRiwayatPrediksi` (P10) dipasang di sini beserta skor terbaru bersama base rate, rekam jejak live, dan "Bukan saran investasi.". IHSG: "-" dan "Belum ada model IHSG yang lolos gate".
- **Berita**: kotak status kosong dengan tag FASE BERIKUTNYA sampai P13.
- **Broker, bentuk data USULAN (Q5 masih terbuka)**. `BrokerRingkasan` kini memuat `kualitas` (`KualitasBroker`: broker terbaca/total, selisih beli–jual, net asing terbaca) dan `net10` (`NetHarianBroker`: hanya hari yang ADA datanya, dengan penanda lengkap). `BrokerRow.fromBrokerDaily` hanya memetakan kolom Lampiran B.6 (`broker_code`, `side` buy/sell, `trade_date`, `lot`, `value_idr`, `avg_price`); penanda asing tidak ada di `broker_daily`, jadi null. **Aplikasi tidak menghitung net semua atau net asing** (PUTUSAN): live hanya membaca `broker_daily` (kosong sejak 18 Nov 2026, jadi null); bila suatu saat ada baris, hanya baris beli/jual yang dikembalikan dan net serta seri 10 hari tetap "-". Data contoh dibuat generator deterministik yang berperan sebagai pengganti fungsi Python Ikhsan (angkanya bukan hasil rumus nyata).
- **Lima keadaan broker** (`core/broker/keadaan_broker.dart`, diuji): lengkap (segar), sebagian ("7/10 broker terbaca", baris tak terbaca "-", hari tak lengkap digambar batang outline), basi (diredupkan, tag "tertinggal N hari bursa"; N dihitung dari tanggal bar harga saham itu, bukan kalender), kosong ("BELUM ADA DATA", "Koleksi dimulai ulang 18 Nov 2026"), dan bukan watchlist broker (tampilan SAMA, kolom "-", keterangan). Pemetaan ke enum status tunggal: segar, sebagian, basi, kosong, dimatikan. Penanda watchlist broker (`broker_collect`) belum ada di database (B5): null tidak dianggap "bukan watchlist" (tidak menebak) dan keterangan menyebut keterbatasan itu; saham yang tidak ada di watchlist sama sekali dan IHSG otomatis "bukan watchlist broker". Jumlah broker yang tidak diketahui dianggap sebagian, tidak pernah lengkap.
- **Broker summary**: header "Broker summary · Stockbit" dengan tag tanggal data dan keadaan; tiga tag kualitas (kelengkapan, total beli = total jual, net asing) yang diberi catatan USULAN; toggle "Semua broker" / "Asing"; tabel dua sisi (Beli dan Jual: Kode, Lot, Rata²) yang bisa digulir; baris penutup "Net semua (beli − jual)" atau "Net asing". Mode Asing hanya menampilkan baris dengan penanda asing; bila data tidak punya penanda asing sama sekali, panel menulis itu dan nilainya "-". Kode broker asing berwarna ungu DAN bertanda huruf "A".
- **Broker · net 10 hari**: dua grafik bertumpuk tanpa tombol (atas net semua, bawah net asing dengan judul ungu). Sumbu hari = 10 tanggal bar harga terakhir saham itu. Batang hijau/merah dengan ▲ ▼ di label dan tooltip; hari tidak lengkap = batang kosong (outline); hari tanpa data = garis datar abu "tidak ada data, bukan net 0" (diuji: tidak pernah menjadi net 0).
- **Pemilih keadaan debug** (`PemilihKeadaanBroker`): hanya di mode sample pada build debug; memaksa data contoh broker ke salah satu dari lima keadaan lewat `keadaanBrokerContohProvider`. Tidak memengaruhi live.
