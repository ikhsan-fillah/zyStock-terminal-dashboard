# Batasan logika: BUY SELL, harga siang, dan notifikasi di HP

31 Des 2026. Aturan bernomor untuk app HP. **(U)** = USULAN, tulis komentar USULAN di kode.

## Aturan yang dipakai ulang
Hitungan, status, dan teks yang sudah ada di desktop tidak ditulis ulang di sini. Kode HP memanggil fungsi yang sama.

| Berkas di `docs/2026-12-29/` | Aturan |
|---|---|
| `buy-sell/batasan-logika-…` | BT, BS, ST, IN, SG, HS, LB |
| `catatan-maju/batasan-logika-…` | CM |
| `harga-siang/batasan-logika-…` | LS, FS |

Bila aturan itu berbeda dari berkas ini, **berkas ini menang untuk HP saja**. Yang diganti untuk HP:
- Kalimat "app HP tidak berubah" (SG10, IN1, LB3, CM5) tidak berlaku lagi. Ini putusan desain HP 31 Des 2026.
- WL15 (bagian "Watchlist saya" memakai `pilihan`) diganti MD1.
- BS5a (neon berbentuk kotak) hanya untuk desktop. HP memakai MT4.

## Umum (MU)
- **MU1. Hanya membaca.** HP tidak menulis ke Supabase untuk fitur ini. Daftar saham tetap diubah dari laptop.
- **MU2. Arah.** Di layar app, ▲ ▼ pada gambar acuan diganti ikon tren (`PenandaArah`, `TeksPerubahan`), sesuai pengecualian aturan f di CLAUDE.md. Kotak "BUY" dan "SELL" cukup memakai katanya. ✕ untuk gugur, ✓ dan ✕ untuk centang, ★, dan ◐ tetap seperti gambar, dengan label pembaca layar. Teks notifikasi sistem tidak bisa memuat ikon di tengah kalimat, jadi hanya di sana ▲ ▼ dipakai (U).
- **MU3. Lima status.** `segar`, `sebagian`, `basi`, `kosong`, `dimatikan` dari `statusSiang`, bukan enum baru. Tiap layar siang punya gambar acuan untuk tiap status.
- **MU4. Kosong dan dimatikan** kembali ke angka penutupan dengan tulisan "Penutupan <tanggal>". Saham tanpa transaksi hari ini ditulis "-".
- **MU5. Jam harga** selalu ditulis di dekat angkanya. Bila di satu layar ada angka penutupan dan angka siang, keduanya diberi keterangan.
- **MU6. Harga janggal** tidak dipakai menghitung apa pun: tanpa persen, ubin netral, ditulis "harga janggal, menunggu penutupan" (SG4).
- **MU7. IHSG** (`kodeIhsgYahoo`) tidak ikut hitungan jumlah saham (SG4a).
- **MU8. Bahasa.** Tidak ada ajakan membeli atau menjual. Potensi selalu "peluang titik ini tetap menjadi dasar atau puncak, bukan peluang untung".
- **MU9. Nama perusahaan** ("Barito Pacific Tbk") di gambar tidak ditulis di app, karena sumbernya belum ada (JS5).

## Lapisan harga siang di HP (MS)
- **MS1.** HP memakai `siangProvider`, `hargaSiangProvider`, dan `potretSiangProvider` yang sudah ada. Tidak ada pembaca `harga_siang` kedua.
- **MS2.** `pemeriksaSiangProvider` hidup hanya saat app terbuka di depan. Dinyalakan di `_sambung()` dan dimatikan di `_putus()` pada `kerangka_seluler.dart`, sama seperti Realtime.
- **MS3.** Saat app kembali ke depan, `muat()` dipanggil sekali, lalu pemeriksaan 60 detik berjalan lagi. Di luar jam pemeriksaan (`dalamJamPeriksaSiang`) tidak ada permintaan.
- **MS4.** Komentar dokumen yang menyebut "desktop saja" di `data_siang.dart` dan `pembaru_live.dart` ikut diperbaiki.
- **MS5.** Tanpa jaringan: angka terakhir di memori tetap tampil dan umurnya terus bertambah sampai `basi`. Harga siang tidak disimpan ke cache JSON (U), supaya harga kemarin tidak tampil sebagai harga hari ini.

