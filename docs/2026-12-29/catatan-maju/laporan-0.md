# Laporan tahap 0: tab BUY SELL (Calon hari ini dan Catatan maju)

29 Des 2026. Tanpa kode app. `flutter analyze` dan tes tidak dijalankan di tahap ini.

## Pangkal

Cabang `fitur/catatan-maju-20261229` dari ujung `fitur/buy-sell-20261229` (`6f5a053`). Tidak ada berkas terlacak yang belum dikomit.

Paket BUY SELL sudah Z1 dan sebagian Z2. Butir uji yang butuh jam bursa (e, f, g) BELUM DIUJI. Dilanjutkan atas perintah Ikhsan.

## Pembanding tes

Dari `buy-sell/hasil-uji.md`: 4.800 lulus, 13 dilewati, 0 gagal (Z1). Sesudahnya bertambah dua tes (tab penjelasan berjajar, klik tanda di chart).

## Bagian yang dipakai ulang

| Bagian | Ada di |
|---|---|
| `TabHalaman` dengan tempat DD25 | `lib/features/shell/tab_halaman.dart` |
| `rute.dart`, `router.dart` | `lib/features/shell/` |
| `HalamanPerintah` | `lib/core/perintah/perintah.dart` |
| `ZyToggleGroup` | `lib/ui/komponen/zy_toggle_group.dart` |
| `ambilBerhalaman` | `lib/data/supabase/ambil_berhalaman.dart` |
| `tabelBelumAda` | `HarianSahamRepositoryLive`, metode statis |
| `FreshnessStatus` | `lib/core/status/freshness_status.dart` |
| `watchlist.pilihan`, `broker_collect` | `WatchlistItem` |
| `entriArti` | `lib/core/saham/arti_label.dart` |
| Status dan harga siang | `lib/bersama/data_siang.dart`, `lib/core/buy_sell/status_siang.dart`, `teks_siang.dart` |
| Kartu potensi dan kartu sementara | `KartuPotensi`, `KartuSementara` |

Kedua kartu hanya menerima data biasa (`TitikBalik`; `TandaSiang`, `HargaSiang`, potret) dan tidak membaca provider chart. Kartu potensi bisa diisi dari kolom `harian` server dengan menyusun `TitikBalik` di app.

## Lebar tab

Dari ukuran acuan 01 (1440 px), deretan tab termasuk BUY SELL dan "Arti label" butuh sekitar 913 px, jadi muat di 1080 dan 1280 px. Ini hitungan dari ukuran desain, belum diukur di app. Diperiksa dengan tes di CM2.

## PERLU DICEK

Belum ada perbedaan antara dokumen dan kode.
