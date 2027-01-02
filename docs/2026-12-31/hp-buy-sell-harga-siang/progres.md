# Progres
Cabang: `fitur/hp-buy-sell-harga-siang-20261231` (dari `origin/main` 9270b8d) | Folder kerja: repo utama | Tes sebelum paket: 4.853 dijalankan, 13 dilewati, 3 golden IHSG gagal saat itu lalu dibetulkan (`docs/2026-12-29/harga-siang/hasil-uji.md`)

| Tahap | Status | Commit | Tes yang ditulis (belum dijalankan) |
|---|---|---|---|
| 0 | selesai | (commit ini) | - |
| M1 | selesai | `git log --grep "^m1:"` | daftar_saham_test, notifikasi_bursa_test, harga_siang_hp_test |
| M2 | selesai | `git log --grep "^m2:"` | daftar_saham_hp_test (tes lama yang mencari 'Watchlist saya'/'saham pilihan' disesuaikan di Z2) |
| M3 | selesai | `git log --grep "^m3:"` | tab_ihsg_siang_test; jumlah kartu di 4 tes lama dinaikkan ke 13 |
| M4 | selesai | `git log --grep "^m4:"` | peta_saring_siang_test (tes lama peta_panas/saring yang memakai hero lama, chip 'Watchlist saya', dan daftar halaman Saring disesuaikan di Z2) |
| M5 | selesai | `git log --grep "^m5:"` | chart_indikator_hp_test (nilai BBCA/UNVR vs desktop memakai DataChart yang sama, tidak dihitung ulang; tes lama yang memakai tombol MA/Stoch, 6 tombol, atau konfig awal disesuaikan di Z2, golden berubah) |
| M6 | selesai | `git log --grep "^m6:"` | tanda_chart_hp_test (area sentuh, tumpang tindih, teks tanda). Tes daftar di tahap yang butuh data contoh (jenis sama desktop, gerakan di layar, golden) belum ditulis |
| M7 | selesai | `git log --grep "^m7:"` | detail_siang_fundamental_hp_test (bagian lompat, batang kosong). Tes lama detail_navigasi_test dan navigasi_detail_test (jumlah bagian lompat bertambah) disesuaikan di Z2 |
| M8 | selesai | `git log --grep "^m8:"` | buy_sell_hp_test (pembagian calon, bagian penjelasan, angka kotak). Perbandingan jumlah dengan contoh/siang/harapan.json, tiga lingkup, dan golden belum ditulis |
| M9 | selesai | `git log --grep "^m9:"` | kartu_potensi_hp_test (enam keadaan, alamat, muat). Tes titik hilang, kembali ke asal, dan catatan 0/29/30/300+ di layar belum ditulis |
| M10 | selesai | `git log --grep "^m10:"` | bergerak_hp_test (sisi pertama, kalimat). Isi 2/3/5/10% sudah diuji tes saham_bergerak yang ada. Tes layar (lihat lainnya, jam kosong, saham di dua sisi, pilihan bertahan) belum ditulis |
| M11 | selesai | `git log --grep "^m11:"` | jam_bursa_test (jam periksa, ketepatan, muatan). Tes PemeriksaBursa dengan tiruan (sesi tidak dibuka, gagal tampil, keluar akun di tengah), empat gabungan saklar, dan ringkasan malam tidak berubah belum ditulis |
| Z2 | selesai | `git log --grep "^z2:"` | 4912 lulus, 1 gagal, 13 dilewati; analyze bersih |

