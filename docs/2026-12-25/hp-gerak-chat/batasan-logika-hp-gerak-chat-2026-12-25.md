# Batasan logika: gerak, chat, dan progres analisa di app HP

Tanggal 25 Des 2026. Dibaca di setiap tahap. Tanda **(U)** = USULAN Claude, belum diputuskan Ikhsan; beri komentar USULAN di kode. Tanpa tanda = sudah ada di kanvas atau diputuskan Ikhsan.

Nomor aturan ditulis di kode sebagai `// KM3`. Awalan `TB` tidak dipakai di sini karena sudah dipakai app.

| Awalan | Isi | Tahap |
|---|---|---|
| GD | Gerak dasar, getar, versi diam | G1 |
| TT | Tampilan tetap: warna, kaca, MA50, kartu swing | G1, G2 |
| LB | Lembar bawah dan pesan bawah | G3 |
| DK | Dock dan tombol Tanya | G4 |
| JS | Judul menyusut | G5 |
| KM | Kartu mekar, mundur, geser saham | G6 |
| IT | Intip | G7 |
| SC | Susur chart | G8 |
| RK | Rekap kota malam dan kalender bursa | G9 |
| DN | Donat Jurnal | G10 |
| JR | Jam ringkasan dan ambang mendekati level | G11 |
| AL | Tombol server dan laptop, kartu progres | G12, G13 |
| TG | Permintaan terbang | G14 |
| GB | Geser baris | G15, C4 |
| CP | Chat HP | C1 sampai C4 |
| CG | Gambar di chat HP | C5 |
| BS | Menu busur | B1 |

Bila gambar acuan dan aturan ini berbeda, **aturan ini yang menang**. Perbedaan yang sudah diketahui ada di bagian "Beda kanvas yang disengaja" di rangkuman.

---

## GD. Gerak dasar

- **GD1.** Semua gerak memakai pegas dari paket `motor` versi persis `2.0.0` (tanpa tanda `^`). Satu tempat: `lib/ui/tema_seluler/gerak_seluler.dart`. Nama dan nilainya:

| Nama | Durasi (dtk) | Pantul | Dipakai untuk |
|---|---|---|---|
| `halaman` | 0,46 | 0 | kartu mekar, Intip |
| `lembar` | 0,42 | 0,08 | lembar bawah, roda, pesan bawah |
| `kembali` | 0,34 | 0,12 | batal geser, pil dock, segmen, penggeser |
| `lentur` | 0,42 | 0,30 | donat |
| `angka` | 0,50 | 0 | angka besar yang berganti |
| `terbang` | 0,78 | 0 | permintaan terbang |
| `isiTahap` | 0,60 | 0 | segmen progres terisi |
| `pantulTab` | 0,45 | 0,50 | tab Analisa menangkap permintaan, kecepatan awal 5 |
| `gedung(i)` | 0,5 + 0,022 i | 0,18 | gedung kota malam ke-i |
| `butir(i)` | 0,36 + 0,05 i | 0,24 | butir menu busur ke-i |

  Pakai `CupertinoMotion(duration: ..., bounce: ...)`. API yang sudah dicek di sumber paket 2.0.0: `SingleMotionController(motion:, vsync:, initialValue:)`, `animateTo(target, from:, withVelocity:)`, `value`, `velocity`, `isAnimating`, `motion`, `Motion.instant`, `SingleMotionBuilder`, `MotionBuilder`. Selain itu cek dulu di berkas paket (`.dart_tool/package_config.json` menunjukkan lokasinya).
- **GD2.** Gerak mengikuti jari 1:1 selama disentuh. Saat dilepas, posisi dan **kecepatan terakhir** diteruskan ke pegas (`withVelocity`). Gerak boleh dipotong kapan saja: sentuhan baru mengambil alih dari posisi saat itu, tidak melompat ke awal atau akhir.
- **GD3.** Seret baru dimulai setelah jari bergerak 6 px di sumbunya. Bila lebih dulu bergerak 10 px di sumbu lain, seret batal dan gulir biasa yang jalan. Titik nol dihitung ulang saat seret dimulai, supaya tidak ada lompatan 6 px.
- **GD4.** Karet di ujung: `karet(d, m) = tanda(d) x m x (1 - 1 / (|d| x 0,55 / m + 1))`. Nilai acuan di `contoh/gerak.json`.
- **GD5. Getar.** Hanya lewat satu fungsi `getar(JenisGetar)` yang memeriksa sakelar "Getar". Tidak ada pemanggilan `HapticFeedback` langsung di berkas lain (buat tes kebijakannya).

| Jenis | Fungsi Flutter | Kejadian |
|---|---|---|
| `pilih` | `selectionClick` | pilihan berganti: roda, donat, penggeser, segmen, tab, bulan; mulai susur; sorot butir busur |
| `jadi` | `lightImpact` | halaman terbuka, lewat ambang geser, mundur, lembar ditutup, urungkan, kirim permintaan |
| `tangkap` | `mediumImpact` | permintaan ditangkap tab Analisa, menu busur terbuka |
| `sukses` | `successNotification` | analisa selesai |

  Satu kejadian = satu getar, dipicu saat keadaannya berubah. Tidak pernah dari pendengar animasi per frame. Gagal **tidak** bergetar.
- **GD6. Versi diam.** `gerakPenuh = sakelar "Gerak penuh" menyala DAN MediaQuery.disableAnimationsOf(context) == false`. Bila tidak penuh, isi dan hasil akhirnya sama persis:

| Gerak penuh | Versi diam |
|---|---|
| Kartu mekar, Intip, lembar, busur | langsung tampil penuh, langsung hilang |
| Judul menyusut | berganti sekali saat `t > 0,55`, tanpa posisi antara |
| Permintaan terbang | kartu progres langsung muncul, tab Analisa tetap bergetar |
| Kota malam, donat, angka | langsung nilai akhir |
| Cincin "Proses" berputar, garis mengalir | diam, tetap terlihat |

  Seret dengan jari tetap 1:1 di versi diam; yang dihilangkan hanya gerak setelah dilepas.
