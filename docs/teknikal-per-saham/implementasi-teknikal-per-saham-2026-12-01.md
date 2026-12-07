# Implementasi sub tab "Teknikal saham" di Detail saham (1 Des 2026)

Sub tab baru di halaman Detail saham yang otomatis menyimpulkan kondisi teknikal tiap saham dari sembilan kategori, dan hanya menampilkan yang cocok dengan harga saham itu. Dokumen ini adalah spesifikasi untuk Claude CLI. Prompt siap tempel ada di `prompt-teknikal-per-saham.md` (folder yang sama).

| Artboard | File di kanvas | Isi |
|---|---|---|
| 7l | `TeknikalSaham.dc.html` | Tampilan penuh, contoh BBCA (DATA CONTOH): ringkasan, daftar kondisi aktif, sembilan kartu, tiga kolom |
| 7m | `TeknikalSahamStatus.dc.html` | Lima status, keyakinan pola (tinggi, sedang, rendah), tidak ada yang cocok, data kurang, galat, kapan menghitung ulang, peringatan edukatif |
| 7n | `TeknikalSahamPilihan.dc.html` | Keputusan D1 sampai D4 (sudah disetujui Ikhsan 1 Des 2026) |

Kanvas: https://claude.ai/artifact/5eusEmVVVYphToKiGd5cvg (baris Teknikal, di kanan 7k). Aturan tetap: `CLAUDE.md` (a sampai m).

Penanda: **PUTUSAN** (diputuskan Ikhsan), **USULAN** (pilihan Claude, belum disetujui; beri komentar "USULAN" di kode, aturan m), **PERLU DICEK** (belum dipastikan ke kode atau data; berhenti dan tanyakan, aturan i dan j).

> **Catatan kejujuran.** Dokumen ini ditulis tanpa membaca kode di laptop Ikhsan (akses folder `D:\PROJECT\zystock` ditolak di sesi desain). Semua nama fungsi, tanda tangan, token warna, dan struktur folder di bawah ini berasal dari dokumen proyek sebelumnya (`implementasi-sub-tab-baru-2026-11-27.md`, `desain-sr-pivot-fibo-2026-11-27.md`) dan ditandai PERLU DICEK. Prompt CLI memaksa pemeriksaan itu sebelum menulis kode.

---

## 0. Keputusan pokok

| Hal | Isi | Status |
|---|---|---|
| Nama sub tab | "Teknikal saham" (bukan "Teknikal", supaya tidak bentrok dengan tab atas edukasi). Catatan: mock 7l masih menulis "Teknikal" di bilah tab; yang dipakai di app "Teknikal saham". | PUTUSAN (D4) |
| Sumber hitungan | Dihitung di app dari `price_history` lewat fungsi `lib/core/indikator`. Tidak membaca `teknikal_terminal_daily`. | PUTUSAN (D2) |
| Ringkasan | Hitungan naik, turun, netral (plus data kurang) tanpa bobot dan tanpa skor. | PUTUSAN (D1) |
| Keyakinan pola | Dari jumlah syarat terpenuhi. Tinggi = semua, sedang = kurang satu, rendah = separuh. Ambang ini ikut disetujui. | PUTUSAN (D3) |
| Hanya yang cocok | Tiap kartu menampilkan hanya indikasi yang cocok dengan harga saham itu, bisa 1 sampai 3. Yang tidak cocok tidak ditampilkan dan tidak ada daftar lengkap. Keyakinan rendah tidak ditampilkan di mana pun. Bila tidak ada yang cocok: satu baris "tidak ada". Data kurang tampil sebagai status kartu. | PUTUSAN (1 Des) |
| Chart | Candle di tiap kartu, 60 bar harian terakhir (30 bar untuk Candlestick). | PUTUSAN (1 Des) |
| Detail saham | Tampilan dan perilaku Detail yang ada tidak diubah. Satu-satunya perubahan di file Detail: menambah satu entri sub tab. | PUTUSAN |
| Edukatif | Tanpa kata beli, jual, target, stop loss, entry, take profit, sinyal beli, sinyal jual. Tanpa angka keberhasilan. Peringatan tetap di bawah tab. | PUTUSAN (aturan proyek) |
| Arah per kategori | Lihat bagian 3. Seluruhnya USULAN dan tertulis di catatan kaki tiap kartu. | USULAN |
| Aturan deteksi pola | Ambang dan syarat di bagian 3 adalah heuristik buatan Claude, bukan definisi baku. | USULAN |

## 1. Bahan dan prasyarat

- Prasyarat kode: tk15 sampai tk19 (format JSON v2 dan painter grafik v2) sudah ada di cabang `fitur/tab-teknikal` PERLU DICEK. Bila `painter_grafik_v2.dart` belum ada, berhenti dan tanyakan; jangan menulis painter kedua.
- Cabang kerja: cabang baru dari `fitur/tab-teknikal` (usulan nama `fitur/teknikal-saham`). Jangan push.
- Slug edukasi: id kartu di `assets/teknikal/contoh_*.json` (mis. `uptrend`, `bullish-engulfing`). Setiap pola yang terdeteksi menyimpan slug yang sama supaya nanti bisa ditautkan ke kartu edukasinya (bagian 6.4).
- Rumus app yang dipakai ulang (nama dari dokumen lama, PERLU DICEK): `rsiWilder`, `stochRsi`, `macd`, `sma`, `bollinger`, `atrWilder`, `volumeVsRataRata` di `lib/core/indikator/indikator.dart`; `cariPivot`, `hitungSupportResist`, `hitungFibo` di `lib/core/indikator/sr_fibo.dart`.

