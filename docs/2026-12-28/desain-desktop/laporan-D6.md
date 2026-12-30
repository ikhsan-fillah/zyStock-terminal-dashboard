# Laporan D6: IHSG peta panas, pasar global, berita, swing, status

Batasan DD58, DD59. Acuan 05-ihsg, y 1080 ke bawah.
Gambar hasil: `hasil/D6/05-ihsg.png`, `hasil/D6/05b-ihsg-saring-jenuh.png`,
`hasil/D6/05-ihsg-swing-berisi.png` (tabel swing dengan dua saham B).

## Selesai

- Peta panas: judul dengan "n dari N", saringan di judul, legenda 9 tingkat, ubin
  33 px berwarna menurut skala PUTUSAN D11-3 (satu sumber dengan HP, warna tidak
  diubah), bingkai biru dan ᴮ untuk saham B, kartu saham di bawah dengan
  "Buka Detail saham".
- Pasar global: judul "Pasar global dan kurs", baris 43.
- Berita pasar: baris 45, "Semua berita", kaki "n berita 5 hari bursa" dan
  "x dari y dinilai".
- Analisa swing: tujuh kolom seperti kanvas, baris membuka Analisa swing saham
  itu, "Buka Analisa swing". Status memakai tag status sentuhan yang sama dengan
  halaman swing.
- Status data: enam baris 43 px.

## Tabel cocok (1440 px)

| Elemen | Kanvas | App | Hasil |
|---|---|---|---|
| Peta, Global | 1082 dan 340 × 422 | sama | sama |
| Berita, Swing, Status | 466, 610, 340 × 304 | sama | sama |
| Judul peta | "Peta panas saham", n dari N, 4 saringan | ditambah cari kode dan tag "BUKAN SELURUH BEI" | beda, DD6 (fitur lama tetap) |
| Legenda | 9 tingkat dan "Bingkai biru: saham B" | sama | sama |
| Ubin | 78,8 × 33, sela 3 | 33 tinggi, sela 3, lebar dibagi rata | sama |
| Kartu saham | kode, tutup, ubah, posisi MA, tautan | sama; sebelum dipilih ada petunjuk | sama |
| Global | 9 baris kanvas | 10 simbol app, digulir bila tidak muat | beda, daftar simbol app |
| Tag judul Global, Berita | "CONTOH", "JUDUL CONTOH" | tag status data | beda, DD101 |
| Berita, baris meta | sumber · waktu | didahului IHSG atau UMUM | beda, DD6 |
| Swing, subjudul | "terakhir per saham" | "terakhir per saham B" | beda, lihat PERLU DICEK |
| Swing, kolom | Kode, Arah, Zona entry, R : R, Keyakinan, Tanggal, Status | sama; kolom Status sedikit lebih lebar | sama |
| Swing, judul | tanpa tag status | tag status panel | beda, DD101 |
| Status data, nama baris | "Harga saham dan IHSG", "Teknikal harian", "Model ML" | "Harga dan teknikal IHSG", "Angka harian saham", "Model ML IHSG" | beda, lihat di bawah |
| Status data, judul | tanpa tombol | tombol "Tanya" | beda, DD99 |

## Catatan

- Status data: app punya tujuh baris; "Harga IHSG" dan "Teknikal IHSG" berasal
  dari bacaan yang sama, jadi digabung. Nama tidak memakai "Harga saham" karena
  baris itu hanya menilai IHSG.
- Teks arah swing menjadi "▲ up trend" dan R:R "1:1,6", mengikuti kanvas.
- Data yang dikirim ke chat Claude tidak berubah (penggabungan hanya di panel).

## Tes

- `test/desain/ihsg_test.dart` ditambah: empat saringan peta, kartu saham,
  "Semua berita", "Buka Analisa swing", berita kosong dan gagal, tabel swing,
  Status data pada kelima status.
- Tes lama yang menyebut judul dan teks lama disesuaikan.
- `test/features/ihsg`, `shell`, `test/desain`, golden lulus. `flutter analyze`
  bersih. Tidak ada golden yang berubah.

## PERLU DICEK

- Kanvas menulis "terakhir per saham" dengan saham non-B (CBRE, COCO). App hanya
  memuat saham B (N10); daftar saham tidak diubah karena itu logika data.
- Ubin memakai `lib/ui/tema_seluler/warna_peta_panas.dart` supaya skalanya satu
  sumber. Bila tema desktop harus terpisah, skala itu perlu dipindah ke berkas
  bersama.