- **GD7.** Animasi berulang hanya untuk proses yang sedang berjalan (cincin Proses, garis HP ke Laptop). Wajib berhenti saat layarnya tidak terlihat, saat app di latar, dan di versi diam. Pakai `TickerMode` dan siklus hidup app; tes dengan `tester.binding.hasScheduledFrame == false` setelah layar ditinggalkan.
- **GD8.** Kartu Pengaturan "Gerak dan getar": baris "Gerak penuh" (keterangan "Mati berarti hasil akhir langsung tampil") dan "Getar" ("Satu kejadian, satu getar"). Bawaan keduanya menyala. Kunci baru `seluler.gerak_penuh` dan `seluler.getar` **wajib** ditambahkan ke `KunciPengaturan.semua`; tanpa itu paket menolak kuncinya.
- **GD9.** Bagian yang dianimasikan dibungkus `RepaintBoundary`; yang berubah per frame hanya transform, clip, opacity, atau `CustomPainter(repaint:)`. Jangan `setState` halaman penuh tiap frame dan jangan membaca provider data di dalam pembangun animasi.
- **GD10.** Tiap gerak punya jalan tanpa isyarat: tombol, ketuk, atau aksi pembaca layar. Aturan yang memuatnya menyebutkan yang mana.

## TT. Tampilan tetap

- **TT1.** App HP hanya gelap (PUTUSAN 25 Des 17.52 WIB). Jangan membuat tema terang dan jangan pindah ke `Skin.of(context)`.
- **TT2.** Warna baru di `warna_seluler.dart`: `ungu #C27BFF` (hanya tombol Tanya dan chat), `unguGelap #46287A` (gelembung pertanyaan), `unguIsi #2E2458`, `unguTeks #DCCBFF`, `unguTerang #F0A6FF`, `unguSedang #C26BFF`, `unguTua #9A7BFF` (gradien tepi kotak tulis), `kaca rgba(32,39,63,.72)`, `tepiKaca rgba(255,255,255,.09)`, `bayanganKaca rgba(4,6,13,.32)`, `latarPeringatan #2B2618`. Periksa dulu apakah paket Jenuh bawah sudah menambah biru Berbalik `#7CC0FF`; jangan dobel.
- **TT3.** Efek kaca (`BackdropFilter` blur 18) hanya di dock dan lembar bawah. Tidak di kartu, tombol, atau pesan bawah.
- **TT4.** Kunyit hanya untuk "lewat batas atau perlu keputusan", ditambah status "basi/sebagian" dan peringatan cek angka yang sudah ada. **Garis MA50 di semua chart HP** jadi putih `teks` putus-putus (garis 6, jeda 5), termasuk legenda, chart layar penuh, Rincian, dan chart IHSG. MA20 tetap lavender.
- **TT5.** `StripSwing` di Detail jadi kartu netral `permukaan`, bukan kunyit. Isi: baris kecil "Analisa swing, 23 Nov", judul arah (24 px, ikon arah), kalimat jarak. Tag "Baru" lavender bila analisanya baru. Tag kunyit "Perlu keputusan" hanya bila `perluKeputusan` benar.
- **TT6.** Warna kunyit lain yang **tidak** diubah: garis sinyal MACD, %D Stoch, garis Ritel di Broker flow, badge perlu keputusan. Garis Ritel dan MA50 tidak pernah ada di chart yang sama.
- **TT7.** Tampilan app desktop tidak berubah. Pelukis candle yang dipakai HP adalah `lib/features/seluler/pelukis_candle.dart`; jangan menyentuh pelukis desktop.
- **TT8.** Tidak ada emoji, tidak ada `·` baru di teks HP; pakai koma seperti di kanvas.

## LB. Lembar bawah dan pesan bawah

- **LB1.** Satu fungsi `bukaLembarSeluler` menggantikan keenam `showModalBottomSheet`: `riwayat_jurnal_hp`, `lembar_minta_analisa_hp`, `lembar_analisa_hp`, `lembar_broker_hp`, `lembar_istilah`, `lembar_cari`. Isi tiap lembar tidak berubah.
- **LB2.** Bentuk: jarak 8 px dari kiri, kanan, bawah (ditambah bilah sistem), radius 36, kaca, gagang 5 x 40 px, judul 24 px, tombol tutup bulat 44 px. Tinggi paling banyak 88% layar; isinya yang bergulir.
- **LB3.** Tutup bila ditarik turun lebih dari 35% tingginya **atau** dilepas lebih cepat dari 700 px per detik. Menarik ke atas memakai karet m = 36. Tirai: opasitas `0,62 x (1 - y / tinggi)`.
- **LB4.** Bila isi bergulir, tarikan turun baru menggerakkan lembar saat isi sudah di puncak. Papan ketik mendorong lembar ke atas, bukan menutupi kolom tulis (lembar Cari).
- **LB5.** Nilai yang dikembalikan lembar, tombol kembali Android, ketuk tirai, dan fokus pembaca layar bekerja seperti sebelumnya. Menutup lewat jalan apa pun = satu getar `jadi`.
- **LB6. Pesan bawah** (pengganti `SnackBar` untuk Urungkan dan kabar kirim): 56 px, radius 28, latar `teks`, tulisan `dasar`, 16 px dari tepi, di atas dock. Tampil 5 detik lalu turun dan **hilang dari pohon widget**. Pesan baru menggantikan yang lama. Pindah tab tidak menahannya selamanya. Dibacakan pembaca layar.

## DK. Dock dan tombol Tanya

- **DK1.** Dock tinggi 72, radius 36, isi berjarak 7, tiga kolom sama lebar, ikon 22 di atas label (jarak 3, 13 px tebal 700). Pil lavender radius 29 selebar sepertiga isi, bergeser memakai pegas `kembali`. Kaca TT3.
- **DK2.** Susunan bawah: tepi kiri 16, dock mengisi sisa, jarak 8, tombol Tanya 72 x 72 di tepi kanan 16. Jarak bawah tetap `BentukSeluler.bawahDock`. Semua layar yang punya dock memakai ini walau gambar artboard lamanya masih dock lama.
- **DK3.** Tombol Tanya bulat `ungu`, ikon gelembung 24, label 12 px tebal 800. Tiga keadaan: "Tanya" (biasa), "Proses" (cincin 34 px berputar 1,6 detik, saat ada pertanyaan antre atau berjalan), "Siap" (ikon gelembung bercentang, saat ada jawaban yang belum dibuka). Label pembaca layar: "Tanya Claude", "Buka chat, menunggu jawaban", "Buka chat, jawaban siap".
- **DK4.** Tombol Tanya **baru ditampilkan di tahap C3**. Sebelum itu dock selebar layar seperti sekarang, karena tombol yang belum berfungsi tidak boleh tampil. Bila SQL 026 belum diterapkan, tombolnya tetap disembunyikan (CP3).
- **DK5.** Badge perlu keputusan tetap di ikon Analisa. Teks sistem besar: label dihilangkan bila tidak muat (perilaku lama), tombol Tanya tetap 72 px.
- **DK6.** Pindah tab tetap hanya lewat dock, bukan geser. Ketuk tab aktif tetap menggulir ke atas.
- **DK7.** Pil "Kembali ke atas" (artboard 10) muncul saat pengguna menggulir **naik** dari posisi lebih dari 900 px, hilang saat turun atau sampai puncak. Bila sudah ada di app, sesuaikan saja; jangan membuat yang kedua.

