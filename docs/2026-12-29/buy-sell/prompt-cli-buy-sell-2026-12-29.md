# Prompt CLI: BUY SELL di Detail saham, penutupan dan harga siang

29 Des 2026. Menggantikan paket 27 Des 2026. Dijalankan dengan Claude Code di repo **zyStock-terminal-dashboard**. Tempel **satu tahap per sesi** bersama Aturan umum.

## Sebelum mulai
1. Paket ada di `docs/2026-12-29/buy-sell/`. Urutan ketiga paket ada di `docs/2026-12-29/URUTAN-2026-12-29.md`.
2. SQL 029, 031, 032, dan 033 sudah diterapkan. Jangan dijalankan lagi. App tetap harus berjalan bila tabelnya kosong atau belum ada.
3. Analyze dan tes penuh hanya di Z1 (putusan Ikhsan 29 Des 15.26 WIB). Dua tahap hitungan, T1 dan T2, menjalankan satu berkas tes masing-masing, karena salah hitung di sana ikut ke semua layar sesudahnya.

Urutan: 0, T1, T2, T3, T4, T5, T6, T7, T8, Z1, Z2.

## Isi paket
- `rangkuman-buy-sell-2026-12-29.md`
- `batasan-logika-buy-sell-2026-12-29.md` (BT, BS, ST, IN, SG, HS, LB). **Wajib dibaca di setiap tahap.**
- `contoh/penutupan/*.json`: bar nyata dan hasil yang diharapkan; `tabel_peluang.json`: persen dan rentang
- `contoh/siang/*.json`: bar sampai 28 Des, harga siang 29 Des 13.38 WIB, potret, dan hasil yang diharapkan
- `contoh/harga_siang*.json`: berbentuk seperti balasan Supabase, untuk repositori mode contoh dan tes
- `acuan/*.png` dan `ukuran/*.md`: gambar dan ukuran dari kanvas
- `skrip/`: rumus acuan, tidak dipakai app. `sql/`: sudah diterapkan, hanya sumber nama kolom

## Aturan umum
```
Aturan umum:
- Baca CLAUDE.md dan berkas batasan logika paket ini dulu. Beri komentar nomor batasan
  di kode yang mengerjakannya, mis. "// BS1". Nilai bertanda (U) diberi komentar USULAN.
- PENGUJIAN (putusan Ikhsan 29 Des 2026 15.26 WIB, pengecualian atas aturan l di CLAUDE.md untuk
  paket ini): jangan menjalankan flutter analyze, flutter test penuh, atau build di tiap tahap.
  Tulis tesnya di tahap itu, jalankan semuanya di tahap Z1. Hanya tahap yang menyebut
  "JALANKAN TES INI" boleh menjalankan satu berkas tes yang disebut. Di laporan tulis apa yang
  belum dijalankan; jangan menulis "lulus" untuk tes yang belum dijalankan.
- Nama tabel dan kolom HANYA dari sql/ di paket ini. Jangan mengarang provider atau kelas.
  Bila kode berbeda dari dokumen, BERHENTI dan laporkan.
- Jangan menjalankan SQL apa pun, juga lewat MCP. App hanya membaca. Jangan memanggil Yahoo.
- lib/core tetap Dart murni. Warna hanya di zy_colors.dart. Tanpa print atau debugPrint.
- Ukuran, huruf, dan warna dari ukuran/*.md, dicocokkan dengan acuan/*.png. Batang "Alat coba" dan
  tag CONTOH di gambar bukan bagian app. Isi data di gambar hanya contoh: jangan ditulis di kode.
- Teks Bahasa Indonesia, format angka Indonesia, "-" untuk data tidak ada, 0 hanya untuk nol
  sungguhan. Tidak ada kalimat yang mengajak membeli atau menjual.
- App HP (lib/features/seluler, main_android) tidak berubah tampilannya.
- Fitur Jenuh bawah (JB, HJ) tidak diubah. Isi provider penutupan yang lama tidak diubah (SG10).
- Akhir tahap: satu commit "<tahap>: ringkasan". git add per nama berkas, jangan "git add ."
  Jangan push. Tutup dengan laporan: selesai, tidak dikerjakan, tes yang ditulis, PERLU DICEK.
```

