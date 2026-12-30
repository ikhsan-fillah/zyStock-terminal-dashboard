# Laporan tahap D2: kepala, tab, dan bar status

28 Des 2026. Cabang `fitur/desain-desktop-20261228`. Tidak ada SQL, tidak ada paket baru, tidak ada
push. App HP tidak disentuh, semua golden `seluler_*` tetap sama.

## 1. Selesai

| Batasan | Yang dikerjakan |
|---|---|
| DD22, DD23 | Bar perintah 40 px: nama, kolom perintah 470×27, "Penutupan" + tanggal, zoom, Keluar. Zoom pindah dari baris tab |
| DD24 (USULAN) | "Penutupan Rab 23 Des 2026" menggantikan tag DATA AKHIR HARI; "-" tanpa data; ada tooltip. Tanggalnya dari `tanggalAcuanProvider` (lihat butir 4 nomor 1) |
| DD25, DD26 | Baris tab 36 px: IHSG, kelompok Saham (kata "Saham" + kode), Belajar teknikal (USULAN), Orbit. BUY SELL tidak dibuat, "Arti label" belum ditampilkan |
| DD27 (**USULAN**, menunggu Ikhsan) | Tab pembuka IHSG saat app dibuka dan sesudah masuk. Alamat rute tidak berubah (`/` tetap Orbit) |
| DD28, DD29 | Bar status 28 px: nama, simbol, kata, keterangan; "KESEGARAN DATA" dihapus; versi di ujung kanan. Sempit: keterangan hilang dulu, lalu nama dipendekkan |
| DD99 | Claude Code, HP AKTIF, DARI HP, DATA CONTOH, dan tombol jendela tetap ada |

Satu hal di luar daftar: tema desktop menambah jarak huruf 0,25 px (bawaan Material) ke semua teks,
padahal kanvas tanpa jarak huruf. Nilainya saya jadikan 0 di `zy_theme.dart`. Akibatnya semua teks
desktop sedikit lebih rapat, di semua halaman.

Kotak uji artboard `01-kepala` dan `03-bar-status` di `ukuran/kotak-uji.json` saya isi dari berkas
`ukuran` (sebelumnya kosong).

Gambar hasil ada di `hasil/D2/`: `kepala.png`, `bar-status.png`, `ihsg.png`, `detail.png`.

## 2. Tabel cocok

Diperiksa tes pada 1440 px, zoom 100%, toleransi 1 px.

| Elemen | Kanvas | App | Hasil |
|---|---|---|---|
| Bar perintah | 1440×40, `bg1` | sama | sama |
| Nama `zyStock` | x 12, mono 15/600 `accent` | sama | sama |
| Kolom perintah | x 104, 470×27, `bg0`, garis `lineControl`, sudut 3 | sama | sama |
| Teks petunjuk | "Kode atau perintah, mis. BBCA atau SWING BBCA", mono 12 | sama | sama |
| Tanda `/` | mono 11 `dim`, tanpa kotak | sama | sama |
| "Penutupan" + tanggal | x 1075,9, sans 12 `dim` + mono 12 | sama | sama |
| Tombol − dan + | 26×24 di x 1259,2 dan 1331,2 | sama | sama |
| Keluar | x 1371,2, 56,8×24 | sama | sama |
| Baris tab | 36 px, garis atas `rowLine`, bawah `line` | sama | sama |
| Tab IHSG aktif | 70,8×34, garis bawah 2 `accent`, 600 putih | sama | sama |
| Kelompok Saham | 463,2 px, latar `panel` | sama, bergeser 91 px ke kiri | sama (DD25) |
| Belajar teknikal, Orbit | 124,1 dan 65,2 px | sama, bergeser 91 px | sama (DD25) |
| BUY SELL | ada | tidak ada | beda, paket Catatan maju |
| Arti label | di ujung kanan | tidak ada | beda, sampai D4 |
| Persen zoom | contoh "115%" | nilai zoom sebenarnya | sama (DD4) |
| Bar status | 28 px, `bg1`, garis atas | sama | sama |
| Letak enam sumber | x 12; 157,3; 287,4; 468,1; 614,1; 798,5 | sama | sama |
| Huruf sumber | sans 11,5; keterangan mono 11 `dim` | sama | sama |
| Warna status | `up`, `warn`, `tagNegFg` | sama | sama |
| Simbol ◐ ◔ | 17 px | 14 px dalam ruang 10,3 px | beda ukuran huruf, lebar sama: fonta Windows menggambarnya lebih besar daripada di kanvas |
| Versi | di ujung kanan | sama | sama |
| Claude Code | tidak digambar | di kiri versi | tetap ada (DD28, DD99) |

## 3. Tidak dikerjakan

- "Arti label" (D4), pemilih saham di kelompok Saham (D3), tab BUY SELL.

## 4. PERLU DICEK

1. **Tanggal Penutupan.** DD24 menyebut `statusHargaProvider`, tetapi provider itu per saham terpilih
   dan tidak membawa tanggal. Yang dipakai `tanggalAcuanProvider` (tanggal acuan kesegaran IHSG),
   sama dengan yang dulu tampil di bar ini.
2. **Saat yang terpilih IHSG**, kelompok Saham tertulis "Saham IHSG". Kanvas hanya menggambar saham.
3. **Logo di jendela sungguhan.** Dengan tombol jendela, ikon logo tetap ada di kiri `zyStock`
   (tidak digambar di kanvas), jadi kolom perintah mulai di x 134, bukan 104.
4. **Keterangan bar status di data live** lebih panjang dari contoh kanvas (mis. "Yahoo · 17 Nov"),
   jadi di 1440 satu atau dua keterangan paling kanan bisa hilang (sesuai DD29). Isinya ada di tooltip
   nama sumber.

## 5. Tes

| Langkah | D1 | D2 |
|---|---|---|
| `flutter analyze` | bersih | bersih |
| `flutter test` | 4.456 lulus, 2 dilewati | **4.461 lulus, 0 gagal, 4 dilewati** (seluruhnya), ditambah 1 tes geser jendela |

Tes geser jendela dan langkah perintah `IHSG` ditambahkan sesudah jalan penuh, lalu berkas tesnya
dijalankan sendiri (11 lulus); kode app tidak berubah lagi sesudahnya.

| Daftar tes D2 | Ada di |
|---|---|
| Urutan tab, tab aktif, tanggal dan "-", urutan Tab keyboard | `test/desain/kepala_test.dart` |
| Geser jendela tidak terganggu tombol | `test/desain/kepala_test.dart` |
| Zoom 100 sampai 150% | `test/features/shell/zoom_test.dart` |
| Bar status sempit: keterangan hilang dulu | `test/features/shell/bar_status_lebar_test.dart` |
| Masuk dan keluar akun | `test/features/shell/login_alur_test.dart` |
| Perintah BBCA, SWING BBCA, IHSG | `test/features/shell/alur_menyeluruh_test.dart` |

Harapan tes lama yang diubah: nama tab "Belajar teknikal", penanda shell (bar status, bukan tulisan
"KESEGARAN DATA"), simbol dan kata status, tinggi bar status 28, dan pencarian teks yang kini juga
muncul di kelompok Saham (mis. "BBCA", "IHSG").

Golden diperbarui: 19 desktop. Bedanya sudah dilihat: kepala dua baris, bar status baru, dan huruf
lebih rapat.
