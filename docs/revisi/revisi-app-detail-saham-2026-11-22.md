# zyStock: ringkasan revisi desain untuk implementasi app (22 Nov 2026)

Sumber: kanvas desain https://claude.ai/artifact/5eusEmVVVYphToKiGd5cvg (file `Detail.dc.html` dan `Main.dc.html`), dibahas dengan Ikhsan pada 21 dan 22 Nov 2026. Semua angka di kanvas adalah DATA CONTOH. Ringkasan ini hanya memuat apa yang sudah diputuskan Ikhsan, apa yang usulan Claude (belum disetujui), dan apa yang masih terbuka.

Label: **PUTUSAN** (Ikhsan sudah menyetujui atau meminta), **USULAN** (dari Claude, belum diputuskan), **TERBUKA** (butuh jawaban sebelum dikerjakan).

## 1. Tata letak halaman Detail saham (PUTUSAN)

Tinggi acuan 1780 px, lebar 1440 px. Dari atas ke bawah:

- **Baris 1** (900 px): chart besar di kiri; kolom kanan (396 px) berisi panel Teknikal dan Broker summary.
- **Baris 2** (380 px), kiri ke kanan: **Analisa swing Claude** (480 px) | **Big player vs ritel** (fleksibel) | **Broker · net per hari** (420 px).
- **Baris 3** (380 px): **ML** (420 px) | **Berita** (fleksibel, sudah digabung dengan info cakupan berita).
- **Watchlist di Detail (PUTUSAN, 22 Nov)**: kolom kiri 256 px pada Baris 1, sama dengan watchlist layar Utama (kode, sparkline 20 hari, tutup, ubah, tombol B yang bisa diklik seperti di Utama (maks. 7, header menampilkan "Broker n/7"), tombol hapus, kolom + Tambah). Daftar tab saham dan kolom cari lama dihapus. Hanya ada SATU tombol hide/unhide: "< Watchlist" (hide) / "> Watchlist" (unhide) di kiri judul saham pada chart (tidak ada tombol di dalam panel watchlist, dan tidak ada kode saham dobel). Saat tersembunyi, chart melebar. Urutan di panel: kolom kode + Tambah, chip Semua/B tepat di bawahnya, baru pesan galat dan tabel. IHSG tidak ada di watchlist Detail (halaman ini untuk saham). Tambah saham hanya bila datanya ada dari Yahoo;
- Panel Cakupan data broker dihapus. Gantinya satu baris info di Broker summary (lihat 3).
- Berita dan Cakupan berita satu container: daftar berita setinggi 5 baris yang bisa digulir, dengan info cakupan di bawah daftar.

## 2. Indikator chart

### Stoch RSI (Utama dan Detail) (PUTUSAN)
- Menggantikan subgrafik RSI. Parameter 14, 14, 3, 3. Dua garis: %K (penuh) dan %D (putus-putus, agar tidak hanya dibedakan lewat warna). Pita 80 dan 20.
- Tombol indikator dan baris panel Teknikal berubah menjadi "Stoch RSI %K / %D". Merah di atas 80, hijau di bawah 20.
- Belum diubah: kolom RSI di tabel pemindai watchlist (Utama) dan perhitungan bias di Analisa swing masih RSI 14. TERBUKA: apakah ikut diganti.

### Support/Resistance, tombol "S/R" (Detail), default nyala (PUTUSAN fitur, metode USULAN)
- Metode usulan: pivot high/low (jendela 3 hari di kiri dan kanan) pada 150 hari terakhir, pivot berjarak kurang dari 1% digabung jadi satu zona, jumlah sentuhan ditampilkan. Tampil sampai 3 support di bawah harga dan 3 resistance di atas harga.
- Garis putus-putus horizontal dengan label "S1 · 2 sentuhan" di kiri. Harga tiap level tampil di kotak berwarna di samping chart (teal support, oranye resistance).
- Baris "Support 20h / Resist 20h" di panel Teknikal diganti "Support/Resist terdekat (pivot)".

### Fibonacci retracement otomatis, tombol "Fibo" (Detail), default mati (PUTUSAN fitur, metode USULAN)
- Sumber yang dibaca: Investing.com Academy "How to use Fibonacci retracements" (pasang pada satu gerakan dominan; level 23,6 / 38,2 / 50 / 61,8 / 78,6; hanya untuk pasar trending; level hanyalah area potensial). Halaman BabyPips gagal dibaca.
- Pemilihan titik awal (keputusan desain Claude, bukan aturan baku sumber): zigzag pivot (jendela 3 hari), gerakan minimal 4%, ambil gerakan terbesar dari 3 gerakan terakhir pada rentang chart. Bila tidak ada, jatuh ke high dan low rentang chart.
- Gambar: garis dari titik awal ke titik akhir dengan penanda dan label ("Swing Low 790 · 4 Nov → Swing High 860 · 9 Nov"); tiap level (0, 23,6, 38,2, 50, 61,8, 78,6, 100%) punya garis dari titik awal ke kanan, persen di ujung garis, harga di kotak samping chart.
- Konvensi persen: 0% di ujung gerakan, 100% di titik awal (harga level sama dengan kebanyakan platform; sumber memberi label 0% di awal gerakan). Konvensi ini TERBUKA bila Ikhsan mau mengikuti sumber.
- Level berubah bila gerakan dominan berubah; bukan sinyal beli/jual.

## 3. Panel broker (Detail)

### Pemilih rentang Latest / 7D / 1M / 3M (PUTUSAN)
- Ada di panel Broker summary dan di panel Big player, satu state bersama. Rentang yang datanya belum penuh menjumlahkan hanya hari yang terisi dan ditulis jelas ("1M · 11 dari 21 hari bursa terisi"). Hari bolong tidak diisi 0.
- Baris info data hilang di Broker summary (PUTUSAN): strip 20 hari bursa kecil plus teks singkat ("Bolong: 4 Nov · 1 perlu cek · berturut-turut 9/10"). Sumber data: `v_broker_coverage` dan `v_broker_streak`. Aturan streak USULAN: "perlu cek" tetap dihitung, "janggal" memutus.

