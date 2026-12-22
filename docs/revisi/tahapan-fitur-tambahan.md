# Tahapan pengembangan fitur tambahan zyStock (selain tab Orbit)

Dibuat 22 Nov 2026 untuk thread eksekusi di repo `zyStock-terminal-dashboard`. Tahapan tab Orbit (T0 sampai T12) ada di `docs/revisi/implementasi-tab-orbit.md` dan TIDAK diulang di sini; dokumen ini hanya menyebut titik temunya.

Label: **FAKTA** = dicek dari dokumen repo atau project (sumber disebut). **PUTUSAN** = sudah disetujui Ikhsan. **USULAN** = usulan Claude, belum diputuskan. **TERBUKA** = butuh jawaban Ikhsan. **PERLU DICEK** = nama tabel, kolom, fungsi, simbol, atau paket belum tercatat di kontrak; aturan i di CLAUDE.md berlaku (jangan dipakai di kode sebelum dicek).

---

## 0. Ringkasan

Fitur tambahan dari revisi 21 sampai 22 Nov mencakup halaman Detail saham, tab IHSG, navigasi, kategori broker, sinyal arah, dan status data. Sebagian besar bisa dikerjakan di app. Tiga hal memblokir sebagian fitur:

1. Tabel broker kosong sejak 18 Nov (F1). Kategori big player dan ritel, net broker, dan komponen broker pada sinyal belum punya data.
2. Skema baru (sektor, angka harian, sinyal, penanda B) tidak dikerjakan dari repo ini (CLAUDE.md aturan k). Semuanya lewat `docs/permintaan-skema.md` ke thread ML.
3. Harga harian hanya diperbarui untuk 44 saham universe, watchlist aktif, dan 11 simbol makro (F3). Saham lain tampil basi.

---

## 1. Fakta yang memengaruhi urutan

| # | Fakta | Sumber | Dampak |
|---|---|---|---|
| F1 | Tabel broker (`broker_daily`, `broker_range_snapshot`, dan lainnya) kosong sejak 18 Nov 2026. Mode live menulis "-". | `docs/kontrak-data.md` bagian 8; `docs/permintaan-skema.md` B4; README | Kategori big dan ritel, Broker net, dan komponen broker pada Sinyal belum terisi. |
| F2 | Kolom `watchlist.broker_collect` (penanda B) belum dibuat. Arahnya disetujui 20 Nov; tombol B nonaktif. | `docs/permintaan-skema.md` B5; `docs/fase1/checklist-akhir.md` Q3 | Filter B di Orbit, Pemindai, dan Peta panas belum berfungsi. Batas 7 belum bisa dipakai. |
| F3 | Harga harian diperbarui untuk 44 saham universe, watchlist aktif, dan 11 simbol makro. 59 saham lama tidak diperbarui. | `docs/kontrak-data.md` bagian 1 | Saham di luar 44 akan tampil basi di Pemindai dan Peta panas. Perlu keputusan universe (K5). |
| F4 | Simbol makro yang sudah ada: `^JKSE`, `^GSPC`, `BZ=F`, `IDR=X`, `DX-Y.NYB`, `^TNX`, `GC=F`, `^HSI`, `^VIX`, `EIDO`, `EEM`. Nasdaq Composite, Nikkei 225, Straits Times, dan WTI belum ada. | `docs/kontrak-data.md` bagian 1; revisi 4f poin 3 | Daftar pasar global belum lengkap. `BZ=F` pada Yahoo umumnya kontrak Brent, bukan WTI (VERIFIKASI). |
| F5 | Stoch RSI sudah dihitung di app (`lib/core/indikator`) dan dicek ke TradingView (21 Nov). MACD dicek ke Stockbit untuk BBCA. | `CLAUDE.md` status; checklist Fase 1 | Ada dua tempat hitung kalau server juga menghitung (lihat K3). |
| F6 | `market_signal` 0 baris. Model IHSG belum lolos gate. | `docs/kontrak-data.md` bagian 6 | Tab IHSG: ML IHSG tampil "Belum ada model aktif". |
| F7 | Tempat simpan hasil analisa swing belum diputuskan. | `docs/permintaan-skema.md` B1, B2 | Tombol salin tetap aman. Simpan hasil belum bisa. |
| F8 | Ukuran jendela minimum app 1100 x 700. Desain acuan 1440 x 900. | `docs/versi.md` (P1) | Panel tiga kolom di Detail bisa sempit (K9). |
| F9 | Stack: Flutter 3.47.5, Riverpod 3.5.0, go_router 18.1.4, supabase_flutter 2.18.3. | `docs/versi.md` | Acuan. Paket baru harus diverifikasi dan diaudit dulu. |
| F10 | Struktur: `lib/core` (Dart murni), `lib/data`, `lib/features` (berita, detail, shell, swing, utama, watchlist), `lib/ui`. `tool/` berisi acuan indikator Python. | README | Tempat kode baru. |