## 2. Model hasil (Dart murni, tanpa Flutter)

Lokasi usulan: `lib/features/teknikal_saham/` (PERLU DICEK pola folder fitur lain, mis. `lib/features/detail/`, `lib/features/teknikal/`). Logika di `domain/`, tampilan di `tampilan/`. Semua kelas immutable dengan kesetaraan nilai.

### 2.1 Sembilan kategori (urutan tampil di 7l)

| Kunci | Judul kartu | Bar tampil | Slug edukasi (sub tab asal) |
|---|---|---|---|
| `bentukHarga` | Bentuk harga | 60 | `contoh_chart.json` |
| `stochRsi` | Stoch RSI 14·14·3·3 | 60 | `contoh_stoch_rsi.json` |
| `macd` | MACD 12·26·9 | 60 | `contoh_macd.json` |
| `candlestick` | Candlestick | 30 | `contoh_candlestick.json` |
| `ma` | MA20 dan MA50 | 60 | `contoh_ma.json` |
| `bollinger` | Bollinger 20, 2 | 60 | `contoh_bav.json` |
| `srPivot` | S/R pivot harian | 60 | `contoh_sr_pivot.json` |
| `fibo` | Fibonacci retracement | 60 | `contoh_fibo.json` |
| `volumeAtr` | Volume dan volatilitas | 60 | `contoh_bav.json` |

### 2.2 Tipe

```
enum ArahKondisi { naik, turun, netral }          // ▲ ▼ ◆
enum KeyakinanPola { tinggi, sedang, rendah }      // rendah tidak pernah sampai ke tampilan

class Syarat { String teks; bool terpenuhi; bool inti; }   // inti = wajib (bagian 2.4)

class KondisiTerdeteksi {
  String id;                 // slug edukasi bila ada, mis. "uptrend"; null bila tidak ada padanan
  String nama;               // teks tampil, mis. "Uptrend"
  ArahKondisi arah;
  KeyakinanPola? keyakinan;  // null untuk kondisi yang bukan pola (mis. posisi %K terhadap %D)
  List<Syarat> syarat;       // kosong untuk kondisi bukan pola
  List<Ukuran> ukuran;       // baris label-nilai di kartu, nilai sudah berupa angka mentah (diformat di tampilan)
  OverlayKartu overlay;      // apa yang digambar di chart: indeks bar, level, garis, lingkaran
}

sealed class HasilKategori {
  KategoriTeknikal kategori;
}
  Cocok(kondisi: List<KondisiTerdeteksi>, arahKategori: ArahKondisi)   // 1 sampai 3 kondisi
  TidakAda()                                                            // data cukup, tidak ada yang cocok
  DataKurang(butuh: int, punya: int)                                    // "9 dari 34 bar", nilai "-"
  Galat(pesan: String)                                                  // kartu berstatus kosong dengan kalimat

class HasilTeknikalSaham {
  String kode; DateTime tanggalBarTerakhir;
  StatusData status;                  // enum lima proyek (bagian 5)
  Map<KategoriTeknikal, HasilKategori> hasil;
  Ringkasan ringkasan;                // naik, turun, netral, dataKurang, tidakAda (PUTUSAN 7 Des)
  List<Bar> bar;                      // bar yang dipakai (untuk chart)
}
```

Nama enum status proyek PERLU DICEK (`segar`, `sebagian`, `basi`, `kosong`, `dimatikan`, CLAUDE.md aturan e). Pakai yang sudah ada; jangan buat enum baru.

### 2.3 Kecukupan data (bar minimum)

Semua angka adalah USULAN, kecuali dicatat lain. Jumlah bar `price_history` per saham baru belum diketahui (PERLU DICEK dan DILAPORKAN; izin kueri Supabase lewat MCP sudah HABIS, jadi cek lewat repositori app atau `docs/kontrak-data.md`, jangan membuat kueri sendiri).

| Kategori | Bar minimum | Alasan |
|---|---|---|
| Stoch RSI | 34 | 14 untuk RSI, 14 untuk jendela stokastik, dua SMA 3, sisa untuk pemanasan Wilder |
| MACD | 35 | EMA 26 plus sinyal 9 |
| MA20 dan MA50 | 50 | MA50 butuh 50 |
| Bollinger | 20 | |
| Volume dan ATR | 20 (ATR: 15 untuk nilai pertama) | `volumeVsRataRata` rata-rata 20; ATR nilai pertama di indeks 14 |
| S/R pivot | 7 (jendela 3 + 1 + 3), 150 bar bawaan app | |
| Fibonacci | 60 | |
| Candlestick | 10 (5 bar pola + konteks tren) | |
| Bentuk harga (tahap 2) | 60 | |

Riwayat yang dibaca: 60 bar tampil + pemanasan. Target pemanasan 60 bar lagi (jadi sekitar 120) supaya MA50 terisi di bar pertama yang tampil dan Wilder (RSI, ATR) sudah stabil. Bila kurang dari target: hitung dengan yang ada, jangan menambal. Kategori yang kurang dari minimumnya menjadi `DataKurang(butuh, punya)`.

Pakai penyedia data harga yang sudah dipakai chart Detail bila sudah memuat cukup bar (PERLU DICEK); jangan menambah kueri Supabase baru bila tidak perlu.

### 2.4 Aturan tampil dan keyakinan

