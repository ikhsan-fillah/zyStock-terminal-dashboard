# Implementasi enam sub tab baru di tab Teknikal (27 Nov 2026)

Lanjutan dari `implementasi-tab-teknikal-v2-2026-11-27.md` (sub tab Chart, Stoch RSI, MACD, tahap tk01 sampai tk14). Dokumen ini menambah enam sub tab dari artboard kanvas 7f sampai 7k:

**Diperbarui 27 Nov 2026 sesudah tk22** supaya sesuai dengan app: candlestick, tata letak, crosshair, dan hasil pengecekan. Bagian 4 tetap catatan tahapan awal; perubahan sesudahnya ada di bagian 4a.

| Artboard | Sub tab (USULAN nama) | `subTab` di JSON | File aset | Kartu |
|---|---|---|---|---|
| 7h | Candlestick | `candlestick` | `contoh_candlestick.json` | 14 |
| 7i | MA20 · MA50 | `ma` | `contoh_ma.json` | 10 |
| 7j | Bollinger · ATR · Volume | `bollingerAtrVolume` | `contoh_bav.json` | 10 |
| 7f | S/R pivot | `srPivot` | `contoh_sr_pivot.json` | 10 |
| 7g | Fibonacci | `fibo` | `contoh_fibo.json` | 10 |
| 7k | Harian · Mingguan | `multiTimeframe` | `contoh_mtf.json` | 8 |

- Kanvas: https://claude.ai/artifact/5eusEmVVVYphToKiGd5cvg (artboard 7f `SrPivot`, 7g `Fibo`, 7h `Candle`, 7i `Ma`, 7j `Bav`, 7k `Mtf`).
- Desain dan sumber: `desain-sr-pivot-fibo-2026-11-27.md` (bagian 11 dan 12, di folder proyek bersama).
- Aturan tetap: `CLAUDE.md` (a sampai m). Semua kartu DATA CONTOH, bukan sinyal.

Penanda: **PUTUSAN** (diputuskan Ikhsan), **USULAN** (pilihan Claude), **PERLU DICEK** (belum dipastikan ke kode; berhenti dan tanyakan bila ragu, aturan i dan j).

Prasyarat: tk14 (skala log tetap) sudah dikomit, dan Ikhsan sudah menyetujui tampilan 7f sampai 7k. Artboard 7e di kanvas belum memuat enam sub tab ini; app boleh mendahului kanvas.

---

## 0. Keputusan pokok

| Hal | Isi |
|---|---|
| Bentuk | Sama dengan sub tab yang ada: kartu contoh untuk belajar (PUTUSAN K1, D1). |
| Ukuran candle | Skala harga log TETAP dari JSON (`skalaLog`, `tengahLog`), sama dengan tk14. Median tinggi candle per kartu sekitar 18 sampai 25 px di 7f, 7g, 7i, 7k (harian dan mingguan) dan di bagian aktif kartu 7j; sama dengan sub tab Chart. 7h sengaja lebih besar (21 bar, `skalaLog` 0,20, 21 sampai 35 px). |
| Pengecualian ukuran | 7j kartu "Pita menyempit", "Pita melebar", "ATR naik saat rentang melebar": sebagian candle sengaja kecil karena itu yang diajarkan (gerak tenang lalu bergejolak). Skalanya tetap sama dengan kartu lain. |
| Format | JSON **versi 2** (bagian 2). Versi 1 untuk Chart, Stoch RSI, MACD tetap dipakai dan tidak diubah di tahap ini. |
| Indikator | Dihitung di app dengan fungsi `lib/core/indikator` atas `barPemanasan + bar`, lalu dibandingkan dengan `acuan` di JSON (tes paritas). Rumus tidak ditulis ulang (PUTUSAN K2). |
| Gambar | Satu painter generik untuk "grafik v2" (bagian 3). Painter v1 tidak diubah. |
| Bukan | Bukan chart saham terpilih, tanpa angka keberhasilan, tanpa backtest, tanpa kata beli, jual, target, stop loss, entry, take profit di teks kartu. |

## 1. Bahan

Folder `docs/teknikal-edukasi/` (disalin dari folder proyek bersama):