---

## 2. Prasyarat di luar app (thread ML)

App tidak menulis skema. Setiap butir di bawah dicatat ke `docs/permintaan-skema.md` (USULAN: ditambahkan sebagai bagian baru "C2 Permintaan Fitur Tambahan") lalu dibawa ke thread ML.

| ID | Kebutuhan | Dipakai di tahap | Status |
|---|---|---|---|
| S1 | Tabel sektor: `sektor_master` (`id, nama, urut, warna`) dan `emiten_sektor` (`kode, sektor_id, sumber, diverifikasi_pada`) | Orbit T0 | USULAN. Nama dan kolom belum disetujui; PERLU DICEK ke skema yang ada. |
| S2 | Kolom `watchlist.broker_collect boolean not null default false` | N4, N9 | FAKTA: arah disetujui 20 Nov. Belum dibuat. |
| S3 | Kebijakan isi ulang data broker (kapan, dari ingest mana) | N5, N6, N9; Orbit T1 (kategori) | TERBUKA (K1). |
| S4 | Definisi "net semua" dan "net asing" (Q5) | N6 | TERBUKA (K2). |
| S5 | Angka harian (MA20, MA50, Stoch RSI, MACD, volume rata-rata 20 hari, pivot) dan tabel sinyal (`sinyal_harian`) | Orbit T1; N8 sampai N10 bila di server | USULAN, bergantung K3. Nama view belum disetujui: `v_orbit_harian`, `sinyal_harian` (PERLU DICEK). |
| S6 | Pemicu backfill riwayat 5 tahun (Q4) dan kriteria universe | N4, N9 | TERBUKA (K5). |
| S7 | Simbol makro tambahan (Nasdaq, Nikkei, Straits Times, WTI) dan verifikasi `BZ=F` | N10 | TERBUKA; simbol VERIFIKASI. |
| S8 | Log pengambilan berita dan sumber status data. Revisi menyebut `news_fetch_log`, `v_broker_coverage`, dan `v_broker_streak`, tetapi nama itu belum ada di kontrak. | N5, N7, N10 | PERLU DICEK. |
| S9 | Bentuk `market_news` untuk kode saham, label sentimen, dan waktu penilaian (Q8, B3). Permintaan daftar nilai `sentiment_label` sudah dikirim ke thread ML (Ikhsan, 22 Nov): pemetaan label dilakukan sekali saat label mulai terisi. Kolom `news_item.sentiment_label` sudah ada; daftar nilainya belum tercatat. | N7 | TERBUKA (ML). Menunggu daftar nilai. |
| S10 | RLS baca-saja (Q2) | Semua tahap | Keputusan Ikhsan; dijalankan manual. Tidak memblokir pengembangan. |

---

## 3. Keputusan TERBUKA untuk Ikhsan

Jawaban diperlukan sebelum tahap yang disebut di kolom "Blok".

