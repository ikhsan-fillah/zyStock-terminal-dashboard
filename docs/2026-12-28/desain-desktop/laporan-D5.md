# Laporan D5: IHSG strip, baris 1, Pemindai

Batasan DD43, DD49 sampai DD57. Acuan 05-ihsg dan 05b-ihsg-saring-jenuh.
Gambar hasil: `hasil/D5/05-ihsg.png`, `hasil/D5/05b-ihsg-saring-jenuh.png` (data contoh).

## Selesai

- DD43: `FilterPemindai` mendapat "Sinyal naik" dan "Sinyal turun" (`lib/core/pemindai`, dengan tes).
- DD49: urutan strip 56, baris chart 304, Pemindai 626, baris Peta panas, baris berita.
- DD50, DD51: strip baru (`strip_ihsg.dart`). Sinyal, Jenuh bawah, dan Perhatian memasang saringan lalu menggulir ke Pemindai.
- DD52: chart IHSG tanpa judul, baris pertamanya toolbar. Zoom tetap `zoomIhsg`.
- DD53: panel Kondisi pasar 302. DD54: panel Teknikal IHSG 292, baris ML IHSG pindah ke sini.
- DD55, DD56: Pemindai dengan chip berkelompok, kolom lebar tetap, baris 30 yang membuka Detail.
- DD57: saringan Jenuh bawah mengganti isi panel dengan tabel jenuh.
- Chart (IHSG dan Detail): %D Stoch RSI putus-putus dan judul areanya menyebut itu, seperti di kanvas.

## Tabel cocok (1440 px)

| Elemen | Kanvas | App | Hasil |
|---|---|---|---|
| Strip | tinggi 56 | 56 | sama |
| Baris chart, Kondisi, Teknikal | 822, 302, 292 × 304 | sama | sama |
| Pemindai | 1428 × 626; judul 37, saringan 43, kepala 31, baris 30 | sama | sama |
| Judul Pemindai | 14/600, nama saringan dan "n dari N", petunjuk, cari | sama | sama |
| Chip | Semua, B; Sinyal; Kondisi; Big player; Ritel | Semua, Watchlist, Broker; lalu sama | beda, DD56 (hasil paket Watchlist) |
| Toolbar chart | 1B 3B 6B 1T, MA20, MA50, Stoch RSI | ditambah tombol Vol | beda, DD99 (fitur lama tetap) |
| Legenda chart | MA20, MA50, "63 hari bursa" | sama; angka Stoch hanya saat disorot | sama |
| Stoch RSI | %K penuh, %D putus, judul menyebutnya | sama | sama |
| Kondisi pasar | 4 baris, dua daftar tiga saham, "N saham di zyStock" | sama | sama |
| Teknikal IHSG | 7 baris dan ML IHSG | sama | sama |
| Tutup vs MA20, MA20/MA50, MACD | angka bertanda tanpa panah | dengan ▲ ▼ | beda, aturan f |
| Kolom vs MA20 dan vs MA50 | angka bertanda tanpa panah | dengan ▲ ▼ | beda, aturan f |
| Perhatian | satu tag amber | sama | sama |
| Kepala kolom aktif | warna aksen dan ↓ / ↑ | sama | sama |
| Tabel jenuh (05b) | tanpa kolom B | kolom B dipertahankan | beda, DD57 (isi kolom tidak diubah) |
| Jumlah batal di strip | tidak digambar | tampil bila lebih dari 0 | beda, DD99 |
| Tag status di strip dan panel | tidak digambar saat segar | hanya tampil bila tidak segar | sama |
| Tab BUY SELL | ada | tidak ada | di luar paket ini |

## Berubah dari sebelumnya

- Penanda simbol jenuh di samping kode (JB18) diganti kolom "Jenuh bawah" di kanvas. Pembaca layar membaca katanya ("Pantau"), bukan simbolnya.
- Tag "BUKAN SELURUH BEI" di Kondisi pasar diganti "N saham di zyStock" (DD53). Tag di Peta panas tetap.
- Judul panel swing menjadi "Analisa swing" (tampilan panelnya di D6).

## Tes

- `test/desain/ihsg_test.dart` baru: letak di 1440, tanpa overflow di 1080, 1280, 1440, 1920, isi strip, chip, Pemindai, harga enam digit tidak terpotong.
- `test/core/pemindai/saring_sinyal_test.dart` baru.
- Tes lama IHSG disesuaikan dengan susunan baru.
- `test/features/ihsg`, `shell`, `utama`, `test/desain`, dan golden lulus. `flutter analyze` bersih.
- Golden diperbarui: `ihsg_segar`, `ihsg_basi`, `ihsg_kosong` (halaman baru), `detail_segar`, `detail_basi` (panel Stoch RSI saja, 0,18%). Golden `seluler_*` tidak berubah.
- Di D4 ada satu impor tidak terpakai di `arti_label_test.dart` (analyze belum dijalankan waktu itu); sudah dibuang.

## PERLU DICEK

- ▲ ▼ tetap dipakai pada angka bertanda walau kanvas tidak menggambarnya (aturan f). Bila Ikhsan ingin persis kanvas, itu mengubah aturan proyek.
- Kolom B di tabel Jenuh bawah dipertahankan.