| File | Isi |
|---|---|
| `aset-contoh/contoh_*.json` (enam file di tabel atas) | JSON versi 2, di samping tiga JSON versi 1 (chart, stoch_rsi, macd). Dibuat generator, jangan disunting tangan. |
| `generator/dasar_kartu.py` | Bantuan bersama 7h sampai 7k dan pengekspor JSON v2 (`tulis_json`). |
| `generator/gen_sr_fibo.py`, `gen_candle.py`, `gen_ma.py`, `gen_bav.py`, `gen_mtf.py` | Generator per artboard. Seed tetap, hasilnya selalu sama. Butuh `gen6.py` dan `ekspor.py` di folder yang sama. |
| `generator/cek_paritas_v2.py` | Cek Python: `acuan` = hitung ulang dari bar (lulus 27 Nov: 44 deret, 0 beda). |
| `generator/ukur_candle.py` | Ukur median tinggi candle per kartu dari HTML artboard. |

Cara membuat ulang: `python gen_sr_fibo.py`, `python gen_candle.py`, `python gen_ma.py`, `python gen_bav.py`, `python gen_mtf.py` di folder generator. Keluaran: artboard `*.dc.html` dan `contoh_*.json`.

## 2. Format JSON versi 2

Tingkat file:

```
versi            2
subTab           "srPivot" | "fibo" | "candlestick" | "ma" | "bollingerAtrVolume" | "multiTimeframe"
judul            judul halaman
label            label kecil di atas judul, mis. "Tab Teknikal · moving average"
catatan          asal data (DATA CONTOH)
pengantar        paragraf di bawah judul (teks polos)
judulPanelSumber "Bukti · baca dengan hati-hati"
sumber           [{judul: string|null, isi: string}]
catatanKaki      string
kartu            [Kartu]
```

Kartu:

```
id               slug unik
kelompok         judul seksi; urutan kartu = urutan tampil, seksi = urutan kemunculan pertama
judul            huruf besar
peran            "naik" | "turun" | "netral" | "perhatian"  (warna strip dan judul, sama dengan v1)
teks             penjelasan (polos)
teksVolume       string|null  (hanya S/R pivot dan Fibonacci: baris "Volume." di bawah teks)
legenda          [{teks, warna, putus: bool}]  di bawah grafik terakhir; kosong = tanpa legenda
grafik           [Grafik]  satu grafik; dua untuk multiTimeframe (harian lalu mingguan)
```

Grafik:

```
judul            string|null  (multiTimeframe: "Harian · 60 hari terakhir", "Mingguan · 24 minggu terakhir")
tinggiHarga      px area candle (250; mingguan 170)
tinggiVolume     px blok volume termasuk jarak 6 di atasnya (44; mingguan 36)
skalaLog         double > 0  (0,29; candlestick 0,20; mingguan 0,42)
tengahLog        double
barPemanasan     [[o,h,l,c,v]]  bar SEBELUM bar pertama yang tampil (MA 50, Bollinger/ATR/volume 30, harian MTF 59 sampai 155; lainnya kosong)
bar              [[o,h,l,c,v]]  bar yang tampil (60; candlestick 21; mingguan 24)
garis            [{indikator, warna, putus: string|null, tebal, acuan: [double|null]}]  garis di panel harga
pita             {indikator: "bollinger", atas: [..], bawah: [..]} | tidak ada
garisVolume      {indikator, warna, acuan: [..]} | tidak ada   (garis putus di blok volume)
garisLevel       [{harga, label, sisiLabel: "kiri"|"kanan"}]
garisMiring      [{i0, h0, i1, h1}]
label            [{i, teks, posisi: "atas"|"bawah"}]
kotak            [{i0, i1, teks}]   kotak biru putus-putus melingkupi bar i0..i1
lingkaran        [{i, harga}]       lingkaran di panel harga
garisVertikal    [{i, label}]       garis putus vertikal setinggi grafik
panelBawah       {judul, tinggi, min, maks, acuanGaris: [{nilai, teks}],
                  deret: [{indikator, warna, putus, acuan}],
                  batang: {indikator, ambang, acuan} | null,
                  lingkaran: [{i, nilai}]} | tidak ada
-- khusus multiTimeframe --
hariPerMinggu            [int]  (grafik mingguan) jumlah hari bursa tiap minggu yang tampil
hariPerMingguPemanasan   [int]  (grafik mingguan) sama, untuk minggu pemanasan
sumberLevel              "grafikMingguan" | null  (grafik harian: garis level dihitung dari grafik mingguan)
```