| # | Pertanyaan | Blok | Usulan Claude |
|---|---|---|---|
| K1 | Data broker diisi ulang? Kapan dan dari mana? | N5 (kategori), N6, N9 (kolom kategori) | Tentukan tanggal. Sementara itu tampilkan "-". |
| K2 | Definisi "net semua" dan "net asing" (fungsi Python Ikhsan). Harus dikunci sebelum grafik dibuat. | N6 | Tulis rumusnya ke `docs/permintaan-skema.md` lalu uji dengan data contoh. |
| K3 | Angka harian dan sinyal dihitung di server (view atau tabel) atau di app (`lib/core/indikator`)? | N5, N8 sampai N10 | USULAN: server untuk angka yang tampil di daftar (Pemindai, Peta panas, Orbit, Sinyal) supaya satu sumber dan bisa dihitung ulang untuk backtest. App tetap menghitung seri chart, dengan uji yang membandingkan kedua hasil untuk saham dan tanggal yang sama. |
| K4 | Sektor: 10 kelompok dari kanvas atau 11 sektor resmi IDX-IC? Saham tanpa sektor masuk "Lainnya" atau disembunyikan? | Orbit T0 | Ikuti sumber IDX yang diverifikasi. Jangan memakai klasifikasi contoh dari kanvas. |
| K5 | Universe watchlist: kriteria 5 tahun dan batas B 7 tetap berlaku? Tombol hapus hanya untuk saham backfill. | N4, N9 | Batas B 7 tetap sampai ada keputusan lain. Kriteria dikunci di `docs/permintaan-skema.md`. |
| K6 | Layar Utama lama (`lib/features/utama`) dihapus kapan? | N11 | Simpan sampai N9 dan N10 selesai, lalu hapus. |
| K7 | Bollinger di Detail: tetap atau dibuang? Fase 1 punya Bollinger di Detail, tetapi revisi tidak menyebutnya. | N3 | Tetap sampai ada keputusan. |
| K8 | Tab IHSG tidak punya watchlist (pemindai menggantikannya). IHSG disematkan di watchlist Detail atau tidak? | N4 | Tidak. Sesuai 4c, IHSG tidak ada di Detail. |
| K9 | Lebar 1100 (minimum sekarang) atau desain 1440: naikkan minimum atau buat panel bisa dilipat di bawah 1280? | N3, N5 | Naikkan minimum ke 1280 untuk tahap ini. Responsif ditunda. |
| K10 | Metode S/R dan Fibo (revisi 2): pivot jendela 3 hari, 150 hari, gabung di bawah 1%. Fibo: gerakan minimal 4%, konvensi persen 0% di ujung gerakan. Setujui atau ubah? | N2, N3 | Setujui sebagai awal, ditandai USULAN di kode. |
| K11 | Ambang Perhatian: Stoch RSI %K di atas 95 atau di bawah 5, atau |ubah harian| 4% atau lebih. | N1, N9 | Pakai sebagai awal. Kalibrasi dengan data nyata. |
| K12 | Kalender hari libur BEI. Status "basi" bergantung ini. | N8, N10 | PERLU DICEK. Belum ada di kontrak. |
| K13 | Tab Fundamental (ditunda) tampil di navigasi atau disembunyikan? | N11 | Sembunyikan sampai fundamental dikerjakan. |
| K14 | Analisa swing: tempat simpan hasil (B1, B2). | Tidak memblokir tahap N; hanya fitur simpan. | Ditunda ke thread ML. |

---

## 4. Tahapan (N-track)

Urutan dan aturan:
- Satu tahap = satu PR kecil atau satu commit kecil (CLAUDE.md aturan l). Tidak ada push tanpa permintaan.
- Setiap tahap punya prasyarat, isi, kriteria selesai, dan uji.
- Tahap N yang memakai data kosong dikerjakan dengan data contoh atau repositori palsu, lalu diuji dengan data nyata setelah prasyarat terpenuhi.

Hubungan dengan Orbit (USULAN): Orbit dikerjakan lebih dulu sesuai permintaan Ikhsan. Logika bersama (kategori broker, aturan Perhatian, status) dikerjakan sebagai bagian Orbit T2 di `lib/core`, bukan di `features/orbit`. Dengan begitu Orbit dan N tidak menduplikasi aturan. Tahap N2 dan N3 boleh berjalan paralel dengan Orbit T4 sampai T6 karena tidak menyentuh widget Orbit.

### N1. Aturan bersama di `lib/core` (tanpa UI)

- **Isi:**
  - Kategori broker per rentang (7D, 1M, 3M), BIG dan RITEL terpisah. A (akumulasi) jika net beli, D (distribusi) jika net jual, spasi jika belum ada hari terisi. Rentang yang sama digabung, misalnya `▲ AKUM 7D·1M·3M`.
  - Aturan Perhatian: BIG atau RITEL dengan 7D dan 1M sama masuk Perhatian. 3M opsional. Ambang Stoch RSI dan ubah harian mengikuti K11.
  - Status enum (`segar`, `sebagian`, `basi`, `kosong`, `dimatikan`) sudah ada di `lib/core/status`. Tambahkan uji untuk Detail, Pemindai, dan Peta panas.
  - Penghitungan "n dari N hari terisi" untuk rentang yang belum penuh.