- Tiap pola punya N syarat. Beberapa syarat bertanda **inti** (pola tidak bermakna tanpanya). USULAN: pola tampil bila semua syarat inti terpenuhi **dan** jumlah terpenuhi ≥ N − 1.
- Keyakinan: tinggi bila terpenuhi = N; sedang bila terpenuhi = N − 1; rendah bila di bawah itu (tidak ditampilkan). Dengan N = 4 ini sama dengan contoh 7m (4/4 tinggi, 3/4 sedang, 2/4 rendah). Untuk N = 3 dan N = 2, "rendah" praktis tidak muncul; itu disengaja.
- Maksimal 3 kondisi per kartu. Bila lebih dari 3 cocok: urutkan keyakinan (tinggi lebih dulu), lalu yang terjadi paling baru; ambil 3.
- Kondisi yang bukan pola (posisi %K terhadap %D, tanda histogram, posisi terhadap MA, dan sebagainya) tidak punya keyakinan atau syarat; selalu tampil bila datanya cukup.

## 3. Aturan per kategori

Semua ambang adalah USULAN kecuali tertulis lain. Semua perhitungan atas bar yang masih tertutup (bar terakhir = akhir hari, bukan bar berjalan).

### 3.1 Dasar bersama

- **Pivot:** pakai `cariPivot` bila sudah memenuhi definisi app (bar i adalah pivot tinggi bila `high[i]` lebih besar dari high semua bar dalam jendela di kirinya dan ≥ high di kanannya; jendela bawaan 3; PUTUSAN K10). Pivot baru diketahui 3 bar sesudahnya; pivot terakhir yang belum terkonfirmasi tidak dipakai.
- **Tren pembanding** (untuk konteks pola candle): "turun sebelum pola" bila close bar tepat sebelum pola < close lima bar sebelum itu; "naik sebelum pola" sebaliknya.
- Harga dibulatkan ke tick IDX hanya saat tampil, mengikuti utilitas tick yang ada (PERLU DICEK; jangan menulis tabel tick baru; Q11 belum diverifikasi).
- Volume: `price_history.volume` dalam LEMBAR, tampil dalam lot (1 lot = 100 lembar). Volume 0 (ada, nol) ditulis "0"; volume tidak ada ditulis "-" (aturan d).

### 3.2 Bentuk harga (bertahap)

**Tahap 2 (di prompt ini):** uptrend, downtrend, pullback, breakout, gap, double top, double bottom, triple top, triple bottom. Semua memakai 60 bar tampil.

| Pola (slug) | Arah | Syarat (inti ditandai *) |
|---|---|---|
| `uptrend` | naik | 1* dua pivot tinggi terakhir naik (HH); 2* dua pivot rendah terakhir naik (HL); 3 close di atas MA50; 4 MA20 di atas MA50 (N = 4, sama dengan 7m) |
| `downtrend` | turun | 1* dua pivot tinggi terakhir turun (LH); 2* dua pivot rendah terakhir turun (LL); 3 close di bawah MA50; 4 MA20 di bawah MA50 |
| `pullback` | naik | 1* ada uptrend struktur (syarat inti `uptrend` 1 dan 2 terpenuhi sebelum penurunan terakhir); 2* close turun ≥ 1 ATR14 dari pivot tinggi terakhir; 3 close masih di atas pivot rendah terakhir; 4 close masih di atas MA50 |
| `breakout` | naik | 1* close menembus level resist hasil `hitungSupportResist` dalam 3 bar terakhir (close sebelum menembus ≤ level, close menembus > level); 2* close terakhir masih di atas level; 3 volume bar tembus ≥ 1,5× rata-rata 20; 4 close terakhir ≥ 0,5% di atas level |
| `gap` | netral | 1* ada celah dalam 5 bar terakhir (naik: low bar > high bar sebelumnya; turun: high bar < low bar sebelumnya); 2 besar celah ≥ 0,5 × ATR14; 3 belum tertutup (harga sesudahnya belum kembali ke tepi celah) |
| `double-top` | turun | 1* dua pivot tinggi selisih ≤ 2%; 2* lembah di antaranya ≥ 3% di bawah rata-rata dua puncak; 3 jarak dua puncak ≥ 5 bar; 4 close terakhir di bawah puncak terendah |
| `triple-top` | turun | 1* tiga pivot tinggi dalam 2% (sesuai catatan awal); 2* dua lembah di antaranya ≥ 3% di bawah rata-rata puncak; 3 jarak antar puncak ≥ 5 bar; 4 close terakhir di bawah puncak terendah |
| `double-bottom`, `triple-bottom` | naik | cermin dari puncak (pivot rendah, lembah jadi puncak antara, close terakhir di atas dasar tertinggi) |

Catatan: breakout memakai level yang sama dengan kartu S/R; pakai satu hasil `hitungSupportResist` (harga acuan = close terakhir) yang dibagi, jangan hitung dua kali (pilihan A, disarankan Claude dan CLI, menunggu konfirmasi Ikhsan). Level yang ditembus dicari di daftar `support` hasil itu: level L dengan close sebelum penembusan ≤ L dan close terakhir > L. Keterbatasan: daftar support hanya maksimal 3 level (`maksLevel`); bila level yang ditembus tidak ada di daftar, breakout tidak terdeteksi (dilaporkan, bukan ditambal).