- Indeks `i`, `i0`, `i1` relatif ke `bar` grafik itu. `acuan` sepanjang `bar`; null = belum ada nilai (tidak digambar, bukan 0).
- `warna` adalah nama token: `accent`, `warn`, `up`, `down`, `text`, `mute`, `ml`. Semuanya punya padanan bernama sama di `ZyColors` (dicek tk17).
- `putus` berupa pola garis-celah dalam px, mis. `"5 3"`.
- Harga dan volume tanpa satuan. Jangan diberi sumbu dan jangan dibulatkan ke tick IDX.

### 2.1 Nama indikator

Semua dihitung atas gabungan `barPemanasan + bar`, lalu dipotong sepanjang `barPemanasan`.

| `indikator` | Rumus (generator) | Fungsi app |
|---|---|---|
| `sma20`, `sma50` | rata-rata sederhana close 20 atau 50 bar, nilai pertama di bar ke-n | `sma` di `lib/core/indikator/indikator.dart` |
| `bollinger` (pita atas dan bawah), `bollingerTengah` | SMA 20 ± 2 × simpangan baku POPULASI 20 close | `bollinger` |
| `bandWidth` | (atas − bawah) ÷ tengah × 100 (StockCharts) | BARU, fungsi murni kecil di `logika_teknikal.dart` dari hasil `bollinger` |
| `persenB` | (close − bawah) ÷ (atas − bawah) (TradingView) | BARU, sama |
| `atr14` | TR mulai bar 1; nilai pertama di indeks 14 = rata-rata TR bar 1 sampai 14; lalu Wilder | `atrWilder` |
| `rasioVolume` | volume ÷ SMA 20 volume (termasuk bar itu); null bila rata-rata 0 | `volumeVsRataRata` |
| `rataVolume20` | SMA 20 volume | `sma` atas volume |

Tanda tangan sudah dicek (tk15): semua fungsi menerima `List<double>`, bukan list bar, dan mengembalikan `List<double?>` sejajar masukan (`bollinger` mengembalikan `BollingerHasil`). Hasil paritas: 44 deret sama dengan `acuan`. Bila kelak beda: berhenti dan laporkan. Jangan ubah rumus app dan jangan sunting JSON (aturan j).

### 2.2 Paritas S/R dan Fibonacci

Dicek di Python 27 Nov dengan salinan aturan `sr_fibo.dart`:

| Kartu | Yang harus sama |
|---|---|
| S/R `support-dan-resist-terdekat`, `tidak-ada-resist` | harga `garisLevel` = level `hitungSupportResist` atas `bar` kartu dengan parameter bawaan (riwayat 150, maks 3, `sertakanRentang` false), acuan = close bar terakhir |
| S/R `pivot-swing-high-dan-low`, `pivot-terlambat-3-bar`, `penggabungan-dalam-1`, `level-ditembus`, `area-bukan-garis` | setiap label "PT"/"PR" berada di bar yang memang pivot tinggi/rendah menurut `cariPivot` |
| Fibo semua kecuali `level-ikut-jendela` | harga `garisLevel` = tujuh level `hitungFibo` atas `bar` kartu (parameter bawaan) |

Kartu lain bersifat ilustrasi (mis. pivot point klasik, area, jendela) dan tidak dites paritas.

### 2.3 Mingguan

Candle mingguan = open hari pertama, high tertinggi, low terendah, close hari terakhir, volume dijumlah. Fungsi murni baru `gabungMingguan(bar, hariPerMinggu)` di `logika_teknikal.dart`. Tes: atas `barPemanasan + bar` grafik harian dengan `hariPerMingguPemanasan + hariPerMinggu`, hasilnya sama dengan `barPemanasan + bar` grafik mingguan (OHLC selisih ≤ 0,0001, volume ≤ 0,005 karena pembulatan). Painter menggambar bar dari JSON.

## 3. Tampilan

Lebar acuan artboard 1440 px; artboard memakai 2 kolom (grafik 664 px). **App memakai 3 kolom** seperti sub tab Chart (USULAN sejak tk20b, karena 2 kolom terasa terlalu besar untuk belajar): jarak antarkartu 16, antarseksi 28, kartu `panel` + garis `line`, padding 14 (bawah 16), lebar grafik sekitar 419 px di 1440 dan 366 px di 1280. 2 kolom bila lebar isi < 1100, 1 kolom bila < 640. Tinggi grafik tetap; lebar mengikuti kolom. Paragraf pengantar paling lebar 920. Jarak ini juga berlaku di Chart, Stoch RSI, dan MACD (Stoch RSI tetap 2 kolom).