## JS. Judul menyusut di Detail

- **JS1.** `t = jepit(gulir / 150, 0, 1)`. Kode saham 92 px bergerak dari (14, 98) ke (74, 24) terhadap pojok kiri atas area konten, skala 1 ke 0,28, titik tumpu kiri atas. Harga kecil di kepala: opasitas `(t - 0,6) / 0,4`. Nilai acuan: `contoh/gerak.json`.
- **JS2.** Nilainya fungsi murni di `lib/core/seluler/judul_menyusut.dart`, terikat posisi gulir, bukan waktu. Gulir balik = persis kebalikannya.
- **JS3.** Judul ini **menggantikan** `KepalaSaham` + `BilahDetailMenempel`, jangan sampai ada dua kode saham terlihat. Baris chip lompat bagian tetap menempel di bawah kepala kecil setelah `t = 1`. `BagianLompat`, `bagianAktif`, titik `i/N`, dan tombol ganti saham tetap ada.
- **JS4.** Kode "IHSG" dan kode 4 huruf harus muat di lebar 320 px; bila tidak, kecilkan ukuran awal secara proporsional, jangan memotong. Teks sistem di atas 130%: ukuran awal judul tidak ikut membesar, harga tetap ikut.
- **JS5.** Nama emiten: belum ada sumber datanya di app. Jangan ditampilkan dan jangan dikarang; kanvas menuliskannya sebagai contoh.
- **JS6.** Pembaca layar mendapat satu judul saja (`header`), bukan dua.

## KM. Kartu mekar, mundur, geser saham

- **KM1.** Ketuk kartu saham membuka Detail dengan kartu yang mekar jadi halaman. Berlaku untuk semua pemanggil `bukaDetail` dan `BagianWatchlist`: kartu watchlist, baris Saring saham, kotak Peta panas, dan tombol "Buka Detail" di Intip.
- **KM2.** Detail adalah **cabang tab**, bukan halaman yang didorong. Karena itu mekar dikerjakan di wadah tab: ganti `StatefulShellRoute.indexedStack` dengan `StatefulShellRoute(navigatorContainerBuilder: ...)` milik go_router, yang menggambar cabang asal di belakang dan cabang Detail di depan selama gerak berlangsung. Setelah gerak selesai hanya cabang aktif yang digambar (`Offstage` + `TickerMode`), sama seperti sekarang, dan posisi gulir tiap tab tidak hilang.
- **KM3.** Rumus dengan `q` 0..1 (pegas `halaman`) dan `dx` geser mundur, W x T ukuran layar, kartu asal (x, y, w, h):
  - potongan Detail: kiri `x(1-q)`, atas `y(1-q)`, kanan `(W-x-w)(1-q)`, bawah `(T-y-h)(1-q)`, radius dari 24 ke 0 (ke 36 selama ditarik mundur);
  - Detail: geser `dx`, skala `1 - 0,07 dx/W`;
  - bayangan kartu asal di atasnya memudar `1 - q/0,4`; isi Detail muncul `(q - 0,08) / 0,35`;
  - halaman belakang: `g = q(1 - dx/W)`, skala `1 - 0,075 g`, radius `34 min(1, 4g)`, redup `0,6 g`.
  Fungsi murni di `lib/core/seluler/mekar.dart`, diuji dengan `contoh/gerak.json`.
- **KM4.** Kotak kartu asal diambil saat ketuk (`RenderBox.localToGlobal`). Kartu asal disembunyikan selama Detail terbuka lewat mekar dan **harus** muncul lagi saat kembali, juga bila kembalinya lewat dock, tombol kembali, notifikasi, atau saham diganti di Detail. Bila kartu asal sudah tidak ada di pohon atau di luar layar, mundur mengecil ke tengah bawah (195, 784, 1, 1 pada layar 390 x 844, diskalakan).
- **KM5. Mundur.** Hanya berlaku bila Detail dibuka lewat kartu; Detail yang dibuka lewat dock memakai perilaku tombol kembali yang lama. Lewat ambang bila jarak lebih dari 33% lebar layar atau kecepatan lebih dari 700 px per detik.
- **KM6. Isyarat kembali Android.** Pada HP bernavigasi isyarat, sapuan dari tepi kiri **diambil sistem**, jadi zona seret buatan sendiri tidak akan menerima sentuhan. Karena itu ada dua jalan:
  1. Navigasi isyarat: pakai `WidgetsBindingObserver.handleStartBackGesture`, `handleUpdateBackGestureProgress`, `handleCommitBackGesture`, `handleCancelBackGesture` (Flutter SDK). `dx = progress x 0,33 x W`; commit menjalankan mundur, cancel kembali ke `dx = 0`. Keputusan jadi atau batal milik sistem, ambang KM5 tidak dipakai. Periksa apakah manifest perlu `android:enableOnBackInvokedCallback="true"` pada targetSdk proyek.
  2. Navigasi tiga tombol: zona seret 26 px di tepi kiri dengan ambang KM5.
  Tombol kembali biasa menjalankan mundur yang sama tanpa seret. Cek tanda tangan metodenya di SDK terpasang; bila tidak ada atau tidak dipanggil, BERHENTI dan laporkan, jangan membuat `systemGestureExclusionRects` sendiri.