**Tahap 3 (BUKAN di prompt ini; TERBUKA):** `head-shoulders`, `inverted-head-shoulders`, `rising-wedge`, `falling-wedge`, `symmetrical-triangle`, `ascending-triangle`, `descending-triangle`, `rectangle`, `flag`, `pennant`, `rounding-bottom`, `cup-and-handle`. Bentuk geometris butuh pemasangan garis tren dan ambang kemiringan yang belum diputuskan. Saran urutan: Head & shoulders dan kebalikannya lebih dulu (contoh Ikhsan; kepala lebih tinggi dari dua bahu), lalu wedge dan triangle, terakhir flag, pennant, rounding bottom, dan cup and handle. Aturannya ditulis dan disetujui Ikhsan sebelum kode. Sampai itu, kartu Bentuk harga hanya menampilkan pola tahap 2; ini wajar karena "tidak ada yang cocok" adalah keadaan yang sah, tetapi catat di kartu bahwa daftar pola yang dideteksi belum lengkap (bagian 4.3).

**Uji silang pada data edukasi:** tiap detektor tahap 2 diuji pada 60 sampai 80 bar kartu edukasi sesuai slug-nya (bagian 7). Hasil kartu lain dilaporkan sebagai matriks silang, bukan dipaksa nol.

### 3.3 Stoch RSI 14·14·3·3

- `%K`, `%D` dari `stochRsi` (K dan D memakai SMA; sudah dicocokkan dengan TradingView).
- Kondisi: posisi `%K` terhadap `%D` (di atas, di bawah, sama) dan zona (`%K` > 80, antara 20 dan 80, < 20).
- Persilangan terakhir: `%K` memotong `%D` ke atas atau ke bawah, ditampilkan hanya bila terjadi dalam 5 bar terakhir (USULAN; "hari ini", "2 hari lalu"). Di luar itu baris persilangan tidak ditampilkan.
- Arah kategori: `%K` di atas `%D` → naik; di bawah → turun; sama → netral. Zona tidak mengubah arah (USULAN).
- Tidak ada label "bullish kuat/sedang/lemah". Itu adalah kekuatan divergensi di tab edukasi dan divergensi BELUM masuk tahap ini (bagian 8, tahap lanjutan).

### 3.4 MACD 12·26·9

- Dari `macd` (benih EMA = SMA).
- Kondisi: MACD di atas atau di bawah sinyal; histogram = MACD − sinyal, "membesar" bila |h| bar ini > |h| bar sebelumnya, selain itu "mengecil"; posisi MACD terhadap nol; persilangan MACD-sinyal dalam 5 bar terakhir.
- Arah kategori: tanda histogram (> 0 naik, < 0 turun, 0 netral) (USULAN).
- MACD selalu tertinggal dari harga; kalimat itu ada di catatan kaki.

### 3.5 Candlestick

Dideteksi pada 5 bar terakhir; yang tampil hanya pola yang BERAKHIR di salah satu dari 5 bar itu, dengan tanggal bar akhir pola ("25 Nov"). Notasi: `r = high − low`, `b = |close − open|`, `a = high − max(open, close)` (bayangan atas), `w = min(open, close) − low` (bayangan bawah). Bar dengan `r = 0` dilewati. Semua ambang USULAN dan belum diverifikasi ke sumber; kartu edukasi (14 pola) sudah menandai definisi yang belum diverifikasi.

| Pola (slug) | Syarat |
|---|---|
| `doji` (netral) | b ≤ 0,1 r |
| `spinning-top` (netral) | 0,1 r < b ≤ 0,3 r, a ≥ b, w ≥ b |
| `marubozu` (arah = warna candle) | b ≥ 0,9 r |
| `hammer` (naik) | turun sebelum pola; w ≥ 2 b; a ≤ 0,1 r; b ≥ 0,1 r |
| `hanging-man` (turun) | bentuk hammer, naik sebelum pola |
| `inverted-hammer` (naik) | turun sebelum pola; a ≥ 2 b; w ≤ 0,1 r; b ≥ 0,1 r |
| `shooting-star` (turun) | bentuk inverted hammer, naik sebelum pola |
| `bullish-engulfing` (naik) | bar t−1 turun (close < open); bar t naik; open_t ≤ close_{t−1}; close_t ≥ open_{t−1}; b_t > b_{t−1}; turun sebelum pola (N = 4 dengan tren, sama dengan "4/4" di 7l; inti = hubungan menelan) |
| `bearish-engulfing` (turun) | cermin, naik sebelum pola |
| `harami` (naik bila bar t−1 turun, turun bila bar t−1 naik) | body bar t di dalam body bar t−1, b_t < b_{t−1}, b_{t−1} ≥ 0,5 r_{t−1} |
| `morning-star` (naik) | bar t−2 turun dengan b ≥ 0,6 r; bar t−1 b ≤ 0,3 r dan bodinya di bawah close bar t−2; bar t naik, close_t di atas titik tengah body bar t−2 |
| `evening-star` (turun) | cermin |
| `three-white-soldiers` (naik) | tiga bar naik berurutan; tiap close lebih tinggi dari sebelumnya; tiap open di dalam body bar sebelumnya; tiap b ≥ 0,5 r; a ≤ 0,3 b |
| `three-black-crows` (turun) | cermin |

Bila beberapa pola cocok pada bar akhir yang sama, tampilkan yang syarat intinya paling banyak, maksimal 3 kondisi per kartu. Arah kategori: bila semua kondisi searah, arah itu; bila campuran, netral (USULAN). Konfirmasi bar sesudahnya tidak dinilai (kalimat itu sudah ada di 7l).