## 0. Baca, periksa, laporkan (tanpa kode app)
```
1. git status, git branch, git fetch. Bila ada berkas TERLACAK yang berubah dan belum dikomit,
   BERHENTI dan tanya. Berkas tak terlacak milik pekerjaan lain dibiarkan.
2. Pangkal: ujung fitur/desain-desktop-20261228 yang sudah selesai sampai Z, atau main bila sudah memuatnya.
   Sebutkan commitnya. Bila belum selesai, BERHENTI.
   Buat cabang fitur/buy-sell-20261229, lalu komit hanya folder docs/2026-12-29/buy-sell/
   dan docs/2026-12-29/URUTAN-2026-12-29.md (bila belum terkomit) dengan pesan "0: paket dokumen".
3. Jangan menjalankan analyze atau test. Pembandingnya hasil-uji.md paket sebelumnya: catat jumlah
   tes lulus dan dilewati dari sana.
4. Paket lama docs/2026-12-27/buy-sell/ tidak dipakai. Bila ada cabang atau kode hasil paket lama
   (kata kunci titik_balik, buy_sell, kekuatan_harian), BERHENTI dan laporkan.
5. Pastikan masih ada dan sesuai: stochRsi, macd, atrWilder, sma, bollinger, DataChart,
   dataChartProvider, jumlahBarChart, SceneChart, KonfigChart, ChartHarga, PainterJenuh,
   PainterCrosshair, PanelChart, JudulHarga, UkuranDetail, tinggiBarisTanda, TabDetail,
   BilahTabDetail, AreaTabDetail, BarSaham, BarStatus, SumberStatus, FreshnessStatus, entriArti,
   PanelWatchlistDetail, BarisTeknikal, tanggalAcuanProvider, kesegaranProvider,
   waktuSekarangProvider dan sumberJamProvider (bersama/jam.dart), daftarSumberPembaruan, penjagaJamProvider, MemoJenuhBawah,
   ambilBerhalaman, HarianSahamRepositoryLive.tabelBelumAda, KondisiJenuhRepositoryLive.
6. Laporkan: tempat terbaik untuk lapisan siang (SG10); cara menangani tekan dan tahan di kanvas
   tanpa mengganggu hover dan zoom (BS6); apakah baris Tanda dan Label muat di 1080 dan 1280 px.
7. Tulis docs/2026-12-29/buy-sell/laporan-0.md. Commit "0: laporan awal". BERHENTI.
```

## T1. Hitungan Titik balik
```
Fungsi murni di lib/core/ untuk BT1, BT3, BS1 sampai BS4b, BS6a, BS7 sampai BS9. Tabel persen dan
rentang menjadi konstanta. Hasil memuat semua yang dibutuhkan kartu (LB5) dan tab (IN3).
Tes di satu berkas, mis. test/core/buy_sell/titik_balik_test.dart:
- Salin contoh/penutupan/*.json ke test/fixtures/buy_sell/. Untuk SETIAP berkas bandingkan dibuang,
  titik_balik (indeks, sisi, pasti, umur, kelompok, persen, sumber, gabungan, rentang, titik_saham,
  titik_bertahan, harian, cek), macd_status, dan dimainkan. titik_balik null berarti bar kurang.
- Konstanta sama dengan tabel_peluang.json.
- Tidak mengintip: persen malam e sama walau bar sesudah e dihapus. 19 dan 20 titik. Harga titik 24,
  25, 49, 50, 99, 100. Titik Rp50 sebelum dan sesudah 28 Sep 2026.
- Harga datar 21 bar; 59 dan 60 bar; bar terakhir membuat low baru; dua BUY berurutan dengan dasar
  lebih rendah; ATR 0; 1.500 bar sama dengan 1.300 terakhir.
JALANKAN TES INI (hanya berkas itu). Bila satu baris contoh pun berbeda, BERHENTI dan laporkan.
Jangan melonggarkan tes atau mengubah berkas contoh.
```

