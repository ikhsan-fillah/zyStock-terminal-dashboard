# Laporan tahap D3: bar saham dan pemilih saham

28 Des 2026. Cabang `fitur/desain-desktop-20261228`. Tidak ada SQL, tidak ada paket baru, tidak ada
push. App HP tidak disentuh.

## 1. Selesai

| Batasan | Yang dikerjakan |
|---|---|
| DD30, DD31 | Satu komponen `BarSaham` 56 px, dipasang sekali di shell untuk Detail, Analisa swing, Berita, Fundamental. Enam sel berbobot 161,8 : 202,3 : 202,3 : 161,8 : 194,2 : 153,8 |
| DD32 | Data dari `barisPemindaiProvider`, `swingTerbaruProvider`, `statusAnalisaSwingProvider`. Tidak ada rumus baru |
| DD33, DD34 | Teks sel disusun fungsi murni di `lib/core/saham/bar_saham.dart`, dengan tes |
| DD35 | Di Detail: Sinyal ke panel Teknikal, Big player dan Ritel ke sub tab Broker, Jenuh bawah dan Analisa swing ke sub tabnya, digulir ke sana. Sel yang sedang dibuka berlatar `rowSel`. Tooltip ada |
| DD36 | Bila tidak muat: keterangan kecil dulu (kiri didahulukan bertahan, **USULAN**), lalu 3M, lalu 1M, berlaku untuk seluruh bar. Tanggal analisa dan "+n alasan" bagian dari isi sel (DD33), dilepas paling akhir. Tag tidak pernah dilepas |
| DD37 sampai DD39 | Pemilih 338×393, cari, abjad, ↑ ↓ Enter Esc, klik di luar, "Kode ini belum ada di zyStock." IHSG tidak ada |
| DD40 | Memilih saham tetap di halaman, sub tab, dan rentang chart yang sama. Lihat butir 3 |
| DD41 | IHSG di halaman saham diganti saham terakhir, atau saham pertama daftar. Kelompok tab "Saham" dan bar tidak pernah menulis IHSG. Perintah `IHSG` tetap membuka tab IHSG |
| DD42 | `BarCariKode` dihapus |

Gambar hasil: `hasil/D3/` (`02-bar-saham.png`, `02b-pemilih-saham.png`, `02-bar-saham-1080.png`).

## 2. Tabel cocok

Diperiksa tes pada 1440 px, zoom 100%, toleransi 1 px, angka dari `ukuran/kotak-uji.json` (entri
`02-bar-saham` dan `02b-pemilih-saham` saya isi dari berkas `ukuran`). y relatif terhadap atas bar
(di app: y 76).

| Elemen | Kanvas | App | Hasil |
|---|---|---|---|
| Bar | 1440×56, `panel`, garis bawah `line` | sama | sama |
| Tombol kode | 98,8×55, `rowSel`, mono 22/600, panah 10×6 `dim` | sama | sama |
| Blok harga | x 98,8, lebar 265, mono 22/500 dan 13 | sama | sama |
| Sel Sinyal | x 363,8, lebar 161,8 | sama | sama |
| Sel Big player | x 525,6, lebar 202,3 | sama | sama |
| Sel Ritel | x 727,9, lebar 202,3 | sama | sama |
| Sel Jenuh bawah | x 930,2, lebar 161,8 | sama | sama |
| Sel Perhatian | x 1092, lebar 194,2 | sama | sama |
| Sel Analisa swing | x 1286,3, lebar 153,8 | sama | sama |
| Nama sel | sans 11,5/400 `dim`, y 8,5 | sama | sama |
| Tag (posisi, tinggi) | y 26,5, tinggi 19, sudut 2, sans 11,5/600 | sama | sama |
| Tag Sinyal (lebar) | 80,7 | 81,9 | **beda 1,2** |
| Tag Big player (lebar) | 117,1 | 115,6 | **beda 1,5** |
| Tag Ritel (lebar) | 110,5 | 109,0 | **beda 1,5** |
| Tag Perhatian (lebar) | 43,2 | 41,7 | **beda 1,5** |
| Pemilih | x 0, y 56, 338×393, `bg1`, garis `beritaBatang`, bayangan | sama | sama |
| Kolom cari | x 13, y 66, 312×30 | sama | sama |
| Baris pertama | x 1, y 107, 336×30 | lebar 328 | **beda**: 8 px untuk bilah gulir (CLAUDE.md h) |
| Urutan baris | contoh kanvas diawali BBCA | abjad | **beda**: DD37 "urutan abjad" (DD4) |
| Saham tidak berubah harga | "0,00%" | "◆ 0,00%" | **beda**: CLAUDE.md f |