### 3.6 MA20 dan MA50

- `sma` 20 dan 50 atas close.
- Kondisi: posisi close terhadap MA20 dan MA50 (di atas keduanya, di bawah keduanya, di antara); jarak close ke MA20 dalam persen (+2,3%); MA20 terhadap MA50 (searah bila MA20 > MA50 dan close > MA20, dan seterusnya; cukup tulis "MA20 di atas MA50" atau "di bawah").
- Persilangan MA20 dan MA50 dalam 10 bar terakhir ditampilkan sebagai baris tambahan bila ada (USULAN; istilah golden cross dan death cross tidak dipakai karena belum diverifikasi).
- Arah kategori: di atas keduanya → naik; di bawah keduanya → turun; selain itu netral.

### 3.7 Bollinger 20, 2

- `bollinger` (simpangan baku populasi, USULAN yang belum diverifikasi ke sumber; sudah ada catatan itu di 7l).
- Kondisi: posisi `%B` = (close − bawah) ÷ (atas − bawah): ≥ 1 "di atas pita atas", ≥ 0,8 "dekat pita atas", ≤ 0 "di bawah pita bawah", ≤ 0,2 "dekat pita bawah", selain itu "dekat tengah pita". Ukuran: pita atas, tengah, bawah; jarak close ke tengah (%); lebar pita (atas − bawah) ÷ tengah (%).
- Arah kategori: **selalu netral** (USULAN). Pita menggambarkan sebaran harga, bukan arah. Konsekuensi: kategori ini selalu menyumbang satu hitungan netral bila datanya cukup.
- Squeeze dan berjalan di pita atas tidak masuk tahap ini (bagian 8).

### 3.8 S/R pivot

- Pakai `hitungSupportResist` dengan parameter bawaan app (riwayat 150, jendela 3, gabung 1%, maks 3 level) PERLU DICEK. Harga acuan = close bar terakhir.
- Kondisi: level resist terdekat di atas dan support terdekat di bawah, masing-masing dengan jarak (%) dan jumlah sentuhan (jumlah pivot dalam level, bukan jumlah harga menyentuh).
- Arah kategori: ada support dan resist → netral ("di antara S1 dan R1"); tidak ada resist di atas (harga di atas semua level) → naik; tidak ada support di bawah → turun; tidak ada level sama sekali → `TidakAda` (USULAN).
- **Ketidakcocokan 7l (harus dilaporkan Ikhsan).** Kartu S/R di 7l memakai pivot klasik (P, R1, S1 dari H, L, C bar sebelumnya) dan catatannya "metode lain belum dipilih". Tab edukasi sudah memuat kartu `pivot-point-klasik-bukan-yang-dipakai-app`, dan app sudah memakai level S/R dari pivot swing (`hitungSupportResist`). Spesifikasi ini mengikuti **app**, bukan 7l: label di kartu "Support terdekat" dan "Resist terdekat" dengan jumlah sentuhan, bukan "S1/R1/Pivot". Artboard 7l perlu diperbaiki (bagian 9).

### 3.9 Fibonacci retracement

- Pakai `hitungFibo` dengan parameter bawaan app (3 gerakan terakhir antar pivot, gerakan ≥ 4%, dipilih selisih mutlak terbesar) PERLU DICEK.
- **Ketidakcocokan 7l.** Catatan kaki 7l menulis "aturan pemilihan ayunan belum dibuat". Padahal aturannya sudah ada di app dan di kartu edukasi `memilih-gerakan` dan `tanpa-gerakan-4`. Spesifikasi ini memakai aturan app.
- Bila tidak ada gerakan ≥ 4%, `hitungFibo` jatuh ke high dan low rentang. Untuk sub tab ini: **tidak dipakai**; kategori menjadi `TidakAda` ("hanya yang cocok", USULAN).
- Kondisi: ayunan (ujung awal → ujung akhir, dengan tanggal), harga sekarang terhadap ayunan, level terdekat dan jaraknya, posisi di antara dua level ("antara 0% dan 23,6%"). Label 0% di ujung yang lebih baru (mengikuti app, D2 dokumen S/R & Fibo).
- Arah kategori: **selalu netral** (USULAN). Level bisa berubah bila jendela berubah; kalimat itu ada di catatan kaki.

### 3.10 Volume dan ATR

- `volumeVsRataRata` (rata-rata 20 termasuk bar itu) dan `atrWilder` 14.
- Ukuran: volume bar terakhir (lot), rata-rata 20 hari (lot), ATR14 dan ATR sebagai persen dari close.
- Arah: rasio ≥ 1,5 dan close > open → naik; rasio ≥ 1,5 dan close < open → turun; selain itu netral (USULAN; ambang 1,5 tanpa sumber, beda dengan 2,0 di kartu edukasi `volume-2-rata-rata` yang juga USULAN).
- Volume rata-rata 0 → rasio "-" (bukan 0).

## 4. Ringkasan, daftar kondisi aktif, dan teks

### 4.1 Ringkasan (D1)
- Hitung per kategori: arah kategori (3.2 sampai 3.10) lalu jumlahkan: naik, turun, netral, data kurang.
- `TidakAda` diberi chip sendiri **"Tidak ada"**, tidak dihitung netral (PUTUSAN Ikhsan 7 Des 2026). Total naik + turun + netral + data kurang + tidak ada = 9. Prinsip: tanda teknikal hanya tampil bila memang ada; tidak ada yang dipaksakan. Tanpa label "bagus" atau "buruk"; pembeda tetap keyakinan dan arah (PUTUSAN 7 Des). Berlaku juga di Android.
- Tidak ada bobot, tidak ada skor, tidak ada kata "bullish/bearish" pada ringkasan.
- Kategori berstatus galat dihitung "data kurang".