## Tab IHSG (MI)
- **MI1. Mode siang** berlaku bila ada baris harga siang hari ini (status `segar`, `sebagian`, `basi`). Selain itu mode malam.
- **MI2. Urutan malam:** IHSG, dua petak, Daftar saham, Peta panas, Saring, Teknikal IHSG, Status data, Pasar global, Berita. Kartu lain yang sudah ada tetap di tempatnya. Pilihan urutan milik pengguna (`susunan_ihsg.dart`) tidak direset; kartu baru disisipkan sesudah IHSG.
- **MI3. Urutan siang:** IHSG dengan chart hari ini, Pasar (naik, tetap, turun), dua petak, Daftar saham, Peta panas, Saring. Kartu malam lain mengikuti di bawahnya (U).
- **MI4. Petak "Watchlist bergerak 3%"**: jumlah naik dan turun dari `sahamBergerak` atas Watchlist dengan `batasGerakBawaan`. Ketuk membuka Saham bergerak. Kosong dan dimatikan: "-". Malam: dihitung dari ubah penutupan dan bertulisan tanggalnya.
- **MI5. Petak "BUY SELL Watchlist"**: jumlah calon BUY dan SELL tadi malam atas Watchlist dari `calonHarianProvider`. Ketuk membuka BUY SELL.
- **MI6.** Dua petak itu satu kartu di `KartuTabIhsg` dengan kunci baru, bisa disembunyikan di Atur kartu. Kunci lama tidak diganti namanya.
- **MI7. IHSG siang** dari baris `^JKSE` (LS2). Bila baris itu tidak ada: "Penutupan <tanggal>", tanpa galat. Garis putus-putus = penutupan sebelumnya. Istirahat digambar sebagai jeda berlabel "istirahat".
- **MI8. Saring di tab IHSG siang:** jumlah label dari penutupan, ditambah "hari ini N naik, M turun" dari harga siang saham berlabel itu.

## Daftar saham (MD)
- **MD1.** Bagian "Watchlist saya" menjadi "Daftar saham". Bawaan **Broker**, lalu Watchlist dan Semua (PUTUSAN 31 Des 2026 10.25 WIB). Pilihan diingat di HP dan sama untuk tab IHSG dan halamannya.
- **MD2. Isi:** Broker = `broker_collect` aktif, Watchlist = `pilihan` aktif, Semua = semua saham aktif.
- **MD3. Halaman Daftar saham** dibuka dari "Buka daftar saham": cari, tiga daftar dengan jumlahnya, dan urutan Paling bergerak (bawaan), Naik, Turun, Kode.
- **MD4. Paling bergerak** = |persen| terbesar dulu. Naik = persen terbesar dulu, Turun = terkecil dulu. Persen "-" selalu paling bawah; bila sama, menurut kode.
- **MD5. Cari** mencocokkan awal kode seperti `LembarCari`, di semua daftar walaupun Broker sedang dipilih: "4 saham cocok, dicari di semua daftar". Tidak ketemu: "Tidak ada kode ZZZZ" dan tombol "Hapus pencarian".
- **MD6. Broker kosong:** "Belum ada saham Broker", "Nyalakan data broker sebuah saham dari laptop, paling banyak 10.", tombol "Lihat Watchlist".
- **MD7.** Tiga pilihan yang sama ada di lembar Ganti saham (`LembarCari`). Riwayat cari tetap.
- **MD8.** Di tab IHSG paling banyak 5 baris (U), sisanya lewat "Buka daftar saham". Malam memakai kartu yang ada, siang memakai baris dengan garis harga dari potret.
- **MD10.** Geser antar saham di Detail, bintang di Intip, dan jumlah di Atur kartu tetap memakai Watchlist (`kodeWatchlistSayaProvider`), tidak mengikuti pilihan Daftar saham (U).
- **MD9.** Potret dibaca per saham. Garis harga hanya dimuat untuk baris yang sedang terlihat, tidak untuk seluruh daftar Semua (U). Tanpa potret: garisnya kosong, harganya tetap ada.

## Peta panas dan Saring siang (MP, MR)
- **MP1.** Persen dari harga siang memakai `pakaiHargaSiang`; warna dari `tingkatPetaPanas`. Tidak ada skala warna baru.
- **MP2. Sembilan batang** menghitung saham per tingkat warna, atas daftar yang dipilih. Jumlah semua batang + "belum ada" + janggal = jumlah saham di daftar.
- **MP3. Ketuk batang** menyaring ubin ke tingkat itu; ketuk lagi melepasnya (U). Batang 0 tidak bisa diketuk. Ganti daftar melepas saringan. Bawaan daftar di Peta panas: Semua, tidak mengikuti pilihan Daftar saham (U).
- **MP4. ◐** pada saham yang belum terambil di putaran terakhir; ubinnya diredupkan dan harganya memakai yang sebelumnya.
- **MP5.** Judul angka besar = arah yang lebih banyak (naik atau turun). Bila sama, "naik" (U).
- **MR1.** Label, skor, Akum, dan Dist tetap dari penutupan dan ditulis tanggalnya. Hanya harga dan persen yang berubah siang hari.
- **MR2.** Urutan Label terkuat (bawaan), Naik, Turun, Kode. Enam batang kecil: ke atas mendukung naik, ke bawah mendukung turun, titik netral, urutannya seperti keterangan di layar.