- **KM7.** Selama Detail terbuka, halaman belakang tidak menerima sentuhan dan tidak dibacakan. Ketuk dua kartu cepat hanya membuka yang pertama.
- **KM8. Geser saham** di area kepala Detail: mengikuti jari, jadi bila lebih dari 110 px atau lebih dari 700 px per detik; ujung daftar memakai karet. Menggantikan ambang 300 px per detik di `arahGeser`. Hanya untuk saham Watchlist saya. Aksi pembaca layar di `TitikPosisi` tetap ada. Tidak aktif di area chart.
- **KM9.** Mekar tidak menunggu data. Bila data saham belum ada, Detail tampil dengan rangka atau "-" yang sudah ada; tidak ada angka saham sebelumnya yang sempat terlihat.

## IT. Intip

- **IT1.** Tahan 320 ms pada kartu atau kotak yang sekarang mendukung Intip. Batal bila jari bergerak lebih dari 8 px. Setelah Intip terbuka, melepas jari tidak ikut membuka Detail.
- **IT2.** Terbuka sebagai lingkaran dari titik sentuh: jari-jari `q x jarak ke sudut terjauh`, pegas `halaman`. Kartu 16 px dari kiri dan kanan, radius 32, tirai `0,62 q`.
- **IT3.** Isi `IsiIntip` **tidak dikurangi**: tag BIG, RITEL, Analisa, Stoch RSI, tombol Tutup dan Buka Detail (artboard 6) tetap ada walau artboard 42 menggambarnya lebih ringkas.
- **IT4.** Tutup: ketuk tirai, tombol Tutup, atau tombol kembali. "Buka Detail" memakai mekar dari kotak Intip (KM1).

## SC. Susur chart

- **SC1.** Di kartu chart Detail: satu jari mendatar = susur per bar. Dua jari = geser dan perbesar. Jari tegak = gulir halaman. **(U)** Ini mengubah arti satu jari yang sekarang menggeser chart; dipilih karena artboard 43 menggambarnya begitu. Chart layar penuh tidak berubah.
- **SC2.** Selama susur: candle opasitas 0,5; garis tegak putus-putus (tebal 1,5, garis 3 jeda 4); titik radius 6 di harga tutup; harga besar, perubahan, persen, "Tutup <tanggal>", dan B T R C mengikuti bar itu. Perubahan dihitung terhadap penutupan bar sebelumnya; bar pertama yang dimuat tanpa pendahulu ditulis "-".
- **SC3.** Selama susur harga berganti langsung (tanpa pegas). Saat dilepas, harga kembali ke bar terakhir dengan pegas `angka`, dan angka yang berjalan dibulatkan ke tick IDX saham itu.
- **SC4.** Satu getar `pilih` saat susur mulai, bukan per bar.
- **SC5.** Tahan lama untuk silang (`silangDetailProvider`) dan ketuk dua kali untuk mengembalikan tetap ada. Label S/R dan panel indikator bawah ikut menunjuk bar yang sama bila sekarang sudah begitu.
- **SC6.** Pembaca layar: chart punya aksi naik dan turun untuk pindah bar, nilainya "23 Des 2026, tutup 5.950".

## RK. Rekap IHSG dan kalender bursa

- **RK1.** Dua kartu baru di `KartuTabIhsg`: `rekap_ihsg` ("Rekap IHSG", "Kota malam, bulan ini dan tahun ini") dan `kalender_bursa` ("Kalender bursa", "Naik dan turun per hari"), sesudah kartu Teknikal IHSG. Susunan yang sudah disimpan pengguna tidak rusak: kartu baru disisipkan di posisi bawaannya. Kartu "Pasar global" yang tidak ada di artboard 32 **tetap** dipertahankan, jadi totalnya 12.
- **RK2.** Datanya provider sendiri `barRekapIhsgProvider` lewat `hargaRepositoryProvider` untuk `^JKSE`, 520 bar (U). Jangan memperbesar `jumlahBarUtama` (120), karena itu mengubah semua layar. Tersimpan di cache seperti bar lain. Tidak ada kueri tabel baru.
- **RK3.** Perubahan harian = tutup / tutup bar sebelumnya - 1. Bulan berjalan = tutup terakhir / tutup terakhir **bulan sebelumnya** - 1. Tahun berjalan = tutup terakhir / tutup terakhir **tahun sebelumnya** - 1. Bila bar pembandingnya tidak ada, tulis "-", jangan memakai bar pertama yang ada.
- **RK4.** Segmen bertuliskan nama bulan dan tahun berjalan menurut **tanggal data terakhir**, bukan jam HP. Kalimat: "8 hari naik, 9 hari turun, sampai 23 Des." (tahun: "bulan"). Hari datar tidak dihitung ke keduanya dan disebut bila ada: ", 1 hari tetap".
- **RK5. Kota malam:** kanvas 358 x 150, satu gedung per hari (atau per bulan), lebar `W - 6`, x `n W + 3`, radius 3, tinggi `21 + 75 (c - terendah) / (tertinggi - terendah)`; bila tertinggi = terendah, tinggi 58. Naik diisi `dasar`, turun diisi lavender dengan garis `dasar` 2. Jendela `kunyit` 3,4 x 5 pada `(n x 7 + p x 5 + q x 3) % 4 == 0`. Bulan sabit dari lingkaran (298, 30, r 16) dan (291, 25, r 14). Tumbuh dari 110 px di bawah, pegas `gedung(i)`. Jendela kunyit hanya hiasan di gambar ini.
- **RK6.** Gedung tidak bisa diketuk. Pembaca layar: "Kota malam, 8 hari naik dan 9 hari turun."
- **RK7. Kalender:** 5 kolom Senin sampai Jumat, sel tinggi 52, radius 14, jarak 6, tanggal 16 px dan persen 12 px satu desimal. Sabtu dan Minggu tidak digambar. Libur bursa: garis putus-putus dan tulisan "libur" (dari `libur_bursa.dart`). Hari bursa tanpa bar: "-". Tanggal yang akan datang: "-". Bila kalender tahun itu belum tersedia (`kalenderLiburTersedia` salah), hari tanpa bar ditulis "-", tidak ditebak libur.
- **RK8.** Warna sel memakai 9 warna Peta panas yang ada dengan ambang sendiri (U): 0; kurang dari 0,4; kurang dari 0,8; kurang dari 1,5; selebihnya. Dihitung dari persen yang sudah dibulatkan 2 angka. Acuan `kalender_tingkat` di `contoh/gerak.json`. Ambang Peta panas sendiri tidak berubah.
- **RK9.** Ketuk atau geser jari di kalender memilih hari; kepala kartu menampilkan tanggal, tutup, poin, dan persennya. Libur dan "-" tidak bisa dipilih. Geser mendatar di kalender = susur; ganti bulan hanya lewat dua tombol 44 px (nonaktif opasitas 0,4 di ujung). Bulan baru masuk dari samping 60 px. Rentang bulan: Januari tahun data terakhir sampai bulan data terakhir (U).
- **RK10.** Lima status panel (aturan e): segar, sebagian (ada hari bursa tanpa bar), basi, kosong, dimatikan.