- **Tidak termasuk:** Sinyal (menunggu K3).
- **Prasyarat:** tidak ada. Pakai contoh data.
- **Kriteria selesai:**
  - Uji dengan kasus dari revisi 4l: 7D A dan 1M A untuk BIG memberi akumulasi konsisten dan masuk Perhatian. 7D A dan 1M D tidak masuk Perhatian dan netral.
  - Tidak ada kata "bagus" atau "waspada" di string UI (uji di `test/kebijakan`).
  - Nilai kosong menghasilkan "-" atau `—`, tidak pernah 0.

### N2. Indikator pelengkap (`lib/core/indikator`)

- **S/R pivot:** jendela ±3 hari pada 150 hari terakhir. Pivot dalam jarak 1% digabung dan dihitung sentuhannya. Tampilkan sampai 3 support di bawah harga dan 3 resistance di atas harga (revisi 2). Dipakai di Detail dan di Teknikal IHSG (N8).
- **Fibo:** zigzag pivot jendela ±3, gerakan minimal 4%, ambil gerakan terbesar dari 3 gerakan terakhir pada rentang. Jatuh ke high dan low rentang bila tidak ada. Level 0, 23,6, 38,2, 50, 61,8, 78,6, 100% (konvensi sesuai K10).
- **Stoch RSI 14·14·3·3:** sudah ada (P17). Tidak diubah; hanya dipastikan dipakai di Detail.
- **ATR 14:** PERLU DICEK apakah sudah ada di `lib/core/indikator`. Dipakai di Teknikal IHSG.
- **Acuan:** skrip Python di `tool/`. Cek apakah sudah memuat pivot dan Fibo. Bila belum, buat acuan dengan OHLC tetap dan tulis hasilnya di tes.
- **Prasyarat:** N1 (tidak wajib, tetapi tidak saling tergantung).
- **Kriteria selesai:**
  - Uji dengan "vektor emas": OHLC tetap dan hasil yang sudah dihitung tangan.
  - Pivot dihitung dari riwayat penuh. Level tidak berubah ketika tampilan dipotong (uji ini mencegah bug zoom).
  - Fibo mengikuti konvensi K10, dengan komentar USULAN di kode.

### N3. Chart Detail: rentang, zoom, dan overlay

- **Isi (sesuai revisi 4d dan 4e):**
  - Chip rentang 30H, 60H, 90H, 120H. Default 90H. Chip = jumlah candle pada lebar penuh.
  - Zoom scroll ala TradingView: naik menyempitkan (×0,85), turun melebar (×1,18). Batas 15 sampai 140 hari bursa pada lebar penuh.
  - Rentang custom: penanda chip hilang. Klik chip mana pun kembali ke preset.
  - Jumlah candle terlihat = round(rentang_penuh × lebar_plot ÷ lebar_plot_penuh). Teks "N hari bursa terlihat" di legenda.
  - Indikator dihitung dari seluruh riwayat, lalu dipotong ke jendela terlihat.
  - Overlay S/R: garis putus-putus, label "S1 · 2 sentuhan", kotak harga teal (support) dan oranye (resistance). Default nyala.
  - Overlay Fibo: default mati.
  - Stoch RSI menggantikan RSI. Bollinger mengikuti K7.
- **Prasyarat:** N2.
- **Kriteria selesai:**
  - Uji fungsi murni untuk rumus jumlah candle dan batas zoom.
  - Widget test: zoom berhenti di batas, chip hilang pada rentang custom, klik chip kembali ke preset.
  - Ukuran candle (px per hari) tetap saat watchlist dibuka. Lebar plot yang menyempit mengurangi jumlah hari yang terlihat.

### N4. Watchlist Detail dan universe

- **Isi (sesuai revisi 4c dan 4d):**
  - Watchlist memuat semua saham yang lolos kriteria K5, bukan hanya yang ber-B. Urutan: B dulu, lalu abjad.
  - Chip "Semua n" dan "B n". Batas B 7 mengikuti K5.
  - Tombol hapus (×) hanya untuk saham yang masih backfill. Saham yang sudah punya data tidak bisa dihapus.
  - Tambah saham hanya jika datanya sudah ada. Di Detail, kode tanpa data 5 tahun tidak bisa ditambahkan.
  - Tombol B aktif hanya setelah S2 ada. Sebelum itu nonaktif dengan tooltip (seperti Fase 1).
  - Satu tombol "< Watchlist" dan "> Watchlist" di kiri judul saham. Tidak ada tombol kedua di dalam panel.
