# M7. Detail siang dan Fundamental

Aturan: ME1 sampai ME5. Acuan 06 (malam), 07, 07b, 07c, 07d.

## Berkas
`layar_detail_seluler.dart` (`KepalaSaham`, `_HargaKepala`, `_TanggalKepala`), `lib/core/seluler/detail_navigasi.dart` (chip lompat), `panel_indikator_siang_hp.dart` dan `panel_fundamental_hp.dart` (baru).

## Langkah
1. **Kepala.** Siang hari memakai `hargaTampil` dan `kepalaSiang` dari `teks_siang.dart`. Saat jari menyusur, kepala tetap menampilkan bar yang disentuh; lepas jari, kembali ke harga siang.
2. **Judul kecil dan geser saham.** Judul yang menyusut dan kartu saham tetangga di `_GeserSaham` memakai harga dari sumber yang sama, supaya tidak ada dua harga berbeda di layar.
3. **Kartu Indikator** dari `indikatorSiang` atas bar siang, hanya mode siang, dengan nilai penutupan sebagai pembanding.
4. **Fundamental** (malam dan siang) dari `fundamentalProvider` dan `hargaFundamentalProvider`; susunan angkanya dari `TampilanFundamental`. Hormati `fundamentalAktifProvider`. Letaknya sesudah Teknikal ringkas, sebelum Lebih dalam. Chip "Fundamental" ditambah di urutan yang sama.
5. **IHSG** (`isIndeks`): tanpa Fundamental, tanpa BUY SELL, tanpa kartu Indikator saham.

## Jebakan
- `ringkasan`, `StripSwing` (jarak ke TP/SL), analisa, chat, dan ringkasan malam memakai **penutupan** (ME4). Jangan mengganti `ringkasan?.tutup` dengan harga siang.
- `KartuKesegaranDetail` menilai data penutupan. Jangan ikut menilai harga siang; status harga siang ditulis di kepala.
- Panel Fundamental desktop memakai tema desktop; yang dipakai ulang hanya `data_fundamental.dart`.
- Nama perusahaan di gambar tidak ditulis (MU9).
- `detail_navigasi_test.dart` dan `navigasi_detail_test.dart` menghitung bagian lompat; perbarui jumlahnya.

## Tes yang ditulis
Lima status dan janggal; susur lalu lepas; satu harga di seluruh layar; PER, PBV, kapitalisasi, yield sama dengan desktop; laporan USD, laba belum lengkap, DER bank "-"; "hari belum penuh"; StripSwing, Broker, ML, Berita, Teknikal ringkas tidak berubah saat harga siang masuk; IHSG tanpa Fundamental.