## DN. Donat Jurnal

- **DN1.** Letak: sesudah win rate, sebelum kurva ekuitas (U). Mengikuti saringan Jurnal yang aktif.
- **DN2.** Irisan dan urutan: TP kena (tp1 + tp2, `naik`), SL kena (`turun`), Batal (`kunyit`), Terlewat (`lavender`), Kedaluwarsa (`teks3`), **Ambigu** (`petaTeksDatar`) (U, tidak ada di kanvas tetapi ada di `RingkasanJurnal`; tanpanya jumlah tidak cocok). Irisan bernilai 0 tidak digambar tetapi tetap ada di legenda dengan "0".
- **DN3.** Jari-jari luar 112, dalam 72, jarak antariris 0,025 rad, mulai dari atas searah jarum jam. Terpilih: keluar 11 px, opasitas 1; lainnya 0,62. Tengah: jumlah 60 px dan "TP kena, 38%". Persen dibulatkan; jumlahnya boleh 99 atau 101.
- **DN4.** Ketuk iris, ketuk legenda, atau geser jari memutari donat. Jarak kurang dari 16% lebar dari pusat diabaikan. Getar hanya saat irisan berganti. Pembukaan pertama tidak bergetar.
- **DN5.** Tidak ada analisa selesai: tidak ada donat, tulis kalimat kosong Jurnal yang sudah ada. Satu irisan 100% digambar sebagai cincin utuh tanpa celah.

## JR. Jam ringkasan dan ambang mendekati level

- **JR1.** Pilihan 21.45 sampai 23.30 tiap 15 menit, bawaan 21.45 (PUTUSAN 25 Des 17.56: roda jam dipakai; rentangnya (U)). Disimpan di `KunciPengaturan.notifJamRingkasan` yang sudah ada sebagai teks "21.45". Nilai tersimpan yang tidak sah dibaca sebagai 21.45.
- **JR2.** Batas tunggu = jam pilihan + 30 menit, paling lambat 23.59 (U). `periksaJadwal` menerima jam sebagai parameter dengan bawaan lama, supaya tes lama tetap lulus.
- **JR3. Lewat tengah malam (U).** WorkManager memeriksa kira-kira tiap 15 menit, jadi pilihan 23.15 atau 23.30 bisa baru diperiksa sesudah 00.00. Bila sekarang sebelum 03.00 WIB, jam pilihan 23.00 atau lebih, kemarin hari bursa, dan ringkasan kemarin belum dibuat, ringkasan kemarin disusun dengan tanggal kemarin dan dianggap lewat batas tunggu. Selain itu perilaku lama.
- **JR4.** Roda: tinggi 180, butir 48 px, tulisan 27 px, sorotan radius 16. Butir 21.00 sampai 21.30 terlihat redup tetapi tidak bisa dipilih (karet). Berhenti di butir terdekat menurut posisi dan kecepatan (`posisi - v/48 x 0,16`). Getar tiap butir berganti.
- **JR5.** Teks: "Paling awal 21.45 WIB, karena status swing baru dihitung 21.30. Kalau data belum siap, ditunggu sampai 22.15 WIB." (jam batas ikut pilihan). Baru tersimpan saat Simpan ditekan. Setelah disimpan pekerjaan latar dijadwalkan ulang bila jadwalnya bergantung jam.
- **JR6.** Semua teks "21.45" dan "22.15" di app (Pengaturan, Izin notifikasi, Ringkasan) mengikuti pilihan. Jam "22.00" di artboard 3, 29, dan 30 adalah teks lama kanvas, jangan dipakai.
- **JR7. Ambang mendekati** 1% sampai 5%, langkah 0,5 (U), bawaan 2%. Kunci baru `seluler.notif.ambang_mendekati`, masuk `KunciPengaturan.semua`.
- **JR8.** Satu fungsi murni menentukan "mendekati level" dari jarak dan ambang, dipakai **semua** tempat: `pemeriksa_malam.dart`, `ringkasan_malam`, `data_analisa_hp` (daftarMendekati), petak di `layar_analisa_seluler`, `lembar_analisa_hp`, `layar_ringkasan`, `komponen_analisa_hp`. Pada 2% hasilnya harus sama dengan penanda server yang dipakai sekarang; tulis tes yang membandingkannya. Jaraknya jarak yang sudah dihitung app (`jarakMendesak`, `levelTerdekat`), jangan rumus baru.
- **JR9.** Tulisan "2% atau kurang" di layar mana pun mengikuti ambang. Kalimat dampak di lembar: "3 dari 4 saham berjalan masuk." memakai data asli; data belum ada: "-". Desktop tidak ikut berubah.

## AL. Tombol server dan laptop, kartu progres

- **AL1.** Di Detail, `PanelMintaAnalisaHp` dan `KartuLaptopHp` (jenis b) disatukan: judul "Analisa BBCA" atau "Analisa ulang BBCA", kalimat umur "Analisa terakhir 23 Nov, 22 hari bursa lalu.", lalu dua tombol bersebelahan setinggi 76, radius 24, jarak 10. "Di server" lavender, ikon awan, "30 dtk–2 mnt". "Di laptop" `permukaan2` bergaris lavender 2 px, ikon laptop, "laptop menyala".
- **AL2.** "laptop menyala" adalah **syarat**, bukan status. App tidak tahu apakah laptop menyala; pembaca layar membacakan "butuh laptop menyala".
- **AL3.** "Di server" membuka lembar konfirmasi yang ada (artboard 25), baru mengirim. "Di laptop" langsung mengirim. Selama salah satu berjalan untuk saham itu, kedua tombol hilang dan kartu progres tampil.
- **AL4.** Kuota server habis: tombol server nonaktif, tulisannya "kuota habis", kalimatnya "5 dari 5 analisa server hari ini terpakai. Dibuka lagi besok 00.00 WIB." Tombol laptop tetap bisa. Angka batas dari `batasHarianAnalisa`, bukan ditulis ulang.
- **AL5. Tahap jenis b:** antre = "Menunggu laptop"; berjalan dengan tahap kosong atau `ambil_data` = "Mengambil data"; `analisa` = "Claude sedang menganalisa"; `periksa` atau `simpan` = "Memeriksa hasil"; selesai = "Selesai", tampil 1,5 detik lalu kartu hilang dan analisanya diberi tag "Baru". Catatan tiap tahap dari `const TH` di `acuan/sumber/ProsesLaptop.dc.html`.
- **AL6. Tahap jenis naik** (urutan di antrean berbeda, jangan disamakan dengan b):