### Big player vs ritel · net top 5 (PUTUSAN, direvisi 22 Nov, versi ketiga)
- Visual: **bar chart dengan 3 bar**: Big player, Ritel, Belum diklasifikasi (garis putus). Tiap bar bertanda (naik hijau, turun merah) di sekitar garis nol, sehingga terlihat kelompok mana yang net sell.
- Perhitungan: ambil 5 broker net beli terbesar dan 5 broker net jual terbesar (dijumlahkan selama rentang Latest/7D/1M/3M). Nilai bar sebuah kelompok = jumlah net lot broker kelompok itu di top 5 net beli (positif) ditambah di top 5 net jual (negatif). Hanya 10 broker yang dihitung, bukan semua broker. Total beli top 5 dan jual top 5 ditulis di atas bar.
- Di bawah bar ada tiga baris info (BIG, RITEL, BELUM): net kelompok, lalu siapa saja broker kelompok itu yang masuk top 5 ("Beli: ... | Jual: ..."), atau "tidak ada broker kelompok ini di top 5".
- Memilih top 5 dari seluruh broker butuh semua broker terbaca (D1). Bila hari terakhir sebagian, ada peringatan bahwa urutan bisa berubah. Hari bolong tidak diisi 0, hari janggal tidak dihitung.
- Penanda cakupan klasifikasi tetap ada di bawah panel: 35 dari 89 broker (31 big player, 4 ritel, 54 belum). Broker tanpa kelompok tidak boleh dimasukkan ke ritel. Penanda asing berasal dari filter Foreign terminal, bukan `broker_group`.
- Kelompok per broker di kanvas adalah CONTOH acak; jangan dibawa ke app. Karena hanya 4 broker ritel, bar ritel akan sering kosong di data nyata.

### Broker · net per hari (PUTUSAN)
- Rentang 15H (default) dan 30H, dalam hari bursa. Makin panjang rentang, makin tipis batang; label tanggal tiap tiga batang.
- Dua grafik: net semua broker (atas) dan net broker asing (bawah). Teks "top-10 ... fungsi Python" dihapus; net semua memakai rumus yang sama dengan baris "Net semua" di Broker summary (bukan top 10).
- Tanda: ○ hari bolong, ✕ janggal dan tidak dihitung, batang kosong bergaris = perlu cek.
- **TERBUKA (Q5), memblokir panel ini**: bila terminal memuat semua broker, jumlah net seluruh broker secara definisi 0, dan catatan Fase 2 menyebut mode Net menyamakan total beli bersih dengan total jual bersih. Definisi "net semua" (fungsi Python Ikhsan) harus dikunci sebelum grafik ini dibangun.

### Analisa swing Claude di Detail (PUTUSAN)
- Panel yang sama dengan di Utama: bias, zona entry, stop loss, TP1, TP2, R:R, keyakinan, peringatan harga sudah bergeser, ringkasan hasil analisa selesai (n kecil, diberi peringatan), tombol salin kalimat permintaan (tidak menjalankan apa pun), dan tautan ke halaman Analisa swing. Belum ada analisa = "-" dan keterangan, bukan angka pengisi.

## 4. Berita dan Cakupan berita (PUTUSAN)
- Daftar berita (judul, sumber, waktu, label sentimen) setinggi 5 baris, bisa digulir; sampai 12 berita 7 hari bursa. Tautan "Lihat semua" ke halaman Berita.
- Info di bawah daftar: jumlah berita per hari bursa untuk 7 hari ("0" = pengambilan berjalan tanpa hasil; "–" = hari tidak diambil, dari `news_fetch_log`), bar skor sentimen dengan segmen "belum dinilai" bergaris putus (bukan netral), dan keterangan "n dari N dinilai".
- Peringatan salah-cocok CUAN: kata gaul "cuan"; pencocokan hanya untuk CUAN huruf besar utuh atau nama perusahaan di judul.

## 4b. Keterangan dihapus dan angka per bar (PUTUSAN, 22 Nov)
- Catatan keterangan panjang dihapus dari semua halaman kanvas (Utama, Detail, Swing, Berita) agar tidak penuh. Pesan keadaan data (kosong, basi, sebagian) tetap ada. Halaman Sistem (dokumentasi developer) tidak diubah; TERBUKA apakah ikut dibersihkan.
- Grafik "Berita per hari" (halaman Berita): tiap bar bertanda angka jumlah berita; 0 tampil "0" abu-abu, hari tidak diambil tampil "–"; header menampilkan total berita pada rentang.

## 4c. Aturan isi watchlist (PUTUSAN Ikhsan, 22 Nov; berlaku di Utama dan Detail)
- Watchlist menampilkan SEMUA saham di database yang punya data teknikal hasil ingest 5 tahun terakhir, bukan hanya yang bertanda B. Tiap saham bisa diberi B. B = saham menarik menurut Ikhsan yang ikut koleksi broker summary Stockbit.
- Urutan: IHSG disematkan (hanya Utama), lalu saham ber-B, lalu sisanya menurut abjad. Ada chip filter "Semua n" dan "B n".
- Tombol hapus (×) hanya untuk saham yang masih backfill (membatalkan). Saham yang sudah punya data tidak bisa dihapus dari daftar. Di Detail, kode yang belum punya data 5 tahun tidak bisa ditambahkan; backfill dimulai dari layar Utama.
- Batas B maks. 7 masih dipakai. TERBUKA: apakah batas ini tetap bila semua saham boleh ber-B (batas awalnya berasal dari kapasitas koleksi Stockbit).
- Sumber daftar di app: saham dengan riwayat harian cukup (sekitar 5 tahun) di `price_history`/tabel teknikal; kriteria persisnya perlu dikunci saat implementasi. Daftar saham di kanvas hanya contoh (12 kode).

