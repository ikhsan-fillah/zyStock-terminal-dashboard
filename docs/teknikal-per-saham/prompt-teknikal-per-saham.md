# Prompt sub tab "Teknikal saham" di Detail saham (1 Des 2026)

Cara pakai:
1. Pastikan tk15 sampai tk19 (format JSON v2 dan painter grafik v2) sudah dikomit di cabang `fitur/tab-teknikal`. Bila belum, jalankan dulu `docs/teknikal-edukasi/prompt-sub-tab-baru.md`; prompt ini bergantung padanya.
2. Salin `implementasi-teknikal-per-saham-2026-12-01.md` dan file ini dari folder proyek (`zystock/teknikal-per-saham/`) ke `D:\PROJECT\zystock\zyStock-terminal-dashboard\docs\teknikal-per-saham\`.
3. Buka terminal di folder repo, jalankan `claude`, tempel **Bagian A**. Setelah laporannya beres dan Ikhsan membacanya, tempel **Bagian B** di sesi yang sama atau sesi baru.

Bagian A tidak mengubah tampilan (model, logika, tes). Bagian B menambah adaptor, kartu, halaman, dan satu entri sub tab di Detail.

Dokumen ini ditulis tanpa membaca kode di laptop. Semua nama fungsi dan file ditandai PERLU DICEK; bagian CEK SEBELUM KODE memaksa pemeriksaannya.

---

## Bagian A (ts01 sampai ts05)

```
Sub tab baru "Teknikal saham" di Detail saham: tambah model, logika deteksi, dan tes untuk sembilan kategori teknikal otomatis per saham. Desainnya artboard 7l, 7m, 7n di kanvas; keputusan D1 sampai D4 sudah disetujui Ikhsan 1 Des 2026. Buat cabang baru fitur/teknikal-saham dari fitur/tab-teknikal.

PATH FILE (dari akar repo, baca persis di path ini; bila tidak ada, berhenti dan tanyakan, jangan mencari atau menebak file lain):
- docs/teknikal-per-saham/implementasi-teknikal-per-saham-2026-12-01.md  (spesifikasi utama)
- docs/teknikal-per-saham/prompt-teknikal-per-saham.md  (prompt ini)

BACA DULU:
1. CLAUDE.md
2. docs/teknikal-per-saham/implementasi-teknikal-per-saham-2026-12-01.md (baca SELURUHNYA dari path ini sebelum menulis kode; ini spesifikasi utama, termasuk penanda PUTUSAN, USULAN, PERLU DICEK)
3. docs/teknikal-edukasi/implementasi-sub-tab-baru-2026-11-27.md bagian 2 dan 3 (format v2, rumus indikator)
4. docs/teknikal-edukasi/desain-sr-pivot-fibo-2026-11-27.md bagian 2 (aturan S/R dan Fibo), bila ada di repo
5. lib/core/indikator/indikator.dart dan sr_fibo.dart, lib/features/teknikal/ (model v2, painter v2), lib/features/detail/ (daftar sub tab dan sumber data harga), docs/kontrak-data.md

CEK SEBELUM KODE (berhenti dan laporkan bila beda, aturan i dan j; jangan menebak):
- Cabang fitur/tab-teknikal berisi model JSON v2 dan painter_grafik_v2.dart (tk15 sampai tk19). Bila tidak, berhenti.
- Tanda tangan (jenis masukan dan keluaran) fungsi: rsiWilder, stochRsi, macd, sma, bollinger, atrWilder, volumeVsRataRata, cariPivot, hitungSupportResist, hitungFibo. Catat di laporan. Bila ada yang tidak ada atau berbeda dari spesifikasi bagian 1 dan 3, berhenti.
- cariPivot: jendela bawaan 3 dan definisi pivot sama dengan bagian 3.1 spesifikasi. hitungSupportResist dan hitungFibo: parameter bawaan (riwayat 150, gabung 1%, gerakan minimal 4%, 3 gerakan terakhir) sama dengan bagian 3.8 dan 3.9.
- Nama enum status proyek (segar, sebagian, basi, kosong, dimatikan) dan pembantu "hari bursa terakhir"; catat lokasinya. Bila pembantu itu tidak ada, jangan membuat kalender libur baru: berhenti dan tanyakan.
- Bagaimana Detail memuat bar harga (penyedia, jumlah bar yang diminta, apakah termasuk volume). Catat berapa bar yang dimuat sekarang. Jangan membuat kueri Supabase; izin kueri MCP sudah habis (CLAUDE.md).
- Utilitas format angka Indonesia, pembulatan tick IDX, dan token warna ZyColors. Catat namanya.
- git status: yang wajar hanya file baru di docs/teknikal-per-saham/. Selain itu berhenti dan tanya.