## Chart Detail dan chart penuh (MC)
- **MC1.** Delapan tombol: MA20, MA50, Bollinger, S/R, Fibo, Volume, Stoch RSI, MACD, di chart Detail dan chart penuh (PUTUSAN 31 Des 2026 09.57 WIB). Keduanya memakai satu `konfigDetailProvider`, jadi pilihannya sama di kartu dan chart penuh.
- **MC2. Bawaan** (U): semua menyala kecuali Bollinger dan Fibo, sesuai gambar. Pilihan diingat di HP. `konfigAwalHp` diubah.
- **MC3. Rentang:** 30H, 60H (bawaan), 90H, 120H di Detail; ditambah 1T di chart penuh, bawaan 90H. Rentang hanya mengubah jendela, bukan hitungan.
- **MC4. Hitungan** memakai riwayat panjang (`dataChartProvider`, sampai `jumlahBarChart`), supaya MA, MACD, dan tanda sama dengan desktop. Selama riwayat panjang dimuat, candle dari data yang sudah ada tampil dulu; tanda baru muncul sesudahnya, bukan muncul lalu berubah.
- **MC5. Warna** dari WI: %K, %D, MACD, sinyal, dan empat warna batang MACD, disalin ke `warna_seluler.dart` dengan nama yang sama dan komentar asalnya. Garisnya penuh, bukan putus-putus. MA20 lavender dan MA50 putih putus-putus tetap.
- **MC6. Volume** punya bidang sendiri di Detail; di chart penuh menumpang di bawah bidang harga (U).
- **MC7. Judul bidang** menulis nilai terakhir, atau nilai hari yang disentuh saat jari menyusur.
- **MC8. Label harga di kanan** tidak saling menimpa. Yang tidak muat digeser; harga terakhir paling diutamakan.
- **MC9. Batang hari ini** (IN) digambar tanpa isi: candle, volume, dan batang MACD. Keterangan volume "hari belum penuh". Harga terakhir ditulis H, bukan C.
- **MC10. Gerakan jari** yang ada tetap. Di kartu Detail: satu jari menyusur, dua jari geser dan perbesar, ketuk dua kali kembali, tahan memunculkan garis silang. Di chart penuh: satu jari menggeser, dua jari memperbesar, tahan memunculkan garis silang.
- **MC11. Candle turun berisi penuh** seperti gambar, tidak lagi berongga (U). Tanpa isi hanya berarti batang hari ini (MC9).
- **MC12. S/R** tiga level per sisi seperti gambar, dengan nama dan jumlah sentuhan di kiri dan harga di kanan. Bila tidak muat, level terjauh yang dibuang dulu; label harga terakhir, TP, SL, dan Entry didahulukan.
- **MC13. Pergantian data** dari 250 bar ke riwayat panjang, atau saat bar hari ini bertambah, tidak menggeser candle yang sedang dilihat. Garis silang dan susur dilepas, karena keduanya menyimpan nomor bar.