### 4.2 Daftar "Kondisi yang aktif sekarang"
Satu baris per kategori yang `Cocok` (judul kondisi utama, tanda ▲ ▼ ◆). Kategori `TidakAda`, `DataKurang`, dan `Galat` tidak muncul di daftar.

> **Ketidakcocokan 7l.** Daftar di artboard 7l memuat 7 baris, sedangkan chip menulis 5 naik, 1 turun, 3 netral (total 9). Baris Candlestick (naik) dan Fibonacci (netral) tidak ada di daftar. Di app daftar dibuat dari data, jadi tidak terjadi, tetapi artboard perlu diperbaiki.

### 4.3 Teks tetap
- Peringatan di bawah tab (7m): "Edukatif, bukan saran investasi. Pola dan indikator dihitung dari harga harian dengan aturan tetap, bisa keliru, dan tidak diuji ke hasil nyata di halaman ini." plus baris tentang kata yang tidak dipakai.
- Kartu Bentuk harga: tambahkan satu kalimat bahwa daftar pola yang dideteksi belum mencakup bentuk geometris (wedge, triangle, flag, dan sejenisnya) sampai tahap 3 selesai. Hapus kalimat itu setelah tahap 3.
- Catatan kaki tiap kartu: tuliskan aturan arahnya dan tanda USULAN, sama dengan 7l.

## 5. Status data (satu enum proyek)

| Status | Kondisi (USULAN) | Tampilan (7m) |
|---|---|---|
| `segar` | Tanggal bar terakhir = hari bursa terakhir | Semua kategori dihitung |
| `sebagian` | Ada kategori `DataKurang` tetapi bukan semuanya | Kartu kurang data menulis "n dari m bar", nilainya "-"; kartu lain normal |
| `basi` | Bar terakhir tertinggal ≥ 1 hari bursa dari hari bursa terakhir (ambang PERLU DICEK: pakai pembantu yang sama dengan panel lain) | Kartu diredupkan, tiap kartu menulis tanggal hitungnya |
| `kosong` | Semua kategori `DataKurang`, atau galat memuat data | Kartu menulis butuh berapa bar; galat tampil sebagai kalimat dalam kartu kosong, BUKAN status baru |
| `dimatikan` | Sub tab dimatikan lewat Pengaturan | Tab redup, tidak menghitung apa pun. Saklar pengaturan: USULAN; bila app belum punya mekanisme pengaturan lokal untuk fitur, jangan membuatnya di tahap ini, sediakan parameter dan tampilan saja (PERLU DICEK) |

- Hari bursa terakhir: pakai pembantu kalender yang sudah ada di app (PERLU DICEK); jangan membuat kalender libur baru.
- Menghitung ulang: sekali per hari bursa setelah bar akhir hari saham itu masuk. Memoisasi per (kode, tanggal bar terakhir). Bar yang masih berjalan tidak dipakai.
- Nol dan "-" dibedakan tegas (aturan d), mengikuti 7m.

## 6. Tampilan (tahap Bagian B)

### 6.1 Susunan halaman (7l)
Dari atas: tag status + tanggal, panel Rangkuman (judul, empat chip hitungan, kalimat "tanpa bobot dan tanpa skor", daftar kondisi aktif, kalimat edukatif), lalu sembilan kartu dalam 3 kolom (di lebar sempit turun ke 2 lalu 1 kolom; USULAN breakpoint 1100 dan 800). Bagian kartu: judul kategori + tag arah kondisi utama, chart, baris label-nilai (sama dengan 7l), catatan kaki. Peringatan tetap di bawah.

### 6.2 Chart tiap kartu: pakai ulang painter grafik v2
- Jangan menulis painter baru. Bangun adaptor murni `HasilKategori → GrafikV2` (model v2 dari tk15) dan gambar dengan `painter_grafik_v2.dart` (tk17). Garis, pita, `garisLevel`, `label`, `lingkaran`, `kotak`, dan `panelBawah` yang dibutuhkan semuanya sudah ada di format v2 (PERLU DICEK konstruktor model bisa dipakai dari kode, bukan hanya dari parser JSON).
- Deret yang digambar = hasil hitung app (nilai nyata), bukan `acuan` JSON.
- **Skala harga.** Edukasi memakai skala log tetap. Saham sungguhan butuh skala mengikuti data: `tengahLog = (ln(highMaks) + ln(lowMin)) / 2`, `skalaLog` dipilih sehingga rentang mengisi tinggi grafik dengan 6% ruang atas dan bawah (USULAN). Level (S/R, Fibonacci) di luar rentang tampilan tidak digambar dan disebut di teks ("1 level di luar tampilan").
- Panel: Stoch RSI dan MACD memakai `panelBawah` (garis 20 dan 80 untuk Stoch RSI; histogram batang untuk MACD); Volume memakai blok volume di bawah harga; kartu lain tanpa panel bawah.
- Candlestick: 30 bar, tinggi grafik lebih besar (mengikuti 7l).
- Ikon tag arah: ▲ ▼ ◆ bersama warna dan teks (aturan f); warna hanya lewat `ZyColors` (PERLU DICEK nama token).