## T2. Hitungan Saham terkuat dan tanda siang
```
Fungsi murni di lib/core/:
a. ST1 dan ST3 sampai ST8. Peringkat menjadi masukan per tanggal.
b. Tanda siang: SG4 (gabung bar), HS10 sampai HS12, HS13a, HS13b, SG5, HS13h, HS13i. Masukan: bar
   penutupan, ref_date, satu baris harga_siang, dan potret. Tanpa jam komputer di dalam fungsi: hari
   ini menjadi masukan.
c. Status SG6 dan umur SG7, SG8. Masukan: daftar putaran dan waktu sekarang.
Tes di satu berkas, mis. test/core/buy_sell/terkuat_dan_siang_test.dart:
- SETIAP contoh/penutupan: saham_terkuat (aktif, mulai, buy dan sebabnya, sell, tren_patah, buka);
  null berarti bar kurang; tanpa peringkat tidak ada BUY tetapi label dan SELL tetap ada; peringkat
  tanggal lain tidak dipakai; volume 0 di dalam 25 bar.
- SETIAP contoh/siang: tanda (sisi, tanggal_titik, harga_titik, baru, gugur, jam_gugur,
  jarak_gerak_wajar, cek, titik, bertahan), indikator, dan sell_terkuat_sementara. Selisih paling
  besar 0,0001.
- Bar hari ini sudah ada di price_history padahal ref_date kemarin: hanya satu bar hari ini. ref_date
  = hari ini: tidak ada tanda sementara. Janggal. tutup_kemarin null. Harga tepat di titik (tidak
  gugur). Gugur lalu harga balik (tetap gugur).
- Status: tiap keadaan SG6; 12.20 dan 13.35 sesudah putaran 12.15 tetap segar; 14.15 tanpa putaran
  sesi 2 basi; putaran watchlist dan semua; 16.40; Sabtu; tabel belum ada; galat jaringan.
JALANKAN TES INI (hanya berkas itu). Aturan berhenti sama dengan T1.
```

## T3. Data dari server
```
SG1 sampai SG3, SG10, ST2, ST10. Model dan repositori baca-saja (live, contoh, tes) untuk
kekuatan_harian, harga_siang, harga_siang_potret, dan harga_siang_putaran. Ikuti pola
KondisiJenuhRepositoryLive. kekuatan_harian dibaca per kode, berhalaman. Satu provider status untuk
seluruh app, satu provider harga siang per kode, dan satu lapisan chart siang untuk Detail.
Pemeriksaan berkala di pembaru_live.dart. Pembacaan malam sesudah 21.38 WIB ikut memuat peringkat.
Mode contoh memakai contoh/harga_siang*.json. Catat di docs/kontrak-data.md dan
docs/permintaan-skema.md dengan status SQL yang sebenarnya.
Tes: tabel belum ada; galat baca tidak merusak chart; putaran yang sama tidak memicu baca ulang;
potret hanya diambil yang baru; di luar jam tidak ada permintaan; ganti saham cepat tidak memakai
data saham sebelumnya; tidak ada insert, update, delete, upsert, atau rpc.
```

## T4. Kepala, bar saham, bar status, Arti label
```
LB1, LB2, LB11, LB12, SG7 sampai SG9. Berkas: bar_perintah.dart, bar_saham.dart, bar_status.dart,
arti_label. Acuan 01, 02, 02b, 03, 04, 04b.
Tes: lima status di tiap tempat; saham tanpa transaksi; saham sepi; sesi selesai; kembali ke
penutupan sesudah ref_date maju; enam sel label tidak berubah; 1080, 1280, dan 1440 px tanpa
overflow.
```

## T5. Bar hari ini di chart dan panel Detail
```
LB4 butir pertama, LB8, LB9, HS13d, HS13e. Chart Detail memakai lapisan siang dari T3. Chart IHSG,
HP, Jenuh bawah, dan Teknikal saham tetap memakai penutupan.
Tes: bar hari ini tanpa isi di tiga panel; crosshair di atasnya; tanpa bar hari ini tampilannya sama
seperti sebelumnya; zoom dan ganti rentang; indikator sama dengan contoh/siang; penanda Jenuh bawah
tetap di tanggal yang sama; bagian Sinyal tidak berubah; 1080, 1280, dan 1920 px tanpa overflow.
```

## T6. Tanda Titik balik dan kartunya
```
BS5, BS6, BS6a, IN1, IN6, BT2, BT4, LB3 sampai LB6. Baris "Tanda" dan kedua kartu dibuat sekaligus,
termasuk sementara dan gugur. Hasil hitungan dimemo per daftar bar seperti MemoJenuhBawah. Pilihan
Saham terkuat belum ditampilkan di tahap ini. Acuan 05, 05b, 05c, 05d, 05h, 05n, 06, 07.
Tes: tekan, tahan, lepas, dan kursor keluar; klik membuka kartu dan tekan tahan tidak; kartu
menampilkan persen gabungan; di bawah Rp50 tanpa persen; potensi awal tidak berubah saat bar baru
masuk; sementara tanpa kata "sementara" di chart tetapi ada di label pembaca layar; sementara
menjadi gugur saat harga baru masuk dan kartunya ikut berubah; kartu dengan 0, 1, dan banyak potret;
keyboard; hover dan zoom tetap jalan; tanda di keempat tepi tidak terpotong; bersama Jenuh bawah,
S/R, dan label harga; ganti saham menutup kartu; pilihan tersimpan; 1080, 1280, dan 1920 px.
```

