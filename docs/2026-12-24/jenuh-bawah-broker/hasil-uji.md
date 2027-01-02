# Hasil uji: tab Broker dan jenuh bawah (tahap Z, 24 Des 2026)

Cabang `fitur/jenuh-bawah-broker-20261224`. Belum di-push.

## Otomatis

| Uji | Hasil |
|---|---|
| `flutter analyze` | bersih |
| `flutter test` | 3881 tes; satu tes baru salah memilih tanggal (24 Des libur bursa), tesnya diperbaiki, lalu berkas itu diulang dan lulus |
| `flutter build windows --release` | berhasil (commit 8f7aee7) |
| `.exe` dibuka | BELUM DIUJI. Tidak dibuka otomatis karena saklar "Terima permintaan analisa dari HP" menyala, jadi membukanya bisa menjalankan antrean dari HP |

## Uji sungguhan bersama Ikhsan

Ikhsan melapor 25 Des 2026 sudah mencoba di aplikasi dan "aman", tanpa rincian per butir. Karena itu butir di bawah tidak ditandai lulus satu per satu.

| Butir | Yang dicek | Hasil |
|---|---|---|
| a | Tab Broker BBCA: empat grafik terlihat tanpa menggulir di dalam panel, sorot hari serentak | BELUM DIUJI |
| b | Saham tanpa data broker | BELUM DIUJI |
| c | Tab Jenuh bawah: satu saham Pantau, satu Berbalik, satu tanpa kondisi | BELUM DIUJI |
| d | %K dan histogram MACD di tab sama dengan di chart | BELUM DIUJI |
| e | Kondisi di tab Detail sama dengan tabel IHSG (semua yang tampil, ditambah 5 yang tidak) | BELUM DIUJI (SQL 025 sudah diterapkan 25 Des) |
| f | Tanpa tabel server: "-" tampil, tanpa pesan galat | BELUM DIUJI |

Catatan saat menguji: 24 dan 25 Des libur bursa, jadi data terbaru 23 Des dan itu bukan basi.

## Ikut dilihat (PERLU DICEK)

- Simbol ◇ ◆ ✕ tampil sebagai kotak di gambar tes, kemungkinan karena tes tidak memuat font cadangan.
- Pada lebar 1080 px dengan watchlist terbuka, baris harga di kepala chart terlipat satu huruf per baris (terlihat sejak B1/B2; kodenya tidak disentuh paket ini).
- Pemindai menunggu pembacaan kondisi selesai, jadi kueri yang lambat ikut menahannya.
- `tabelBelumAda` juga menangkap pesan "does not exist": sesudah SQL 025 diterapkan, pastikan angkanya muncul (nama kolom yang salah akan diam menjadi "-").

## Diterapkan sesuai saran, belum dikonfirmasi Ikhsan (USULAN, commit 8f7aee7)

1. Kondisi server dibaca ulang lagi sesudah 21.40 WIB (job draf 21.35).
2. Tabel IHSG menilai basi dengan hari bursa seharusnya, sama dengan tab Detail; saat basi kolom "Sejak" menulis tanggal, bukan "Hari ini".
3. Pantau yang syaratnya terpenuhi lagi ditulis "diperbarui hari ini", bukan "mulai hari ini".

Membatalkan ketiganya: `git revert 8f7aee7`.

## Belum dikerjakan

- SQL 025 disetujui dan diterapkan 25 Des 2026 (dengan perbaikan pembagian tutup 0). Salinannya di `zyStock-machine-learning/sql/`, belum dikomit.
- (Selesai sesudah laporan ini: PR #14 digabung ke `main`.)