| status | tahap | Yang tampil |
|---|---|---|
| antre | - | 1 Menunggu laptop |
| berjalan | apa pun | 2 Mencari saham naik tinggi |
| menunggu_pilihan | kosong atau `ambil_data` | 3 Pilih saham di laptop (kunyit) |
| menunggu_pilihan | `analisa` | 4 Claude sedang menganalisa |
| menunggu_pilihan | `periksa` atau `simpan` | 5 Pilih hasil di laptop (kunyit) |
| selesai | - | "2 analisa baru disimpan, dari 3 yang lolos." |

- **AL7.** Desktop: `PekerjaAntreanLaptop._kerjakanB` harus melapor tiap tahap. Dengarkan `analisaBProvider` selama `mulai(kode)` seperti pola di `_kerjakanNaik`; petakan `TahapAnalisaB.ambilData/analisa/periksa/simpan` ke `TahapLaptop` bernama sama. Lapor hanya saat tahap berganti, dan langganan ditutup di `finally`. Tidak butuh SQL.
- **AL8.** Batalkan hanya tampil saat antre, atau saat langkah 3 jenis naik. Bila pembatalan mengubah 0 baris, baca ulang statusnya, jangan menampilkan "dibatalkan".
- **AL9.** Gagal: kartu "Gagal" dengan alasan dari kolom `alasan`, tombol "Coba lagi" memakai jalur yang sama. Kedaluwarsa dan batal punya teksnya sendiri (teks lama dipertahankan).
- **AL10.** Waktu berjalan dihitung dari `dibuat` dengan `WaktuBerjalan` yang ada. Menutup dan membuka app menampilkan keadaan sebenarnya dari server.
- **AL11.** Kemajuan jalur server (`KartuKemajuanAnalisa`, artboard 26) tetap; yang berubah hanya warnanya bila ada kunyit yang melanggar TT4.
- **AL12.** HP hanya memantau tiap 3 detik selama ada yang aktif (perilaku lama), berhenti di latar.

## TG. Permintaan terbang

- **TG1.** Dimulai **setelah server menerima** permintaan (kirim berhasil). Gagal kirim: tidak ada yang terbang, tombol tetap, pesan galat lama tampil. Untuk jalur server, terbang mulai setelah lembar konfirmasi tertutup, dari tombol "Di server".
- **TG2.** Tombol melipat jadi keping 92 x 44 berisi kode saham selama `t/0,34`, melengkung ke tab Analisa, mengecil ke 22 px di 28% terakhir. Titik kendali: 35% mendatar, 130 px di atas titik tertinggi. Rumus dan nilai acuan: `contoh/gerak.json`, `terbang`.
- **TG3.** Saat tiba: getar `tangkap`, tab Analisa memantul (`pantulTab`), kartu progres muncul di Detail **dan** ringkas di atas daftar tab Analisa (5 segmen tinggi 10, radius 5).
- **TG4.** Digambar di `Overlay`, tidak menerima sentuhan. Pindah tab, putar layar, atau app ke latar di tengah jalan: keping dihapus dan keadaan akhir langsung tampil. Tidak boleh ada keping tertinggal.
- **TG5.** Selesai: getar `sukses` sekali per id permintaan, juga bila layar dibangun ulang.

## GB. Geser baris

- **GB1.** Baris ditarik ke kiri. Ikon dan label di belakangnya: skala dan opasitas `0,7 ke 1` dan `0 ke 1` menurut `jarak/110`. Jadi bila lewat 42% lebar baris atau kecepatan lebih dari 900 px per detik ke kiri. Ke kanan hanya karet m = 30. Lewat ambang = warna panel menyala dan satu getar `jadi`; mundur lagi mematikannya tanpa getar.
- **GB2. Riwayat chat:** panel merah "Hapus". Baris keluar ke kiri, tinggi menutup, pesan bawah "Chat dihapus" dengan "Urungkan" 5 detik.
- **GB3. Perlu keputusan di tab Analisa:** panel lavender "Analisa ulang". Baris **tidak hilang**, kembali ke tempatnya, lalu membuka lembar konfirmasi jalur server (AL3) (U). Setelah terkirim: "Analisa ulang MMIX dikirim".
- **GB4.** Hanya satu baris terbuka. Isyarat ini tidak dipasang di watchlist, karena watchlist HP hanya dibaca.
- **GB5.** Pengganti isyarat: ikon hapus di baris riwayat; aksi pembaca layar "Analisa ulang" dan tombol yang sudah ada di Rincian.
- **GB6.** Gulir tegak tidak boleh membuka baris (GD3). Tidak memakai `Dismissible` atau `flutter_slidable`.

## CP. Chat HP