## T7. Saham terkuat di chart
```
ST9, ST10, HS13a, HS13b, pilihan ketiga di IN1, baris "Label" (LB3). Acuan 05g.
Tes: tiap label sendiri dan semuanya sekaligus tanpa saling menimpa; pilihan tersimpan; lebih dari
130 candle memakai kode; SELL pertama setelah BUY; BUY yang masih berjalan; SELL sementara muncul
dan hilang; tidak pernah ada BUY sementara; tanpa peringkat; 1080, 1280, dan 1920 px.
```

## T8. Tab BUY SELL di Detail
```
IN2 sampai IN5, BT5, LB7, LB10, baris BS8, BS9, dan label. Acuan 05, 05b sampai 05m, 08.
Tes: lima status; ada calon, tidak ada, dan dua sekaligus; sementara, berlaku, dan gugur; tiap
pilihan Tanda; penjelasan dengan keyboard; enam sub tab dengan panah kiri dan kanan; kalimat IN5
selalu terlihat; angka penjelasan sama dengan ukuran/; 1080 dan 1280 px tanpa overflow.
```

## Z1. Analyze, tes, dan build (satu-satunya pengujian penuh)
```
1. flutter analyze. Perbaiki sampai bersih.
2. flutter test seluruhnya. Pada paket desain desktop laptop kehabisan memori bila sekaligus, jadi
   jalankan per folder di test/ satu per satu, dan pakai --concurrency=2 bila masih kurang.
   Yang gagal diperbaiki lalu dijalankan ulang HANYA berkas itu, bukan semuanya.
3. Golden: lihat bedanya dulu. Perbarui hanya layar yang memang diubah paket ini, sebutkan satu per
   satu. Golden lain yang berubah berarti ada yang rusak: perbaiki kodenya.
4. Dilarang melewati, menghapus, atau melonggarkan tes supaya hijau. Berkas contoh tidak diubah.
5. Bandingkan jumlah tes dengan laporan-0. Tutup zystock.exe, lalu flutter build windows.
6. Tulis docs/2026-12-29/buy-sell/hasil-uji.md. Commit "z1: analyze, tes, build".
```

## Z2. Uji sungguhan bersama Ikhsan
```
Jalankan .exe dengan data live. Catat lulus atau gagal beserta buktinya; yang belum bisa diuji
ditulis BELUM DIUJI:
   a. WIFI, BBRI, VKTR, dan satu saham sepi: letak BUY dan SELL masuk akal di candle.
   b. Tekan dan tahan calon memunculkan rentang, dilepas hilang. Klik membuka kartu.
   c. COCO: tidak ada tanda sebelum lonjakan harganya.
   d. Delapan label satu per satu dan sekaligus. Kekuatan 5 saham sama dengan isi tabel.
   e. Pada jam bursa: jam harga di kepala dan bar saham sama dan bertambah tiap putaran; satu tanda
      sementara dan satu yang gugur dicocokkan dengan harga di Stockbit pada jam yang sama.
   f. Istirahat siang tetap segar. Sesudah sekitar 20.00 WIB kembali ke penutupan dan tanda
      sementara hilang.
   g. RSI, MACD, dan Bollinger hari ini masuk akal dibanding TradingView (harganya beda menit).
   h. Jenuh bawah, Teknikal saham, dan label bar saham sama seperti sebelumnya.
   i. Pindah saham dan geser chart tetap lancar.
Lalu:
- Naikkan versi app menurut aturan n di CLAUDE.md (fitur baru = MINOR) dan isi CHANGELOG.md. Bila
  aturan n atau CHANGELOG.md belum ada di cabang ini (PR #16 belum digabung), laporkan saja.
- Commit "z2: hasil uji". Tanya Ikhsan sebelum push dan PR draft.
```