## 4d. Rentang chart, zoom, dan lebar chart (PUTUSAN Ikhsan, 22 Nov; Detail)
- Chip rentang: **30H, 60H, 90H, 120H** (hari bursa; default 90H). Chip = jumlah candle pada lebar chart penuh (watchlist tersembunyi).
- **Zoom scroll mouse ala TradingView**: scroll naik = zoom in (rentang menyempit, kira-kira ×0,85 per langkah), scroll turun = zoom out (×1,18). Batas 15 sampai 140 hari bursa pada lebar penuh. Ukuran chart tetap; hanya jumlah candle yang berubah.
- Bila hasil zoom tidak sama dengan salah satu preset, **penanda chip hilang** (tidak ada field atau chip "custom"). Klik chip mana pun mengembalikan ke preset itu. Zoom lagi dari preset menjadi custom lagi.
- **Watchlist terbuka tidak mengecilkan chart.** Ukuran candle (px per hari) tetap; lebar plot menyempit (900 px menjadi 638 px; kolom watchlist 256 px), jadi jumlah hari yang terlihat berkurang (mis. 90H menjadi sekitar 60 hari). Teks kecil di kanan legenda menulis "N hari bursa terlihat". Panel Teknikal dan Broker summary tidak bergeser.
- Implementasi: jumlah candle terlihat = round(rentang_penuh × lebar_plot / lebar_plot_penuh). Indikator (MA, Stoch RSI, MACD, S/R, Fibo) dihitung dari seluruh riwayat, lalu dipotong ke jendela terlihat. Perhatikan: S/R memakai 150 hari terakhir dan Fibo memakai gerakan pada rentang yang terlihat, jadi level Fibo bisa berubah saat zoom.
- Batas riwayat: contoh kanvas hanya 170 hari; app nyata punya 5 tahun, batas zoom out bisa diperluas (usulan, belum diputuskan).
- Panel Teknikal tidak lagi punya tinggi tetap (mengikuti jumlah barisnya); Broker summary mengambil sisa tinggi kolom kanan dan tabelnya bisa digulir. Jarak baris kontrol Broker summary dirapatkan (padding 5 px).
- Watchlist: kolom B (24 px) di kanan, huruf B diletakkan di tengah kotak 20×18 (juga di Utama).

## 4e. Baris atas chart saat watchlist terbuka (PUTUSAN, 22 Nov)
Baris judul (kode, harga, ubah, OHLC), baris tombol (rentang, indikator, status data), dan legenda boleh membungkus ke baris berikutnya (flex-wrap) saat chart menyempit; tidak ada yang terpotong atau bertumpuk. Karena itu tinggi Baris 1 dinaikkan dari 860 ke 900 px (halaman 1780 px). Lebar watchlist dipersempit dari 290 ke 256 px (kolom Tutup tidak lagi melebar kosong).

## 4f. Layar Utama baru: IHSG dan pasar umum (USULAN Claude, "setuju" dari Ikhsan 22 Nov untuk menulis rangkuman dulu; desain belum final)

**Latar dan keputusan arah.** Utama dan Detail terlalu mirip karena sama-sama memuat chart, teknikal, berita, ML, dan swing untuk satu saham. Arah yang disetujui untuk dirangkum: Detail saham = satu saham; Utama = IHSG dan pasar umum. Status: draf desain ada sebagai artboard baru "1b · Layar utama revisi" (file `MainRevisi.dc.html`) di kanvas asli https://claude.ai/artifact/5eusEmVVVYphToKiGd5cvg, di kanan artboard Berita. Layar Utama lama (`Main.dc.html`) TIDAK diubah. Ada juga salinan di artefak terpisah https://claude.ai/artifact/J2B738oQyBk7SUxHUsMyrJ (penghapusannya ditolak Ikhsan, jadi dibiarkan; kanvas asli yang menjadi acuan). Semua angka di draf adalah contoh. Jangan implementasikan sebelum Ikhsan memutuskan butir TERBUKA di bawah.

**Susunan (1440 px, tinggi acuan 1330 px).**
- Baris A (516 px): hero IHSG (fleksibel) | kolom kanan 396 px berisi Teknikal IHSG dan Pasar global dan kurs.
- Baris B (346 px): Peta panas (fleksibel) | Kondisi pasar (420 px) | Status data hari ini (380 px).
- Baris C (366 px): Berita pasar (fleksibel) | Analisa swing dan ML (560 px).

**Panel dan rumus.**
1. Hero IHSG: harga tutup, ubah (nilai dan persen), B/T/R/P/volume hari terakhir; candlestick; rentang 1B/3B/6B/1T (21/63/126/250 hari bursa); toggle MA20, MA50, Stoch RSI 14·14·3·3 (%K penuh, %D putus-putus, pita 80/20); volume. Sumber harga: Yahoo, data akhir hari (simbol indeks IHSG yang dipakai ingestion yang sudah ada; verifikasi saat implementasi). Aturan zoom scroll mouse dan chip bukan preset mengikuti bagian 4d bila diinginkan di sini juga (TERBUKA).
2. Teknikal IHSG: Tutup vs MA20, MA20/MA50, Stoch RSI %K/%D, histogram MACD 12·26·9, ATR 14, Support dan Resist terdekat dari pivot (jendela 3 hari, 150 hari terakhir), definisi sama dengan Detail (bagian 2).
3. Pasar global dan kurs (USULAN daftar): S&P 500, Nasdaq Composite, Nikkei 225, Hang Seng, Straits Times, USD/IDR, emas, minyak WTI; tiap baris nama, sparkline 20 hari, nilai, ubah. Simbol Yahoo BELUM diverifikasi (dari lingkungan ini Yahoo tidak terjangkau); simbol, ketersediaan data, dan keterlambatan harus dicek sebelum dibangun. Data hilang ditulis "-".
4. Peta panas: semua saham di database yang punya data teknikal 5 tahun (aturan watchlist bagian 4c), ubin berisi kode, tutup, ubah harian; warna menurut ubah harian dan selalu disertai tanda ▲▼ dan angka (warna bukan satu-satunya penanda); penanda B untuk saham ber-B; klik ubin membuka Detail saham. Hanya jika daftarnya panjang: urut dan batas jumlah ubin TERBUKA.
5. Kondisi pasar: jumlah naik/tetap/turun, jumlah di atas MA20 dan MA50, jumlah Stoch RSI %K di atas 80 dan di bawah 20, tiga naik terbesar dan tiga turun terbesar. Dihitung HANYA dari saham di database, bukan seluruh BEI; judul panel menyebut "dari N saham". Jangan menulis ini sebagai kondisi seluruh pasar.
6. Status data hari ini (BARU, jawaban atas usulan layar Status data harian): satu baris per sumber dengan status segar/sebagian/basi dan waktu pengambilan terakhir: harga Yahoo, teknikal harian, broker summary (jumlah saham dan jumlah "perlu cek"), berita, model ML, analisa swing (umur). Sumber: tabel log yang sudah ada (mis. `news_fetch_log`, `v_broker_coverage`) dan tanggal data terbaru; nama tabel lain perlu dicek.
7. Berita pasar: berita berlabel IHSG (berita pasar umum) dan umum; judul, sumber, waktu, label sentimen (belum dinilai bergaris putus); total berita 7 hari bursa dan "n dari N dinilai". Aturan berita bagian 4 tetap berlaku.
8. Analisa swing dan ML: tabel semua saham ber-B (kode, bias, zona entry, R:R, keyakinan, umur analisa); belum ada analisa = "-". Baris ML IHSG: "Belum ada model aktif" selama kandidat indeks belum lolos gate (catatan proyek: ml-ihsg-cand gagal gate pada 18 Nov; periksa status terbaru).

