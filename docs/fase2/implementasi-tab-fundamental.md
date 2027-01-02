# Implementasi tab Fundamental (zyStock, Flutter desktop)

Dokumen untuk thread eksekusi (bukan thread desain). Sumber kebenaran desain: artboard `6 · Tab Fundamental` di kanvas "Desain Terminal zyStock" dan dua widget ringkas di Detail saham (baris 4). Bila dokumen ini bertabrakan dengan kanvas, KANVAS yang menang. Format dan label mengikuti `implementasi-tab-orbit.md`.

Label: **PUTUSAN** = disetujui Ikhsan. **USULAN** = usulan Claude, belum diputuskan. **TERBUKA** = butuh jawaban. **VERIFIKASI** = fakta teknis yang belum dicek (jangan dianggap benar sebelum dicek ke dokumentasi atau kode).

Semua angka di kanvas adalah CONTOH. Jangan disalin ke app. Angka BBCA, TLKM, dan CUAN di dokumen ini adalah bacaan layar Stockbit 24 Nov 2026 yang dipakai sebagai data uji.

## 0. Ringkasan
Fundamental adalah tab navigasi atas, sejajar Analisa swing dan Berita (PUTUSAN 24 Nov). Isinya hanya untuk **saham yang ditandai broker** (`watchlist.broker_collect`, maks. 7; PUTUSAN 25 Nov). Data dari terminal Stockbit (Keystats mingguan, Profile bulanan). PER, PBV, yield, dan market cap **dihitung app tiap hari** dari penutupan terakhir di `price_history` dan empat angka per saham dari Stockbit. Saham lain: "-" dengan status kosong. Lapisan Yahoo ("perkiraan") untuk saham umum adalah tahap 2 dan belum dibangun. Fundamental tidak masuk skor atau rekomendasi dan tidak dipakai di swing.

## 1. Persiapan data (sudah ada di Supabase)

| Kebutuhan | Status | Catatan |
|---|---|---|
| `fundamental_snapshot` | Ada, kosong | Kunci `(ticker, periode_kode)`. Kolom Stockbit: `periode_label`, `eps_ttm`, `nilai_buku_per_saham`, `dividen_ttm`, `saham_beredar`, `roe_ttm`, `free_float`, `der`, `dividen_ex_date`, `kualitas`, `source`, `captured_at`. Kolom Yahoo (tahap 2): `per_ttm`, `pbv`, `market_cap`, `dividen_yield`, `harga_source`, `harga_captured_at` |
| `fundamental_kuartal` | Ada, kosong | Kunci `(ticker, periode_kode)`: `laba_bersih`, `pendapatan`, `kualitas`, `source`, `captured_at` |
| `fundamental_kepemilikan` | Ada, kosong | Kunci `(ticker, periode_bulan)`: `persen_publik`, `jumlah_pemegang`, `jumlah_pemegang_perubahan`, `tanggal_update` |
| `fundamental_pemegang` | Ada, kosong | Kunci `(ticker, periode_bulan, nama_pemegang)`: `persen`, `jumlah_saham`, `perubahan_mom` |
| RLS | Baca-saja untuk `authenticated` | Login wajib; app hanya `select` |
| Jalur tulis | `fundamental-ingest` (Edge Function) | Hanya dipakai prosedur Stockbit, bukan app |
| Pengisian | **BELUM ADA data** | Menunggu prosedur `prosedur_fundamental_v1_DRAFT.md` jalan. Sampai itu, app menampilkan status kosong |
| Harga | `price_history.close_price`, `trade_date` | Sumber harga untuk semua rasio turunan |

Aturan nilai (aturan d CLAUDE.md): `null` = tidak ada data, ditulis "-". Angka 0 hanya bila datanya ada dan nol. Persentase di database adalah pecahan 0-1. `price_history.volume` dalam lembar (tidak dipakai di tab ini).

Dokumen terkait: `permintaan-skema-fundamental-2026-11-24.md`, `daftar-field-fundamental-2026-11-24.md`, `prosedur_fundamental_v1_DRAFT.md`.

## 2. Arsitektur (USULAN, sesuaikan konvensi repo)
```
lib/features/fundamental/
  domain/    fundamental_data.dart      # tipe murni
             fundamental_calc.dart      # PER, PBV, yield, market cap, margin (fungsi murni)
             fundamental_status.dart    # status 5 nilai dari umur dan kualitas data
  data/      fundamental_repository.dart  # baca 4 tabel + close terakhir -> Result
  state/     fundamental_notifier.dart    # pilihan saham, simulasi status (debug)
  ui/        fundamental_screen.dart, panels/ (kpi, kuartal_chart, skala, kepemilikan,
             pemegang_table, strip_status), detail_ringkas_widgets.dart
```
Riverpod, Result/Failure, immutable, mengikuti aturan repo. Painter atau chart dibuat dengan `CustomPainter` seperti panel lain (VERIFIKASI: tidak menambah paket chart tanpa audit dependensi).