- **Prasyarat:** S2, S6, K5, K8.
- **Kriteria selesai:**
  - Uji urutan dan batas B 7.
  - Uji tambah ditolak untuk kode tanpa data (repositori palsu).
  - Uji tombol B nonaktif saat kolom belum ada.

### N5. Panel Detail: layout, teknikal, broker summary

- **Isi (sesuai revisi 1 dan 3):**
  - Baris 1: chart di kiri. Kolom kanan 396 px berisi Teknikal dan Broker summary.
  - Teknikal: tinggi mengikuti isi. Baris "Stoch RSI %K / %D" dan "Support/Resist terdekat (pivot)" menggantikan support 20 hari. Baris "Sinyal" menunggu K3.
  - Broker summary: mengambil sisa tinggi kolom dan bisa digulir. Pemilih rentang Latest, 7D, 1M, 3M memakai satu state dengan Big player. Hari bolong tidak diisi 0 dan ditulis "1M · 11 dari 21 hari bursa terisi".
  - Baris info data hilang: strip 20 hari dan teks singkat (sumber S8, PERLU DICEK). Aturan streak: "perlu cek" tetap dihitung, "janggal" memutus.
  - Baris 2: Analisa swing Claude (pakai `features/swing`; hanya salin kalimat, tidak memanggil Claude). Big player vs ritel: baris BIG dan RITEL di bawah header dengan tag per rentang (isi kosong sampai S3). Broker net per hari: placeholder "Menunggu definisi net (Q5)" sampai N6.
  - Baris 3: ML (pakai yang sudah ada) dan Berita (N7).
- **Prasyarat:** N1, N2, N3.
- **Kriteria selesai:**
  - Widget test untuk keadaan segar, kosong, dan basi di Broker summary.
  - Nilai kosong ditulis "-".
  - Tinggi panel tidak tetap (tidak ada ruang kosong besar).

### N6. Broker lanjutan (BLOKIR: S3, S4)

- **Isi (sesuai revisi "Big player vs ritel" dan "Broker · net per hari"):**
  - Bar chart tiga batang: Big player, Ritel, Belum diklasifikasi (garis putus). Nilai dari 5 broker net beli terbesar dan 5 net jual terbesar, dijumlah per kelompok. Total beli dan jual top 5 ditulis di atas bar.
  - Tiga baris info di bawah bar (BIG, RITEL, BELUM): net kelompok dan broker yang masuk top 5, atau "tidak ada broker kelompok ini di top 5".
  - Peringatan bila hari terakhir hanya sebagian: urutan bisa berubah.
  - Broker · net per hari: rentang 15H dan 30H (hari bursa). Dua grafik: net semua broker di atas, net asing di bawah. Penanda ○ hari bolong, ✕ janggal dan tidak dihitung, batang kosong bergaris untuk perlu cek. Label tanggal tiap tiga batang.
  - Penanda broker asing berasal dari filter Foreign, bukan `broker_group` (revisi 4l dan permintaan B4).
- **Prasyarat:** S3, S4 (K1, K2).
- **Kriteria selesai:**
  - Fungsi hitung murni dengan data contoh.
  - Live menampilkan "-" bila tabel kosong.
  - Tidak ada teks "top-10" lama.

### N7. Berita di Detail dan halaman Berita

- **Isi (sesuai revisi 4):**
  - Container Berita: daftar setinggi 5 baris dengan gulir. Sampai 12 berita 7 hari bursa. Tautan "Lihat semua".
  - Di bawah daftar: jumlah berita per hari bursa untuk 7 hari. "0" berarti pengambilan berjalan tanpa hasil. "–" berarti hari tidak diambil (sumber S8, PERLU DICEK).
  - Bar sentimen dengan segmen "belum dinilai" bergaris putus. Keterangan "n dari N dinilai".
  - Peringatan salah cocok CUAN: kata gaul "cuan" tidak cocok. Pencocokan hanya untuk CUAN huruf besar utuh atau nama perusahaan di judul.
  - Halaman Berita: grafik "Berita per hari" dengan angka per bar. Nol tampil "0" abu-abu; hari tidak diambil tampil "–". Header berisi total rentang.