TUGAS (satu commit kecil per tahap, pesan "tsNN: ringkasan"):
ts01 "ts01: model hasil, kecukupan data, status, ringkasan": bagian 2 dan 4 dan 5 spesifikasi. Dart murni di lib/features/teknikal_saham/domain/. Model immutable (ArahKondisi, KeyakinanPola, Syarat, KondisiTerdeteksi, HasilKategori sealed: Cocok/TidakAda/DataKurang/Galat, HasilTeknikalSaham, Ringkasan). Tabel bar minimum bagian 2.3. Fungsi status (lima status, pakai enum proyek yang ada) dan ringkasan (TidakAda punya hitungan sendiri "Tidak ada", PUTUSAN 7 Des; galat dihitung data kurang; total selalu 9). Tes.
ts02 "ts02: kategori indikator": bagian 3.3, 3.4, 3.6, 3.7, 3.8, 3.9, 3.10 (Stoch RSI, MACD, MA20 dan MA50, Bollinger, S/R, Fibonacci, Volume dan ATR). Panggil fungsi lib/core/indikator, jangan menulis ulang rumus. Hanya yang cocok, aturan arah per kategori, kecukupan data per kategori. Fibonacci: bila tidak ada gerakan 4%, hasilnya TidakAda (jangan memakai fallback rentang). S/R: ikut app (swing), BUKAN pivot klasik. Tes dengan deret buatan tangan: cocok, tidak cocok, tepat di ambang.
ts03 "ts03: candlestick 14 pola": bagian 3.5. Detektor murni, tiap pola punya syarat berlabel dan syarat inti, keyakinan dari jumlah syarat, hanya pola yang berakhir di 5 bar terakhir, maksimal 3 kondisi. Tes: kasus buatan tangan untuk tiap pola, ditambah uji fixture edukasi (14 kartu, bar sampai akhir pola; PERLU DICEK cara mengambil batas pola dari kotak kartu). Bila ada kartu yang tidak terdeteksi, JANGAN mengubah ambang diam-diam: laporkan kartu, syarat yang gagal, dan nilainya.
ts04 "ts04: bentuk harga tahap 2": bagian 3.2 (uptrend, downtrend, pullback, breakout, gap, double top, double bottom, triple top, triple bottom). Pakai satu hasil hitungSupportResist yang dibagi dengan kartu S/R untuk breakout. Tes buatan tangan dan fixture edukasi (aset contoh_chart.json). Laporkan matriks silang (detektor yang ikut terdeteksi di kartu lain) tanpa memaksa nol. Pola geometris (head and shoulders, wedge, triangle, flag, dan lain-lain) BELUM dikerjakan.
ts05 "ts05: penyusun hasil dan tes teks": satu fungsi murni hitungTeknikalSaham(kode, bar, hariBursaTerakhir) yang memanggil semua kategori dan menghasilkan HasilTeknikalSaham. Teks tampilan (judul kondisi, label ukuran, catatan kaki tiap kategori, kalimat tidak ada, kalimat data kurang, peringatan) dibuat di lapisan terpisah dari logika, dalam Bahasa Indonesia, tanpa kata beli, jual, target, stop loss, entry, take profit, sinyal beli, sinyal jual. Tes: periksa seluruh string dari semua fixture, format angka Indonesia, "0" dan "-" benar, volume dalam lot. Tambahkan catatan USULAN di komentar tiap aturan arah dan ambang yang belum disetujui (aturan m).

Bila sebuah tes fixture edukasi gagal: JANGAN mengubah JSON dan JANGAN mengubah rumus lib/core. Berhenti pada tahap itu dan laporkan.

Tiap tahap: flutter analyze bersih, flutter test hijau (bila gagal, ulang hanya tes yang gagal; suite lengkap sekali di akhir tahap), commit kecil.

BATASAN: CLAUDE.md a sampai m berlaku. Tidak ada Supabase (tidak ada kueri, tidak ada skema baru; kebutuhan skema masuk docs/permintaan-skema.md), tidak ada panggilan luar, tidak ada paket baru, warna hanya lewat ZyColors, logika murni tanpa Flutter dan tanpa klien Supabase, komentar dan teks dalam Bahasa Indonesia, pilihan yang belum diputuskan diberi komentar USULAN. Detail saham dan tab Teknikal edukasi tidak diubah di Bagian A. Jangan push.

