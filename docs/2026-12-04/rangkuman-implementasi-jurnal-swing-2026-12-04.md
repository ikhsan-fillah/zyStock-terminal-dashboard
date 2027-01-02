# Rangkuman implementasi di app: Jurnal dan evaluasi analisa swing (4 Des 2026)

Status: desain 3c final; D1 sampai D7 disetujui Ikhsan 4 Des 2026.

Untuk Ikhsan dan Claude CLI. Berkas ini disimpan di repo di `docs/2026-12-04/rangkuman-implementasi-jurnal-swing-2026-12-04.md` dan dipanggil oleh prompt `prompt-cli-jurnal-swing-2026-12-04.md`. Acuan tampilan: artboard `3c · Jurnal dan evaluasi analisa swing (FINAL)` di kanvas Desain Terminal zyStock (https://claude.ai/artifact/5eusEmVVVYphToKiGd5cvg, tautan langsung `#artboard-SwingJurnal`).

Fakta kode di bawah berasal dari pembacaan baca-saja repo `D:\PROJECT\zystock\zyStock-terminal-dashboard` (cabang `fitur/swing-status`) pada 3 sampai 4 Des 2026. Bila kode berbeda dari yang ditulis di sini, berhenti dan laporkan (aturan j).

## Intinya

Fitur ini adalah satu sub tab baru di halaman Analisa swing: "Jurnal dan evaluasi". Ia menjawab satu pertanyaan: dari semua analisa swing yang pernah dibuat, bagaimana nasib rencananya (entry, TP1, TP2, SL)? Isinya ringkasan angka, rincian per arah dan per keyakinan, kurva ekuitas dalam satuan R, distribusi R, daftar analisa yang masih berjalan, riwayat yang bisa disaring dan diurutkan, serta ekspor CSV.

Semuanya HANYA BACA. App tidak menghitung status dari harga dan tidak menulis ke Supabase. Status tiap analisa sudah dihitung fungsi SQL `evaluasi_swing_status` (pg_cron, bukan edge function) dan tersimpan di `swing_status`. Jurnal hanya mengelompokkan, menghitung rasio, dan menggambar hasilnya.

Ini analisa historis yang edukatif, bukan prediksi dan bukan saran investasi. Sampel kecil: baru empat analisa nyata (BBCA, MMIX, CBRE, COCO), belum satu pun yang final dengan TP atau SL.

## Keputusan

Keputusan Ikhsan (4 Des 2026):
- Kasus "TP1 tersentuh lalu SL tersentuh": pakai status terakhir. Hasil akhirnya `sl_tersentuh` dihitung sebagai kalah (−1R); `tp1_tanggal` tetap tersimpan dan boleh ditampilkan sebagai keterangan. Ini sesuai perilaku fungsi SQL, yang menghitung ulang dari nol tiap malam.
- Desain 3c final; kalimat keterangan yang tidak perlu dibuang.

Pilihan D1 sampai D7 di bawah DISETUJUI Ikhsan 4 Des 2026 ("setuju") dan kini PUTUSAN; tidak perlu komentar `USULAN` untuk D1 sampai D7:
- **D1. Win rate** = (TP1 + TP2) / (TP1 + TP2 + SL), selang Wilson 95%. TERLEWAT, BATAL, AMBIGU, KEDALUWARSA, ENTRY, MENUNGGU tidak ikut penyebut. Alasan: yang tidak pernah masuk zona entry tidak menghasilkan untung atau rugi, dan yang masih berjalan belum selesai.
- **D2. TP1 yang belum final.** Status `tp1_tersentuh` dihitung menang sementara di win rate dan R, dengan tag "belum final" pada tile, karena harga masih bisa kembali ke SL. Setelah berubah menjadi `sl_tersentuh` (atau `tp2_tersentuh`) angkanya ikut berubah.
- **D3. Satuan R.** R dihitung dengan `hitungRR` yang sudah ada (entry = tengah zona). SL = −1R. TP1 dan TP2 = jarak ke target dibagi jarak ke SL. Level yang null membuat R tampil "-" dan baris itu tidak masuk rata-rata R (tetap masuk hitungan).
- **D4. Ambang sampel kecil** = `ambangNKecilSwing` (30) yang sudah ada. Di bawah itu tampil banner "SAMPEL KECIL" dan angka rasio tetap ditampilkan dengan n dan selang Wilson, tanpa kalimat penilaian.
- **D5. CSV memakai sel kosong untuk data yang tidak ada**, bukan "-". Ini menyimpang dari aturan d untuk tampilan layar, dan disengaja: "-" di CSV merusak kolom angka saat dibuka di spreadsheet. Tulis alasannya di komentar. Layar tetap "-".
- **D6. Mode contoh.** Toggle sumber "Data nyata" dan "Contoh ilustrasi" ikut mekanisme mode contoh yang sudah ada (`swing_repository_contoh.dart`), bukan generator 64 baris di kode produksi. Perluas data contoh secukupnya; fixture ≥ 30 baris untuk tes ada di folder `test/`.
- **D7. Donat dan jurnal dua ukuran berbeda.** Donat "Hasil analisa selesai" memakai `swing_analisa.hasil` (manual, Q6 USULAN) dan tidak boleh diubah. Jurnal memakai `swing_status`. Beri catatan satu baris di bagian "Tentang angka ini" agar tidak membingungkan.

## Bahan yang sudah ada di app (pakai ulang, jangan buat ganda)

- `StatusSentuh` (`lib/core/swing/status_sentuh.dart`): sembilan status + `tidakDikenal`, `tag`, `menuntutKeputusan`.
- `SwingStatus` (`lib/data/models/swing_status.dart`) dan `SwingAnalisa` (id, arah, levelBatal, menggantikanId).
- `statusSwingProvider` dan peta status per `swingId` (`lib/features/swing/data_swing.dart`, `lib/features/shell/data_status.dart`).
- `ambangNKecilSwing`, `wilsonInterval`, `hitungRR`, fungsi sebab batal dan `TagStatusSwing`, `TagArahSwing`.
- `lib/core/hari_bursa.dart`: `tanggalWib`, `hariKerja`, `hariKerjaTerakhir`, `selisihHariBursa` untuk kolom "Hari".
- Format angka Indonesia, `sahamTerpilihProvider` (klik baris memilih saham), `ZyToggleGroup`.
- Pola tes kebijakan di `test/kebijakan/` (`hanya_membaca_test`, `tanpa_kata_penilaian_test`, dan lainnya). Baca `test/kebijakan/README.md` sebelum menulis kode.

## Pemetaan status ke kelompok

| Status | Kelompok di jurnal | Ikut penyebut win rate | Ikut rata-rata R | R | Tanggal di kolom Tanggal status |
|---|---|---|---|---|---|
| menunggu_entry | Berjalan (menunggu) | tidak | tidak | - | - |
| entry_tersentuh | Berjalan (entry) | tidak | tidak | - | `entry_tanggal` |
| tp1_tersentuh | Berjalan, TP1 tercapai (belum final) | ya, menang sementara | ya | + (TP1) | `tp1_tanggal` |
| tp2_tersentuh | TP2 tercapai | ya, menang | ya | + (TP2) | `tp2_tanggal` |
| sl_tersentuh | Kena SL | ya, kalah | ya | −1 | `sl_tanggal` |
| terlewat | Terlewat | tidak | tidak | - | tanggal TP pertama |
| batal_sebelum_entry | Lainnya (batal) | tidak | tidak | - | `sl_tanggal` atau `batal_tanggal` |
| ambigu | Lainnya (ambigu) | tidak | tidak | - | `bar_terakhir` |
| kedaluwarsa | Lainnya (kedaluwarsa) | tidak | tidak | - | `bar_terakhir` |
| tidak ada baris status | "Belum dievaluasi": masuk hitungan Analisa saja | tidak | tidak | - | - |
| tidakDikenal | tidak dihitung ke kelompok mana pun; tampil "-" | tidak | tidak | - | - |

Catatan penting:
- Status final hanya `tp2_tersentuh`, `sl_tersentuh`, `terlewat`, `batal_sebelum_entry`, `ambigu`, `kedaluwarsa`. Non-final: `menunggu_entry`, `entry_tersentuh`, `tp1_tersentuh`.
- Kedaluwarsa (10 bar bursa) hanya berlaku SEBELUM entry. Analisa yang sudah ENTRY atau TP1 tidak punya batas hari. Jangan menampilkan "hari ke n dari 10" untuk ENTRY (koreksi dari versi draf pertama desain).
- Analisa yang sudah diganti (`menggantikan_id` baris lain menunjuk id-nya) tetap dihitung dengan status finalnya; jangan disembunyikan dari jurnal.
- Kolom "Hari" = hari bursa dari tanggal analisa sampai tanggal status (atau sampai hari bursa terakhir untuk yang masih berjalan).

## Definisi angka (sama dengan panel "Tentang angka ini" di 3c)

- Analisa: semua baris `swing_analisa`.
- Win rate: lihat D1. Tampil "n · selang 95% Wilson". Penyebut nol: "-".
- R rata-rata: rata-rata R baris yang ikut (tabel di atas), satuan "R" dengan koma desimal dan minus sebenarnya (−, U+2212).
- Kurva ekuitas: jumlah kumulatif R menurut urutan tanggal status, hanya baris yang punya R. Garis nol sebagai acuan.
- Distribusi R: histogram dengan tabung tetap (usulan: lebar 0,5R dari −1 sampai +3, tabung ujung terbuka).
- Per arah dan per keyakinan: kolom n, Entry, TP, SL, Lewat, Win, R rata². "Entry" = pernah masuk zona (entry, TP1, TP2, SL). "TP" = TP1 + TP2. "Lewat" = terlewat.

## Panel demi panel (urutan di artboard 3c)

1. **Sub tab**: "Analisa | Jurnal dan evaluasi" di dalam halaman Analisa swing. State lokal (bukan route baru), `TabHalaman` atas tidak berubah. Toggle sumber "Data nyata · n analisa" dan "Contoh ilustrasi · 64 analisa". Tag HANYA BACA.
2. **Banner**: SAMPEL KECIL bila n < 30; CONTOH ILUSTRASI di mode contoh. Tanpa kata penilaian.
3. **Sembilan tile KPI**: Analisa, Berjalan, TP1 tercapai (belum final), TP2, Kena SL, Terlewat, Lainnya, Win rate, R rata-rata.
4. **Baris A**: tabel Per arah (naik, sideways, turun) dan Per keyakinan (1 sampai 3, memakai keyakinan baris analisa). Baris tanpa data tampil "-".
5. **Baris B**: Kurva ekuitas (CustomPainter, ada `Semantics` yang membacakan nilai akhir dan n), Distribusi R, daftar "Sedang berjalan" (MENUNGGU, ENTRY, TP1; menunjukkan jarak ke level dan umur dalam hari bursa; batas 10 hari hanya untuk MENUNGGU).
6. **Riwayat analisa**: tabel dengan filter Arah, Status, Umur, kotak kode; urut klik pada Tanggal, Kode, Keyakinan, Hari, R; klik baris memilih saham dan membuka tab Analisa (artboard `SwingStatus`). Tombol "Ekspor CSV".
7. **Keterbatasan**: sampel kecil; data akhir hari (tidak tahu urutan di hari yang sama, makanya status AMBIGU); bias seleksi (hanya saham yang Ikhsan minta dianalisa); status terakhir berlaku (TP1 lalu SL = SL); historis, bukan prediksi.
8. **Tentang angka ini** (lipat): definisi angka dan lima status panel (segar, sebagian, basi, kosong, dimatikan; aturan e).
9. **Footer KESEGARAN DATA**: baris "Status swing" yang sudah ada.

Lima status panel Jurnal (aturan e, wajib tiap panel baru punya tampilan):
- segar: data lengkap, tampil normal.
- sebagian: ada analisa tanpa baris status ("Belum dievaluasi"); tampil, dengan keterangan jumlah yang belum dievaluasi.
- basi: evaluasi terakhir tertinggal lebih dari satu hari bursa; tampil dengan tag BASI dan tanggal evaluasi.
- kosong: tabel terbaca tetapi tanpa analisa; tampil "-" dan satu baris penjelasan.
- dimatikan: tampilan tersendiri dan tes widget; tidak ada pemicu live saat ini.

Galat baca: tampilkan sebagai status galat yang jelas, bukan sebagai "tidak ada data".

## Ekspor CSV

- Tulis dengan `dart:io` ke folder Unduhan, nama `jurnal-swing-YYYY-MM-DD.csv`; bila gagal, salin ke clipboard dan beri tahu pengguna. Jangan menambah paket baru tanpa bertanya (aturan: tanya dulu).
- Kolom (usulan): `tanggal_analisa, kode, arah, keyakinan, zona_entry_bawah, zona_entry_atas, sl, tp1, tp2, status, tanggal_status, hari_bursa, r`.
- Hormati filter dan urutan yang sedang aktif atau tulis tegas di dialog bahwa semua baris diekspor (pilih satu, catat di laporan).
- Format mesin: titik desimal, tanggal ISO `YYYY-MM-DD`, tanpa pemisah ribuan. Kutip sel yang berisi koma atau tanda kutip (RFC 4180). Awali sel teks yang berawal `=`, `+`, `-`, `@` dengan tanda kutip tunggal agar tidak jadi rumus. Sel kosong untuk data yang tidak ada (D5).
- Pembuat CSV adalah fungsi murni di `lib/core/`, diuji tanpa file sungguhan.

## Tahap kerja

Cabang baru `fitur/jurnal-swing` dari `fitur/swing-status`. Commit kecil dengan awalan `15-swing: ...` (lanjutkan pola riwayat repo; cek nomor terakhir). Akhir tiap tahap: `flutter analyze` bersih dan `flutter test` hijau (aturan l).

- **J1. Inti murni Dart** (`lib/core/swing/jurnal/` atau nama setara): model baris jurnal, pengelompokan status, win rate + Wilson, R, kurva ekuitas, histogram, builder CSV. Tes dengan fixture ≥ 30 baris, termasuk TP1 lalu SL, penyebut nol, level null, dan analisa tanpa status.
- **J2. Provider dan sub tab**: provider jurnal dari `statusSwingProvider` + analisa; sub tab di `layar_swing` (state lokal); toggle sumber. Data contoh diperluas.
- **J3. KPI dan tabel per arah, per keyakinan.**
- **J4. Grafik** (kurva ekuitas, histogram) dengan CustomPainter dan `Semantics`; tanda dan teks selain warna (aturan f).
- **J5. Sedang berjalan dan Riwayat**: filter, urut, klik baris memilih saham lewat `sahamTerpilihProvider`.
- **J6. Ekspor CSV** dan galat tulis.
- **J7. Lima status panel, footer, keterbatasan, "Tentang angka ini"**, tes widget tiap status, pembaruan dokumen (`docs/` dan README yang relevan).

## Yang tidak boleh berubah

Donat "Hasil analisa selesai" dan `swing_analisa.hasil`; fungsi SQL dan skema (aturan k; kebutuhan skema ditulis di `docs/permintaan-skema.md`, saat ini tidak ada); `pembaru_live.dart`; sistem tombol "Minta analisa"; `TabHalaman` atas. Tidak ada insert, update, delete, upsert, atau rpc yang menulis (aturan b). Kueri `.from(` hanya di `lib/data/repositories/`.

## Catatan teknis

- `lib/core` murni Dart (tanpa Flutter dan tanpa Riverpod).
- Jangan memakai kata penilaian di teks antarmuka ("bagus", "waspada", dan sejenisnya; ada tes kebijakannya). Tanpa `print` atau `debugPrint` selain pola log yang sudah ada.
- Angka Indonesia: titik ribuan, koma desimal, minus "−". Warna bukan satu-satunya penanda: ▲ ▼ dan +/− selalu ada.
- Scrollbar disembunyikan, area tetap bisa digulir (aturan h).
- Penyimpangan data contoh: tanggal "hari ini" di mode contoh mengikuti jam app, bukan konstanta artboard (`2026-12-02`).

## Yang belum diverifikasi

- Artboard 3c belum pernah dirender dan dilihat di peramban oleh saya; hanya diuji dengan stub skrip. Ikhsan yang menilai tampilan.
- Isi `swing_status` live belum ada (migrasi belum diterapkan); jurnal Tahap J dikerjakan dengan data contoh dan baru bermakna di mode nyata setelah itu.
- Hasil data nyata saat ini 4 analisa, semuanya masih non-final atau terlewat/batal, sehingga win rate dan R rata-rata akan tampil "-" sampai ada TP atau SL.
