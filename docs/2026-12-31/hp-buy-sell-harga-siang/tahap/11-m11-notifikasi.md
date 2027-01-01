# M11. Notifikasi jam bursa dan pengaturannya

Aturan: MN1 sampai MN17, MX1 sampai MX7. Acuan 13, 13b, 13c, 14, 14b. Mesin dari M1 dipakai apa adanya.

## Berkas
`lib/data/seluler/pemeriksa_bursa.dart` (baru), `tugas_latar.dart`, `sesi_latar.dart`, `pemeriksa_malam.dart` (hanya `SumberRingkasan`), `pengirim_notifikasi.dart`, `pengaturan_seluler.dart`, `keadaan_notifikasi.dart`, `keluar_akun.dart`, `kerangka_seluler.dart` (`_ikuti`), `layar_notifikasi_bursa.dart` (baru), `layar_pengaturan.dart`, rute.

## Tugas latar
1. Nama tugas `zystock.ringkasan_malam` **tidak diganti**, walaupun sekarang dipakai dua hal. Mengganti namanya meninggalkan jadwal lama di HP.
2. Di cabang tugas berkala saja (bukan uji, bukan analisa): jalankan ringkasan malam seperti sekarang, lalu `PemeriksaBursa`, masing-masing dengan penangkap galatnya sendiri. Galat atau batas waktu jam bursa **tidak** mengubah nilai kembali; hanya `hasil.perluDiulang` milik ringkasan malam yang menentukan.
3. Urutan pemeriksaan bursa: saklar utama, hari bursa, jam 09.10 sampai 16.50 WIB, izin notifikasi. Bila satu saja tidak terpenuhi, selesai **tanpa** membuka sesi.
4. Sesi memakai jalur `bukaSesiLatar` yang ada, termasuk `penanda` keluar akun. Bila dua pemeriksaan jalan di giliran yang sama, sesi tetap ditutup masing-masing. `SesiBerakhir` memakai `sesiBerakhirDiberitahu` yang sama supaya kabar masuk ulang hanya sekali.
5. `SumberRingkasan` ditambah pembaca harga siang (`HargaSiangRepositoryLive`) dan titik siang (`CatatanMajuRepositoryLive`), dengan parameter opsional supaya tiruan di tes lama tetap berlaku.
   `refDate` dari `ringkasan.kesegaran` yang sudah dibaca `PemeriksaMalam` di latar. Potret hanya diminta untuk saham Watchlist yang punya titik siang, bukan semua saham (MN17).
6. Periksa `penanda` sekali lagi sebelum menampilkan notifikasi: akun bisa keluar saat pemeriksaan berjalan.
7. Urutan akhir: tampilkan, lalu simpan daftar hari itu, lalu catat ketepatan. Bila menampilkan gagal, daftar tidak disimpan.

## Jadwal dan izin
- `_jadwalkan()` sekarang hanya melihat `ringkasanMalam`. Ubah menjadi: dijadwalkan bila salah satu saklar menyala, dibatalkan bila keduanya mati. Periksa semua pemanggil: `aturInduk`, `masukSesi`, ubah jam ringkasan, dan keluar akun.
- Menyalakan saklar bursa memakai `nyalakanDenganIzin`. Izin ditolak: saklar kembali mati dan banner izin tampil.
- `izinDitolak` di `KeadaanNotifikasi` harus ikut mempertimbangkan saklar baru.

## Pengirim
- Id tetap 3 (1 dan 2 sudah dipakai, 1000 ke atas untuk analisa). Periksa lagi dengan grep. Saluran `jam_bursa`, nama "Jam bursa", dibuat di `_siapkan`.
- Gaya teks panjang (`BigTextStyleInformation` dari paket yang sudah terpasang; cek namanya) untuk isi beberapa baris. Pemeriksaan yang tidak punya hal baru tidak menampilkan apa pun dan tidak berbunyi.
- Muatan baru `bergerak`; tambah kelas tujuan pada `sealed` `TujuanNotifikasi`, pembaca di `tujuanDari`, dan cabang di `_ikuti`. Muatan tak dikenal tetap diam. App yang dibuka dari keadaan mati harus sampai ke Saham bergerak sesudah masuk.
- Ketuk saat pengguna sudah keluar akun: ke layar masuk, tanpa galat.

## Pengaturan
- Semua kunci baru masuk `KunciPengaturan.semua`. Isolate latar menulis daftar dan catatan; isolate utama membacanya lewat `muatUlang()` yang ada.
- `keluar_akun.dart` memanggil `lupakanRingkasan()`; tambahkan penghapusan daftar hari itu dan catatan ketepatan. Pilihan saklar dan batas tidak dihapus (sama dengan pengaturan lain).
- Kalimat hitungan di bawah batas memakai `sahamBergerak`; tanpa harga siang: "-".
- Catatan ketepatan: simpan waktu `diolah` putaran dan waktu tampil dalam UTC, tampilkan dalam menit. Selisih negatif (jam HP meleset) dibuang.

## Tes yang ditulis (dengan tiruan yang ada: `tiruan_notifikasi.dart`)
Di luar jam, akhir pekan, libur, tahun tanpa kalender tidak membuka sesi; empat gabungan dua saklar; ringkasan malam sama persis dengan sebelumnya; galat jam bursa tidak membuat tugas diulang; notifikasi gagal tampil; dua pemeriksaan tanpa harga baru; keluar akun di tengah pemeriksaan; ketuk dari app mati; muatan tak dikenal; izin ditolak; median dan terlama untuk 0, 1, banyak, dan selisih negatif; saluran dan id tidak bentrok.