LAPOR SINGKAT: tanda tangan fungsi yang dicek, berapa bar yang dimuat Detail sekarang, file baru, jumlah tes (lama dan baru), hasil uji fixture edukasi (kartu yang gagal beserta syaratnya, matriks silang), dan hal yang berbeda dari dokumen.
```

---

## Bagian B (ts06 sampai ts08)

```
Sub tab "Teknikal saham": tampilkan hasil Bagian A (lanjutan ts05, cabang fitur/teknikal-saham).

BACA DULU: docs/teknikal-per-saham/implementasi-teknikal-per-saham-2026-12-01.md bagian 5 sampai 7 dan 10, kode ts01 sampai ts05, lib/features/teknikal/ (model v2 dan painter_grafik_v2.dart), lib/features/detail/ (daftar sub tab).

CEK SEBELUM KODE:
- Model GrafikV2 dan konstruktor kartu bisa dibuat dari kode (bukan hanya dari parser JSON). Bila tidak, berhenti dan laporkan; jangan menulis painter baru dan jangan menyalin painter.
- Lokasi daftar sub tab Detail dan tes golden yang memuatnya.

TUGAS:
ts06 "ts06: adaptor chart dan kartu": adaptor murni HasilKategori ke GrafikV2 (bagian 6.2): skala log mengikuti data dengan ruang 6%, level di luar rentang tidak digambar dan disebut di teks, Candlestick 30 bar dan lebih besar, Stoch RSI dan MACD lewat panelBawah, volume lewat blok volume. Deret yang digambar = hasil hitung app. Kartu: judul kategori, tag arah (▲ ▼ ◆ bersama warna dan teks), chart, baris label-nilai, catatan kaki, tampilan TidakAda, DataKurang ("n dari m bar", nilai "-"), dan Galat (kalimat dalam kartu kosong). Tes widget per keadaan kartu.
ts07 "ts07: halaman dan sub tab": halaman sesuai 7l dan 7m: tag status dan tanggal, panel Rangkuman (empat chip, kalimat tanpa bobot dan skor, daftar kondisi aktif satu baris per kategori Cocok), sembilan kartu 3 kolom (turun ke 2 dan 1 kolom di lebar sempit, USULAN breakpoint 1100 dan 800), peringatan tetap di bawah, lima status (segar, sebagian, basi diredupkan dengan tanggal hitung, kosong, dimatikan). Penyedia (Riverpod bila itu pola proyek, PERLU DICEK) yang memoisasi hasil per (kode, tanggal bar terakhir). Tambah SATU entri sub tab "Teknikal saham" di Detail; tidak ada perubahan lain di Detail. Golden Detail yang berubah hanya karena entri itu boleh diperbarui; sebutkan.
ts08 "ts08: tes, dokumen, dan perbandingan dengan desain": tes widget semua status, tanpa overflow di 1440 dan 1100; README fitur lib/features/teknikal_saham/README.md (isi bagian 10 spesifikasi: keterbatasan data, bagian 3: aturan dan penanda USULAN) dan docs/arsitektur.md; jalankan app di Windows (flutter run -d windows), buka sub tab di beberapa saham nyata (termasuk saham dengan riwayat pendek dan saham yang basi), ambil tangkapan layar, dan bandingkan dengan 7l dan 7m. Tulis perbedaan yang masih ada, termasuk dua perbedaan yang sudah diketahui (kartu S/R memakai level swing app, bukan pivot klasik 7l; label tab "Teknikal saham"). Jangan menyembunyikan perbedaan.

Tiap tahap: flutter analyze bersih, flutter test hijau, commit kecil.
BATASAN: sama dengan Bagian A. Painter v1, painter v2, dan tab Teknikal edukasi tidak diubah. Jangan push.

LAPOR SINGKAT: file yang diubah, jumlah tes, golden yang diperbarui, perbedaan dengan 7l dan 7m, hasil tiap status pada saham nyata, dan lokasi tangkapan layar.
```

---

## Yang sengaja tidak ada di prompt ini

Pola geometris (head and shoulders, wedge, triangle, flag, pennant, rounding bottom, cup and handle), divergensi Stoch RSI dan MACD, kondisi tambahan Bollinger (squeeze), tautan ke kartu edukasi, dan saklar Pengaturan. Alasannya ada di bagian 8 spesifikasi: masing-masing butuh aturan atau desain yang belum disetujui Ikhsan.
