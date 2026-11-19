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
  ├─ antarmuka            RepositoriXxx            (abstract interface class)
  ├─ implementasi live    RepositoriXxxLive        (Supabase, HANYA membaca)
  └─ implementasi contoh  RepositoriXxxContoh      (data lokal, tanpa jaringan)
```

## Aturan lapis
- UI tidak mengimpor `supabase_flutter` dan tidak mengimpor `lib/data/supabase/`. Uji pemindai di `test/kebijakan/` (P15) menjaganya.
- Provider tidak tahu apakah repositori live atau contoh. Pemilihan implementasi terjadi di satu tempat saja (composition root): `repositoriSumberDataProvider` di `lib/data/repositories/providers.dart`, berdasarkan `AppConfig.mode`.
- Hanya lapis live yang menyentuh Supabase. Semua baca (CLAUDE.md aturan b); satu-satunya tulis adalah tabel `watchlist`.
- `lib/core/*` murni Dart: tanpa UI, tanpa Supabase. Mudah diuji.

## Peta folder
| Folder | Isi |
|---|---|
| `lib/core/config` | Pembaca env (`AppConfig`, `ModeData`), versi build |
| `lib/core/format` | Format angka Indonesia, tanggal, "-" untuk data kosong |
| `lib/core/idx` | Kode saham, tick size IDX |
| `lib/core/indikator` | Indikator teknikal murni |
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
- **Galeri**: rute debug `/galeri` (hanya `kDebugMode`), `lib/features/shell/layar_galeri.dart`. Dari layar placeholder ada tombol "Buka galeri sistem desain (debug)".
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