## Tanda BUY dan SELL di chart (MT)
- **MT1.** Pilihan Mati, Titik balik, Saham terkuat; satu saja. Bawaannya sama dengan `PilihanTanda` desktop. Diingat di HP lewat `pilihanTandaAwalProvider` dan `simpanPilihanTandaProvider`.
- **MT2.** Hitungan dari `titikBalikProvider`, `tandaSementaraProvider`, `terkuatProvider`, `sellSementaraProvider`. HP tidak menghitung sendiri.
- **MT3. Bentuk:** pasti = kotak penuh; calon = kotak bertepi dengan persen; sementara = kotak putus-putus tanpa isi bertulisan BUY atau SELL saja; gugur = abu-abu dengan ✕. Sementara dan gugur digambar di candle hari ini, calon di candle titiknya (`docs/2026-12-30/letak-sementara/`). Penempatan dari `letakTanda`.
- **MT4. Neon ramping** (disukai Ikhsan 31 Des 2026 11.32 WIB): cahaya di belakang candle bertanda, mengikuti badan dan ekornya. Dua lapis garis: 7 px opasitas 0,2 dan 3,2 px opasitas 0,75; BUY `#14FFA0`, SELL `#FF2E57`. **Bukan kotak.** Warna semua candle tetap, candle lain tidak diredupkan, tidak ada inti terang di dalam candle.
- **MT5.** Neon untuk tanda pasti, calon, dan sementara; gugur tanpa neon (U).
- **MT6. Ketuk tanda** membuka strip di bawah chart: sisi, potensi, titik, jarak, dan tombol "Buka kartu potensi". **Tahan** menampilkan rentang (U). Area sentuh tanda paling kecil 44 × 44; di luar area itu gerakan MC10 tetap berlaku.
- **MT7. Saham terkuat:** delapan label bisa dinyalakan, bawaan mati. Di chart ditulis kode: S, J, K, JP, D, P, KT, JS (U). Artinya ada di Penjelasan, tab Arti label.
- **MT8.** BUY Saham terkuat tidak punya versi sementara (HS13a).
- **MT9.** Lapis luar neon tidak melebihi jarak ke candle tetangga saat candle rapat, supaya tidak menabrak (permintaan Ikhsan 31 Des 2026 10.25 WIB).
- **MT10.** Dua area sentuh yang bertumpuk: yang dipilih tanda dengan pusat terdekat dari jari.

## Detail siang dan Fundamental (ME)
- **ME1.** Kepala: harga siang, persen, jam harga dan telatnya, tombol status. Janggal: MU6 dengan "Penutupan <tanggal> <harga>".
- **ME2. Kartu Indikator** (RSI 14, Stoch RSI, MACD, MA20, Volume) dari `indikatorSiang`, bertulisan "sementara, harga HH.MM", dengan nilai penutupan sebagai pembanding.
- **ME3. Fundamental:** PER, PBV, kapitalisasi, dan yield memakai aturan FS1 sampai FS7 lewat provider yang ada. ROE, DER, dan laba kuartal tetap. DER bank "-", dengan alasannya.
- **ME4.** Teknikal ringkas, Broker, ML, analisa, jarak ke TP dan SL, chat, dan Berita memakai penutupan dan tidak berubah siang hari.
- **ME5.** IHSG tidak punya Fundamental, tanda BUY SELL, atau kartu Indikator siang.

## Halaman BUY SELL (MH)
- **MH1.** Dibuka dari petak MI5 (U). Tidak ada tab baru di dock. Dua sub halaman: Calon hari ini dan Catatan maju.
- **MH2.** Saringan Watchlist (bawaan), Semua saham, Broker memakai `dalamLingkup` dan `lingkupCalonProvider`.
- **MH3. Dua kotak besar** BUY dan SELL berisi jumlah calon tadi malam, dengan "masih ada" dan "gugur" dari harga siang. Ketuk menyaring sisi itu; ketuk lagi melepasnya.
- **MH4. Sementara hari ini** (CM32 sampai CM34) dari `barisSementara`, tiap baris dengan jarak dalam gerak wajar. Batang jarak bergaris di 0,5.
- **MH5. Calon tadi malam:** urutan CM10. Tampil 6, lalu "Lihat N calon lainnya" membuka sisanya di tempat.
- **MH6. Gugur sementara** tertutup saat dibuka pertama kali, dengan jumlahnya.
- **MH7. Saham terkuat** paling bawah, tanpa persen, dengan "Keuntungannya belum terbukti."
- **MH8.** Nilai transaksi di bawah `nilaiMinimalCalon` berwarna kunyit dan diterangkan di bawah daftar.
- **MH9.** Status malam (`statusCalon`) dan status siang ditulis terpisah bila berbeda.

## Kartu potensi (MK)
- **MK1.** Satu halaman untuk calon, sementara, gugur, pasti, riwayat kurang, dan di bawah Rp50. Isi angka dari `harian` server (CM11).
- **MK2. Potensi tadi malam dan potensi awal** selalu terlihat bersamaan (PUTUSAN 27 Des 2026 21.33 WIB). Sementara: "-", "keluar sekitar 20.00 WIB".
- **MK3. Gugur:** kalimat LB dengan jam dari `keadaanTitik`; tanpa jam bila potretnya belum ada. Tanda tidak kembali hari itu.
- **MK4. Riwayat titik** ("Dari 121 titik BUY BRPT, 49 bertahan") adalah riwayat, bukan peluang hari ini.
- **MK5. Riwayat kurang:** "Riwayat saham ini belum cukup, memakai gabungan." **Di bawah Rp50:** "Harga di bawah Rp50, peluang belum bisa dihitung." dan potensi "-".
- **MK6. Dua chart kecil:** 60 hari + hari ini, dan harga hari ini dengan garis titik. Keduanya bisa disusur jari.