### 6.3 Aksesibilitas
`ExcludeSemantics` pada kanvas chart, `Semantics(label: ...)` per kartu berisi judul, kondisi utama, dan arah dalam kata. Sub tab dapat dipilih dengan keyboard. Scrollbar disembunyikan (aturan h).

### 6.4 Tautan ke edukasi (tahap lanjutan)
Setiap `KondisiTerdeteksi.id` sudah menyimpan slug kartu edukasi. Tautan ("Pelajari: Uptrend") belum ada di 7l; tidak ditambahkan sebelum Ikhsan menyetujui desainnya (bagian 9).

### 6.5 Detail saham
Tambah satu sub tab "Teknikal saham" ke `TabDetail` (Broker, Analisa, Fundamental). Menurut cek CLI 1 Des (bagian 11), ini bukan hanya satu baris enum: `AreaTabDetail` butuh satu cabang `switch` baru. Selain itu tidak ada perubahan di Detail. Bila menambah entri mengubah golden atau tes Detail yang ada, sebutkan dan jangan memperbarui golden di luar perubahan itu.

**Masalah tinggi (TERBUKA, putuskan sebelum Bagian B):** isi `TabDetail` setinggi tetap 420 px. Halaman 7l (ringkasan plus sembilan kartu, 1440 × 1600 di artboard) tidak muat tanpa digulir di area sekecil itu. Pilihan ada di bagian 9, butir 6.

## 7. Tes

- **Fixture sendiri:** deret harga buatan tangan (kecil, mudah dibaca) untuk setiap aturan: satu kasus cocok, satu kasus tidak cocok, satu kasus tepat di ambang, untuk setiap pola dan setiap kategori.
- **Fixture edukasi:** gunakan bar dari aset di `assets/teknikal/` (parser tk15). Candlestick: untuk tiap dari 14 kartu, jalankan detektor atas bar sampai akhir pola (bar sesudah pola dibuang; batas pola dari `kotak` kartu, PERLU DICEK) dan harapkan pola kartu itu terdeteksi. Bentuk harga tahap 2: jalankan detektor atas seluruh deret kartu slug-nya dan harapkan terdeteksi. Bila gagal: **jangan ubah ambang demi lulus tanpa melapor**; laporkan kartu, syarat yang gagal, dan nilainya. Hasil silang (pola lain yang ikut terdeteksi di kartu itu) dilaporkan sebagai matriks, tidak dipaksa nol.
- **Kecukupan data:** tiap kategori pada n = minimum − 1 menjadi `DataKurang(butuh, punya)`, pada n = minimum tidak. Hasil `DataKurang` tidak pernah memuat angka tebakan.
- **Keyakinan:** 4/4 tinggi, 3/4 sedang, 2/4 tidak tampil; syarat inti tidak terpenuhi → tidak tampil walaupun jumlah ≥ N − 1.
- **Maksimal 3** kondisi per kartu dan urutannya.
- **Ringkasan:** hitungan dari hasil kategori; `TidakAda` ikut netral; galat ikut data kurang; total selalu 9.
- **Status:** lima status dari kombinasi tanggal dan kecukupan data.
- **Teks:** tidak memuat beli, jual, target, stop loss, entry, take profit, sinyal beli, sinyal jual (periksa semua string hasil dari seluruh fixture); format angka Indonesia (titik ribuan, koma desimal, minus "−"); "0" dan "-" benar; volume dalam lot.
- **Konsistensi dengan fungsi app:** nilai %K, %D, MACD, sinyal, histogram, MA, Bollinger, ATR di hasil sama dengan keluaran fungsi `lib/core` atas bar yang sama.
- **Widget:** tiap status tampil dengan benar; kartu `TidakAda` dan `DataKurang`; tanpa overflow di 1440 dan 1100; judul kartu terlihat; sub tab "Teknikal saham" terpilih dari Detail.
- **Tanpa Supabase:** logika domain tidak mengimpor Flutter atau klien Supabase (tes impor statis atau pemeriksaan manual).

## 8. Tahap lanjutan (BUKAN di prompt ini)

Masing-masing butuh keputusan atau desain tambahan dari Ikhsan:

| Tahap | Isi | Yang dibutuhkan lebih dulu |
|---|---|---|
| Bentuk geometris | Head & shoulders, inverse, wedge, triangle, rectangle, flag, pennant, rounding bottom, cup and handle | Aturan pemasangan garis tren dan ambang, disetujui Ikhsan; fixture dari kartu edukasi |
| Divergensi | Divergensi biasa dan tersembunyi pada Stoch RSI dan MACD (kekuatan "kuat/sedang/lemah" seperti di edukasi) | Desain baris divergensi di kartu 7l (belum ada) dan definisi kekuatan |
| Kondisi tambahan | Squeeze dan pita melebar (Bollinger), berjalan di pita atas, persilangan MA, sentuhan level | Desain baris di kartu |
| Harian dan mingguan, rentang 52 minggu, gap yang belum tertutup, MA200 | Usulan "dan lain-lain" di 7n | MA200 butuh 200 bar; persetujuan Ikhsan |
| Tautan ke edukasi | Tautan per pola ke kartu edukasinya | Desain tautan; dukungan rute dalam app |
| Saklar pengaturan | Mematikan sub tab | Mekanisme pengaturan lokal |

## 9. Hal terbuka untuk Ikhsan

