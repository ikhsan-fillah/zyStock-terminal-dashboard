# Rangkuman desain tab Teknikal (27 Nov 2026)

Rangkuman hasil desain tab Teknikal edukasi di kanvas zyStock, untuk bahan keputusan sebelum implementasi.
Kanvas: https://claude.ai/artifact/5eusEmVVVYphToKiGd5cvg#artboard-TabTeknikal (artboard 7e).
Semua grafik memakai DATA CONTOH, bukan harga pasar. Tab ini untuk belajar membaca bentuk, **bukan sinyal beli atau jual**.

## 1. Status

| Bagian | Status |
|---|---|
| Struktur tab dan sub tab | Siap. Teknikal jadi tab nav atas (PUTUSAN K3); link Teknikal sudah ditambahkan di nav semua artboard |
| Sub tab Chart (21 bentuk) | Siap |
| Sub tab Stoch RSI (14 kartu) | Siap |
| Sub tab MACD (11 kartu) | Siap. Harga contoh sudah realistis, dan tiap kartu dicek sesuai judulnya |
| Dokumen implementasi | **`../teknikal-edukasi/implementasi-tab-teknikal-v2-2026-11-27.md`** (tahap T0 sampai T8, spesifikasi tampilan, format data, dan tes). Dokumen ini menggantikan dokumen 26 Nov |
| Data contoh untuk app | `aset-contoh/` (3 JSON, sudah dicek: semua divergensi sesuai judulnya) |

Kesimpulan (27 Nov, 00.40 WIB): **siap diimplementasikan.** K1 sampai K3 sudah diputuskan Ikhsan (bagian 5).

## 2. Struktur

- **Nav atas:** tab baru **Teknikal**, sejajar Detail saham, Analisa swing, Berita, Fundamental.
- **Sub tab:** **Chart | Stoch RSI | MACD**. Gaya tab bar sama dengan Broker / Analisa / Fundamental di Detail saham: tinggi 30 px, garis bawah aksen biru dan teks tebal untuk tab aktif, keterangan singkat di kanan.
- Tiap kartu berisi judul berwarna, grafik (harga, volume, dan panel indikator bila ada), lalu penjelasan singkat.
- Artboard sumber: 7b (Chart), 7c (Stoch RSI), 7d (MACD). Artboard 7e menggabungkan ketiganya.

## 3. Isi tiap sub tab

### Chart, 21 bentuk, 3 kartu per baris
Tiap kartu: candle 60 bar, volume, penjelasan, dan satu baris "Volume." (apa yang biasa diamati dari volume).

- **Tren dan kejadian (5):** Uptrend (label HH/HL), Downtrend (LH/LL), Breakout, Pullback, Gap.
- **Pola pembalikan (9):** Head & Shoulders, Inverted H&S, Triple Top, Triple Bottom, Double Top, Double Bottom, Rising Wedge, Falling Wedge, Rounding Bottom.
- **Pola kelanjutan (7):** Symmetrical, Ascending dan Descending Triangle, Flag, Pennant, Rectangle, Cup and Handle.
- **Panel Bukti:** angka Bulkowski (H&S, saham AS, bull market) dan Savin, Weller, Zvingelis 2006, lengkap dengan keterbatasannya. Tidak ada angka keberhasilan di dalam kartu.
- Base/Konsolidasi dihapus 27 Nov karena sama dengan Rectangle.

### Stoch RSI 14·14·3·3, 2 kartu per baris
Panel: harga 80 bar, volume, lalu %K (biru penuh) dan %D (kuning putus-putus) dengan garis 80 dan 20.

- **Zona (4):** bolak-balik penuh, masuk di atas 80, masuk di bawah 20, bertahan di atas 80.
- **Persilangan (2):** %K memotong %D ke atas atau ke bawah. Semua persilangan searah dilingkari.
- **Divergensi (8):** kuat, sedang, lemah, dan tersembunyi, masing-masing bullish dan bearish. Penggolongan dari cheat sheet HowToTrade; cheat sheet itu salah tulis "lower low" untuk indikator bearish kuat dan sedang (seharusnya lower high).
- RSI 14 dihapus dari desain atas permintaan Ikhsan; yang tersisa hanya Stoch RSI.

### MACD 12·26·9, 3 kartu per baris
Panel: harga 60 bar, lalu garis MACD (biru), sinyal (kuning putus-putus), dan histogram.

