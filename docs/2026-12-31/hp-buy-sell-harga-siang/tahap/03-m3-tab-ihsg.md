# M3. Tab IHSG malam dan siang

Aturan: MI1 sampai MI8. Acuan 01, 02, 02b, 02c, 02d.

## Berkas
`lib/core/seluler/susunan_ihsg.dart`, `layar_ihsg_seluler.dart`, `panel_ihsg.dart`, `grafik_ihsg.dart`, `data_ihsg_seluler.dart`, `panel_saring_ihsg.dart`, `rute_seluler.dart`, `router_seluler.dart`, `lib/main_android.dart`, dan panel baru `panel_petak_sinyal.dart` serta `panel_pasar_siang.dart`.

## Langkah
1. Tambah satu nilai `KartuTabIhsg` untuk dua petak, dideklarasikan **tepat sesudah `ihsg`**. Aturan yang ada menyisipkan kartu baru sesudah kartu bawaan sebelumnya, jadi urutan milik pengguna tidak hilang. Kunci simpan kartu lama tidak diubah.
2. `susunKartuTabIhsg` memakai `switch` menyeluruh: tambahkan cabangnya, tanpa `default`. Kartu Pasar (naik, tetap, turun) hanya mode siang dan ikut di kartu IHSG, bukan kunci tersendiri.
3. Mode siang = status `segar`, `sebagian`, atau `basi` **dan** ada harga hari ini. Pakai `pakaiHargaSiang` supaya sesudah penutupan resmi masuk tampilannya kembali ke malam.
4. IHSG siang dari baris `^JKSE` di `siangProvider` dan `potretSiangProvider(kodeIhsgYahoo)`. Bila barisnya tidak ada, pakai penutupan dan tanggalnya, tanpa galat.
5. Grafik hari ini: sumbu waktu 09.00 sampai 16.15, istirahat sebagai jeda. Titik potret tidak disambung melewati jeda.
6. Petak bergerak memakai `sahamBergerak` atas `kodeWatchlistSayaProvider` dengan `batasGerakBawaan` (tetap 3%, tidak mengikuti pilihan di halaman). Petak BUY SELL menghitung `calonHarianProvider` dengan `dalamLingkup(LingkupDaftar.watchlist, …)`.
7. Rute `/ihsg/buysell`, `/ihsg/bergerak`, dan subrutenya dibuat sekarang dengan halaman sementara; diisi di M8 sampai M10.
8. Di `main_android.dart` pasang penimpa untuk `batasGerakAwalProvider`, `simpanBatasGerakProvider`, `pilihanTandaAwalProvider`, `simpanPilihanTandaProvider`, `labelAwalProvider`, `simpanLabelProvider`, dari `PengaturanSeluler`. Contoh caranya ada di `lib/main.dart`; kuncinya baru dan masuk `KunciPengaturan.semua`.

## Jebakan
- Kartu Rekap IHSG dan Kalender bursa ada di app tetapi tidak ada di gambar. Tetap tampil di tempatnya.
- Bilah status HP (jam, sinyal, baterai) di bagian atas gambar bukan bagian app.
- Kartu Swing dan ML yang bersebelahan digabung oleh kode sekarang; kartu baru tidak boleh memutus logika itu.
- Tes yang menghitung 12 kartu: `susunan_ihsg_test.dart`, `atur_ihsg_test.dart`, `tab_ihsg_seluler_test.dart`, `halaman_malas_test.dart`. Naikkan jumlahnya, jangan melonggarkan pemeriksaannya.

## Tes yang ditulis
Mode berganti saat harga pertama masuk dan sesudah penutupan; tanpa `^JKSE`; urutan lama tersimpan tetap; petak bisa disembunyikan; jumlah petak sama dengan `sahamBergerak`; `calonHarianProvider` gagal atau tabelnya belum ada = "-" tanpa galat; kosong dan dimatikan menulis tanggal penutupan.