## Catatan maju (MM)
- **MM1.** Isi dan ambang dari CM14 sampai CM31. Kurang dari 30 selesai: "N dari 30, belum cukup untuk dibandingkan."
- **MM2.** Spanduk "Data contoh dari hitungan mundur…" di gambar **tidak** masuk app.
- **MM3. Sudah 300 catatan selesai:** kalimat pengingat model peluang naik 10% (PUTUSAN 27 Des 2026).
- **MM4.** Daftar 6 baris, "Muat 30 lagi" memakai `halamanCatatanProvider`. Harga siang tidak mengubahnya.

## Cara membaca (MJ)
- **MJ1.** Isinya dari teks dan angka yang dipakai desktop (`penjelasan_buy_sell.dart`). Teks dan angka itu dipindah ke berkas tanpa tema dan dipakai dua app, bukan disalin. Tampilan desktop tidak berubah.
- **MJ2.** Titik balik: Membaca tanda, Asal persen, Hasil uji, Arti label. Saham terkuat: tanpa Asal persen.
- **MJ3. Asal persen:** ketuk satu kotak menampilkan kalimatnya di atas. Angkanya dari `tabel_peluang.dart`.
- **MJ4.** Kalimat penutup bahwa data riset hampir tidak memuat saham yang sudah keluar bursa selalu ada.

## Saham bergerak (MG)
- **MG1.** LS8 sampai LS11 lewat `sahamBergerak`. Pilihan 2, 3, 5, 10%, bawaan 3. Halaman tidak punya hitungan sendiri.
- **MG2.** Dibuka dari petak MI4 dan dari notifikasi.
- **MG3.** Sisi yang tampil pertama = yang lebih banyak. Tampil 7 di "Sekarang" dan 3 di "Sempat", sisanya lewat tombol.
- **MG4.** Bila saham itu punya tanda sementara atau gugur hari ini, kotaknya ikut tampil di baris.
- **MG5.** `kalimatBukanSinyal` dan `kalimatUjiGerak` dipindah ke berkas tanpa tema dan dipakai dua app.

## Notifikasi jam bursa (MN)
- **MN1. Tanpa Firebase** (HS19). Menumpang tugas berkala WorkManager 15 menit yang sudah ada. Android boleh menundanya; app tidak menjanjikan jam.
- **MN2. Kapan memeriksa:** hari bursa menurut `hari_bursa.dart` dan `libur_bursa.dart`, 09.10 sampai 16.50 WIB, dan saklarnya menyala. Di luar itu tugas selesai **tanpa membuka sesi**, kecuali giliran ringkasan malam. Tahun yang kalender liburnya belum ada: diam.
- **MN3. Jadwal berkala** hidup bila ringkasan malam **atau** notifikasi jam bursa menyala, dan dibatalkan bila keduanya mati. Sekarang jadwal itu terikat ringkasan malam saja.
- **MN4. Gerak baru:** saham Watchlist yang `ubah`-nya sekarang melewati batas dan pasangan (kode, arah)-nya belum tercatat hari itu. Berbalik arah = pasangan baru. Yang sudah tercatat tidak memicu lagi, juga sesudah turun di bawah batas lalu lewat lagi.
- **MN5. Tanda sementara baru** (HS13, U): sekali per saham, sisi, dan hari, bila belum gugur, titiknya ≥ Rp50, dan jaraknya ≥ 0,5 gerak wajar; atau ≥ 0,25 sejak 13.30 WIB; atau berapa pun sejak 15.00 WIB. Hanya Titik balik.
- **MN6. SELL Saham terkuat tidak ikut notifikasi di paket ini** (U, berbeda dari HS13b). Hitungannya butuh riwayat panjang tiap saham Watchlist pada tiap putaran, terlalu berat untuk tugas latar. Di chart Detail tetap tampil.
- **MN7. Isi** (HS16a, PUTUSAN 29 Des 2026 13.38 WIB):
  - Judul: "N naik, M turun, harga HH.MM". Jam = waktu harga terbaru di Watchlist.
  - Per arah yang jumlahnya > 0: "▼ 20 turun 3% ke atas, 10 lewat 5%", lalu ", N lewat 10%" hanya bila ada. Hitungan 5% juga hanya bila ada.
  - Baris berikutnya nama terbesar dengan satu desimal: satu arah 3 nama, dua arah 2 nama per arah.
  - Arah yang lebih banyak di atas; bila sama, naik di atas (U).
  - Angkanya semua saham yang sekarang lewat batas, bukan hanya yang baru.
  - Batas selain 3%: angka batasnya mengikuti, dan hitungan tambahan hanya untuk 5 dan 10 yang lebih besar dari batas (U).