## 3. Model data
```dart
class FundamentalSnapshot { String ticker, periodeKode; String? periodeLabel;
  double? epsTtm, nilaiBukuPerSaham, dividenTtm, sahamBeredar, roeTtm, freeFloat, der;
  DateTime? dividenExDate; String? kualitas, source; DateTime? capturedAt; }
class KuartalLaba { String periodeKode; double? labaBersih, pendapatan; String? kualitas; }
class Kepemilikan { String ticker; DateTime periodeBulan; double? persenPublik;
  int? jumlahPemegang, jumlahPemegangPerubahan; DateTime? tanggalUpdate; String? kualitas; }
class Pemegang { String nama; double? persen; int? jumlahSaham; double? perubahanMom; }
class HargaAcuan { double close; DateTime tanggal; }
```
Semua kolom nullable dibaca sebagai nullable; tidak ada nilai bawaan 0.

## 4. Logika

### 4.1 Pemilihan saham
- Chip pilih saham: `select ticker from watchlist where is_active and broker_collect` (maks. 7). Chip sendiri seperti Swing dan Berita (PUTUSAN).
- Saham tanpa baris di `fundamental_snapshot`: status **kosong**, semua nilai "-", teks "Belum ada data fundamental. Tab ini hanya untuk saham yang ditandai B."

### 4.2 Pemuatan (per saham)
1. Snapshot terbaru: `order by periode_kode desc limit 1`.
2. Kuartal: `order by periode_kode desc limit 8`, ditampilkan urut naik.
3. Kepemilikan terbaru: `order by periode_bulan desc limit 1`, lalu pemegang untuk `periode_bulan` itu.
4. Harga acuan: `close_price` dan `trade_date` terbaru dari `price_history`.
Pilih kolom secara eksplisit; tidak memakai `select('*')`. Batas baris API: PERLU DICEK (`max_rows`), tidak memengaruhi karena baris kecil.

### 4.3 Rasio turunan (fungsi murni di `fundamental_calc.dart`)
Semua memakai `close` dari 4.2 dan ditandai "dihitung dari penutupan {tanggal}".
- PER = `close / epsTtm`, hanya bila `epsTtm > 0`; selain itu "-" (USULAN: tooltip "EPS tidak positif").
- PBV = `close / nilaiBukuPerSaham`, hanya bila `nilaiBukuPerSaham > 0`.
- Yield dividen = `dividenTtm / close`; `dividenTtm` null = "-".
- Market cap = `close × sahamBeredar`. Tampil dalam Rp, dibulatkan ke triliun (mis. "Rp 715,0 T") atau miliar bila di bawah 1 triliun (USULAN).
- Margin laba bersih per kuartal = `labaBersih / pendapatan`, hanya bila keduanya ada dan `pendapatan > 0`. Turunan, ditandai sebagai perhitungan.
- ROE, DER, free float, ex-date: ditampilkan apa adanya dari kolom.

Data uji (24 Nov 2026, close BBCA 5.800): EPS 481,49 → PER 12,05; nilai buku 2.299,08 → PBV 2,52; dividen 361 → yield 6,22%; saham beredar 123,28 B → Rp 715,0 T. TLKM (close sekitar 2.080): EPS 173,92 → PER 11,96; PBV 1,68. CUAN (close sekitar 372): EPS 14,73 → PER 25,26; nilai buku 49,95 → PBV 7,45.

### 4.4 Skala penanda PER, PBV, ROE, DER
Penanda posisi di atas skala tanpa label "bagus" atau "mahal" (PUTUSAN). Batas skala = USULAN (rentang tampilan, bukan penilaian); TERBUKA: nilai rentang. Nilai "-" tidak digambar.

### 4.5 Kepemilikan
- Donat: tiap pemegang di atas 1%, satu segmen "Publik" (`persenPublik`), dan "Lainnya" = 1 − jumlah semuanya, dibatasi minimal 0. Bila jumlah persen melebihi 1,0001, donat tidak digambar dan tampil "-" dengan tag sebagian (data janggal).
- Tabel pemegang >1%: satu-satunya daftar pemegang (jangan dobel; PUTUSAN). Urut `persen` menurun. Kolom: nama, %, jumlah saham, perubahan MoM dengan ▲ ▼ dan tanda +/− (aturan f). Satuan perubahan MoM TERBUKA (P3); sebelum jelas, tampilkan angka apa adanya dan keterangan "satuan belum dipastikan".
- Jumlah pemegang saham dan perubahannya, serta free float, di panel tersendiri. Persentase publik (Profile) dan free float (Keystats) berbeda sumbernya (Catatan 2, TERBUKA): tampilkan keduanya dengan label masing-masing, jangan dicampur.

