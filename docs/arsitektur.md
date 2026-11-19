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
| `lib/core/status` | Enum `StatusKesegaran` (segar, sebagian, basi, kosong, dimatikan) |
| `lib/core/swing` | Logika analisa swing murni |
| `lib/data/supabase` | Inisialisasi klien (P4) |
| `lib/data/models` | Model bertipe dari kontrak data |
| `lib/data/repositories` | Antarmuka, implementasi live, implementasi contoh, provider |
| `lib/features/{shell,utama,watchlist,detail,swing,berita}` | Layar dan provider per fitur |
| `lib/ui/tema`, `lib/ui/komponen` | Tema dan komponen bersama |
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