**Yang sengaja tidak ada.** Performa sektor dan net asing seluruh pasar: tidak ada di database, jadi tidak digambar. Fundamental tetap ditunda.

**Perbaikan putaran kedua (PUTUSAN Ikhsan 22 Nov: "setuju semua"; artboard 1b, tinggi 1840 px).**
1. Strip "Hari ini" di atas (48 px): tren IHSG (naik bila Tutup di atas MA20 dan MA20 di atas MA50, turun bila sebaliknya, selain itu campuran), Stoch RSI %K IHSG dengan label netral/jenuh beli (>80)/jenuh jual (<20), jumlah naik/turun/tetap dari saham di database, dan jumlah saham yang perlu perhatian. Di sisi kanan ada tombol simulasi keadaan data (khusus desain, bukan fitur app).
2. Baris D, Pemindai saham (426 px): tabel semua saham di database dengan kolom Kode, B, Tutup, Ubah, vs MA20, vs MA50, Stoch RSI %K, Volume× (volume hari terakhir dibagi rata-rata 20 hari), dan Perhatian. Judul kolom bisa diklik untuk mengurutkan (klik lagi membalik arah; default Ubah menurun, Kode menaik). Filter Semua/B/Perhatian dan kolom cari kode. Pemindai ini menggantikan pemindai lama (RSI 14) dan memakai Stoch RSI; ini menjawab butir TERBUKA RSI di pemindai.
3. Aturan "Perhatian" (USULAN, bisa diubah): Stoch RSI %K di atas 95 atau di bawah 5, atau perubahan harian 4 persen atau lebih (absolut). Satu alasan ditulis per saham. Ambang ini harus dikalibrasi dengan data nyata supaya tidak terlalu banyak saham ditandai.
4. Peta panas: filter Semua/B/Naik/Turun dan kolom cari kode (kolom cari berbagi isi dengan Pemindai), jumlah tampil "n dari N", ubin diurut menurut ubah harian menurun, klik ubin memilih saham dan menampilkan ringkasan di bawah panel (kode, tutup, ubah, posisi terhadap MA20 dan MA50) beserta tautan Buka di Detail saham. Panel bisa digulir bila ubin melebihi tinggi. Ini bukan treemap karena kapitalisasi pasar dan sektor tidak ada di database.
5. Kondisi pasar: lencana "BUKAN SELURUH BEI · N SAHAM" tetap tampil di header panel supaya angka tidak dibaca sebagai seluruh pasar (ada bias seleksi: hanya saham yang dimasukkan Ikhsan).
6. Zoom scroll mouse dan chip rentang (1B/3B/6B/1T) di chart IHSG berperilaku sama dengan Detail (bagian 4d): scroll naik menyempit, scroll turun melebar, penanda chip hilang bila bukan preset, teks "N hari bursa" di baris tombol. Batas 10 sampai 250 hari bursa.
7. Keadaan data (sesuai bagian 5): tiap panel punya varian segar, sebagian, basi (redup dengan lencana "BASI · tanggal"), kosong (pesan dan nilai "-"), dan dimatikan. Pada keadaan sebagian: 3 baris global dan sebagian ubin saham ditulis "-" dan tidak ikut dihitung; hitungan kondisi pasar memakai "dari N terisi". Status data hari ini ikut berubah menurut keadaan.
8. Keterbacaan: teks ubin dinaikkan ke 11 px; harga tutup tidak dimuat di ubin kecil tetapi di ringkasan baris bawah saat ubin dipilih. Semua tanda arah (▲▼) menyertai warna.

**TERBUKA untuk Utama baru.** (a) Daftar pasar global dan simbol Yahoo-nya (belum diverifikasi). (b) Kalibrasi ambang "Perhatian". (c) Apakah Status data hari ini dipakai di app (kemungkinan besar ya; sumber tabel log perlu dicek). (d) Apakah tinggi Pemindai dan jumlah baris perlu dibatasi di app (virtualisasi daftar bila jumlah saham ratusan). (e) Desain keadaan data pada halaman lain (Detail, Swing, Berita) masih memakai pola lama.

