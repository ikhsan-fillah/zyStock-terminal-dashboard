# Laporan D11: Berita

Tanggal: 29 Desember 2026. DD85 sampai DD88.

## Selesai

- Panel Filter 290 px menjadi bar saringan dua baris (DD85): "Berita tentang" (Semua saham, saham terpilih saja, saham ber-broker, IHSG, cari kode lain) dan "Hari bursa terakhir"; baris kedua Sentimen dan Sumber.
- Daftar berita | Pratinjau 440, tinggi 459 (DD86). Jumlah "n dari N" pindah ke kepala Daftar.
- Bawah: Sentimen 520 | Berita per hari (melar) | Status pengambilan 440, tinggi 290 (DD87).
- Chip turun baris bila tidak muat (DD88). Di bawah sekitar 1256 px tiga panel bawah dibagi proporsional (U).
- Saringan, hitungan, dan tautan tidak diubah.

## Tabel cocok (1440 px)

| Elemen | Kanvas | App | Hasil |
|---|---|---|---|
| Bar saringan | 6,138, 1428×87 | 1428 lebar, sama | sama |
| Daftar · Pratinjau | 982×459 · 440×459 | sama | sama |
| Tiga panel bawah | 520 · 456 · 440, tinggi 290 | sama | sama |
| Baris status pengambilan | tinggi 29 | 24 | beda: `ZyKvRow` dibatasi 21 sampai 24 |

Diuji di `test/desain/berita_test.dart`, juga 1080, 1280, dan 1920 tanpa overflow. Gambar: `hasil/D11/`.

## Beda dari kanvas

- Chip sumber memakai nama lengkap app ("CNBC Indonesia"), bukan "CNBC".
- Kolom "Cari kode lain" dan chip saham ber-broker tidak digambar, tetap ada (DD6).
- Status pengambilan menambah "Berita dimuat" dan "Sudah diringkas AI" (sudah ada di app). "Duplikat dibuang" tetap "-".
- Keterangan libur bursa pindah ke tooltip "Hari bursa terakhir".

## PERLU DICEK

1. Di jendela 900 px halaman digulir sedikit, karena kanvas tingginya 1060 px.
