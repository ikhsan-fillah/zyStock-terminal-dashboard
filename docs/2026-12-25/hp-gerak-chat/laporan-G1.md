# Laporan tahap G1: pegas, getar, sakelar, warna (26 Des 2026)

## Selesai

| Hal | Tempat (`lib/`) |
|---|---|
| Paket `motor: 2.0.0` persis (ikut `fixed_ticker` 0.2.1) | pubspec.yaml |
| `karet`, `jepit`, `antara`, `lewatAmbang` | core/seluler/gerak.dart |
| Tabel pegas GD1 (`PegasSeluler`) | ui/tema_seluler/gerak_seluler.dart |
| `getarProvider` + `JenisGetar`, `gerakPenuh()`, dua sakelar | features/seluler/gerak_getar.dart |
| Kunci `seluler.gerak_penuh` dan `seluler.getar`, bawaan menyala | data/seluler/pengaturan_seluler.dart |
| Kartu "Gerak dan getar" di Pengaturan, sebelum "Lainnya" | features/seluler/layar_pengaturan.dart |
| Getar tekan lama chart lewat `getarProvider` | features/seluler/grafik_candle.dart |
| Warna TT2 (biru Berbalik sudah ada, tidak digandakan) | ui/tema_seluler/warna_seluler.dart |

Tes kebijakan baru `test/kebijakan/getar_pegas_satu_berkas_test.dart`: `HapticFeedback` hanya di `gerak_getar.dart`, pegas hanya di `gerak_seluler.dart`.

## Hasil pemeriksaan

| Hal | Hasil |
|---|---|
| Tes baru G1 | 16 lulus (dilihat gagal dulu sebelum kodenya ada) |
| `test/kebijakan`, `test/features/seluler`, `test/core/seluler`, tiga golden HP | **862 lulus**, tidak ada golden yang diubah |
| Build APK debug | Berhasil dengan `--android-project-arg=kotlin.incremental=false`. Tanpa argumen itu gagal: cache Kotlin tidak bisa ditutup (proyek di D:, pub cache di C:) |
| Build Windows debug | Berhasil |
| `flutter analyze` | **Tidak dijalankan** (permintaan Ikhsan: kira-kira tiap 5 tahap) |
| Tes penuh | **Tidak dijalankan** (ikut dijeda) |

## Beda dari gambar

- 31-Pengaturan: kartu "Gerak dan getar" sama isinya. Bentuk sakelar tetap sakelar bawaan app (ada garis tepi tipis).
- Baris lain di artboard 31 (jam ringkasan, ambang mendekati) belum ada; itu G11.
- 50-GerakAturan menulis `lentur` juga untuk menu busur. Yang diikuti GD1: `lentur` untuk donat, busur memakai `butir(i)`.

## Belum berpengaruh

- Sakelar "Gerak penuh" tersimpan, tetapi **belum mengubah gerak apa pun**. Gerak baru dipasang mulai G3.
- Gerak lama (dock, gulir Detail, panel jenuh) masih hanya mengikuti pengaturan sistem.

## Tidak dikerjakan

- `android:enableOnBackInvokedCallback` (G6).

## PERLU DICEK

- Getar belum dirasakan di HP sungguhan.
- Panel jenuh (`panel_jenuh_hp.dart`) punya animasi sendiri yang tidak disebut tahap mana pun. Apakah ikut sakelar "Gerak penuh"? Usul saya ikut, dikerjakan di tahap A.