## 4g. Tampilan orbit 3D untuk layar utama (USULAN tampilan alternatif, artboard "1c · Layar utama orbit 3D", file `MainOrbit.dc.html`, 1440 x 900, 22 Nov)
Permintaan Ikhsan: halaman interaktif non-klasik, satu layar penuh. IHSG sebagai matahari di tengah, semua saham di database sebagai planet yang mengelilinginya dengan benang menyala ke IHSG, bisa diputar 3D, bisa diklik (saham dan IHSG), dengan legenda di sudut. Belum diputuskan apakah ini menggantikan atau melengkapi artboard 1b; data semuanya contoh.
- Pemetaan visual (harus dipertahankan saat implementasi): cahaya matahari mengikuti arah IHSG (hijau naik, merah turun); warna planet = arah perubahan harian; ukuran planet = volume hari terakhir dibagi rata-rata 20 hari; kecerahan benang dan cahaya planet = besar ubah harian; cincin kuning = saham B; orbit dalam = saham B, orbit tengah = saham perlu perhatian (aturan bagian 4f), orbit luar = lainnya. Benang hanya penghubung visual, BUKAN korelasi; legenda menyebut ini.
- Interaksi: seret untuk memutar (yaw dan pitch, pitch dibatasi sekitar ±75 derajat), scroll atau tombol +/− untuk zoom (0,6 sampai 1,6), klik planet atau matahari memilih dan mengisi kartu di kiri bawah (rincian saham, atau teknikal IHSG), putar otomatis pelan (dapat dimatikan; otomatis mati bila sistem meminta reduced motion), tombol atur ulang. Filter Semua/B/Perhatian meredupkan planet yang tidak cocok dan menonaktifkan kliknya. Setiap planet adalah tombol dengan label aksesibilitas (kode, arah, persen, penanda B, perhatian).
- Panel: Orbit pasar dan filter (kiri atas), Legenda (kanan atas), kartu pilihan (kiri bawah), Kondisi pasar dari N saham (kanan bawah), kontrol putar/zoom (tengah bawah).
- Catatan implementasi Flutter: ini bukan chart standar; perlu CustomPainter atau mesin 3D ringan dengan proyeksi perspektif (focal 1000, rotasi yaw lalu pitch), urutan gambar menurut kedalaman, dan area klik per planet. Uji performa untuk ratusan saham (di desain 100). Posisi planet di desain deterministik dari kode saham (sebaran bola Fibonacci per orbit); di app posisi harus stabil antar sesi agar saham mudah ditemukan.
- TERBUKA: menggantikan atau melengkapi 1b (mis. sakelar tampilan Orbit/Klasik); apakah posisi planet sebaiknya memberi arti (mis. jarak dari matahari = kekuatan tren) selain pengelompokan B/perhatian/lainnya; apakah putar otomatis default menyala.

## 4h. Orbit putaran 2, badge kategori big player, tag BARU dihapus (PUTUSAN Ikhsan, 22 Nov; belum dirender, hanya logika diuji)

**Orbit (MainOrbit.dc.html, 1c):**
- Gugus per SEKTOR (10 kelompok: Keuangan, Energi, Tambang & bahan baku, Konsumer primer, Konsumer siklikal, Kesehatan, Properti, Teknologi, Infrastruktur, Industri & logistik). Pengelompokan di kanvas hanya CONTOH dan BELUM diverifikasi ke klasifikasi resmi IDX.
- **Perubahan Supabase (disetujui Ikhsan, belum dibuat):** price_history/watchlist tidak punya kolom sektor. Perlu tabel master sektor (kode saham, sektor) yang diisi dari sumber yang diverifikasi; app hanya membaca (RLS read-only), penulisan lewat Edge Function atau migrasi manual.
- Jarak dari matahari = |harga vs MA20| (0 sampai 15%, dipotong di 15%); cincin putus-putus di ±5/10/15%.
- Benang putus-putus mengalir = volume >= 2x rata-rata 20 hari. Data contoh tidak punya lonjakan alami, jadi sekitar 9% saham-hari diberi lonjakan buatan.
- Neon: sempat dibuat lebih terang lalu DIKEMBALIKAN ke tingkat semula atas permintaan Ikhsan (terlalu cerah). Yang berlaku: glow benang sedang, tanpa lapisan halo ekstra, planet berwarna solid dengan glow sedang.
- Camera fly-to saat klik saham, sektor, matahari, atau mengetik kode persis. Tombol Pisahkan menarik gugus sektor keluar. Label: penting / semua / mati.
- Time scrub 0 sampai 10 hari lalu + Putar ulang; chg, jarak, volume, kondisi pasar, dan kartu IHSG ikut waktu.
- Panel Orbit pasar: filter, cari, tab Sektor dan Saham (daftar semua saham orbit, diurut |ubah|); tinggi panel mengikuti isi (daftar maks 300 px lalu gulir).

**Detail saham:** badge AKUMULASI/DISTRIBUSI, lihat 4l (menggantikan versi awal yang bergantung rentang terpilih).

**Tag BARU** dihapus di Detail, Layar utama revisi, dan Orbit.

## 5. Keadaan data yang wajib ditangani tiap panel
Segar, sebagian, basi, kosong, dimatikan; kosong ditulis "-" atau "—", bukan 0. Saham bukan watchlist broker: panel broker tampil dengan keterangan, bukan error.

## 6. Hal yang tidak boleh dibawa dari kanvas ke app
- Semua angka, harga, kode broker, hasil analisa, dan judul berita di kanvas adalah contoh.
- Aplikasi hanya memegang publishable key Supabase dengan RLS baca-saja. Penulisan data hanya lewat Edge Function.
- Daftar watchlist di kanvas: BBCA, CUAN, DOOH, MMIX. Catatan Fase 2 memuat CBRE sebagai saham kelima. TERBUKA: samakan.

## 7. Usulan yang belum dijawab Ikhsan
1. Layar Status data harian (saham mana yang sudah/belum diambil hari ini).
2. Penanda kualitas per baris tabel broker (net/kotor, perlu cek, janggal, sumber, waktu ambil).
3. Daftar broker + kelompok, baca-saja (app tidak bisa menulis; pengeditan lewat SQL/CSV).

