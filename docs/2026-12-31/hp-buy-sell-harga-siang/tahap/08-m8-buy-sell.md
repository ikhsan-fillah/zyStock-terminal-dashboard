# M8. Halaman BUY SELL dan Cara membaca

Aturan: MH1 sampai MH9, MJ1 sampai MJ4, CM10, CM32 sampai CM34. Acuan 08 sampai 08e, 11 sampai 11f.

## Berkas
`layar_buy_sell_hp.dart`, `panel_calon_hp.dart`, `layar_penjelasan_buy_sell_hp.dart` (baru), berkas teks bersama `lib/features/detail/buy_sell/teks_penjelasan.dart` (baru, tanpa tema), `penjelasan_buy_sell.dart` (desktop, hanya sumber teksnya).

## Sumber data
| Bagian | Sumber |
|---|---|
| Calon tadi malam | `calonHarianProvider`, urut `bandingCalon` |
| Sementara hari ini | `barisSementara`, titik dari `titikSiangProvider` |
| Masih ada, gugur | `hargaDipakai` lalu `keadaanTitik` |
| Jam dihitung | `malamCatatanProvider`, status `statusCalon` dan `pesanSebagian` |
| Lingkup | `lingkupCalonProvider`, `dalamLingkup` |
| Saham terkuat | `terkuatCatatanProvider` |

Baca `calon_hari_ini.dart` desktop dan ikuti cara menggabungkannya. Bila penggabungan itu ada di dalam widget, pindahkan ke fungsi tanpa tema dan pakai dari dua app.

## Langkah
1. Halaman sementara dari M3 diganti. Dua sub halaman memakai `subTabBuySellProvider`; Catatan maju diisi di M9.
2. `titikSiangProvider` null berarti tabelnya belum ada: bagian Sementara memakai cara cadangan desktop, bukan galat.
3. Daftar panjang memakai daftar malas. "Lihat N calon lainnya" membuka di tempat dan tidak menggulir ke atas.
4. Teks dan angka Cara membaca dipindah ke berkas bersama satu per satu; desktop membacanya dari sana. Bandingkan setiap kalimat sebelum dan sesudah.
5. Ketuk baris membuka Kartu potensi (M9); nama saham membuka Detail lewat `bukaDetail`.

## Jebakan
- Lingkup Watchlist sengaja tidak memakai batas nilai transaksi, sedangkan Broker dan Semua memakainya. Itu sudah di `dalamLingkup`; jangan menyaring lagi.
- Persen adalah peluang titik bertahan. Kalimatnya disalin dari MU8, bukan dikarang.
- `tanpa_kata_penilaian_test.dart` menolak kata "bagus" dan "waspada" di teks app.
- Status "belum dihitung malam ini" berbeda dari "tidak ada calon": yang pertama "-", yang kedua 0.

## Tes yang ditulis
Jumlah BUY, SELL, masih ada, gugur dari `docs/2026-12-29/catatan-maju/contoh/siang/` sama dengan `harapan.json`; tiga lingkup; saring sisi dan melepasnya; tiga urutan; tabel titik siang belum ada; status malam dan siang berbeda; teks Cara membaca sama di dua app; golden desktop tidak berubah.