### 4.6 Status 5 nilai (aturan e): panel wajib punya tampilan tiap status
- **kosong**: tidak ada baris data untuk saham itu.
- **sebagian**: baris ada tetapi `kualitas = 'sebagian'`, atau kolom inti `null` (EPS, nilai buku, saham beredar, free float, ROE).
- **segar**: data terbaru dan tidak melewati batas umur.
- **basi**: melewati batas umur. USULAN batas: Keystats lebih dari 14 hari sejak `captured_at` (jadwal mingguan + toleransi); Profile lebih dari 40 hari. TERBUKA, nilai pastinya belum diputuskan.
- **dimatikan**: tab dimatikan lewat konfigurasi app.
Status diturunkan di app dari `captured_at` dan `kualitas`, tidak disimpan di database. Status tag teks, bukan hanya warna (aturan f).

### 4.7 Format dan tampilan
- Angka Indonesia: titik ribuan, koma desimal, minus "−" (U+2212) (aturan g).
- Naik/turun selalu ▲ ▼ dengan +/− (aturan f).
- Nilai kosong ditulis "-". Jangan 0 untuk "tidak ada data" (aturan d).
- Scrollbar disembunyikan, area tetap bisa digulir (aturan h).
- Strip bawah: periode data (`periodeLabel`, `periodeKode`), umur data (dari `capturedAt`), legenda 5 status, catatan terbuka 1 sampai 4.
- Angka dari terminal dibulatkan (mis. "851 M"); kolom kuartal ditandai sebagai perkiraan dengan keterangan "dibulatkan terminal" (Catatan 3).

## 5. Panel (sesuai artboard 6)
1. Pilih saham (chip) + simulasi 5 keadaan (debug).
2. KPI: PER, PBV, ROE, kapitalisasi, free float, yield dividen.
3. Bar laba bersih + pendapatan 8 kuartal, garis margin turunan.
4. Skala PER/PBV/ROE/DER (4.4).
5. Donat kepemilikan, tabel pemegang >1%, jumlah pemegang + free float (4.5).
6. Strip periode, umur data, legenda status, catatan terbuka.
**Detail saham:** bagian ini DIGANTI (25 Nov). Widget ringkas "Fundamental · ringkas" dan "Profil · ringkas" kini berada di tab Fundamental di dalam Detail, bukan baris 4. Yang berlaku ada di `broker-flow/implementasi-detail-saham-tab-2026-11-25.md` bagian 4. Fungsi rasio dan status memakai fungsi murni yang sama dengan tab atas.

## 6. Pengujian
- Unit `fundamental_calc`: kasus BBCA, TLKM, CUAN di 4.3 (toleransi pembulatan), EPS ≤ 0, nilai buku ≤ 0, `dividenTtm` null, pendapatan 0.
- Unit status: tiap dari 5 nilai, batas umur tepat di 14 dan 40 hari.
- Unit donat: jumlah persen > 1,0001 → tidak digambar; "Lainnya" tidak negatif.
- Unit format: "−" U+2212, koma desimal, "-" untuk null, tidak pernah "0" untuk null.
- Widget: tiap panel untuk 5 status; saham tanpa data menampilkan kosong; tidak ada scrollbar tampil.
- Uji kebijakan: tidak ada insert/update/delete ke tabel `fundamental_*` dari kode app.
- `flutter analyze` bersih, `flutter test` hijau, commit kecil "pNN: ringkasan" (aturan l).

## 7. Urutan kerja (USULAN)
1. Repositori + model + `fundamental_calc` + tes (tanpa UI).
2. Status dan format, tes.
3. Layar dengan data contoh (mode sample), 5 status.
4. Hubungkan data nyata setelah prosedur Stockbit mengisi tabel (run pertama: dry run, lalu satu saham).
5. Widget ringkas di Detail.
6. Tahap 2 (terpisah): lapisan Yahoo ("perkiraan") untuk saham umum, aturan prioritas sumber, tag "PERKIRAAN".

## 8. Hal terbuka
- Catatan 1 sampai 4 (daftar field) dan P1 sampai P4 (permintaan skema).
- Batas umur data untuk status segar (4.6) dan rentang skala (4.4).
- Satuan `perubahan_mom` (4.5), label ROE di Keystats, bentuk tab Profile (belum pernah dilihat).
- Jadwal pasti prosedur mingguan dan bulanan.
- Tahap 2 Yahoo: akurasi per saham terbukti tidak seragam (PER TLKM selisih 6,6%, saham pelapor USD seperti CUAN tidak bisa dipakai untuk nilai buku); butuh aturan prioritas dan keterangan sebelum dibangun.
- VERIFIKASI: kebutuhan paket chart, nama fungsi klien `supabase_flutter` untuk query, dan `max_rows` API.