## 8. Daftar TERBUKA
- Q5: definisi "net semua" dan "net asing" (memblokir panel Broker · net per hari).
- Konvensi persen Fibonacci dan aturan pemilihan gerakan dominan.
- Aturan streak ("perlu cek" dihitung, "janggal" memutus).
- RSI di pemindai dan bias swing: tetap RSI 14 atau ikut Stoch RSI.
- 15H/30H diartikan hari bursa (30H sekitar 6 pekan); konfirmasi bila yang dimaksud hari kalender.
- Watchlist 4 atau 5 saham.

## 4i. Preview orbit di Layar utama 1b (DIBATALKAN Ikhsan, 22 Nov)
Ide panel preview orbit 3D di atas 1b sempat dibuat lalu DIHAPUS atas permintaan Ikhsan ("kurang rekomendasi pakai preview seperti itu"). 1b kembali ke desain awal (tinggi 1840), 1c kembali di y=1960. Jangan usulkan preview orbit di Utama lagi tanpa ide baru. Sisa: halaman 1c membaca kode saham dari alamat (#KODE) lalu terbang ke saham itu (tidak merugikan, boleh dipakai app untuk deep link).

## 4j. Pemisahan tab Utama (orbit) dan IHSG (PUTUSAN Ikhsan, 22 Nov)
Navigasi atas jadi: **Orbit** (tata surya/orbit 3D, artboard 1c; sempat bernama Utama, lihat 4k) | **IHSG** (halaman IHSG dan pasar umum, artboard 1b) | Detail saham | Analisa swing | Berita | Fundamental (ditunda). Keduanya halaman terpisah, tidak digabung. Tab di 1c dan 1b saling menaut; Utama lama (Main.dc.html) tetap tidak diubah. Belum dirender.

## 4k. Tab Orbit dan tab IHSG: isi dan ketentuan implementasi (PUTUSAN Ikhsan 22 Nov; rinci, menggantikan catatan terpisah di 4f/4g/4h bila berbeda)

**Nama tab:** "Orbit" (bukan "Utama"/"Tata surya"; selaras dengan panel "Orbit pasar"). Urutan navigasi: Orbit | IHSG | Detail saham | Analisa swing | Berita | Fundamental (ditunda). Tab pertama yang dibuka saat app mulai: belum diputuskan (TERBUKA; usul: Orbit). Catatan: tab "Utama" di artboard lama (Main, Detail, Swing, Berita) belum diganti namanya; ganti saat implementasi agar konsisten.

**Tab Orbit (artboard 1c, MainOrbit.dc.html)**
- Isi: matahari = IHSG (tutup, ubah %); planet = saham di database yang punya data teknikal 5 tahun; panel kiri atas Orbit pasar (filter Semua/B/Perhatian, cari kode, tab Sektor dan Saham), legenda kanan atas, kartu pilihan kiri bawah, Kondisi pasar kanan bawah, bar waktu dan kontrol di tengah bawah.
- Aturan visual: warna planet hijau naik/merah turun (+ panah di daftar, warna bukan satu-satunya penanda); ukuran = volume terhadap rata-rata 20 hari; ketebalan dan terang benang = |ubah harian|; benang putus-putus mengalir = volume >= 2x rata-rata 20 hari; jarak dari matahari = |harga vs MA20| (radius = 125 + (|v|/15)^0.7 x 180, dipotong di 15%); cincin tipis warna = sektor; gugus = sektor (10 kelompok); ★ = saham B. Benang hanya penghubung visual, BUKAN korelasi.
- Interaksi: seret putar, scroll zoom (0,6x sampai 2,6x), klik saham/sektor/matahari terbang ke sana, cari kode persis terbang otomatis, Pisahkan (tarik gugus sektor), mode label (penting/semua/mati), time scrub 0 sampai 10 hari lalu + putar ulang, deep link #KODE terbang ke saham.
- Ketentuan data: perlu tabel sektor di Supabase (kode saham, sektor; sumber harus diverifikasi; app baca-saja); MA20, volume rata-rata 20 hari, Stoch RSI dihitung dari price_history; time scrub memakai 11 hari terakhir. Keadaan data: tanpa data = planet tidak digambar dan panel menulis "-" (jangan 0); data basi ditandai di bar atas.
- Implementasi Flutter: satu widget OrbitView (mode compact/full) dengan CustomPainter + AnimationController; proyeksi perspektif buatan sendiri (focal 1000, yaw lalu pitch), hit-test dengan planet terdekat dari kursor. Risiko performa: glow blur 100 benang per frame, ukur di profile mode. Aksesibilitas: daftar saham di panel adalah alternatif non-visual; hormati reduce-motion (matikan putar otomatis dan aliran benang).
- Belum dirender oleh Claude; tampilan 3D dan animasi perlu dicek Ikhsan.

**Tab IHSG (artboard 1b, MainRevisi.dc.html)**
- Isi: strip Hari ini, chart IHSG (zoom scroll, MA20/MA50, Stoch RSI), pemindai saham (Stoch RSI, sortable), peta panas 100 saham (filter/cari/pilih), panel berita pasar, Status data hari ini (simulasi 5 keadaan). Detail per bagian: 4f.
- Ketentuan: semua angka di kanvas CONTOH; pemindai dan peta panas membaca database yang sama dengan Orbit (satu sumber data); tidak ada fitur dobel dengan Detail saham.
- Tidak ada preview orbit di tab ini (dibatalkan, 4i).

## 4l. Kategori big player DAN ritel: akumulasi/distribusi per rentang (PUTUSAN Ikhsan 22 Nov; menggantikan versi awal)
**Aturan kategori per rentang:** untuk 7D, 1M, 3M, net beli kelompok = AKUMULASI, net jual = DISTRIBUSI, berapa pun kecilnya (tanpa ambang). Dihitung terpisah untuk **BIG** (broker kelompok BIG) dan **RITEL** (broker kelompok RITEL), supaya terlihat sama atau berbeda arah. Ritel TIDAK diturunkan dari BIG; hanya 35 dari 89 broker yang sudah diklasifikasi (4 di antaranya ritel), jadi ritel bisa searah atau berlawanan dengan BIG. Tanpa data terisi pada rentang itu: `—`.
**Warna (PUTUSAN 22 Nov):** warna mengikuti kategori, bukan baik/buruk: AKUMULASI selalu hijau, DISTRIBUSI selalu merah, baik untuk BIG maupun RITEL. Arti bagus/waspada (BIG akum bagus, ritel akum jelek) TIDAK ditulis di UI (keputusan Ikhsan 22 Nov: kata itu hanya penjelasan untuk Claude/pengembang). UI cukup menampilkan kategori dan rentang; warna tetap tidak satu-satunya penanda (ada panah ▲/▼ dan teks).
**Cara menulis:** rentang yang cocok digabung, rentang yang tidak cocok tidak ditulis. Contoh `▲ AKUM 7D·1M·3M`, `▲ AKUM 7D·1M` (3M tidak ditulis bila tidak akumulasi), atau terpisah `▲ AKUM 7D | ▼ DIST 1M·3M` bila berbeda.
**Aturan PERHATIAN:** bila 7D dan 1M sama (akumulasi atau distribusi) untuk BIG, atau untuk RITEL, saham masuk Perhatian. 3M opsional: bila ikut sama, ditulis dan dianggap lebih kuat. Artinya dibalik: BIG akumulasi = bagus, BIG distribusi = waspada; RITEL akumulasi = waspada (jelek), RITEL distribusi = bagus. Bila 7D dan 1M berbeda, tidak masuk Perhatian dan ditampilkan netral.
**Detail saham:** panel Big player vs ritel punya baris kategori tepat di bawah header: baris BIG dan baris RITEL, masing-masing tag per kelompok rentang, dan keterangan "→ perhatian" bila memenuhi aturan. (Badge sudut kanan header yang diminta awalnya dipindah ke baris ini karena lebar header tidak cukup untuk dua kelompok; TERBUKA bila Ikhsan tetap ingin di sudut.) Tag BARU dihapus semua. Tooltip: kelompok, rentang, konsisten 7D dan 1M.
**Cakupan klasifikasi:** batang dan keterangan "35 dari 89 broker diklasifikasi" DIHAPUS dari panel Detail atas permintaan Ikhsan (22 Nov). Catatan Claude: keterbatasan ini (kategori hanya mencerminkan broker yang sudah diklasifikasi) tetap berlaku dan sebaiknya dicatat di dokumentasi/tooltip app, bukan di panel.
**Tab Orbit:** label planet saham B berkategori diberi ▲/▼ (BIG konsisten 7D dan 1M); filter "▲ Akum." dan "▼ Dist."; kartu saham B menampilkan baris Big player dan Ritel dengan rentang. Hanya saham watchlist broker yang punya kategori.
**Tab pertama saat app dibuka:** Orbit.
**Data kanvas (CONTOH, 7D/1M/3M):** BBCA BIG AAA ritel DDD; CUAN BIG ADD ritel AAD; DOOH BIG DDD ritel AAA; saham lain tanpa data.

## 4m. Kategori di Pemindai saham, tab IHSG (PUTUSAN Ikhsan 22 Nov; menggantikan versi awal)
- Kolom **Big player** dan **Ritel** (tanpa "1M"): menulis semua rentang yang cocok sesuai aturan 4l, diberi warna menurut kategori (akumulasi hijau, distribusi merah). Keduanya bisa diurutkan.
- Kolom **Perhatian** memuat alasan kategori dalam bentuk SINGKAT tanpa kata bagus/waspada: `BIG ▲`, `RITEL ▼`, dst. (rentang tidak diulang karena sudah ada di kolom Big player dan Ritel; kalimat lengkap ada di tooltip) di samping alasan Stoch RSI dan ubah harian; filter Perhatian menyertakannya. Filter tambahan: Big akum., Big dist., Ritel akum., Ritel dist.
- Cakupan: hanya saham watchlist broker; lainnya `—`, bukan 0. Sumber data app: fungsi broker_range_* per kelompok, sama dengan Detail agar angka konsisten.

## 4n. Ringkasan terbaru sesi 22 Nov (konsolidasi; bila bertabrakan dengan 4f sampai 4m, bagian INI yang berlaku)
**Struktur halaman:** Orbit (1c, tab pertama) | IHSG (1b) | Detail saham | Analisa swing | Berita | Fundamental (ditunda). Layar Utama lama (Main.dc.html) DIHAPUS dari kanvas atas permintaan Ikhsan (22 Nov: "tidak dipakai"); fitur watchlist-nya sudah ada di Detail saham dan fitur pasar umum di tab Orbit/IHSG. Tab navigasi di Detail, Analisa swing, dan Berita sudah diganti menjadi Orbit | IHSG. Halaman Sistem desain belum dicek untuk sebutan "Utama".
**Orbit:** gugus 10 sektor (contoh, perlu tabel sektor di Supabase dengan sumber terverifikasi); jarak = |harga vs MA20| dengan radius 125 + (|v|/15)^0.7 x 180; benang mengalir untuk volume >= 2x rata-rata 20 hari; neon dikembalikan ke semula; fly-to; time scrub 10 hari; panel Orbit pasar dengan daftar Sektor/Saham; ▲/▼ big player di label saham B; deep link #KODE. Preview orbit di IHSG dibatalkan.
**Kategori big player dan ritel:** per rentang 7D/1M/3M, akumulasi hijau, distribusi merah, tanpa kata bagus/waspada di UI; Perhatian bila 7D=1M (3M opsional); ritel dihitung dari broker berkelompok RITEL (bukan turunan BIG). Tampil di Detail (baris BIG dan RITEL di bawah header), Pemindai (kolom Big player, Ritel, alasan singkat `BIG ▲`), dan Orbit (label, filter, kartu). Keterangan cakupan klasifikasi dihapus dari Detail. Tag BARU dihapus di semua halaman.
**Sinyal arah otomatis (4o):** kolom/baris Sinyal (NAIK/NETRAL/TURUN) dari skor MA20, MA50, Stoch RSI, MACD, volume, plus broker opsional; dihitung di server (tabel sinyal_harian), belum di-backtest, bukan prediksi. Tampil di Pemindai, Ringkasan teknikal Detail, dan kartu Orbit. Perhatian tetap netral arah. Tab Orbit juga punya filter "↗ Sinyal naik" dan "↘ Sinyal turun" (4p).
**Arti untuk analisa (catatan pengembang, TIDAK ditulis di UI):** BIG akumulasi = sinyal baik, BIG distribusi = waspada; RITEL akumulasi = sinyal buruk, RITEL distribusi = baik.
**Status verifikasi:** tidak ada layar yang dirender penuh oleh Claude kecuali satu uji bentuk planet yang sudah dibatalkan; logika diuji lewat skrip. Seluruh angka CONTOH.
**Jawaban Ikhsan atas TERBUKA (22 Nov):** (1) pemilih rentang di pemindai: TIDAK perlu (tetap tampil semua rentang); (2) badge kategori Detail: ikuti rekomendasi Claude, yaitu tetap di baris bawah header, bukan sudut kanan; (3) klasifikasi sektor: MENYUSUL, prioritas dulu membuat tabel sektor di Supabase; (4) ritel baru 4 broker: diterima sementara; (5) nama tab artboard lain: SELESAI (Orbit | IHSG); (6) glow orbit: dipertahankan.
**TERBUKA baru:** kategori otomatis "Sinyal" (condong naik/turun) dari chart dan broker, lihat usulan di bawah (belum diputuskan). Perhatian saat ini netral arah (tidak menyatakan baik atau buruk).

## 4o. Sinyal arah otomatis (PUTUSAN Ikhsan 22 Nov; aturan awal USULAN Claude, BELUM di-backtest)
**Tujuan:** membantu mengidentifikasi kondisi chart dan broker secara otomatis tanpa prediksi. Sinyal = deskripsi kondisi saat ini ("condong naik / netral / condong turun"), bukan ramalan dan bukan saran investasi. Perhatian tetap netral arah ("perlu dilihat"); Sinyal adalah kolom terpisah.
**Skor (setiap komponen -1, 0, +1):** (1) harga vs MA20; (2) MA20 vs MA50; (3) Stoch RSI %K vs %D (K di atas D = +1); (4) MACD vs garis sinyal; (5) MACD vs nol; (6) volume >= rata-rata 20 hari searah ubah harian (+1 bila naik, -1 bila turun, 0 bila volume di bawah rata-rata). Broker opsional, hanya bila ada data: BIG akumulasi +1 / distribusi -1 (konsisten 7D dan 1M); RITEL akumulasi -1 / distribusi +1. Maksimum 6 (tanpa broker) atau 8 (dengan broker). **Label:** skor/maks >= +0,5 = NAIK; <= -0,5 = TURUN; selain itu NETRAL. Ambang 0,5 dan bobot sama rata hanyalah titik awal untuk dikalibrasi lewat backtest.
**Tampilan:** teks `↗ NAIK +4/6`, `→ NETRAL +1/6`, `↘ TURUN −4/7` (skor/maks); tooltip mencantumkan tiap komponen dan keterangan "Tanpa broker" atau "Termasuk broker" serta "belum di-backtest, bukan prediksi". Tempat: kolom Sinyal di Pemindai (bisa diurutkan); baris pertama "Sinyal (belum di-backtest)" di Ringkasan teknikal Detail saham; baris pertama di kartu saham tab Orbit (broker dipakai hanya untuk hari terakhir). Warna: naik hijau, turun merah, netral abu.
**Di mana dibuat (rekomendasi Claude):** dihitung di server, bukan di app. Satu fungsi SQL atau Edge Function membaca price_history (plus tabel broker bila ada) dan menulis tabel `sinyal_harian` (kode, tanggal, skor per komponen, maks, label, ada_broker). App hanya membaca (RLS read-only), sehingga angka sama di Orbit, IHSG, dan Detail. Alasan lain: fungsi yang sama bisa dijalankan pada tanggal historis untuk backtest. Di kanvas, angka CONTOH dan seri harga tiap artboard memang berbeda (Detail memakai 170 hari, IHSG dan Orbit 260 hari), jadi sinyal saham yang sama bisa tidak identik antar halaman; itu artefak data contoh, bukan perilaku app.
**Pengujian tanpa prediksi (rencana):** (a) uji konsistensi: sinyal dihitung ulang pada tanggal lampau memakai data sampai tanggal itu saja (tanpa data masa depan); (b) laporan historis deskriptif: bagaimana saham berlabel NAIK/TURUN bergerak 5/10/20 hari setelahnya, dibandingkan dengan semua saham (baseline), dengan peringatan bias (survivorship, data Yahoo, biaya transaksi diabaikan); (c) tidak ada klaim akurasi sebelum itu. Hasil historis bukan jaminan.
**Cakupan broker:** hanya saham watchlist broker; ritel baru 4 broker terklasifikasi sehingga komponen ritel lemah.
**TERBUKA:** bobot dan ambang, apakah Stoch RSI zona jenuh (>80, <20) perlu komponen sendiri, apakah ada filter Sinyal di Pemindai dan Orbit, dan apakah Sinyal ikut jadi alasan Perhatian (saat ini tidak).

## 4p. Sinyal di tab Orbit (PUTUSAN Ikhsan 22 Nov)
Orbit menampilkan Sinyal lewat filter chip "↗ Sinyal naik N" dan "↘ Sinyal turun N" di panel Orbit pasar: memilih chip menyorot planet bersinyal itu saja (yang lain meredup, labelnya tampil), daftar Saham ikut tersaring, dan penanda ↗/↘ muncul di daftar saham. Kartu saham sudah memuat baris Sinyal (4o). Jumlah chip mengikuti hari yang dipilih di time scrub; broker hanya dihitung untuk hari terakhir. Contoh di kanvas: 31 naik, 27 turun dari 100 saham. Aturan skor dan label sama dengan 4o (belum di-backtest, bukan prediksi).