- **Prasyarat:** tidak memblokir tampilan. Data live menunggu S8 dan S9. Pengambilan berita masih dimatikan (market-ml v7).
- **Pemetaan label sentimen:** daftar nilai `sentiment_label` diminta ke thread ML (Ikhsan, 22 Nov). Pemetaan dibuat sekali saat label mulai terisi, lalu dipakai di N7 dan N10. Sampai itu, label ditampilkan "belum dinilai".
- **Kriteria selesai:**
  - Widget test untuk status kosong, belum dinilai, dan hari tidak diambil.
  - Uji pencocokan CUAN.

### N8. Tab IHSG: hero dan teknikal

- **Isi (sesuai revisi 4f poin 1 sampai 2 dan 4f putaran kedua):**
  - Hero: candlestick IHSG dari `price_history` dengan ticker `^JKSE` (FAKTA: sudah di-ingest). Chip 1B, 3B, 6B, 1T = 21, 63, 126, 250 hari bursa. Zoom scroll 10 sampai 250 hari bursa, perilaku sama dengan Detail. Toggle MA20, MA50, Stoch RSI, dan volume.
  - Strip "Hari ini": tren (NAIK jika tutup di atas MA20 dan MA20 di atas MA50; TURUN jika sebaliknya; selain itu CAMPURAN), Stoch RSI %K dengan label netral, jenuh beli (>80), atau jenuh jual (<20), jumlah naik, turun, dan tetap dari saham di database, dan jumlah perhatian.
  - Panel Teknikal IHSG: tutup vs MA20, MA20 vs MA50, Stoch RSI %K dan %D, histogram MACD 12·26·9, ATR 14 (PERLU DICEK), support dan resist pivot (N2).
  - Tidak ada preview orbit di tab ini (dibatalkan).
- **Prasyarat:** N1, N2.
- **Kriteria selesai:**
  - Uji tren IHSG (NAIK, TURUN, CAMPURAN).
  - Uji hitungan jumlah naik, turun, dan tetap.
  - Keadaan basi: tanggal tampil, panel redup, lencana "BASI · tanggal".

### N9. Tab IHSG: pemindai saham dan peta panas

- **Pemindai (revisi 4f putaran kedua dan 4m):**
  - Kolom: Kode, B (S2), Tutup, Ubah, vs MA20, vs MA50, Stoch RSI %K, Volume× (volume hari terakhir ÷ rata-rata 20 hari), Perhatian (alasan singkat seperti `BIG ▲` dan `RITEL ▼`), Big player, Ritel (N1), dan Sinyal bila K3 memutuskan.
  - Urut dengan klik judul kolom. Default Ubah menurun, Kode menaik. Klik lagi membalik arah.
  - Filter: Semua, B, Perhatian, Big akum., Big dist., Ritel akum., Ritel dist. Kolom cari kode.
  - Tanpa pemilih rentang (keputusan 22 Nov).
  - Kategori hanya untuk saham watchlist broker. Lainnya "—".
- **Peta panas (revisi 4f putaran kedua poin 4):**
  - Ubin per saham diurut menurut ubah harian menurun. Warna mengikuti ubah dan selalu disertai ▲▼ dan angka.
  - Filter Semua, B, Naik, Turun. Kolom cari berbagi isi dengan Pemindai. Jumlah "n dari N".
  - Klik ubin memilih saham dan menampilkan ringkasan di bawah panel (kode, tutup, ubah, posisi terhadap MA20 dan MA50) dengan tautan "Buka di Detail saham".
  - Lencana "BUKAN SELURUH BEI · N SAHAM".
  - Virtualisasi bila daftar ratusan (TERBUKA, revisi 4f d).
- **Prasyarat:** N1, N4 (universe), S3 untuk kolom kategori terisi, K3 untuk kolom Sinyal.
- **Kriteria selesai:**
  - Uji urutan stabil.
  - Uji kombinasi filter, cari, dan urutan.
  - Uji "n dari N".
  - Uji klik ubin membawa kode ke Detail.
  - Tidak ada kata "bagus" atau "waspada".

### N10. Tab IHSG: kondisi pasar, pasar global, status data, berita pasar, swing dan ML