- **CP1. Alur:** HP menambah baris `chat_hp_pesan` berstatus `antre`; app desktop yang terbuka mengambilnya, menjalankan alur chat yang ada, menulis jawaban bertahap ke baris itu; HP membacanya. HP tidak pernah menjalankan Claude dan tidak pernah memanggil Anthropic.
- **CP2.** Tabel dan kolom hanya yang ada di `sql/026_chat_hp.sql`. Repositori: `lib/data/repositories/chat_hp_repository.dart`, satu-satunya berkas yang boleh insert, update, dan delete pada `chat_hp` dan `chat_hp_pesan`. Tes kebijakan `hanya_membaca_test.dart` diberi pengecualian berkas persis itu; `.upsert(` dan `.rpc(` tetap dilarang. `lib/core/chat`, `lib/data/chat`, dan `lib/features/chat` tetap bebas Supabase (`chat_tanpa_supabase_test.dart` tidak dilonggarkan); pekerja desktop ditaruh di `lib/features/chat_hp/`.
- **CP3.** Tabel belum ada (`42P01` atau `PGRST205`): tombol Tanya disembunyikan dan pekerja desktop diam. Tidak ada galat yang terlihat. Mode data contoh: repositori contoh, tanpa jaringan.
- **CP4.** Yang boleh dikirim HP: `kode` chat, `pertanyaan`, dan (027) gambar. Data saham **disusun laptop**, tidak ikut lewat HP. Batas 4.000 huruf (`batasHurufPertanyaan`).
- **CP5.** Id `chat_hp.id` = id `Chat` di riwayat laptop. Chat baru dari HP muncul di riwayat laptop; chat buatan laptop tidak dikirim ke HP. Lanjutan yang ditulis di laptop tidak muncul di HP. Menghapus di HP tidak menghapus salinan laptop.
- **CP6. Pekerja desktop** hanya jalan bila repositori ada, sudah masuk, dan `terimaDariHpProvider` menyala. Urut dari yang tertua, satu per satu. Dibangunkan Realtime insert `chat_hp_pesan`; bila Realtime mati, pemeriksaan tiap 10 detik (nilai yang sudah dipakai pekerja analisa). Sibuk bila `kodeMenjawab` terisi; pertanyaan dibiarkan antre. Hubungan dengan analisa B mengikuti aturan chat desktop yang sudah ada.
- **CP7. Ambil:** `update status = 'berjalan', tahap = 'ambil_data'` dengan syarat `status = 'antre'` dan `.select('id')`. 0 baris = sudah diambil atau dibatalkan, lewati. Sakelar diperiksa lagi sesudah mengambil.
- **CP8.** Pertanyaan HP dikirim ke chat ber-id tertentu **tanpa mengubah chat yang sedang dibuka** di laptop (`dipilih`) dan tanpa memindahkan layar. Pisahkan inti `_kirim` jadi metode yang menerima `Chat`. Perilaku chat desktop biasa tidak berubah; tes lamanya harus tetap lulus tanpa diedit.
- **CP9.** Bila riwayat laptop untuk id itu tidak ada (terhapus atau laptop lain), chat dibangun lagi dari baris server yang `selesai`, supaya "PERCAKAPAN SEBELUMNYA" tetap ada.
- **CP10.** Jawaban HP memakai Sonnet (U; kepala layar menulis "Sonnet, lewat laptop"), terlepas dari pilihan model di laptop. Teks sistem = `sistem_chat.v2.txt` ditambah `aset/tambahan_hp.v1.txt` (U), disimpan sebagai berkas sistem tersendiri di folder kerja. Bila sebuah sesi dilanjutkan di laptop, teks sistem laptop yang dipakai.
- **CP11. Tahap:** `ambil_data` saat menyusun data, `berpikir` saat claude sudah jalan tetapi belum ada huruf, `menulis` sejak huruf pertama. Selama berjalan laptop memperbarui baris **tiap 2 detik** dengan syarat `status = 'berjalan'`, walau teksnya belum berubah (tanda masih hidup). Hasil 0 baris = dibatalkan, dihentikan, atau dihapus dari HP: hentikan claude (`berhenti()`).
- **CP12. Akhir:** satu update terakhir berisi status, teks utuh, `tanggal_acuan`, `perlu_dicek` (null dan `[]` dibedakan), `penyebab`, `alasan`. Bila gagal karena jaringan, ulangi 3 kali dengan jeda 2, 4, 8 detik; sesudah itu penyapu server menutupnya dalam 5 menit. Teks lebih dari 20.000 huruf dipotong dan diberi "(jawaban dipotong)".
- **CP13.** HP membaca baris aktif tiap 2 detik hanya selama ada yang aktif dan app terlihat. Di latar berhenti; saat dibuka lagi langsung dibaca sekali. Tidak ada notifikasi sistem untuk jawaban di versi ini.
- **CP14. Keadaan di layar chat** dan teksnya (dari artboard 38):

| Keadaan | Judul | Isi | Tombol |
|---|---|---|---|
| antre | jalur HP ke Laptop bergerak | "Pertanyaan terkirim, menunggu laptop" | hentikan = batal |
| antre lebih dari 1 menit | Laptop belum menjawab | "Pertanyaanmu tersimpan dan dijawab begitu laptop siap, paling lama 12 jam." + tiga hal yang dicek | Batalkan pertanyaan |
| `ambil_data` | jalur | "Laptop mengambil data BBCA" (umum: "pasar") | batal |
| `berpikir` | jalur | "Claude sedang berpikir" | batal |
| `menulis` | teks bertambah | - | Hentikan jawaban |
| `dihentikan` | - | "Dihentikan. Jawaban di atas belum lengkap." | - |
| gagal `langganan` | Batas langganan Claude penuh | "Pertanyaanmu masih ada di sini. Kirim ulang setelah batasnya dibuka lagi." | Kirim ulang |
| gagal lain | Claude tidak menjawab (U) | `rincianGagalChat(penyebab)` atau `alasan` | Kirim ulang |
| kedaluwarsa | Pertanyaan ini kedaluwarsa | "Laptop tidak mengambilnya dalam 12 jam. Tidak ada yang dijalankan." | Kirim ulang, Hapus |
| HP offline | HP sedang offline | "Chat lama tetap bisa dibaca. Pertanyaan baru bisa dikirim setelah HP tersambung lagi." | - |

- **CP15. Batal** sebelum ada huruf: status `batal`, baris itu tidak ditampilkan, dan pertanyaannya kembali ke kotak tulis. **Hentikan** sesudah ada huruf: status `dihentikan`, teks yang sudah datang tetap. Bila 0 baris berubah, baca ulang (jawabannya mungkin sudah selesai).
- **CP16. Kirim ulang:** tambah baris baru dulu, baru hapus baris gagalnya. Satu chat hanya punya satu pertanyaan aktif (`23505` = "Tunggu jawaban sebelumnya dulu."). Batas 50 per hari (U): "Batas 50 pertanyaan per hari sudah tercapai. Dibuka lagi besok 00.00 WIB."
- **CP17.** Ketuk kirim dua kali cepat hanya mengirim satu. Pertanyaan tidak hilang dari kotak tulis sampai server menerimanya.
- **CP18. Menggambar jawaban** dengan `uraiJawaban` yang ada:
  - paragraf pertama, bila paling panjang 160 huruf: kalimat utama 25 px. Lebih panjang: paragraf biasa;
  - butir daftar yang diawali teks tebal berisi angka: baris tiga kolom (angka 104 px, nama tebal sampai koma pertama, sisanya redup). Butir lain: baris biasa tanpa kolom angka;
  - selebihnya paragraf 16 px. Bentuk apa pun harus terbaca; tidak ada galat bila modelnya tidak menuruti format.