- **Posisi terhadap nol (3):** di atas nol, di bawah nol, melintasi nol.
- **Persilangan (3):** ke atas, ke bawah, pasar datar (banyak persilangan palsu).
- **Histogram (2):** membesar, mengecil.
- **Divergensi dan keterbatasan (3):** bearish, bullish, tertinggal (lag).

## 4. Aturan yang dipakai di semua kartu

- Tidak ada kata beli, jual, target, stop loss, atau sinyal, dan tidak ada angka keberhasilan.
- Label "DATA CONTOH" di setiap halaman.
- Warna bukan satu-satunya penanda: %D dan sinyal digambar putus-putus, label teks dipakai (HH, LH, bahu, kepala, neckline).
- Hal yang belum terverifikasi ditandai "Belum diverifikasi ke sumber".
- Rumus mengikuti kode app (`lib/core/indikator/indikator.dart`): `rsiWilder`, `stochRsi` (K dan D memakai SMA), `macd` (benih EMA = SMA).
- **Cara membuat harga contoh:** gerak acak harian yang ditarik ke bentuk pola, dengan volatilitas berkelompok. Setiap contoh dicari lewat pengecekan otomatis: puncak dan lembah kunci harus muncul di tempatnya, divergensi harus memenuhi definisinya, dan garis tidak boleh menembus candle. Script ada di `generator/`.

## 5. Keputusan yang dibutuhkan dari Ikhsan

| No | Pertanyaan | Usul Claude | Alasan |
|---|---|---|---|
| K1 | Isi tab: kartu contoh saja, atau juga chart saham sungguhan dengan indikator? | **PUTUSAN Ikhsan 27 Nov: contoh saja, untuk belajar.** Fitur teknikal untuk saham adalah fitur lain, dikerjakan nanti dan terpisah | - |
| K2 | Cara menggambar di app | **PUTUSAN 27 Nov: diserahkan ke Claude, syaratnya tampilan sama dengan desain sekarang.** Dipilih: harga contoh sebagai file data tetap (JSON); indikator dihitung oleh fungsi di `lib/core/indikator`, lalu digambar dengan CustomPainter | Grafik menjadi hasil rumus app sendiri, dan tidak butuh paket SVG atau gambar tempelan |
| K3 | Teknikal jadi tab nav atas? | **PUTUSAN 27 Nov: ya** | Nav artboard lain sudah diperbarui; `lib/features/shell/tab_halaman.dart` diperbarui saat implementasi |

## 6. Masih terbuka (tidak menghalangi implementasi)

- **Belum diverifikasi ke sumber:**
  - arti divergensi (Stoch RSI dan MACD), arti histogram membesar atau mengecil, dan arti persilangan %K dan %D;
  - catatan "Volume." di kartu Chart;
  - penggolongan kuat, sedang, dan lemah.
- **Belum dicek:**
  - jenis rata-rata Stoch RSI dan benih EMA di Stockbit dan TradingView;
  - jenis simpangan baku Bollinger (Bollinger tidak dipakai di tab ini).
- Artboard 7 (konsep lama: chart saham + toggle indikator) masih ada di kanvas. Sesuai K1, konsep itu milik fitur teknikal saham yang terpisah, bukan tab ini.
- Nav di app (`tab_halaman.dart`: Utama, Detail saham, Analisa swing, Berita, Fundamental DITUNDA) berbeda dari nav di kanvas (Orbit, IHSG, dan seterusnya). Perlu disamakan saat implementasi.

## 7. Rencana implementasi (ringkas; versi lengkap di `../teknikal-edukasi/implementasi-tab-teknikal-v2-2026-11-27.md`)

1. Rute dan tab baru Teknikal di `tab_halaman.dart` dan router. Fitur baru di `lib/features/teknikal/` dengan tiga sub tab.
2. Aset JSON berisi OHLCV contoh per kartu, dihasilkan oleh script di `generator/` dari seed tetap. Bukan data pasar dan tidak menyentuh Supabase.
3. Widget kartu: judul, CustomPainter (candle, volume, panel indikator, garis dan label penanda), lalu teks.
4. Indikator dihitung saat runtime dengan `stochRsi` dan `macd` yang sudah ada. Rumus tidak ditulis ulang.
5. Tes:
   - unit test: aset contoh menghasilkan bentuk yang dijanjikan kartu (misalnya divergensi bearish kuat benar-benar puncak harga lebih tinggi dan %K lebih rendah);
   - widget test: sub tab berpindah dengan benar;
   - golden test per sub tab.
6. Akhir tahap mengikuti aturan l di CLAUDE.md: `flutter analyze` bersih, `flutter test` hijau, commit kecil.

