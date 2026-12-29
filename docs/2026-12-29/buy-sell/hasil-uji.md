# Hasil uji: BUY SELL di Detail (tahap Z1)

29 Des 2026. Cabang `fitur/buy-sell-20261229`, belum di-push.

## Hasil

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` | bersih |
| `flutter test`, per folder, `--concurrency=2` | 4.800 lulus, 13 dilewati, 0 gagal |
| `flutter build windows --release` (dengan `env/app.json`) | berhasil |
| Uji sungguhan dengan data live (Z2, butir a sampai i) | BELUM DIUJI |

Pembanding `laporan-0.md`: 4.666 lulus, 13 dilewati. Bertambah 134.

Angka 4.800 gabungan: satu putaran penuh, lalu berkas yang gagal diperbaiki dan dijalankan ulang (sesuai langkah 2). Sesudah perbaikan itu tidak ada perubahan di `lib/`.

## Yang ditemukan di Z1 dan diperbaiki

T2 sampai T8 dikomit tanpa analyze atau tes, sesuai aturan paket. Akibatnya app sempat tidak bisa dikompilasi sampai Z1.

Kode:
- `harga_siang_repository_live.dart`: tipe balikan `putaranTerakhir`.
- `tab_buy_sell.dart`: status kesegaran dibaca dari `statusPanel`.
- `panel_chart.dart`: nama `lapisan` bentrok dengan variabel lokal.
- `teks_siang.dart`: SG4a, `^JKSE` tidak dihitung di "N saham belum terambil" (ditambah satu tes).

Tes lama disesuaikan dengan paket ini (tidak ada yang dilewati atau dihapus):

| Perubahan | Dasar |
|---|---|
| Label "Label dari penutupan" di kepala | LB1 |
| Sumber "Harga siang" paling kiri di bar status | LB1, ukuran 03 |
| Kolom harga bar saham melebar, baris kedua berisi tanggal atau jam | LB2, ukuran 02 |
| Keterangan "belum di-backtest" di panel Detail diganti "dari penutupan …", aslinya di tooltip | LB8 |
| Sub tab keenam BUY SELL | LB10 |
| Entri Sementara, BUY dan SELL, dan Harga siang di Arti label | LB11, ukuran 04 dan 04b |

Di `arti_label_test.dart` dua tes teks diganti dan sekarang membandingkan dengan ukuran paket ini. Dua teks "Lihat di" di kanvas ("BUY SELL, Sementara hari ini" dan "BUY SELL, Calon hari ini") dikecualikan karena LB11 menulis "Detail saham, tab BUY SELL" untuk sekarang.

## Golden yang diperbarui

| Berkas | Perubahan |
|---|---|
| `ihsg_segar`, `ihsg_basi`, `ihsg_kosong` | kotak harga siang di kepala, bar status |
| `orbit_segar`, `orbit_basi`, `orbit_kosong` | kotak harga siang di kepala, bar status |
| `detail_segar`, `detail_basi`, `detail_kosong` | di atas ditambah baris Tanda, tanda BUY dan SELL, baris "Penutupan …" di bar saham, sub tab BUY SELL |

Yang dilihat mata: `detail_segar` dan `ihsg_segar` (sebelum diperbarui). Tujuh lainnya tidak dilihat satu per satu.

## PERLU DICEK

- Kartu Saham terkuat tidak punya acuan di paket. Isinya usulan (USULAN di kode).
- Di "Keadaan sekarang", beberapa calon atau tanda ditumpuk menurut urutan LB7. LB7 juga bisa dibaca "tampilkan yang pertama saja".
- Saat tanggal penutupan belum ada, kepala menulis "Label dari penutupan -".
- Dengan 7 sumber di bar status, keterangan paling kanan lebih cepat tersembunyi di 1440 px (mis. "diambil 17 Nov" pada Berita di Detail).
- Agen `peninjau-aturan` belum dipanggil untuk tahap mana pun.
- `CHANGELOG.md` dan aturan n belum ada di cabang ini (PR #16 belum digabung). Berpengaruh di Z2.

## Perbaikan tampilan sesudah dilihat Ikhsan (29 Des malam)

Tab penjelasan di sub tab BUY SELL tampil bertumpuk, satu baris per tab. Sebabnya `Container` ber-`alignment` di dalam `Wrap`. Tes sebelumnya hanya memeriksa teks dan overflow, dan sub tab ini belum pernah dibandingkan dengan gambar acuan.

Sesudah itu sub tab (acuan 08 dan mode Saham terkuat 05g) dan dua kartu (06 dan 07) dirender dari data contoh dan dibandingkan dengan acuan. Yang diperbaiki: baris tab, tag berwarna di kartu penjelasan, dua butir khusus hari siang, lebar tag dan kolom "Tanda sebelumnya", garis kolom potensi, jarak, warna, dan tanggal pita "Keadaan per hari", ikon gembok, dan arsiran daerah gugur.

Belum dibandingkan berdampingan: chart (tanda, baris Tanda dan Label) di 05, 05b sampai 05f, dan isi tab "Dari mana peluangnya", "Hasil uji", "Arti tiap label".

Sesudah perbaikan: `flutter analyze` bersih; `test/features/detail`, `test/desain`, `test/golden`, `test/kebijakan` 566 lulus, 13 dilewati.

## Tanda di chart susah diklik (temuan Ikhsan, 29 Des malam)

Sebab: begitu tombol mouse ditekan, gulir halaman Detail langsung menang (tidak ada pesaing di arena gestur) lalu mematikan sentuhan ke isinya, sehingga tanda menganggap kursor keluar dan klik batal. Tes lama mengeklik tanpa halaman yang bisa digulir. Diperbaiki dengan `EagerGestureRecognizer` di tanda. Tes baru "BS6: klik mouse pada tanda di chart membuka kartu" gagal sebelum perbaikan dan lulus sesudahnya.
