# Teknikal saham (sub tab Detail)

Sub tab "Teknikal saham" di Detail saham (tab keempat setelah Broker, Analisa, Fundamental). Menyimpulkan kondisi teknikal satu saham dari sembilan kategori dan hanya menampilkan yang cocok dengan harga saham itu. Edukatif: tanpa kata beli, jual, target, stop loss, entry, take profit, sinyal beli, dan sinyal jual, dan tanpa angka keberhasilan.

Spesifikasi: `docs/teknikal-per-saham/implementasi-teknikal-per-saham-2026-12-01.md`. Artboard 7l (halaman), 7m (status), 7n (keputusan D1 sampai D4, disetujui Ikhsan 1 Des 2026).

## Sumber dan aliran data

`dataChartProvider(kode)` (bar Detail, sampai 1.300 bar, volume dalam lembar) → `hitungTeknikalSaham(kode, bar, hariBursaTerakhir)` → `HasilTeknikalSaham` → adaptor grafik dan teks → kartu. Tidak ada kueri Supabase baru, tidak ada panggilan luar, tidak membaca `teknikal_terminal_daily` (PUTUSAN D2). Hasil di-memo per (kode, tanggal bar terakhir, hari bursa terakhir, jumlah bar).

## Berkas

| Berkas | Isi |
|---|---|
| `domain/model_hasil.dart` | Model hasil: kunci enum (bukan teks), `Cocok`, `TidakAda`, `DataKurang`, `Galat`, `Ringkasan`, `HasilTeknikalSaham` |
| `domain/aturan_umum.dart` | Bar minimum, keyakinan dari jumlah syarat, aturan tampil, tiga kondisi terbaik, status data |
| `domain/bantu_deret.dart` | Pembantu deret dan persilangan |
| `domain/kategori_indikator.dart` | Stoch RSI, MACD, MA20 dan MA50, Bollinger, S/R pivot, Fibonacci, Volume dan ATR |
| `domain/kategori_candlestick.dart` | 14 pola candlestick |
| `domain/kategori_bentuk_harga.dart` | Bentuk harga tahap 2 (sembilan bentuk) |
| `domain/hitung_teknikal_saham.dart` | Penyusun: satu fungsi murni, satu hasil S/R dibagi ke kartu S/R dan breakout |
| `teks/teks_teknikal.dart` | Semua teks tampil, Bahasa Indonesia, dipisah dari logika |
| `adaptor/adaptor_grafik.dart` | Hasil ke `GrafikContoh` dan `DeretGrafik` untuk `PainterGrafikV2` (tanpa painter baru) |
| `tampilan/` | Kartu kategori, tag arah, grafik kartu, halaman |
| `data_teknikal_saham.dart` | Penyedia dan memo |

`domain/`, `teks/`, dan `adaptor/` tidak mengimpor Flutter atau klien Supabase (dijaga tes).

## Aturan dan penanda

Semua aturan arah, ambang, dan pembagian syarat berstatus **USULAN** (aturan m) dan bertanda USULAN di komentar kode dan catatan kaki kartu, kecuali yang tertulis PUTUSAN di spesifikasi (D1 sampai D4).