Lebar tag mengikuti lebar glif ▲ ▼ ↗ dari font cadangan Windows; kemungkinan itu sebab selisihnya.
Tes letak memeriksa x, y, dan tinggi tag, **tidak** lebarnya. Lebar semua sel dan panel tetap
diperiksa 1 px.

## 3. Perubahan di luar daftar D3

1. **Rentang chart.** Sebelumnya rentang dan tombol overlay (MA20 dan lain-lain) kembali ke bawaan
   setiap ganti saham, bertentangan dengan DD40. Sekarang dipertahankan selama halaman Detail
   terbuka; meninggalkan halaman tetap mengembalikannya ke bawaan (**USULAN**). Chart IHSG tidak
   berubah.
2. **Kolom kanan Analisa swing.** Bar saham mengambil 56 px, sehingga di jendela pendek (1920×975,
   zoom 150%) panel Riwayat meluap. Kolom kanan sekarang bisa digulir bila tingginya di bawah 580 px
   (**USULAN**).
3. **Sudut tag 3 → 2 px** (usul di laporan D1). Berlaku untuk semua `ZyTag` desktop.
4. `LayarDetail` tidak lagi memilih saham sendiri; tugas itu pindah ke bar saham (DD41).

## 4. Tidak dikerjakan

- Sel Perhatian, dan semua sel di Analisa swing, Berita, Fundamental, belum membuka apa pun (Arti
  label dibuat di D4). Tanpa kursor tangan.
- "Tab Teknikal di panel kanan" belum ada (D7); sel Sinyal menggulir ke panel Teknikal yang sekarang.

## 5. PERLU DICEK

1. Pemilih hanya memuat daftar saham (universe). Kode lain yang punya data harga sekarang hanya bisa
   dibuka lewat kolom perintah; sebelumnya kolom "Cari kode" menerima kode apa pun.
2. Perintah `SWING IHSG` atau `BERITA IHSG` sekarang membuka halaman itu dengan saham terakhir.
3. Tag Big player yang tidak konsisten memakai teks app, mis. "▲ AKUM 7D | ▼ DIST 1M·3M". Teks ini
   panjang; di lebar kecil 3M dan 1M dilepas.
4. Bar memakai "Big ▲", sedangkan Pemindai memakai "BIG ▲" (**USULAN**).
5. Di bawah 1440 px blok harga menyusut selebar isinya (**USULAN**, kanvas tidak mengatur).
6. Tanda basi "◔ 23 Des" di samping harga tidak ada di kanvas (**USULAN**, aturan e dan f).
7. Saham pertama untuk DD41 diambil dari daftar yang sedang terbuka (Semua, Watchlist, atau Broker),
   bukan selalu dari seluruh saham (**USULAN**).
8. Tag "ENTRY" memakai warna kandidat app; Arti label di kanvas memakai warna lain. Diputuskan di D4.
9. Dari D2, belum dijawab: tab pembuka IHSG (DD27), dan ikon logo di mode jendela (usul: tetap).

## 6. Hasil uji

- `flutter analyze`: bersih.
- `flutter test`: 4.538 lulus, 7 dilewati (3 di antaranya pembuat gambar D3). Angka lulus termasuk
  18 golden setelah diperbarui.
- Golden desktop yang diperbarui (18), setelah bedanya dilihat:
  - `detail_*` (3): bar saham;
  - `ihsg_*` dan `orbit_*` (6): kelompok "Saham" menulis kode saham, bukan "IHSG", dan sudut tag;
  - `chat_*` (6) dan `jenuh_*` (3): sudut tag saja, 20 sampai 41 piksel per gambar.
- Golden `seluler_*` tidak berubah.