- **Kondisi pasar (revisi 4f poin 5 dan putaran kedua poin 5 dan 7):** naik, tetap, turun. Di atas MA20 dan MA50. Stoch RSI di atas 80 dan di bawah 20. Tiga naik dan tiga turun terbesar. Dihitung dari saham yang terisi ("dari N terisi"). Judul panel: "dari N saham". Badge "BUKAN SELURUH BEI".
- **Pasar global:** baris hanya untuk simbol yang sudah di-ingest. Baris tanpa data ditulis "-". Simbol tambahan menunggu S7.
- **Status data hari ini (revisi 4f poin 6):** satu baris per sumber (harga Yahoo, teknikal, broker summary dengan jumlah saham dan perlu cek, berita, model ML, analisa swing dengan umur). Sumber waktu terakhir memakai tanggal data terbaru. Nama tabel log PERLU DICEK (S8).
- **Berita pasar (revisi 4f poin 7):** label IHSG atau umum, judul, sumber, waktu, sentimen. Total 7 hari bursa dan "n dari N dinilai".
- **Analisa swing dan ML (revisi 4f poin 8):** tabel saham ber-B dengan kode, bias, zona entry, R:R, keyakinan, dan umur analisa. Belum ada analisa ditulis "-". ML IHSG "Belum ada model aktif" (F6).
- **Prasyarat:** S6, S7, S8, S9.
- **Kriteria selesai:**
  - Setiap panel lulus lima keadaan (segar, sebagian, basi, kosong, dimatikan).
  - Keadaan sebagian memakai "dari N terisi".
  - Baris kosong tidak pernah 0.

### N11. Navigasi dan pemensiunan Utama

- **Isi:**
  - Navigasi: Orbit | IHSG | Detail saham | Analisa swing | Berita | Fundamental (ditunda, K13). Orbit tab pertama (4l, 4n).
  - Sebelum Orbit siap, tab Orbit sementara menampilkan layar Utama lama (K6).
  - Ganti nama "Utama" di tab Detail, Swing, dan Berita.
  - Hapus layar Utama setelah Orbit dan IHSG lolos. Bersihkan tes dan rute yang tertinggal.
  - Rute `#KODE` (deep link) dari Orbit T12 tetap berfungsi.
- **Prasyarat:** N8, N9, N10. Penghapusan penuh juga butuh Orbit T12.
- **Kriteria selesai:**
  - Uji urutan lima atau enam tab.
  - Uji tidak ada tulisan "Utama" di string UI.

### N12. Uji, dokumen, dan penutup

- **Isi:**
  - Perluas `test/kebijakan`: tidak ada panggilan luar, hanya baca (kecuali watchlist), tidak ada "bagus" atau "waspada" di UI, tidak ada 0 untuk nilai kosong.
  - Golden 1440 x 900 untuk Detail dan IHSG pada keadaan segar, kosong, dan basi. Jangan pakai `--update-goldens` di CI.
  - `flutter analyze` bersih, `flutter test` hijau, `scripts/build_windows.ps1` berhasil.
  - Dokumen: README (daftar dokumen), `docs/revisi/checklist-fitur-tambahan.md` (status Terpenuhi, Sebagian, Belum dengan bukti), `docs/versi.md` bila ada paket baru (VERIFIKASI dulu).
- **Kriteria selesai:** checklist jujur. Setiap "Sebagian" atau "Belum" dicatat dengan blokirnya (S atau K).

---

## 5. Peta dependensi

```
Orbit T0 (S1, ML thread) ─► Orbit T1 (S5) ─► Orbit T2 (memuat N1) ─► T3 ─► ...
N1 ─► N2 ─► N3 ─► N5 ─► N6 (blok S3, S4)
N1 + N4 ─► N9 (kolom kategori terisi setelah S3; kolom Sinyal setelah K3)
N2 ─► N8
N7 mandiri (data live menunggu S8, S9)
N8, N9, N10 ─► N11 ─► N12
```

## 6. Di luar tahap ini

Fundamental (ditunda), macOS, tombol menjalankan Claude Code dari app (fase lanjut), penyimpanan hasil analisa swing (K14, ML thread), backfill otomatis (S6), dan tabel tick (Q11).

## 7. Catatan verifikasi

- Nama `v_broker_coverage`, `v_broker_streak`, `news_fetch_log`, `sinyal_harian`, `v_orbit_harian`, `sektor_master`, dan `emiten_sektor` tidak ada di `docs/kontrak-data.md` v0.1. Sebelum dipakai di kode: PERLU DICEK ke skema yang sebenarnya lewat thread ML (CLAUDE.md aturan i).
- Simbol Yahoo `CL=F` (WTI) dan `BZ=F` (Brent): VERIFIKASI.
- Tidak ada paket baru yang diusulkan. Bila ada, verifikasi versi dulu (`docs/versi.md`).
