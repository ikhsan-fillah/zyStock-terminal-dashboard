# M9. Kartu potensi dan Catatan maju

Aturan: MK1 sampai MK6, MM1 sampai MM4, CM11, CM14 sampai CM31. Acuan 09 sampai 09f, 10, 10b, 10c.

## Berkas
`layar_kartu_potensi_hp.dart`, `grafik_potensi_hp.dart`, `panel_catatan_maju_hp.dart` (baru). Bandingkan isinya dengan `kartu_potensi.dart`, `kartu_sementara.dart`, `kartu_terkuat.dart`, dan `catatan_maju_tab.dart`.

## Langkah
1. Satu rute dengan kode, sisi, dan tanggal titik di alamatnya. Halaman mencari datanya sendiri dari provider, bukan menerima objek, supaya aman saat dibuka ulang.
2. Enam keadaan: calon, sementara, gugur, pasti, riwayat kurang, di bawah Rp50. Tulis pemilihannya sebagai satu fungsi murni yang bisa dites.
3. Titik yang sudah tidak ada di daftar: "Tanda ini sudah tidak ada." dan tombol kembali, bukan galat.
4. Grafik harga hari ini dari `potretSiangProvider`; tanpa potret, bidangnya ditulis "-". Dua grafik memakai susur satu jari dan tidak menghalangi gulir halaman (hanya gerak mendatar).
5. Catatan maju: `ringkasCatatanProvider`, `ketepatanCatatanProvider`, `hitungCatatanProvider`, `halamanCatatanProvider((saringan, halaman))`. Tampil 6, lalu halaman demi halaman (`barisPerHalamanCatatan` = 30). Tombol hilang saat jumlahnya sama dengan total.

## Jebakan
- Dibuka dari chart, dari Calon, dan dari Detail: tombol kembali harus pulang ke asalnya. Pakai `push`, bukan `go`.
- Angka potensi dari `harian` server; `titikBalikProvider` hanya untuk tanda di chart. Bila berbeda, yang tampil di kartu adalah server.
- Halaman berikutnya gagal dimuat: baris yang sudah ada tetap tampil, dengan "Coba lagi".
- Spanduk "Data contoh" di gambar tidak masuk app.

## Tes yang ditulis
Enam keadaan; potensi awal dan tadi malam selalu bersamaan; gugur dengan dan tanpa jam; titik hilang; kembali ke asal dari tiga tempat; catatan 0, 29, 30, lebih dari 300; muat lagi sampai habis dan saat gagal; harga siang tidak mengubah Catatan maju.