- **Ringkasan (D1):** hitungan naik, turun, netral, data kurang, tidak ada, tanpa bobot dan skor. `TidakAda` punya hitungan sendiri "Tidak ada" (PUTUSAN 7 Des 2026, desktop dan Android) dan `Galat` dihitung data kurang (USULAN); total selalu sembilan.
- **Keyakinan pola (D3):** tinggi bila semua syarat terpenuhi, sedang bila kurang satu, rendah bila di bawahnya (tidak ditampilkan). Syarat inti wajib. Maksimal tiga kondisi per kartu: keyakinan lebih tinggi lebih dulu, lalu yang paling baru.
- **Arah kategori (USULAN):** Stoch RSI dari %K terhadap %D; MACD dari tanda histogram; MA dari posisi terhadap MA20 dan MA50; S/R dari posisi terhadap level (di antara netral, di atas semua naik, di bawah semua turun); Bollinger dan Fibonacci selalu netral; Volume dari rasio ke rata-rata 20 (>= 1,5 kali) dan warna candle; Candlestick dan Bentuk harga: searah itu, campuran netral.
- **Candlestick:** 14 pola, hanya yang berakhir di 5 bar terakhir. Batas body sangat kecil 5% dari rentang (USULAN, disetujui Ikhsan sebagai pilihan A, 2 Des 2026; spesifikasi menulis 10%, tetapi empat kartu edukasi punya body 9,1% sampai 9,4%).
- **Bentuk harga tahap 2:** uptrend, downtrend, pullback, breakout, gap, double dan triple top dan bottom. Breakout mencari level yang ditembus di daftar `support` dari satu hasil `hitungSupportResist` yang dibagi dengan kartu S/R; bila tidak ada di daftar, tidak terdeteksi. Puncak dan dasar memilih kombinasi pivot di dalam 60 bar (pilihan B1 Ikhsan, 2 Des 2026), bukan hanya pivot terakhir. Bentuk geometris (head and shoulders, wedge, triangle, flag, dan lain-lain) belum dikerjakan; kartu menulis catatan itu.
- **Status data:** `dimatikan`, `kosong`, `basi`, `sebagian`, `segar` (basi menang atas sebagian). Saklar `dimatikan` belum punya antarmuka pengaturan (app belum punya mekanisme pengaturan lokal); hanya parameter `teknikalSahamDimatikanProvider`.
- **Tata letak:** tinggi sub tab mengikuti isi (permintaan Ikhsan 3 Des 2026, menggantikan opsi A 420 px); halaman Detail yang menggulir. Tiga tab lain di Detail juga mengikuti isinya, tidak kurang dari 420 px. 3 kolom bila lebar isi >= 1100, 2 kolom >= 800, selain itu 1. Opsi B dan C belum diputuskan.

## Keterbatasan data

- Data akhir hari dari Yahoo; keterlambatan dan bar yang hilang mungkin ada.
- Split dan dividen belum diverifikasi (Q12): harga yang tidak disesuaikan bisa membuat gap dan pola palsu.
- Volume 0 atau suspensi: bar tanpa perdagangan diperlakukan sebagai bar nyata, tidak ditambal. Volume kosong di jendela 20 bar membuat rasio kosong ("-").
- Pola dideteksi dengan aturan tetap pada 60 bar; pola yang lebih panjang tidak terlihat. Bentuk puncak dan dasar tidak punya syarat kebaruan, jadi bentuk lama di dalam 60 bar tetap bisa tampil (double top dan double bottom sering ikut cocok di seri acak).
- Tabel tick IDX belum diverifikasi (Q11); harga ditampilkan sebagai bilangan bulat.
- Tidak ada backtest dan tidak ada angka keberhasilan.
- Kalender hari bursa di app memuat libur 2026 dan 2027 (spesifikasi bagian 10 menulis hanya 2026); sesudah 2027 status segar atau basi bisa keliru.
- Jumlah bar nyata per saham tidak diketahui tanpa kueri; kategori yang kurang dari bar minimumnya menjadi `DataKurang`.

## Berbeda dari spesifikasi

1. Model menyimpan kunci enum; teks (`nama`, label, kalimat) ada di `teks/`.
2. Batas body sangat kecil 5% (bukan 10%) dan puncak-dasar dari kombinasi pivot; keduanya disetujui Ikhsan.
3. Persilangan Stoch RSI, MACD, dan MA menjadi baris ukuran (bukan kondisi keempat), supaya maksimal tiga kondisi terjaga.
4. Histogram MACD (WI3, 30 Des 2026) digambar di kartu desktop dari garis nol ke atas dan ke bawah: adaptor membawanya di `GrafikKartu.histogram` dan `histogramSebelum`, lalu `GrafikKartuWidget` meneruskannya bersama parameter `gaya`. HP mengabaikan kedua field itu (WI9).
5. Kartu S/R memakai level swing app, bukan pivot klasik 7l; label tab "Teknikal saham" (D4), bukan "Teknikal" seperti di bilah 7l.
6. Sub tab ini mengikuti panjang isinya di dalam halaman Detail yang menggulir (tanpa batas bawah); tab Broker, Analisa, dan Fundamental mengikuti isinya, minimal 420 px.