Tab ini tidak membaca Supabase, jadi status data (segar, sebagian, basi, kosong, dimatikan) tidak berlaku. Tetap tampilkan tag "DATA CONTOH".

## 8. Riwayat revisi singkat

- **26 Nov:** dokumen desain awal, artboard 7, lalu 7b (pola chart) dan 7c (RSI dan Stoch RSI).
- **26–27 Nov:**
  - RSI dihapus dan Stoch RSI dibuat ulang agar realistis, dengan screenshot BBCA dari Ikhsan sebagai acuan.
  - 8 divergensi ditambahkan, dan semua persilangan dilingkari.
  - Artboard 7d MACD dibuat.
  - Artboard 7e tab Teknikal dengan sub tab dibuat.
  - Chart dibuat ulang: 21 bentuk, 3 per baris, label tidak menimpa candle, Cup and Handle diawali tren naik.
  - Tata letak akhir: Stoch RSI 2 per baris, MACD 3 per baris.
- **27 Nov 00.40:**
  - K1 sampai K3 diputuskan.
  - Harga contoh MACD dibuat realistis.
  - Link Teknikal ditambahkan di nav semua artboard.
- **27 Nov 09.40 (revisi Ikhsan):** candle diperbesar di ketiga sub tab dengan mengurangi jumlah bar: Chart 100 ke 60 (panel harga 150 ke 170 px, rentang harga pola dirapatkan 20%), Stoch RSI 120 ke 80, MACD 110 ke 66 (panel harga 120 ke 140 px).
- **27 Nov 10.05 (revisi Ikhsan, "semua harus di-improve"):** candle Chart diperbesar lagi: rentang harga tiap pola disamakan sekitar 15% (sebelumnya 13% sampai 46%, jadi Uptrend, Downtrend, Flag, dan Rectangle tampak kecil) dan gerak harian dinaikkan 1,4 kali. Garis pola: badan candle tidak boleh menembus garis, sumbu boleh lewat sedikit. Stoch RSI panel harga 150 ke 170 px. MACD 66 ke 60 bar, panel harga 140 ke 160 px. Semua contoh dicari ulang dan dicek: garis pola tidak menembus candle, divergensi tetap sesuai judul. Model harga Chart diperbaiki: harga tidak lagi mendahului jalur pola satu hari.
- **27 Nov 10.30 (revisi Ikhsan, crosshair):** tiap kartu di ketiga sub tab diberi crosshair: garis vertikal putus-putus di bar yang ditunjuk mouse, menembus panel harga, volume, dan indikator, dengan lingkaran di harga tutup dan di garis indikator, plus baris angka di kepala kartu. Sudah hidup di artboard 7e. Spesifikasi app di bagian 4.8 dokumen implementasi; prompt CLI `../teknikal-edukasi/prompt-crosshair.md` (commit tk13).
- **27 Nov 10.45 (revisi Ikhsan):** artboard 7b, 7c, 7d disamakan dengan 7e: bar atas, nav dengan Teknikal aktif, bilah sub tab (sub tab lain berupa link ke artboard masing-masing), dan crosshair di tiap kartu. Padding harga MACD dibuat 3% di artboard dan dokumen (sebelumnya artboard hampir 0%, dokumen dan app 6%). Data JSON tidak berubah.
- **27 Nov 11.50 (revisi Ikhsan, ukuran candle antar kartu):** skala harga min-max per kartu diganti skala log tetap (seperti 7f dan 7g), gerak harian disamakan (Chart sig 0,0126), dan contoh yang tidak muat ditolak. Median tinggi candle sekarang 18 sampai 24 px di hampir semua kartu (sebelumnya 7 sampai 29). Tiga pengecualian dengan candle lebih kecil: Pennant, Stoch RSI Bertahan di atas 80, MACD Histogram mengecil. JSON punya field baru `skalaLog` dan `tengahLog` per kartu (keputusan Ikhsan), jadi painter app memakai skala yang sama. Semua contoh dicari ulang, jadi bentuk harga berubah.

## Rujukan
- Riset indikator bersumber: `../teknikal-edukasi/riset-indikator-2026-11-26.md` (docs/teknikal-edukasi/)
- Dokumen implementasi lama: `../teknikal-edukasi/implementasi-tab-teknikal-edukasi-2026-11-26.md` (perlu diperbarui)
- Script pembuat grafik contoh: `generator/` (gen7.py = Chart, gen_st2.py = Stoch RSI, gen_macd.py = MACD, gen_tab.py = gabungan)