- **MN8. Tanda di notifikasi yang sama** (HS16, U): "▼ SELL sementara" lalu "OASA, harga 153 dari titik 175". Paling banyak 2 tanda, jarak terbesar dulu, sisanya "dan N lainnya". Bila tidak ada gerak yang lewat batas, judulnya "Tanda sementara, harga HH.MM".
- **MN9. Satu notifikasi:** id tetap baru yang belum dipakai, jadi yang baru mengganti yang lama. Saluran Android sendiri, "Jam bursa". Ketuk membuka Saham bergerak.
- **MN10. Gugur** (mati bawaan, U): hanya untuk tanda yang tadi sudah dikabarkan, sekali. "BUY sementara gugur, harga 11.50", "✕ BUY PACK", "Titik 222 sudah ditembus. Tanda ini tidak kembali hari ini."
- **MN11. Diam** bila status `basi`, `kosong`, atau `dimatikan`, bila baca gagal, dan bila izin notifikasi tidak ada. Pada keadaan itu daftar hari itu tidak diubah.
- **MN12. Daftar hari itu** disimpan di HP dengan tanggalnya; hari berganti = kosong. Dicatat **sesudah** notifikasi berhasil tampil, supaya kegagalan tidak menghilangkan kabar.
- **MN13. Batas diganti di tengah hari:** pemeriksaan berikutnya mencatat yang sudah lewat batas baru tanpa mengirim (U). Saklar baru dinyalakan di tengah hari: kirim seperti biasa.
- **MN14.** Logika MN4 sampai MN8, MN10, dan MN13 di `lib/core` (Dart murni), diuji dengan `contoh/harapan_notifikasi.json`. "Hari ini" selalu tanggal WIB.
- **MN15. Bukan sinyal** (HS18). Tidak ada kata "beli" atau "jual" sebagai ajakan.
- **MN17. Hemat di latar:** harga dibaca sekali untuk semua saham. Potret hanya untuk saham Watchlist yang punya titik siang. Tidak ada riwayat harga panjang. Galat atau batas waktu di bagian ini tidak mengubah hasil tugas ringkasan malam.
- **MN16. Keluar akun** membatalkan jadwal dan menghapus daftar hari itu serta catatan ketepatan.

## Pengaturan notifikasi (MX)
- **MX1.** Halaman sendiri, dibuka dari Pengaturan dan dari tombol di Saham bergerak. Ringkasan malam tetap di tempat lama.
- **MX2. Saklar utama** "Kabari saat ada yang bergerak": bawaan mati (U), supaya izin diminta saat pengguna menyalakannya.
- **MX3. Batas gerak** 2, 3, 5, 10%, bawaan 3. Terpisah dari pilihan di halaman Saham bergerak (U). Kalimat di bawahnya menghitung isi sekarang: "Dengan batas ini, pada harga 29 Des 13.38 ada 0 saham naik dan 20 turun."
- **MX4. Yang dikabarkan:** Saham lewat batas (nyala), BUY atau SELL sementara (nyala), Tanda sementara gugur (mati).
- **MX5. Ketepatan waktu** (HS21, U): tiap notifikasi dicatat dengan waktu `diolah` putaran server dan waktu tampil. Ditulis median dan terlama 7 hari terakhir; belum ada: "-" dan "Belum ada notifikasi yang bisa diukur di HP ini." Catatan lebih tua dari 7 hari dihapus. Kalimat "Data contoh." di gambar tidak masuk app.
- **MX6. Baterai:** `StatusBaterai` dan `bukaPengaturanBaterai` yang sudah ada. Nama menunya bisa berbeda di tiap merek: **PERLU DICEK** di HP Ikhsan.
- **MX7. Peninjauan** (HS21a, U): sesudah 5 hari bursa, bila median telat > 30 menit atau ada hari tanpa kabar padahal ada gerak, Firebase dibahas lagi.