1. Perbaiki artboard 7l: kartu S/R (pakai level swing app, bukan pivot klasik), catatan kaki Fibonacci, daftar kondisi aktif yang belum memuat Candlestick dan Fibonacci, dan label tab "Teknikal saham". Claude bisa mengerjakannya di kanvas bila Ikhsan setuju.
2. ~~`TidakAda` dihitung netral atau diberi chip sendiri?~~ SELESAI 7 Des: chip sendiri "Tidak ada" (bagian 4.1).
3. Arah Bollinger dan Fibonacci selalu netral, arah ringkasan Stoch RSI (posisi %K terhadap %D), MACD (tanda histogram), dan Volume (≥ 1,5× searah candle): semua USULAN, belum disetujui.
4. Tahap geometris, divergensi, dan tautan edukasi: kapan dan dalam urutan apa.
5. Jumlah bar `price_history` per saham baru dan isi `teknikal_terminal_daily`: belum diketahui; CLI melaporkan dari kode, tanpa kueri Supabase.

6. Tinggi isi `TabDetail` tetap 420 px (bagian 6.5). Pilihan: (A) tetap di 420 px dengan gulir sendiri, kartu satu kolom dan ringkasan ringkas; (B) isi sub tab ini lebih tinggi daripada tab lain; (C) sub tab hanya menampilkan ringkasan dan daftar kondisi aktif, dengan tombol membuka tampilan penuh 7l sebagai halaman terpisah. Claude menyarankan C bila 420 px tidak bisa diubah tanpa menyentuh tab lain, karena sembilan kartu bergambar tidak nyaman di 420 px. Ini mengubah 7l, jadi perlu persetujuan Ikhsan dan artboard baru.
7. Cabang asal: repo lokal ada di `coba/zoom-tampilan` (5 commit zoom dan scrollbar yang tidak ada di `fitur/tab-teknikal`). Bagian A hanya logika murni, jadi bisa dari `fitur/tab-teknikal`; putuskan sebelum Bagian B apakah zoom ikut.

## 10. Keterbatasan data (tulis di README fitur)

- Data akhir hari dari Yahoo; keterlambatan dan bar yang hilang mungkin ada.
- Split dan dividen belum diverifikasi (Q12): harga yang tidak disesuaikan bisa membuat gap dan pola palsu.
- Volume 0 atau suspensi: bar tanpa perdagangan bisa memotong indikator; perlakukan sebagai bar nyata, jangan ditambal.
- Pola dideteksi dengan aturan tetap pada 60 bar; pola yang lebih panjang tidak terlihat.
- Tidak ada backtest dan tidak ada angka keberhasilan di fitur ini.
- Kalender hari bursa di app hanya memuat libur 2026; setelah itu status segar atau basi bisa keliru (lihat bagian 11).

## 11. Hasil cek kode (laporan CLI, 1 Des 2026, repo lokal)

Semua fakta di bawah dari pembacaan kode oleh CLI, bukan dari saya. Mengganti penanda PERLU DICEK di bagian terkait.

| Hal | Hasil |
|---|---|
| Prasyarat | tk15 sampai tk19, model v2, `painter_grafik_v2.dart` ada di `fitur/tab-teknikal` |
| Tanda tangan | `sma(nilai, n)` List<double>→List<double?>; `rsiWilder(nilai, [n=14])`; `stochRsi(nilai, {14,14,3,3})`→`StochRsiHasil{k, d}`; `macd(nilai, {12,26,9})`→`MacdHasil{garis, sinyal, histogram}`; `bollinger(nilai, {n=20, k=2})`→`BollingerHasil{tengah, atas, bawah}`; `atrWilder(tinggi, rendah, tutup, [n=14])`; `volumeVsRataRata(volume, [n=20])`; `cariPivot(high, low, {jendela=3, mulai=0})`→List<Pivot>; `hitungSupportResist(high, low, hargaAcuan, {3, 150, 0.01, maksLevel=3, sertakanRentang=false})`→`HasilSr{support, resist}`; `hitungFibo(high, low, {3, 150, 0.04})`→`HasilFibo?` dengan `dariPivot`. Semua deret sejajar masukan, null bila data belum cukup |
| Definisi dan parameter | Pivot, S/R, Fibonacci sama dengan bagian 3.1, 3.8, 3.9. `dariPivot == false` dipakai untuk menghasilkan `TidakAda` pada Fibonacci |
| Enum status | `FreshnessStatus` di `lib/core/status/freshness_status.dart` |
| Hari bursa | `hariBursaSeharusnya(sekarang)` di `lib/core/status/sumber_status.dart`; `selisihHariBursa` di `lib/core/berita/hari_bursa.dart`. Kalender libur hanya 2026 |
| Bar di Detail | `dataChartProvider(kode)` meminta 1.300 bar (`jumlahBarChart`), termasuk volume (lembar, bisa null); bar dengan OHLC tidak lengkap dibuang. Jumlah bar nyata per saham belum diketahui (tanpa kueri) |
| Format dan warna | `formatInt`, `formatDesimal`, `formatTanda`, `formatPersen`, `formatHarga`, `formatLot`; `tickSize`, `bulatkanKeTick` (tabel tick belum diverifikasi, Q11); `ZyColors` |
| Fixture edukasi | 14 kartu candlestick punya 21 bar dan `kotak` pertama berakhir di indeks 10 (batas pola); `contoh_chart.json` punya 60 bar |
| `desain-sr-pivot-fibo-2026-11-27.md` | tidak ada di repo (tidak menghambat) |
| TabDetail | isi setinggi tetap 420 px; menambah entri butuh satu cabang `switch` di `AreaTabDetail` |
