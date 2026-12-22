# Implementasi tab Teknikal (edukasi), versi 2

Tanggal: 27 Nov 2026. Dokumen ini menggantikan `implementasi-tab-teknikal-edukasi-2026-11-26.md`. Dokumen lama berisi konsep chart saham + toggle indikator, yang menurut PUTUSAN K1 adalah fitur lain.

- Acuan desain: kanvas artboard **7e · Tab Teknikal** (https://claude.ai/artifact/5eusEmVVVYphToKiGd5cvg#artboard-TabTeknikal), dengan rincian di artboard 7b (Chart), 7c (Stoch RSI), dan 7d (MACD).
- Keputusan: `../2026-11-27/rangkuman-desain-tab-teknikal-2026-11-27.md`, bagian 5.
- Repo: `zystock-terminal-dashboard`. Aturan tetap: `CLAUDE.md` (a sampai m).

Penanda status di dokumen ini:
- **PUTUSAN:** sudah diputuskan Ikhsan.
- **USULAN:** pilihan Claude, boleh diubah.
- **PERLU DICEK:** belum dipastikan ke kode atau dokumen. Berhenti dan tanyakan bila ragu (aturan i dan j).

---

## 0. Ringkasan

| Hal | Isi |
|---|---|
| Apa | Tab atas baru **Teknikal** dengan sub tab **Chart · Stoch RSI · MACD**. Isinya kartu contoh untuk belajar membaca bentuk. |
| Data | **DATA CONTOH** dari 3 file JSON (aset app). Tidak membaca Supabase, tidak memanggil layanan luar. |
| Indikator | Dihitung di app dengan fungsi yang sudah ada: `stochRsi` dan `macd` di `lib/core/indikator/indikator.dart`. Rumus tidak ditulis ulang (PUTUSAN K2). |
| Gambar | CustomPainter, mengikuti tampilan artboard (PUTUSAN K2: "yang penting seperti sekarang detailnya"). |
| Bukan | Bukan chart saham terpilih, bukan sinyal, tanpa angka keberhasilan di kartu, tanpa backtest. |
| Jumlah kartu | Chart 21, Stoch RSI 14, MACD 11. |

## 1. Bahan yang sudah tersedia

Folder `docs/teknikal-edukasi/`:

| File | Isi |
|---|---|
| `aset-contoh/contoh_chart.json` | 21 kartu bentuk chart (±100 KB) |
| `aset-contoh/contoh_stoch_rsi.json` | 14 kartu Stoch RSI (±120 KB) |
| `aset-contoh/contoh_macd.json` | 11 kartu MACD (±100 KB) |
| `generator/` | Script Python pembuat grafik dan JSON. Urutan: `gen7.py`, `gen_st2.py`, `gen_macd.py`, `tambah_teks.py`. Seed tetap, jadi hasilnya selalu sama. |
| `riset-indikator-2026-11-26.md` | Sumber rumus dan batas (TradingView, Britannica) |
| `../2026-11-27/rangkuman-desain-tab-teknikal-2026-11-27.md` | Keputusan dan daftar kartu |

### 1.1 Format JSON (versi 1)

Tingkat file:

```
versi            int, sekarang 1
subTab           "chart" | "stochRsi" | "macd"
judul            judul halaman, mis. "Bentuk MACD 12·26·9"
catatan          catatan asal data (DATA CONTOH)
pengantar        paragraf di bawah judul
judulPanelSumber "Bukti · baca dengan hati-hati" atau "Sumber"
sumber           [{judul: string|null, isi: string}]  -> panel Sumber/Bukti; judul ditebalkan
catatanKaki      string|null (hanya Chart)
kartu            [Kartu]
```

Kartu (field yang tidak berlaku tidak ada atau null):

```
id               slug unik, mis. "head-shoulders", "bearish-kuat"
kelompok         judul seksi, mis. "Pola pembalikan"; urutan kartu = urutan tampil
judul            judul kartu (huruf besar)
peran            "naik" | "turun" | "netral" | "perhatian" -> warna strip dan judul
teks             penjelasan
teksVolume       (Chart) kalimat setelah label tebal "Volume."
panel            "volume" (Chart) | "stochRsi" | "macd" | "histogram" (MACD tanpa garis)
tutupPemanasan   [double] harga penutupan SEBELUM bar pertama yang tampil (70 untuk Stoch RSI, 60 untuk MACD, kosong untuk Chart)
bar              [[open, high, low, close, volume]] bar yang TAMPIL (Chart 60, Stoch RSI 80, MACD 60; dikurangi 27 Nov supaya candle lebih besar)
skalaLog         double, lebar rentang log harga yang mengisi tinggi area candle (ditambah 27 Nov). Chart dan Stoch RSI 0,1972, MACD 0,1856; lebih besar hanya di kartu pengecualian
tengahLog        double, log harga di tengah area candle (ditambah 27 Nov)

-- anotasi Chart (indeks relatif ke `bar`) --
garisLevel       [{harga, label, sisiLabel}] garis datar putus-putus selebar kartu; sisiLabel "kiri" atau "kanan" (ditambah 27 Nov)
garisMiring      [{i0, h0, i1, h1}]        garis tren putus-putus dari (i0,h0) ke (i1,h1)
label            [{i, teks, posisi}]       posisi "atas": di atas high tertinggi bar i±4; "bawah": di bawah low terendah i±4

-- anotasi indikator --
arahLingkaran    "atas" | "bawah" | "semua" | null   persilangan yang dilingkari
lingkaran        [i]                       indeks persilangan (hasil generator; app wajib menghitung ulang dan hasilnya harus sama, lihat T7)
divergensi       {jenis:"puncak"|"lembah", hargaI0, hargaI1, indI0, indI1, labelHarga, labelIndikator} | null
                 garis putih dari high/low bar hargaI0 ke hargaI1, dan dari nilai %K/garis MACD di indI0 ke indI1
garisVertikal    [{i, label}]              (MACD) garis putus vertikal setinggi kartu + label di atas
acuan            Stoch RSI: {k:[..], d:[..]}; MACD: {garis, sinyal, histogram}
                 nilai referensi dari Python untuk bar yang tampil (null = belum ada nilai). Dipakai tes paritas; jangan digambar langsung.
```

Indikator dihitung atas `tutupPemanasan + close dari bar`, lalu dipotong `tutupPemanasan.length` bar pertama. Contoh Dart:

```dart
final tutup = [...kartu.tutupPemanasan, ...kartu.bar.map((b) => b.close)];
final st = stochRsi(tutup); // 14,14,3,3
final k = st.k.sublist(kartu.tutupPemanasan.length);
```

Harga di JSON **tanpa satuan** (sekitar 60 sampai 150). Jangan diberi label sumbu dan jangan dibulatkan ke tick IDX. Volume juga tanpa satuan; dipakai sebagai tinggi batang relatif saja.

## 2. Aturan proyek yang berlaku

| Aturan CLAUDE.md | Penerapan di tab ini |
|---|---|
| a, b, c | Tidak ada panggilan Supabase atau layanan luar. Aset lokal saja. |
| d | Tidak ada nilai kosong yang perlu "-". Bar pemanasan dan nilai indikator null tidak digambar (bukan 0). |
| e | Tab tidak membaca data server, jadi enum status tidak berlaku. **Wajib** tag "DATA CONTOH". Bila aset gagal dimuat, tampilkan keadaan kosong (`ZyEmptyState`) dengan pesan jujur, bukan grafik kosong. |
| f | Garis %D dan sinyal putus-putus, %K dan garis MACD penuh. Label teks dipakai (HH, LL, kepala, neckline). Judul kartu berupa teks, bukan hanya warna. |
| g | Tidak ada angka yang ditampilkan di kartu. Bila nanti ada, ikuti format Indonesia. |
| h | Scrollbar disembunyikan (`ZyScrollBehavior`), area tetap bisa digulir. |
| i, j | Tidak ada tabel atau kolom baru. Hal yang berbeda dari kenyataan dilaporkan. |
| l | Tiap tahap: `flutter analyze` bersih, `flutter test` hijau, commit kecil. |
| m | Komentar "USULAN" pada pilihan yang belum diputuskan. |
| Kebijakan tes | `warna_hanya_di_tema_test`: warna hanya lewat `ZyColors`. `core_tanpa_flutter_test`: logika murni di `lib/core` tanpa Flutter. Teks antarmuka dalam Bahasa Indonesia. |

Isi edukasi: dilarang kata beli, jual, target, stop loss, entry, take profit di teks kartu. Disclaimer "bukan sinyal beli atau jual" boleh ada di pengantar.

## 3. Struktur file (USULAN)

```
assets/teknikal/contoh_chart.json
assets/teknikal/contoh_stoch_rsi.json
assets/teknikal/contoh_macd.json
assets/teknikal/README.md                 asal data, cara membuat ulang, "DATA CONTOH"

lib/features/teknikal/
  README.md
  model_contoh.dart        kelas data immutable + parse JSON (tanpa Flutter)
  logika_teknikal.dart     hitung indikator, persilangan, skala; fungsi murni
  data_teknikal.dart       provider Riverpod: memuat aset dari rootBundle
  layar_teknikal.dart      halaman: tab bar sub tab + konten
  bar_sub_tab.dart         tab bar sub tab (gaya Detail: Broker/Analisa/Fundamental)
  halaman_contoh.dart      satu sub tab: judul, pengantar, seksi, grid kartu, panel Sumber
  kartu_contoh.dart        satu kartu: strip + judul, CustomPaint, teks, teks Volume
  painter_kartu.dart       CustomPainter harga, volume, Stoch RSI, MACD, histogram, anotasi

test/features/teknikal/
  model_contoh_test.dart
  logika_teknikal_test.dart
  paritas_indikator_test.dart
  isi_edukasi_test.dart
  layar_teknikal_test.dart
```

`model_contoh.dart` dan `logika_teknikal.dart` boleh tetap di `lib/features/teknikal/` karena kebijakan `core_tanpa_flutter` hanya untuk `lib/core`. Keduanya harus tetap murni Dart supaya mudah dites.

## 4. Spesifikasi tampilan

Ukuran di bawah diambil dari artboard (lebar acuan 1440 px). Di app, lebar kolom mengikuti `LayoutBuilder`, tinggi grafik tetap, dan lebar grafik = lebar kartu dikurangi padding.

### 4.1 Kerangka
- Tab atas (kenyataan repo lokal, cabang `fase2/detail-tab`, dicek 26 Nov 2026): Orbit, IHSG, Detail saham, Analisa swing, Berita, Fundamental, lalu **Teknikal** di paling kanan. Rute `/teknikal` (USULAN nama).
- Di bawahnya ada tab bar sub tab setinggi 30 px dengan latar `bg1` dan garis `line`, isinya **Chart | Stoch RSI | MACD**.
  - Tab aktif: teks `text` semibold dengan garis bawah 2 px `accent`.
  - Tab lain: teks `dim` medium.
  - Di kanan ada keterangan kecil `mute`: "21 bentuk chart dan volume", "Zona, persilangan, dan 8 jenis divergensi", "Posisi nol, persilangan, histogram, divergensi, lag".
  - Sub tab bawaan: Chart. Sub tab terakhir boleh diingat selama sesi (state Riverpod), tidak perlu disimpan permanen.
- Bar tab sub tab gaya Detail **sudah ada di kode**: `BilahTabDetail` dan `_TombolTab` di `lib/features/detail/tab_detail.dart` (tinggi 30, latar `bg1`, garis bawah 2 px `accent`, teks `text` w600 untuk aktif dan `dim` w400 untuk lainnya, hover `rowSel`, petunjuk kanan `ZyText.catatan`, panah kiri/kanan, `SemanticsRole.tab`). Tiru gaya dan perilaku itu di fitur Teknikal tanpa mengubah file Detail. USULAN: bila pola yang sama dipakai di tiga tempat, baru diangkat ke `lib/ui/komponen` (tanya Ikhsan dulu).
- Isi halaman: label kecil (huruf besar, `mute`), judul 20 px semibold, paragraf `pengantar`, tag "DATA CONTOH" (`tagSebagianBg`/`tagSebagianFg`, sama dengan "DATA CONTOH · MOCKUP" di kanvas), lalu seksi per `kelompok` dengan judul "NAMA · jumlah", lalu panel Sumber/Bukti dan `catatanKaki`.

### 4.2 Grid dan ukuran kartu

| Sub tab | Kolom | Tinggi area candle (tanpa volume) | Volume (di bawah candle, bukan di dalamnya) | Panel bawah | Bar tampil |
|---|---|---|---|---|---|
| Chart | 3 | 170 | 30, jarak 6 dari candle (total grafik 206) | - | 60 |
| Stoch RSI | 2 | 170 | 30, jarak 4 dari candle | Stoch RSI 78, jarak 10 dari volume | 80 |
| MACD | 3 | 160 | - | MACD 100, jarak 10 | 60 |

- Catatan 27 Nov: angka tinggi di tabel adalah area candle saja. Implementasi tk01 sampai tk11 memasukkan volume ke dalam 150 px, sehingga candle di app lebih pendek dari desain (Chart sekitar 110 px, bukan 150). Ini ikut diperbaiki di revisi candle.
- Jarak antar kartu 10 px (Stoch RSI 12 px). Kartu: latar `panel`, garis `line`, radius 4 sampai 6, padding 10×12.
- Header kartu: strip 3×14 px dengan warna peran, judul 12 px semibold dengan warna yang sama.
  - Peran ke warna: naik → `up`, turun → `down`, netral → `accent`, perhatian → `warn`.
- Teks kartu 11,5 px dengan `textBright`. Teks Volume 11 px `dim`, diawali "Volume." tebal, dan dipisah dari teks atas oleh garis putus-putus.
- Di bawah lebar ±1100 px (jendela sempit), kolom turun menjadi 2, lalu 1 (USULAN).
- Lebar acuan grafik di artboard (jendela 1440 px): Chart dan MACD 428 px, Stoch RSI 664 px. Tinggi grafik tetap seperti tabel; lebar mengikuti kolom, jadi di jendela lebih sempit candle lebih ramping tetapi tidak lebih pendek.

### 4.3 Painter: harga dan volume
- Skala harga: log TETAP, bukan min-max per kartu (27 Nov, sama dengan artboard 7b sampai 7g). Dengan begitu satu persen gerak harga sama tingginya di semua kartu, jadi ukuran candle sama.
  - `y(p) = tinggiCandle / 2 − (ln p − tengahLog) / skalaLog × tinggiCandle`, dengan `skalaLog` dan `tengahLog` dari JSON kartu. App tidak menghitung sendiri nilainya.
  - Cara generator menghitung (untuk dokumentasi): `skalaLog = 0,29 × tinggiCandle / 250` (Chart dan Stoch RSI 170 px → 0,1972; MACD 160 px → 0,1856). `tengahLog = (ln min + ln max) / 2 + 0,012` atas semua harga yang digambar di panel harga: high, low, garis level, dan ujung garis miring.
  - Generator menolak contoh yang rentang isinya lebih dari 0,86 × skalaLog, jadi tidak ada candle yang keluar panel.
  - Pengecualian (27 Nov): Pennant (gerak harian lebih tenang), Stoch RSI "Bertahan di atas 80", dan MACD "Histogram mengecil" (skalaLog lebih besar). Candle tiga kartu ini lebih kecil; app tetap cukup mengikuti JSON.
  - Padding persen lama (Chart 10%/14%, Stoch RSI 6%, MACD 3%) tidak dipakai lagi.
- Ukuran candle hasilnya (median high ke low per kartu): Chart 18,6 sampai 24,1 px, Stoch RSI 18,1 sampai 22,9 px, MACD 17,7 sampai 23,5 px, kecuali tiga pengecualian di atas.
- Candle: sumbu 1 px dan badan lebar `max(1.6, slot*0.62)`, `slot = (lebar - 8) / jumlahBar`. Warna `up` bila close ≥ open, selain itu `down`.
  - Catatan: painter chart Utama memakai abu bila close = open. Di data contoh hampir tidak ada bar seperti itu, jadi boleh mengikuti aturan Utama.
- Volume: batang setinggi relatif terhadap volume maksimum kartu, warna `volUp`/`volDown`. Tanpa label sumbu.
- Tidak ada grid, sumbu harga, atau tooltip (USULAN, sama dengan desain). Kartu bersifat ilustrasi.

### 4.4 Painter: anotasi Chart
- `garisLevel`: garis putus 4-3 warna `warn` selebar kartu. Label `warn` 9,5 px mono sedikit di atas garis, di sisi yang lebih lapang: kiri (x = 3) atau kanan (rata kanan, x = lebar − 3). Sisinya dihitung generator dan disimpan di `sisiLabel`, jadi app tinggal mengikuti field itu.
- `garisMiring`: garis putus 4-3 `warn` dari (i0,h0) ke (i1,h1).
- `label`: teks `text` 10 px mono, rata tengah di x bar i (dijepit 14 px dari tepi).
  - "atas": 5 px di atas high tertinggi bar i±4.
  - "bawah": 12 px di bawah low terendah bar i±4.
- Semua label diberi halo warna `panel` (garis tepi teks 4 px), supaya tetap terbaca di atas candle. Di artboard caranya `paint-order: stroke`; di Flutter gambar teks dua kali (stroke, lalu fill).

### 4.5 Painter: Stoch RSI
- Skala tetap 0 sampai 100. Garis 80 dan 20 putus-putus `mute`, angka "80" dan "20" kecil di kanan.
- %D digambar dulu: `warn`, 1,5 px, putus 4-2. Lalu %K: `accent`, 1,5 px, penuh.
- Nilai null tidak digambar (garis terputus).
- USULAN warna: desain memakai biru dan kuning. Panel Stoch RSI di chart Utama memakai %K `ml` (ungu) dan %D `warn`. **Ikuti desain** (yang sudah disetujui Ikhsan). Catat perbedaan ini di README fitur.
- Lingkaran persilangan: radius 4,5, garis `text` 1,3 px, berpusat di (x bar, %K bar).
- Divergensi: dua garis putih (`text`) 1,5 px. Garis pertama dari high (puncak) atau low (lembah) bar `hargaI0` ke `hargaI1`. Garis kedua dari %K bar `indI0` ke `indI1`. Label "harga: ..." dan "%K: ..." di tengah garis.
  - Puncak: label harga 7 px di atas garis.
  - Lembah: label harga 14 px di bawah garis.
  - Label %K: di atas garis bila garis di separuh bawah panel, di bawah garis bila sebaliknya.
  - Kedua label memakai halo.

### 4.6 Painter: MACD dan histogram
- Skala simetris di sekitar nol: `maks = 1,1 × max(|nilai|)` dari garis, sinyal, dan histogram, atau histogram saja untuk panel "histogram".
- Garis nol `mute` dengan angka "0" kecil di kanan.
- Histogram: batang `up` bila ≥ 0, `down` bila < 0, opasitas ±0,55.
- Garis MACD `accent` 1,3 px penuh. Sinyal `warn` 1,3 px putus 3-2. Panel "histogram" hanya menggambar batang.
- `lingkaran`: radius 4 di (x bar, garis MACD).
- `garisVertikal`: garis putus 2-3 `text` (opasitas 0,6) setinggi seluruh kartu, label 10 px mono di atas.
  - Bila ada dua garis, label pertama rata kanan di kiri garis dan label kedua rata kiri di kanan garis.
  - Bila garis dekat tepi kanan, label rata kanan.
- Divergensi: sama dengan Stoch RSI, tetapi garis kedua memakai nilai garis MACD. `labelHarga` dan `labelIndikator` null, jadi tanpa label.

### 4.7 Aksesibilitas
- `ExcludeSemantics` pada CustomPaint. Kartu diberi `Semantics(label: "$judul. $teks")`.
- Sub tab: `Semantics(selected: ...)`, bisa difokus dan dipilih dengan keyboard (pakai `ZyFocusable` seperti `TabHalaman`).

### 4.8 Crosshair di tiap kartu (revisi Ikhsan 27 Nov 2026)
Tujuan: Ikhsan bisa mengecek kesejajaran vertikal antara candle dan indikator. Contoh hidup ada di artboard 7e (arahkan mouse ke grafik saat Play).
- Pemicu: mouse di atas area grafik kartu. Indeks bar `i = floor((dx − 4) / slot)`, dijepit ke 0 sampai n − 1, memakai `SkalaX` yang sama dengan painter.
- Garis vertikal putus-putus (3 px garis, 2 px celah, tebal 1) di `x = 4 + slot·(i + 0,5)`, dari atas grafik sampai bawah `UkuranGrafik.total`, jadi menembus candle, volume, dan panel bawah. Warna: token ZyColors terdekat dengan #C5D3E3 di artboard; bila tidak ada, `ZyColors.dim` seperti crosshair Utama.
- Lingkaran kosong (jari-jari 3,2, garis 1,3, warna teks paling terang di ZyColors) di harga tutup bar i, memakai `SkalaY` candle painter. Lingkaran kedua di nilai indikator bar i: Stoch RSI pada %K, MACD pada garis MACD, kartu histogram saja pada histogram. Chart tidak punya lingkaran kedua. Bila nilai indikator null (masa pemanasan), lingkaran kedua tidak digambar.
- Baris info di kepala kartu, rata kanan sejajar judul, font angka (mono) 10,5:
  - Chart: `Hari i  B …  T …  R …  P …` (buka, tertinggi, terendah, tutup)
  - Stoch RSI: `Hari i  P …  %K …  %D …`
  - MACD dan histogram: `Hari i  P …  MACD …  Sinyal …  Hist …`
  Hari dihitung dari 1. Harga dan MACD 2 desimal, %K dan %D 1 desimal, format Indonesia (`formatDesimal`), minus "−", nilai null "-". Harga contoh bukan harga IDX, jadi tick tidak berlaku.
- Saat mouse keluar: garis, lingkaran, dan baris info hilang. Tinggi kepala kartu tetap (baris info tidak menggeser tata letak).
- Tanpa garis horizontal dan tanpa tooltip (berbeda dengan Utama), karena angkanya sudah di kepala kartu.
- Cara gambar: lapisan terpisah seperti `lib/features/utama/chart/layer_crosshair.dart`. Satu `ValueNotifier<int?>` per kartu, `MouseRegion` (onHover, onExit) di atas grafik, painter crosshair dengan `repaint:` notifier itu di `RepaintBoundary` sendiri, baris info lewat `ValueListenableBuilder`. Gerak mouse tidak membangun ulang kartu dan tidak menggambar ulang candle.
- Aksesibilitas: lapisan crosshair di dalam `ExcludeSemantics`; label Semantics kartu tidak berubah. Crosshair hanya untuk mouse.

## 5. Tahapan implementasi

Kerjakan di cabang baru `fitur/tab-teknikal` yang dibuat dari cabang kerja terbaru `fase2/detail-tab` (bukan dari `origin/main`, yang tertinggal 87 commit dan belum punya Orbit, IHSG, dan bilah tab Detail; dicek 26 Nov 2026). Catatan: tahapan T0 sampai T8 di dokumen ini berbeda dari tahapan tab Orbit T0 sampai T12 di `docs/revisi/implementasi-tab-orbit.md`; awalan commit `tk` mencegah tertukar. Tiap tahap ditutup dengan `flutter analyze` bersih, `flutter test` hijau, dan commit kecil. Awalan pesan commit **USULAN**: `tk01:` sampai `tk08:`, sejalan dengan pola "pNN:".

### T0. Persiapan (tanpa commit kode)
1. Baca `CLAUDE.md`, `docs/arsitektur.md`, dokumen ini, dan rangkuman desain.
2. Pastikan fungsi `stochRsi` dan `macd` ada dengan parameter bawaan 14/14/3/3 dan 12/26/9 (sudah dicek 27 Nov di cabang `claude/project-thread-xpthzq`; cek ulang di cabang kerja).
3. Pastikan `TabHalaman` (`lib/features/shell/tab_halaman.dart`) dan `router.dart` masih seperti yang dijelaskan di T6.
4. Bila ada yang berbeda: berhenti dan laporkan (aturan j).

### T1. Aset data (`tk01: aset contoh tab Teknikal`)
1. Salin 3 JSON dari `aset-contoh/` ke `assets/teknikal/`.
2. Daftarkan di `pubspec.yaml` di bawah `flutter: assets:`.
3. Tulis `assets/teknikal/README.md`: asal data (DATA CONTOH, seed tetap), cara membuat ulang dengan script generator, dan larangan memakai data ini sebagai harga pasar.
4. Selesai bila aset terbaca di tes (`rootBundle.loadString`).

### T2. Model dan parse (`tk02: model data contoh`)
1. Buat kelas immutable `HalamanContoh`, `KartuContoh`, `BarContoh` (o, h, l, c, v), `GarisLevel`, `GarisMiring`, `LabelBar`, `Divergensi`, `GarisVertikal`, dan `AcuanIndikator`.
2. Buat enum `PeranKartu` (naik, turun, netral, perhatian) dan `JenisPanel` (volume, stochRsi, macd, histogram).
3. Parse ketat dengan hasil `Result` atau galat bertipe sesuai pola proyek (PERLU DICEK: cara galat dipakai di fitur lain). Galat parse ditampilkan di layar, tidak diam.
4. Validasi:
   - `versi == 1`;
   - setiap bar punya 5 angka dengan high ≥ max(open, close) dan low ≤ min(open, close);
   - semua indeks anotasi berada di dalam rentang bar;
   - `id` unik.
5. Tes `model_contoh_test.dart`: ketiga aset ter-parse dengan jumlah kartu 21, 14, dan 11, dan JSON rusak menghasilkan galat yang jelas.

### T3. Logika murni (`tk03: logika indikator contoh`)
1. `hitungStoch(kartu)` dan `hitungMacd(kartu)`: gabungkan `tutupPemanasan` dengan close, panggil fungsi di `lib/core/indikator`, lalu potong bagian pemanasan.
2. `persilangan(a, b, arah)`: indeks i dengan `a[i-1] <= b[i-1] && a[i] > b[i]` untuk arah atas, atau kebalikannya untuk arah bawah. Lewati null.
   - Untuk kartu MACD "semua" (pasar datar), hanya rentang indeks 10 sampai 104, sama dengan generator.
3. `skala...`: fungsi pemetaan nilai ke piksel (dipakai painter, dites terpisah).
4. Tes `logika_teknikal_test.dart` dan `paritas_indikator_test.dart` (lihat T7).

### T4. Painter (`tk04: painter kartu contoh`)
1. `PainterKartu` menerima `KartuContoh`, deret indikator hasil T3, dan ukuran. Gambar sesuai bagian 4.3 sampai 4.6.
2. `shouldRepaint` hanya bila kartu atau ukuran berubah.
3. Semua warna dari `ZyColors`. Teks pakai `ZyText` atau gaya mono yang sudah ada (lihat `painter_chart.dart` untuk pola menggambar teks).
4. Boleh memakai ulang pola dari `lib/features/utama/chart/painter_chart.dart` (candle, garis putus, teks di canvas), tetapi jangan mengubah painter Utama.

### T5. Kartu dan halaman (`tk05: halaman sub tab Teknikal`)
1. `KartuContoh` widget: header, CustomPaint (tinggi tetap per sub tab), teks, dan teks Volume.
2. `HalamanContoh`: label, judul, pengantar, tag DATA CONTOH, seksi per kelompok dengan grid (bagian 4.2), panel Sumber/Bukti (judul tebal + isi per baris), dan catatan kaki.
3. Gulir vertikal dengan scrollbar tersembunyi.
4. Keadaan memuat (indikator kecil) dan keadaan galat (`ZyEmptyState` + pesan jujur), tanpa grafik palsu.

### T6. Rute, tab atas, dan sub tab (`tk06: tab Teknikal di navigasi`)
1. Tambah `rutTeknikal = '/teknikal'` di `rute.dart` dan `GoRoute` di dalam `ShellRoute` di `router.dart`.
2. Tambah `_Tab(label: 'Teknikal', ...)` di `TabHalaman` setelah Fundamental (urutan sekarang: Orbit, IHSG, Detail saham, Analisa swing, Berita, Fundamental). Perbarui komentar daftar tab. Golden yang memuat tab atas (`test/golden/golden_1440x900_test.dart`, `golden_orbit_test.dart`) akan berubah; perbarui golden itu hanya untuk perubahan tab ini dan sebutkan di laporan.
3. `LayarTeknikal`: `BarSubTab` + `HalamanContoh` sesuai sub tab aktif.
4. Bar perintah: tambahkan perintah ke Teknikal bila pola perintah sudah mendukung tujuan halaman (PERLU DICEK di `perintah_service.dart`; bila tidak sederhana, lewati dan catat).

### T7. Tes (`tk07: tes tab Teknikal`)

Tes yang diperlukan:

| Tes | Isi |
|---|---|
| Paritas indikator | Untuk tiap kartu Stoch RSI dan MACD, hasil Dart sama dengan `acuan` dengan selisih ≤ 0,001 di semua indeks non-null; posisi null juga sama. Ini memastikan grafik di app benar-benar hasil rumus app dan sama dengan desain. |
| Persilangan | `persilangan` Dart menghasilkan indeks yang sama persis dengan `lingkaran` di JSON untuk kartu yang punya `arahLingkaran`. |
| Bentuk divergensi | Untuk tiap kartu berdivergensi, relasi harga dan indikator sesuai judul (lihat tabel di bawah). |
| Isi edukasi | Teks kartu tidak memuat kata beli, jual, target, stop loss, entry, atau take profit. Setiap halaman memuat "DATA CONTOH". Setiap kartu punya teks tidak kosong. |
| Widget | Layar Teknikal tampil; sub tab berpindah (Chart → Stoch RSI → MACD) dan jumlah kartu 21, 14, 11; judul kartu pertama tiap sub tab terlihat; tidak ada overflow di lebar 1440 dan 1100. |
| Kebijakan | Semua tes di `test/kebijakan` tetap hijau (tanpa warna hex, tanpa panggilan luar). |

Relasi divergensi yang dicek. "Setara" berarti selisih harga < 0,8% atau selisih %K < 5 poin:

| id | Harga | Indikator |
|---|---|---|
| bullish-kuat | lebih rendah | lebih tinggi |
| bearish-kuat | lebih tinggi | lebih rendah |
| bullish-sedang | setara | lebih tinggi |
| bearish-sedang | setara | lebih rendah |
| bullish-lemah | lebih rendah | setara |
| bearish-lemah | lebih tinggi | setara |
| bullish-tersembunyi-hidden | lebih tinggi | lebih rendah |
| bearish-tersembunyi-hidden | lebih rendah | lebih tinggi |
| (MACD) bearish-divergence | lebih tinggi | lebih rendah |
| (MACD) bullish-divergence | lebih rendah | lebih tinggi |

Golden test belum dipakai di repo ini, jadi **tidak diwajibkan** (USULAN). Pemeriksaan visual dilakukan di T8.

### T8. Penutup (`tk08: dokumen dan checklist tab Teknikal`)
1. Perbarui `docs/arsitektur.md` (bagian Teknikal) dan `lib/features/teknikal/README.md`.
2. Jalankan app di Windows dan bandingkan tiap sub tab dengan artboard 7e (tangkapan layar ke Ikhsan). Bagian yang berbeda dari desain dicatat, bukan disembunyikan.
3. `flutter analyze` bersih dan `flutter test` hijau. Laporkan jumlah tes.
4. Push dan PR draft **hanya bila Ikhsan meminta** (aturan l).

## 6. Hal yang tidak dikerjakan di tahap ini
- Chart saham sungguhan dengan indikator (PUTUSAN K1: fitur lain, nanti).
- RSI 14, Bollinger, dan Fibonacci (tidak ada di desain akhir).
- Mengubah generator atau isi kartu. Bila isi perlu diubah, ubah generator lalu buat ulang JSON. Jangan menyunting JSON dengan tangan, supaya `acuan` dan `lingkaran` tetap cocok.

## 7. Hal terbuka yang tidak menghalangi
- **Belum diverifikasi ke sumber:**
  - arti divergensi dan arti persilangan %K/%D;
  - arti histogram membesar atau mengecil;
  - catatan Volume di kartu Chart;
  - penggolongan kuat, sedang, dan lemah.
  
  Semua ini sudah ditandai di teks kartu atau panel Sumber.
- **Belum dicek:** jenis rata-rata Stoch RSI dan benih EMA di Stockbit. App mengikuti TradingView (SMA untuk K dan D), dan Stoch RSI app sudah dicek Ikhsan cocok dengan TradingView pada 21 Nov.
- Warna %K: desain biru, chart Utama ungu (bagian 4.5).

## 8. Perkiraan ukuran kerja
Sekitar 8 commit kecil. Bagian terberat ada di T4 (painter dengan anotasi) dan T7 (tes paritas dan widget). Tidak ada perubahan skema, tidak ada akses Supabase, dan tidak ada paket baru.