### 3.1 Susunan kartu
1. Header: strip 3×14 warna peran + judul 12 px semibold warna sama (seperti v1). Di bawahnya baris info crosshair dengan tinggi tetap (bagian 3.5).
2. Untuk tiap grafik: `judul` (bila ada) 10,5 px tebal `textBright`, jarak atas 6 (grafik kedua 18), jarak bawah 8; lalu kanvas setinggi `tinggiHarga + tinggiVolume + (panelBawah ? panelBawah.tinggi + 8 : 0)`.
3. `legenda` (bila ada): baris 10,5 px `dim`, tiap item contoh garis 14 px (putus bila `putus`) + teks, jarak 12.
4. `teks` 11,5 px `textBright`, tinggi baris 1,65. `teksVolume` 11 px `dim` diawali "Volume." tebal (sama dengan v1).

### 3.2 Painter grafik v2 (koordinat dalam satu kanvas)
- `slot = (lebar − 8) / n`, `x(i) = 4 + (i + 0,5) × slot`, badan `bw = max(1,6; slot × 0,62)` (sama dengan v1).
- Harga: `y(p) = tinggiHarga / 2 − (ln p − tengahLog) / skalaLog × tinggiHarga`. Pakai skala log tk14.
- Urutan gambar: garis vertikal, kotak, pita, garis level, garis miring, candle, garis indikator, lingkaran harga, volume, garis volume, label level, label bar, panel bawah. Teks digambar dengan halo `panel` 4 px (seperti v1).
- Candle: sumbu 1 px dari y(high) ke y(low); badan dari y(max(o,c)) ke y(min(o,c)), tinggi minimal 1. `up` bila close ≥ open, selain itu `down`.
- `garis`: polyline tebal `tebal`, putus `putus`, nilai null memutus garis.
- `pita`: isi `accent` opasitas 0,08 di antara atas dan bawah; tepi atas dan bawah `accent` 1,2 penuh.
- Volume: blok dari `tinggiHarga + 6` sampai `tinggiHarga + tinggiVolume`. `vm = max(volume bar, nilai garisVolume)`. Batang tinggi `v / vm × (tinggiVolume − 6)`, rata bawah, `volUp`/`volDown` tanpa opasitas tambahan (token itu sudah setara naik/turun beropasitas 0,45 di desain). `garisVolume` putus 3-2, tebal 1,3.
- `garisLevel`: garis `warn` 1,3 putus 5-3 selebar kartu. Label 11 px mono `warn` di baseline y(harga) − 3, x = 3 (kiri) atau rata kanan di lebar − 3 (kanan) sesuai `sisiLabel`.
- `garisMiring`: `warn` 1,5 putus 5-3.
- `label` (mono 11 px `text`): ukur lebar teks w. Bila x(i) > lebar − w/2 − 4: rata kanan di lebar − 2; bila x(i) < w/2 + 4: rata kiri di 2; selain itu rata tengah di x(i). Bar yang dipakai = semua bar yang x-nya di dalam rentang teks ± slot. "atas": baseline = y(high tertinggi bar itu) − 6. "bawah": baseline = y(low terendah) + 14.
- `kotak` ke-k: persegi dari x(i0) − 0,55·slot sampai x(i1) + 0,55·slot, dari y(high maks) − 6 sampai y(low min) + 6, radius 3, isi `accent` 0,10, garis `accent` 0,7 putus 3-2. Label rata kanan di x(i1) + 0,55·slot, baseline 13 + 12·k (baris paling atas, tidak menimpa candle).
- `lingkaran`: radius 6, garis `text` 1,5, di (x(i), y(harga)).
- `garisVertikal`: garis `text` opasitas 0,5 putus 2-3 dari y 14 sampai bawah kanvas. Label baseline 11: bila lebih dari satu garis, label pertama rata kanan di x − 4, lainnya rata kiri di x + 4; garis di dekat tepi kanan (x > lebar − 90) rata kanan.
- `panelBawah`: atas = `tinggiHarga + tinggiVolume + 8`. Latar `ZyColors.bg1` (USULAN; warna artboard #0f1722 tidak ada di `ZyColors`). `yp(v) = atas + (maks − v) / (maks − min) × tinggi`. `acuanGaris` `mute` putus 3-3 + angka di kanan. `batang`: dari yp(0) ke yp(min(v, maks)), lebar bw, `warn` bila v ≥ ambang, selain itu `mute`, opasitas 0,85. `deret` tebal 1,5. `lingkaran` radius 5, garis `text` 1,4. `judul` 11 px `mute` di (4, atas + 12). Tinggi panel dari JSON (80; %B "Berjalan di pita atas" 100).
- Tanpa grid, sumbu harga, atau tooltip.

### 3.3 Sub tab
- `SubTabTeknikal` mendapat enam nilai baru setelah MACD (USULAN urutan: Candlestick, MA20 · MA50, Bollinger · ATR · Volume, S/R pivot, Fibonacci, Harian · Mingguan). Petunjuk kanan USULAN: "14 pola satu, dua, dan tiga candle", "Moving average dan tag tren", "Lebar gerak dan aktivitas", "Pivot, penggabungan, sentuhan", "Retracement dari gerakan pivot", "Dua rentang waktu dari harga yang sama".
- Sembilan tab di bilah selebar 892 px: muat di 1440, 1280 (minimum app), dan 1100. Petunjuk kanan tampil di semua sub tab pada 1440 dan 1280, dan 5 dari 9 pada 1100; disembunyikan bila tidak muat utuh (USULAN). Bila bilah lebih sempit daripada deret tab, deretnya bisa digulir.
- Nama sub tab dan apakah S/R dan Fibonacci digabung satu sub tab (D3 di dokumen desain) masih USULAN. Ikuti tabel di atas sampai Ikhsan memutuskan lain.

### 3.4 Aksesibilitas
Sama dengan v1: `ExcludeSemantics` pada kanvas, `Semantics(label: "$judul. $teks")` per kartu, sub tab bisa dipilih dengan keyboard.

### 3.5 Crosshair (USULAN, mengikuti bagian 4.8 dokumen v2)
Dikerjakan di tk18. Per grafik: garis vertikal di bar yang ditunjuk, lingkaran di close. Baris info punya tempat sendiri di bawah judul (tk20b): baris pertama `Hari i  B …  T …  R …  P …` (grafik mingguan "Minggu i"), baris kedua nilai deret `garis` dan `panelBawah` pada bar itu dengan nama pendek (MA20, MA50, Tengah, %B, BandWidth, ATR, Rasio). Dua grafik MTF punya crosshair sendiri-sendiri.

## 4. Tahapan (cabang `fitur/tab-teknikal`, sesudah tk14)

Tiap tahap: `flutter analyze` bersih, `flutter test` hijau, satu commit kecil. Tidak ada push kecuali diminta.

**tk15: aset dan model JSON v2**
1. Salin enam JSON dari `docs/teknikal-edukasi/aset-contoh/` ke `assets/teknikal/` (nama file tetap), daftarkan di `pubspec.yaml`, perbarui `assets/teknikal/README.md`.
2. Model immutable v2 murni Dart (mis. `model_contoh_v2.dart`): halaman, kartu, grafik, bar, garis, pita, level, label, kotak, lingkaran, garis vertikal, panel bawah. Parser ketat dengan pola galat yang sama dengan v1.
3. Validasi: `versi == 2`; `subTab` dikenal; id unik; bar 5 angka dengan high ≥ max(o,c) dan low ≤ min(o,c); semua indeks di dalam rentang bar; panjang `acuan` = panjang `bar`; `skalaLog > 0`; `tinggiHarga`, `tinggiVolume` > 0; nama `indikator` dikenal (tabel 2.1) atau null; `warna` dikenal.
4. Tes: enam aset ter-parse dengan jumlah kartu 10, 10, 14, 10, 10, 8; MTF tiap kartu dua grafik; JSON rusak menghasilkan galat jelas.

**tk16: logika dan paritas**
1. `hitungIndikatorV2(nama, grafik)` memanggil fungsi `lib/core/indikator` (tabel 2.1) atas `barPemanasan + bar` lalu memotong pemanasan. `bandWidth`, `persenB`, `gabungMingguan` sebagai fungsi murni baru.
2. Tes paritas: setiap deret ber-`indikator` (garis, pita, garisVolume, panelBawah.deret, panelBawah.batang) sama dengan `acuan`: posisi null sama, selisih ≤ 0,001 × max(1, |acuan|).
3. Tes S/R dan Fibo (bagian 2.2) dan tes mingguan (bagian 2.3).
4. Tes skala: untuk semua grafik di enam aset, y(high) dan y(low) setiap bar di dalam 0 sampai `tinggiHarga`.

**tk17: painter grafik v2**
1. `painter_grafik_v2.dart` sesuai bagian 3.2. Deret indikator yang digambar = hasil hitung app (tk16), bukan `acuan` (sama dengan v1). Garis level, miring, kotak, lingkaran, label dari JSON.
2. `shouldRepaint` hanya bila grafik atau ukuran berubah. Warna hanya lewat `ZyColors`. Painter v1 dan painter Utama tidak diubah.

**tk18: kartu, halaman, dan sub tab**
1. Kartu v2 (bagian 3.1), halaman v2 (label, judul, pengantar, tag DATA CONTOH, seksi, grid 2 kolom, panel Bukti, catatan kaki), keadaan memuat dan galat seperti v1.
2. Enam nilai `SubTabTeknikal` dan bilah tab (bagian 3.3). Sub tab lama tidak berubah.
3. Tes widget: tiap sub tab baru tampil dengan jumlah kartu benar, judul kartu pertama terlihat, tanpa overflow di 1440 dan 1100. Golden yang memuat bilah tab Teknikal boleh diperbarui hanya untuk perubahan ini; sebutkan di laporan.

**tk19: isi edukasi dan dokumen**
1. Tes isi edukasi diperluas ke enam aset: tanpa kata beli, jual, target, stop loss, entry, take profit di teks kartu; "DATA CONTOH" di pengantar; teks tidak kosong.
2. Perbaiki komentar header usang di `lib/core/indikator/sr_fibo.dart` ("Hitung dari RIWAYAT PENUH") tanpa mengubah logika (D6).
3. Perbarui `lib/features/teknikal/README.md` dan `docs/arsitektur.md` (format v2, painter v2, daftar sub tab).
4. Jalankan app di Windows, bandingkan tiap sub tab baru dengan artboard 7f sampai 7k (tangkapan layar ke Ikhsan). Catat perbedaan, jangan disembunyikan.

## 4a. Sesudah tk19

| Tahap | Isi |
|---|---|
| tk20 | Teks bertumpuk diperbaiki di generator (`gen_sr_fibo.py`: label level yang jaraknya < 11 px pindah sisi, label "Level ditembus" di kanan, "jendela 30 bar →" di atas; `gen_bav.py`: panel %B 100 px). |
| tk20b | Tata letak lebih lapang dan 3 kolom (bagian 3). Label "Level ditembus" dipendekkan menjadi "dulu resist · 3 sentuhan". |
| tk21, tk22 | Candlestick menampilkan bar sesudah pola (keputusan Ikhsan). Bentuk akhir: tiap kartu **21 bar**, pola di tengah (berakhir di indeks 10), lalu **10 bar sesudahnya** (indeks 11 sampai 20). Dua `kotak`: pola, lalu `sesudah: naik · konfirmasi`, `sesudah: turun · gagal`, atau `sesudah: datar`. 5 konfirmasi, 5 gagal, 4 datar adalah pilihan contoh, **bukan peluang**; bar sesudah pola rekaan generator. Prompt: `prompt-candlestick-sesudah-pola.md` (tk21) dan `prompt-candlestick-pola-tengah.md` (tk22). |

## 5. Hal terbuka
- Label 0% dan 100% Fibo mengikuti app (0% di ujung yang lebih baru), berbeda dengan Investing.com (D2, VERIFIKASI ke TradingView).
- Arti persilangan MA, istilah golden cross dan death cross, arti squeeze, dan definisi pola candlestick sudah diberi tanda di teks kartu bila belum diverifikasi.
- Cara gabung mingguan belum dicocokkan dengan Stockbit atau TradingView, terutama minggu berlibur. App belum punya chart mingguan untuk saham sungguhan.
- Ambang rasio volume 2,0 adalah USULAN app tanpa sumber.
- Migrasi Chart, Stoch RSI, MACD ke format v2: tidak di tahap ini.