## Keputusan kecil yang saya ambil
- 0: peta-kode.md diperiksa dengan skrip, 443 nama masih ada.
- Tinjauan memakai pemeriksaan diri (aturan-umum 7), tanpa subagen.
- M1: MN13: saat batas diganti, pasangan lama tetap tercatat dan yang sudah lewat batas baru ditambahkan tanpa dikirim.
- M1: MN10: gugur sendirian berjudul 'BUY/SELL sementara gugur' (dua sisi: 'Tanda sementara gugur'); bila berbarengan dengan gerak, judul gerak dipakai.
- M1: Tarik untuk menyegarkan dan akhir sesi juga membuang provider data BUY SELL.
- M2: Halaman Daftar saham dibuat sebagai rute /ihsg/saham (sesuai tabel berkas tahap), bukan lembar; tombol tutup di kanan atas seperti gambar 03.
- M2: Malam: urutan dan ringkasan memakai ubah penutupan server (v_orbit_harian) untuk semua saham; harga dan persen di baris dari kartuSahamProvider supaya bar hanya dibaca baris yang terlihat.
- M2: Ganti saham: hanya bagian chip 'Watchlist saya' yang diganti segmen dan chip daftar; Disematkan, daftar watchlist, dan universe dibiarkan.
- M2: Keanggotaan di bawah kode: 'Broker' atau 'Watchlist', yang bukan daftar yang sedang dibuka.
- M3: Kepala layar (tanggal, lonceng, gigi) dipertahankan; tag status siang ditaruh di dalam kepala IHSG, bukan bilah 'Cari saham' seperti gambar.
- M3: Saring siang (MI8): dua baris Sinyal naik dan turun seperti gambar 02; chip lain tetap ada di halaman Saring. Basi, kosong, dimatikan memakai tampilan chip lama.
- M3: Saat harga hari ini belum ada (02d): mode tetap malam, ditambah pesan dan bar Pasar dari penutupan.
- M3: Kunci simpan baru: seluler.batas_gerak, seluler.tanda_bs, seluler.label_bs.
- M4: Peta panas: chip filter 'Watchlist saya' diganti segmen Broker/Watchlist/Semua; chip Saham B, sektor, pencarian, urutan, dan legenda dipertahankan.
- M4: Batang peta lebarnya sekitar 36 dp (kurang dari 44) karena sembilan batang harus sebaris; tingginya cukup.
- M4: Saring: daftar baru (ringkasan, segmen, urutan, enam batang) hanya untuk Sinyal naik/turun/Perhatian; Akum, Dist, dan Jenuh bawah tetap seperti sebelumnya. Perhatian menulis alasannya di bawah batang.
- M4: Ringkasan peta di tab IHSG memakai sembilan batang hanya pada siang; malam tetap tampilan lama.
- M5: Chart penuh punya jendela sendiri (bawaan 90H) supaya tidak mengubah rentang kartu; gerakan jari sama.
- M5: Kepala Detail tetap memakai angka penutupan (diubah di M7); susur dan tanggalnya memakai bar chart panjang.
- M5: Tinggi chart kartu 262 + volume 60 + MACD 82 + Stoch 70.
- M5: Delapan tombol di chart penuh digeser mendatar dalam satu baris (menu Tanda ditambahkan di M6).
- M5: Kunci simpan baru: seluler.indikator_chart.
- M6: susunan_tanda.dart baru tanpa tema; lapisan_tanda dan kartu_potensi mengekspornya lagi.
- M6: Buka kartu potensi dan Cara membaca sementara membuka halaman BUY SELL; diganti di M8/M9.
- M6: Bidang tipis antara BUY dan SELL (BS5, ST8) desktop tidak digambar di HP karena MT tidak menyebutnya.
- M6: Di chart penuh, pilihan tanda dibuka lewat tombol Tanda (lembar bawah).
- M7: susunKpi dipindah ke susun_kpi.dart tanpa tema; panel_kpi mengekspornya.
- M7: Nama perusahaan tidak ditulis (MU9).
- M7: Status di kepala memakai status harga siang bila yang tampil harga siang.
- M8: Teks dan tabel penjelasan dipindah ke teks_penjelasan.dart; daftarSaya dan keadaanHalaman ke gabung_calon.dart.
- M8: Di HP kata 'Klik' pada teks penjelasan ditampilkan 'Ketuk'.
- M8: Tabel Hasil uji dan Arti label di HP menjadi satu kartu per baris.
- M8: Tag sisi tanpa segitiga (aturan penanda Android): teks BUY/SELL, gugur memakai ✕.
- M8: Sub halaman Catatan maju masih kosong sampai M9.
- M9: Kartu mencari data dari calon server, lalu tanda sementara, lalu titik balik lokal (untuk yang pasti atau tidak ada di daftar server).
- M9: Grafik 60 hari memakai garis penutupan dengan OHLC saat disusur, bukan candle.
- M9: Spanduk 'Data contoh' tidak masuk app (MM2).
- M9: Baris catatan diketuk membuka Detail saham.
- M10: Logika tanda dan pesan sebagian dipindah dari halaman desktop ke data_bergerak.dart; pelukis jalur ke jalur_gerak.dart; kalimat ke teks_bergerak.dart. Tampilan desktop tidak berubah.
- M10: Saat basi pesan di HP tanpa ikon status (tag status sudah di kepala).
- M11: Daftar kode Watchlist dipindah ke fungsi kodeWatchlistSaya (dipakai app dan tugas latar).
- M11: Batas gerak di halaman notifikasi memakai chip, bukan empat petak.
- M11: Saklar jam bursa tidak menyala bila izin notifikasi ditolak.
- Z2: Chart swing di Rincian tidak menggambar tanda BUY SELL (MC1, MT1 hanya menyebut Detail dan layar penuh)
- Z2: Segmen tersusun ke bawah bila kata tidak muat (teks besar)

## PERLU DICEK
- M5: Volume di chart penuh dibuat bidang sendiri seperti kartu, belum menumpang di bawah bidang harga seperti MC6 (USULAN).
- M7: DER kosong ditulis '-' dengan keterangan 'tidak tersedia, lazim pada bank' karena data tidak menyebut apakah emiten itu bank.
- M11: Nama menu pengaturan baterai berbeda tiap merek; periksa di HP Ikhsan (MX6).
- Z2: harapan_notifikasi.json menulis ELTY −6,2% untuk nilai −6,25%; app menulis −6,3% seperti layar lain. SELESAI 1 Jan 2027: berkas harapan diubah atas persetujuan Ikhsan.
- Z2: layar Saring 'Akum' menulis Kosong walau chip berangka 2 pada data contoh; sama di main.

## Belum dikerjakan dan alasannya
- M6: tes perbandingan dengan desktop dari data contoh dan golden Titik balik/Saham terkuat/siang (tidak dikerjakan di Z2)
- M7: tes layar lima status, susur lalu lepas, dan StripSwing tidak berubah saat harga siang masuk
- M8: tes perbandingan dengan contoh catatan maju dan golden
- M9: tes layar kartu (titik hilang, kembali ke asal) dan catatan kosong/baru mulai
- M10: tes layar Saham bergerak
- M11: tes PemeriksaBursa dengan tiruan