- **CP19.** Angka di `perlu_dicek` digarisbawahi putus-putus kunyit dengan "?" memakai `tandaiAngka`, dan peringatan `peringatanAngka`. Keterangan di bawah: "Penutupan 23 Des 2026, angka ada di data"; tidak dicek: "Penutupan 23 Des 2026". Tidak pernah ditulis "benar" atau "terverifikasi".
- **CP20.** "Bukan saran investasi" selalu tampil di bawah kotak tulis. Saran pertanyaan dari `saranChat(kode)` yang ada.
- **CP21. Konteks:** membuka dari Detail memakai saham itu, dari tab IHSG memakai IHSG, dari Analisa memakai saham Rincian bila terbuka, selain itu Umum (U). Bisa diganti lewat keping di atas kotak tulis; mengganti konteks memulai chat lain, tidak memindahkan isi chat berjalan.
- **CP22. Siap:** jawaban selesai yang belum dibuka. Id terakhir yang dibaca disimpan di HP; kunci barunya masuk `KunciPengaturan.semua`.
- **CP23. Riwayat:** urut dari kegiatan terakhir; saringan "Semua" lalu kode yang ada. Keterangan "23 Des 20.41, 4 pesan" (jawaban dihitung sebagai pesan), yang aktif "Menunggu laptop" warna `unguTerang`. Chat tanpa pertanyaan atau yang isinya hanya `batal` tidak ditampilkan.
- **CP24. Hapus satu:** langsung hilang, hapus ke server **setelah 5 detik** bila tidak diurungkan. App ditutup dalam 5 detik itu = chat tidak jadi terhapus (muncul lagi), bukan sebaliknya. Hapus gagal: chat muncul lagi dengan pesan "Chat tidak terhapus. Coba lagi."
- **CP25. Hapus semua:** konfirmasi "Hapus 5 chat?" dengan "Terhapus dari HP dan server, tidak bisa dikembalikan. Salinan di laptop tetap ada." Menghapus semua, bukan hanya yang tersaring; jumlahnya disebut.
- **CP26.** Chat terhapus otomatis 30 hari sejak pertanyaan terakhirnya (PUTUSAN 30 hari; "sejak pertanyaan terakhir" (U)). Tulis kalimat ini di kaki Riwayat tanpa kata "(USULAN)".
- **CP27.** Chat lama tersimpan di cache HP supaya terbaca saat offline, dan dibuang saat keluar akun seperti cache lain (`akhiriSesiData`).
- **CP28.** Isi pertanyaan dan jawaban tidak pernah masuk log galat.

## CG. Gambar di chat HP

- **CG1.** Satu gambar per pesan, PNG atau JPG, dari Galeri atau Kamera lewat `image_picker` 1.2.4. Tidak menambah izin di manifest. Tangani `retrieveLostData()` karena Android bisa mematikan app selama kamera terbuka.
- **CG2.** Diolah dengan `olahGambarChat` yang ada: sisi terpanjang 1.568 px, disimpan ulang PNG, paling besar 4 MB. Terlalu besar: `pesanGambarTerlaluBesar`. Hanya hasil olahan yang diunggah, supaya data lokasi foto tidak ikut.
- **CG3.** Peringatan `peringatanKirimGambar` selalu tampil di samping gambar. Sakelar "Sertakan data BBCA" mati bawaannya; saat mati, keterangannya "Data app tidak ikut dikirim".
- **CG4. Urutan:** unggah ke bucket `chat-hp-gambar` pada `<user_id>/<uuid>.png`, baru tambah baris pesan. Unggah gagal: tidak ada baris; tampil "Gambar gagal terkirim" dengan "Kirim ulang" dan "Ubah dulu". Kemajuan ditulis "Mengunggah gambar, 62%"; bila pustaka tidak memberi kemajuan, tulis "Mengunggah gambar" tanpa angka karangan.
- **CG5.** Laptop: unduh, periksa `berkasGambarDidukung`, simpan ke riwayat laptop, **hapus dari bucket**, baru jalankan claude. Gagal unduh: `gagal` dengan alasan "gambar tidak terbaca di laptop".
- **CG6.** Jawaban dari gambar diberi tag "Dari gambar" dan "Tidak dicek dengan data app"; `perlu_dicek` null.
- **CG7.** Salinan gambar untuk gelembung chat disimpan di HP dan ikut terhapus bersama chatnya. Bila tidak ada di HP: kotak bertuliskan "Gambar tidak ada di HP ini".
- **CG8.** Sisa berkas di bucket dibersihkan **lewat Storage API**, bukan SQL: HP menghapus berkasnya saat pertanyaan batal, gagal, kedaluwarsa, atau dihapus, dan saat app dibuka menghapus berkas miliknya yang lebih tua dari 1 hari.
- **CG9.** Hanya `chat_hp_repository.dart` yang boleh memanggil `.storage`, dan hanya bucket itu. Tambah tes kebijakannya.

## BS. Menu busur

- **BS1.** Tahan tombol Tanya 280 ms membuka busur; ketuk biasa tetap membuka chat. Butir 60 px pada jarak 150 px dari pusat tombol: Cari saham 208°, Minta analisa 239°, Tanya Claude 270° (koordinat layar, y ke bawah). Tirai 0,7.
- **BS2.** Jari yang masih menempel bisa langsung meluncur ke butir; sasaran terdekat dalam 46 px disorot ungu dengan satu getar `pilih`. Lepas di butir = jalankan; lepas di tempat lain = busur tetap terbuka untuk diketuk. Acuan `busur_kena`.
- **BS3.** Aksi: "Cari saham" membuka lembar Cari; "Minta analisa" membuka bagian analisa saham terpilih di Detail (saham terpilih IHSG atau belum ada: buka Cari dulu); "Tanya Claude" membuka chat.
- **BS4.** Tutup: ketuk tirai, tombol kembali, atau ketuk tombol Tanya. Pembaca layar: tombol Tanya punya aksi "Buka menu pintas"; tiap butir tombol biasa. Label di kiri butir, kecuali butir teratas di atasnya.
