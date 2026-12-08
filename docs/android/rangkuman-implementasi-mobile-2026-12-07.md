# Rancangan implementasi app mobile zyStock

Per 7 Desember 2026, branch `fitur/android`. Dokumen ini acuan bersama untuk semua prompt di folder ini.

Sumbernya: dokumen kebutuhan Android (https://claude.ai/artifact/DjrrhhZUeCRkyVeiJEa4vd), kanvas desain di `desain/`, `docs/kontrak-data.md`, kode di repo ini, dan `zyStock-machine-learning/sql/012_swing_status_dan_arah.sql`. Semua dibaca tanpa menjalankan kueri ke Supabase.

Penanda:

- **PUTUSAN**: sudah diputuskan Ikhsan.
- **USULAN**: belum diputuskan. Boleh diganti.
- **PERLU DICEK**: belum bisa dipastikan. Periksa dulu, jangan ditebak.

Bila bertentangan: `CLAUDE.md` menang, lalu keputusan di dokumen ini, lalu prompt tahap, lalu gambar desain. Desain mengatur tata letak, bukan perilaku data.

## 1. Ringkasan

App Android untuk HP Ikhsan sendiri, dibaca setelah bursa tutup: IHSG dan watchlist, detail saham, status analisa swing, dan satu notifikasi ringkasan tiap malam bursa sekitar 22.00 WIB.

- Tiga tab: IHSG, Detail, Analisa (**PUTUSAN K1**).
- Satu repo dengan app Windows, entry point sendiri `lib/main_android.dart`.
- Hanya membaca Supabase. Watchlist juga hanya dibaca (**PUTUSAN K3**).
- Level swing tidak diedit dan tidak disimpan (**PUTUSAN K4**).
- Notifikasi lokal tanpa Firebase (**PUTUSAN K7**).
- APK dipasang dan diperbarui manual (**PUTUSAN K10**), tanpa kunci app (**PUTUSAN K15**).

Tidak ada di HP: Orbit penuh, bar perintah, zoom, halaman Berita dan Fundamental desktop, Teknikal edukasi, edit level swing, "Salin permintaan", ekspor CSV, ubah watchlist.

## 2. Arsitektur

### Lapisan

| Lapisan | Folder | Dipakai Android |
|---|---|---|
| Hitungan murni, tanpa Flutter | `lib/core/` | dipakai ulang |
| Hitungan murni khusus HP (aturan waktu, penyusun ringkasan) | `lib/core/seluler/` | baru |
| Model dan repository | `lib/data/` | dipakai ulang |
| Preferensi, cache JSON, pembungkus repository | `lib/data/seluler/` | baru |
| Provider data per fitur | `lib/features/<fitur>/data_*.dart` | dipakai ulang |
| Provider bersama | sekarang di `lib/features/shell/` | **USULAN**: pindah ke `lib/bersama/` di A1 |
| Layar desktop | `lib/features/*` lainnya | tidak dipakai |
| Layar HP | `lib/features/seluler/` | baru |
| Tema HP | `lib/ui/tema_seluler/` | baru |

Arahnya satu: layar membaca provider, provider membaca repository, repository membaca Supabase. Jangan menyebar `Platform.isAndroid`; perbedaan platform diselesaikan lewat entry point dan override provider.

### Provider bersama yang perlu dipindah (USULAN)

`features/swing/jurnal/data_jurnal.dart` dan `features/teknikal_saham/data_teknikal_saham.dart` mengimpor `features/shell/data_status.dart`. Padahal aturannya `features/seluler` tidak boleh menarik `features/shell` (R24). Login, saham terpilih, dan pembaruan Realtime juga masih ada di `shell`.

| Berkas di `features/shell/` | Yang dipakai HP |
|---|---|
| `auth_provider.dart` | `authProvider`, `AuthNotifier`, `StatusAuth` |
| `login_controller.dart` | `LoginController`, `StateLogin` |
| `saham_terpilih.dart` | saham yang sedang dibuka |
| `data_status.dart` | `waktuSekarangProvider` dan provider status per sumber |
| `pembaru_live.dart` | `pembaruLiveProvider`, `PembaruData` |

Hanya pindah berkas dan ubah impor, tanpa mengubah perilaku, lalu `flutter test` harus tetap hijau. `data_status.dart` mengimpor provider data dari beberapa fitur; setelah dipindah, periksa bahwa tidak ada satu pun yang menarik widget desktop.

### Bootstrap dan struktur

`lib/bootstrap.dart` memuat bagian `main.dart` yang sama untuk dua platform: konfigurasi, init Supabase, override `ProviderScope`, dan galat bootstrap tanpa membocorkan konfigurasi. Zoom tetap urusan desktop.

```
lib/
  main.dart            desktop, perilaku tidak berubah
  main_android.dart    HP: bootstrap + override cache
  bootstrap.dart       bersama
  bersama/             provider yang dipindah dari shell (USULAN)
  core/seluler/        aturan ringkasan malam
  data/seluler/        pengaturan, cache JSON, pembungkus repository
  features/seluler/    app, router, kerangka, layar
  ui/tema_seluler/     warna, huruf, bentuk
```

### Rute

| Rute | Layar |
|---|---|
| `/login` | Masuk |
| `/ihsg` | IHSG, halaman awal |
| `/detail` | Detail saham terpilih |
| `/analisa` | Analisa dan Jurnal |
| `/analisa?kode=BBCA` | Rincian analisa (R2) |

Rute untuk Ringkasan malam, Pengaturan, Saring saham, dan Berita saham dinamai saat dikerjakan.

## 3. Tampilan dasar

**PUTUSAN** dari kanvas 6 Desember. Rincian ada di `rangkuman-kanvas-mobile-2026-12-06.md`.

- Gelap saja (**K6**). Tema HP terpisah dari `ZyColors` dan IBM Plex desktop.
- Warna: dasar `#0E1220`, permukaan `#171D31`, `#20273F`, `#2A3250`, garis `#262D47`; teks `#EEF0F8`, `#A9B0C8`, `#98A0BA`; lavender `#B8B2FF` (hero, pilihan aktif), kunyit `#F5C451` (perlu perhatian), naik `#4BE3A0`, turun `#FF7A8A`.
- Huruf Bricolage Grotesque dan Plus Jakarta Sans, dibundel di aset.
- Navigasi berupa dock pil mengambang tiga tab. Tidak ada geser antar tab (R18).
- Arah naik dan turun memakai ikon garis tren, bukan ▲▼. Tanda +/− tetap, ◆ untuk netral. `CLAUDE.md` aturan f perlu catatan pengecualian ini.
- Ikon status: segar ●, sebagian ◐, basi ◔, kosong ○. Dimatikan: kanvas ⊘, kode ○ (belum diputuskan).
- Teks mengikuti ukuran sistem sampai 200%; angka penting tidak dipotong; tabel jadi kartu bila tidak muat.
- Area sentuh 48 x 48 dp (**K20**, belum diputuskan; kanvas menulis 44 px).
- Angka ringkas "rb, jt, M, T", angka penuh saat diketuk (R17).
- Orientasi tidak dikunci. Landscape hanya diperlakukan khusus untuk chart.
- Tombol back: dari Detail dan Analisa ke IHSG, dari IHSG keluar. Lembar yang terbuka ditutup lebih dulu.

## 4. Data

### Sumber

| Kebutuhan | Tabel atau view | Repository |
|---|---|---|
| Harga dan chart | `price_history`, `v_price_freshness` | `HargaRepository.bar(ticker, jumlah)`, `kesegaran(ticker)` |
| Watchlist | `watchlist` | `baca()` saja; `tambah`, `nonaktifkan`, `ubahBroker` tidak dipanggil |
| Universe dan sektor | `emiten_sektor`, `sektor_master` | universe `saham()` |
| Sinyal dan perhatian harian | `v_orbit_harian` | orbit `baca()` |
| Kategori BIG dan RITEL | `v_broker_kategori` | `semua()` |
| Broker summary | `broker_summary_row`, `broker_capture_batch`, `broker_daily` | `ringkasan()`, `seriFlow()` |
| Net broker per hari | `v_broker_net_harian`, `broker_group`, `v_broker_coverage`, `v_broker_streak` | `netHarian()`, `kelompok()`, `infoData()` |
| Berita | `news_item`, `news_ticker`, `news_fetch_log` | `berita()`, `hariDiambil()` |
| Analisa swing | `swing_analisa` | `semua()` |
| Status level | `swing_status` | `statusSemua()` |
| Sinyal ML | `ml_prediction`, `ml_model`, `ml_cycle`, `market_signal` | repository ML |

Nama tabel dan kolom hanya dari `docs/kontrak-data.md` dan repository yang ada. Dilarang `select('*')` untuk ML dan dilarang membaca `ml_model.params`.

### Fakta yang sudah dicek (7 Desember)

- **`swing_status` sudah terpasang** (3 Desember, `sql/012`) dan sudah dibaca desktop. Diisi server oleh `evaluasi_swing_status`, pg_cron `swing-status-harian` 21.30 WIB, Senin sampai Jumat.
- Status: `menunggu_entry`, `entry_tersentuh`, `tp1_tersentuh`, `tp2_tersentuh`, `sl_tersentuh`, `terlewat`, `batal_sebelum_entry`, `ambigu`, `kedaluwarsa`. Analisa tanpa baris ditulis "Belum dievaluasi".
- **`mendekati_level` dihitung server**, jarak 2% atau kurang dari harga tutup terakhir: untuk `menunggu_entry` ke zona entry; untuk `entry_tersentuh` dan `tp1_tersentuh` ke SL atau target berikutnya. HP memakai kolom ini. Persentase jarak untuk ditampilkan dihitung dari level dan harga yang sama.
- Kedaluwarsa: zona entry tidak tersentuh dalam 10 bar setelah tanggal acuan (parameter fungsi server).
- `v_orbit_harian` menyimpan 11 hari (`hari_ke` 0 sampai 10, 0 terbaru). Apakah kode perhatian broker terisi untuk hari lampau: **PERLU DICEK**.
- `news_item` punya `sentiment_label`, `sentiment_score`, `summary_ai`. Seberapa lengkap isinya di database: **PERLU DICEK**.
- `broker_master`: dibaca sejak A12 (`broker_code`, `nama_sekuritas`, Lampiran B Fase 1). Isinya belum diperiksa pada data asli; kode tanpa nama tampil kodenya saja.
- `v_broker_kategori_rentang` yang disebut dokumen kebutuhan tidak dirujuk kode app.
- `HargaRepository.bar` tidak punya parameter "sebelum tanggal". Muat lebih panjang berarti ambil ulang dengan `jumlah` lebih besar.
- `price_history.volume` dalam lembar. 1 lot = 100 lembar.
- IHSG adalah `^JKSE`, hanya ada di app, tidak di `watchlist`.

### Penyimpanan di HP (PUTUSAN K5)

| Isi | Tempat |
|---|---|
| Sesi login | `flutter_secure_storage` (sudah ada) |
| Pengaturan | `SharedPreferencesWithCache`, kunci `seluler.*` |
| Data terakhir | berkas JSON, tanpa Drift |
| 10 ringkasan malam terakhir (R3) | berkas lokal |
| Log galat (R16) | berkas lokal, tanpa token dan isi data |

Kunci pengaturan (**PUTUSAN** 7 Desember): `seluler.saham_terakhir`, `seluler.saringan_jurnal`, `seluler.notif.*`, `seluler.izin_notif_ditanya`, `seluler.notif.terakhir_diberitahu`. Tab terakhir tidak disimpan.

Cache: satu berkas per kunci kueri, amplop `{versi, diambilPada, data}`, waktu disimpan UTC dan ditampilkan WIB, tulis atomik. Berkas rusak atau versi lama dianggap tidak ada. Yang disimpan: bar harga saham yang terakhir dilihat (paling banyak 30 saham), ringkasan IHSG, `swing_analisa`, `swing_status`, salinan watchlist.

Perilaku:

- Tampilkan cache dulu lalu segarkan, dengan "diperbarui 20.14" (R10). Tarik ke bawah untuk menyegarkan.
- Offline: tag teks "OFFLINE · diambil 5 Des 20.14". Itu tag, bukan status baru.
- Gagal tanpa cache: status kosong atau galat dan tombol "Coba lagi", tanpa angka pengisi (R12).
- Realtime dan pemeriksaan berita berkala berhenti saat app di latar belakang.
- Keluar akun menghapus cache. `keluar()` sekarang hanya lokal; mencabut sesi dari jauh bila HP hilang **PERLU DICEK**.

### Status dan angka

Lima status (**PUTUSAN K2**): `segar`, `sebagian`, `basi`, `kosong`, `dimatikan`. View database tidak diubah; pemetaan dari `v_price_freshness` tetap di app. Setiap panel punya tampilan untuk kelimanya.

Nol sungguhan ditulis "0", tidak ada data ditulis "-" (aturan d). Format angka Indonesia (aturan g). Tanggal data di kepala kartu, bukan "hari ini" (R21). Semua waktu WIB (R13), memakai `lib/core/berita/hari_bursa.dart` dan `libur_bursa.dart`.

## 5. Layar

Nomor dalam kurung adalah nomor artboard di `desain/png/`.

### Kerangka dan masuk (1, 16)

Bar atas: judul tab, kode saham terpilih, cari, lonceng ringkasan, pengaturan, tag kesegaran. Masuk memakai akun yang sama dengan laptop; kata sandi tidak disimpan. Keadaan pertama kali: memuat tanpa cache, watchlist kosong, belum ada analisa, jurnal 0 hasil.

### Tab IHSG (2)

Urutan mengikuti artboard 2:

1. IHSG: nilai, perubahan, waktu data, chart dengan rentang 1B, 3B, 6B, 1T, Maks.
2. Watchlist saya, baca saja (R1): harga, perubahan, status swing, kategori BIG atau RITEL, "perlu keputusan".
3. Saring saham: chip Akum, Dist, Sinyal naik, Sinyal turun, Perhatian dengan jumlah, lima saham teratas, "Lihat semua".
4. Teknikal IHSG ringkas: Stoch RSI, MA20, MA50, MACD.
5. Status data malam ini.
6. Analisa swing IHSG dan sinyal ML IHSG. Kanvas menulis "-" karena model dihitung per saham; apakah ada baris ML untuk `^JKSE`: **PERLU DICEK**.
7. Pasar global sebagai daftar.
8. Berita pasar, judul saja, ketuk membuka peramban.

### Saring saham (18, 21)

Chip yang sama, pilihan BIG atau RITEL, kelompok Akumulasi, Distribusi, Campur, Belum ada data, kolom 7D, 1M, 3M. Aturan sama dengan Orbit desktop: A net beli, D net jual, konsisten bila 7D sama dengan 1M, RITEL dihitung sendiri, hanya saham B. Chip Sektor disembunyikan (**K19**). Sinyal naik dan turun diberi keterangan "belum diuji, bukan prediksi" (**K21**). Ini bukan Pemindai lengkap; Pemindai dan peta panas fase 2 (**K12**).

### Tab Detail (3, 7, 8, 13, 19, 20)

Satu halaman gulir:

1. Kode, nama, harga (tick IDX), perubahan, tanggal data, status, ganti saham.
2. Candle harian, awal 60 bar, MA20, MA50, toggle Bollinger, MACD, Stoch RSI, S/R. Garis diberi label teks.
3. Strip analisa swing bila ada, ketuk ke Rincian.
4. Teknikal ringkas: jumlah kategori Naik, Turun, Netral, Data kurang, Tidak ada, tanpa skor, sama dengan ringkasan tab Teknikal saham. Ini mengikuti kanvas; dokumen kebutuhan 6 Desember menulis "Teknikal 10 baris".
5. Pilih satu (**K11**): **Broker** atau **Teknikal saham**.
6. Broker: broker summary Semua atau Asing, 5 beli dan 5 jual teratas dalam lot; BIG dan RITEL 7D, 1M, 3M; big player vs ritel (saham B); net broker per hari dengan penanda hari bolong; broker flow kumulatif (**K17**, PUTUSAN 8 Des 2026; filter Asing nonaktif seperti desktop).
7. Teknikal saham: 9 kategori mengikuti `docs/teknikal-per-saham/`. "Tidak ada" punya hitungan sendiri, bukan netral (**PUTUSAN 7 Desember**). Hanya kondisi yang cocok yang tampil.
8. Berita saham: sentimen dan 3 judul, lalu layar semua berita (**K16**, PUTUSAN 8 Des 2026). Rentangnya 5 hari bursa, bukan 7 hari seperti di kanvas, karena server menghapus berita yang lebih lama (`sql/010_cron_berita.sql`). Judul yang belum dinilai tampil tanpa label.
9. Sinyal ML: `prob_up` banding `base_rate` sekitar 0,27, ditulis sebagai peluang menyentuh batas atas lebih dulu, pendukung minor.

Rentang Latest, 7D, 1M, 3M di broker summary ditampilkan (**K18**, PUTUSAN 8 Des 2026); rentang tanpa tangkapan ditulis "-".

Chart: geser menggulir waktu, cubit zoom, tekan lama crosshair, ketuk dua kali kembali ke awal; kotak OHLC di atas chart. Muat 250 bar lalu tambah saat digulir (**USULAN**). Landscape layar penuh. Label pembaca layar berisi ringkasan harga.

Cari saham (7): IHSG disematkan, watchlist aktif, lalu universe. Kode 4 huruf. Hanya memilih. Saham terpilih dipakai bersama Detail dan Analisa.

### Tab Analisa (4, 5, 6)

- Daftar: "perlu keputusan" di atas (batal, terlewat, kedaluwarsa, dan status lain yang menuntut keputusan), lalu yang berjalan, tag status, tanda mendekati level, waktu evaluasi.
- Rincian (6): keputusan Claude (UP TREND, SIDEWAYS, DOWN TREND), keyakinan 1 sampai 5 (menilai rencana, bukan arah), tangga level dengan R:R, harga sejak analisa, chart swing, dasar argumen, "Batal bila", pemeriksaan data, riwayat saham itu. `catatan`, `gap_tanggal`, dan `gap_keterangan` ditampilkan bila ada.
- Jurnal (5): win rate (TP1+TP2)/(TP1+TP2+SL) dengan Wilson 95% dan n, peringatan di bawah 30, kurva ekuitas, distribusi R, per arah, per keyakinan, riwayat dengan saringan yang diingat. Tanpa ekspor CSV. Pakai fungsi `core` yang sama agar angkanya sama dengan desktop.

### Ringkasan malam, Pengaturan, Offline (9, 10, 11, 14, 15)

- Ringkasan: bagian status berubah, mendekati level, BIG atau RITEL, akan kedaluwarsa, perhatian baru, kesegaran data. Bagian tanpa isi tampil dengan 0. Pindah antar tanggal, 10 terakhir.
- Pengaturan: saklar per jenis, saham dibisukan, status izin, tautan pengaturan baterai, waktu pemeriksaan terakhir, waktu data diperbarui, salin log galat, versi dan commit, keluar.
- Offline: data lama diredupkan, tidak disembunyikan.

## 6. Notifikasi

**PUTUSAN K7 dan K9**: pemeriksaan latar belakang di HP, satu ringkasan per malam hari bursa. FCM hanya dipertimbangkan bila cara ini terbukti sering terlambat; bila dipakai, lewat topik tanpa menulis ke Supabase (**K8**).

Alur (WorkManager tiap 1 jam, butuh jaringan):

1. Berhenti bila: akhir pekan, libur bursa, tahun tanpa kalender, belum 21.30 WIB, atau ringkasan tanggal itu sudah terkirim.
2. Isolate latar memuat sesi dari secure storage (**PERLU DIUJI** di HP). Offline: diam. Sesi habis: satu notifikasi "Masuk ulang", lalu berhenti (R14).
3. `select` kolom eksplisit, sekalian isi cache watchlist dan analisa (R9).
4. Susun ringkasan, buang saham yang dibisukan (R7), simpan, kirim sekitar 22.00 WIB.
5. Bila sampai 22.30 harga atau broker hari itu belum masuk, ringkasan menyebutnya, bukan diam.

| Isi, berurutan | Sumber | Aturan |
|---|---|---|
| Status level berubah | `swing_status` banding catatan terakhir | semua kecuali menunggu dan entry diberi tanda perlu keputusan |
| Mendekati level | `swing_status.mendekati_level` | R4, dihitung server |
| Akan kedaluwarsa besok | `swing_status` dan umur analisa | batas 10 bar (**USULAN**); hitung bar, jangan hari kalender |
| BIG atau RITEL berubah | `v_orbit_harian.perhatian_alasan` | jadi konsisten AKUM atau DIST, saham B, hanya saat berubah |
| Perhatian baru | `v_orbit_harian.perhatian_alasan` | Stoch RSI di atas 95 atau di bawah 5, ubah harian 4% atau lebih |
| Jumlah perlu keputusan dan kesegaran | `swing_status`, `v_price_freshness`, `broker_capture_batch` | selalu ada |

Tanpa perubahan tetap dikirim ("Tidak ada perubahan status; data segar"). Teks menyebut tanggal data. Status berasal dari bar harian, bukan peringatan seketika.

- Mati bawaan: analisa baru tersimpan, sinyal ML, berita per saham, fundamental mingguan.
- Satu channel per jenis. Ketuk ringkasan membuka Ringkasan malam; ketuk satu saham membuka rinciannya (R2). Artboard 14 juga punya tombol "Bisukan".
- Izin diminta saat saklar notifikasi pertama dinyalakan. Bila ditolak, ringkasan tetap dihitung dan bisa dibuka dari lonceng.
- Tanpa `SCHEDULE_EXACT_ALARM`.

## 7. Paket dan konfigurasi Android

Sudah ada: Riverpod, go_router, `supabase_flutter` 2.18.3, `flutter_secure_storage` 11.2.0, `shared_preferences` 2.5.6. Ditambah (dicek di pub.dev 7 Desember): `path_provider` 2.1.6 (A2), `flutter_local_notifications` 23.0.4 dan `workmanager` 0.10.10 (A3).

`flutter_local_notifications` 23 meminta compileSdk 37, AGP 9.1.1, `desugar_jdk_libs` 2.1.4, Java 17. SDK di laptop baru sampai platform 36; perintahnya ada di README bagian Persiapan.

- `applicationId` `id.zystock.zystock` (**PUTUSAN** 7 Desember). Tetapkan sebelum APK pertama; mengubahnya berarti app baru.
- `android:allowBackup="false"`, izin INTERNET, lalu `POST_NOTIFICATIONS` di A3.
- `--dart-define-from-file=env/app.json`; `env/app.json` tetap di luar git.
- Rilis: keystore di luar repo, `--split-per-abi --obfuscate --split-debug-info`, `version` naik tiap rilis (R25).
- Ikon adaptive dari logo konsep A "Z yang naik" (**K13**), sumber di `logo/`.

## 8. Urutan tahap

| Tahap | Isi | Butuh | Selesai bila |
|---|---|---|---|
| A1 | Fondasi: platform, bootstrap, provider bersama, router, tema, masuk, dock | Persiapan SDK | APK debug terpasang, sesi bertahan, desktop sama |
| A2 | Pengaturan, cache, latar belakang, keluar | A1 | mode pesawat tetap menampilkan data terakhir |
| A3 | Notifikasi, Ringkasan malam, Pengaturan | A2 | notifikasi uji tampil, lalu uji seminggu |
| A4 | Tab IHSG | A1, A2 | data sungguhan di HP |
| A5 | Saring saham | A4 | jumlah sama dengan Orbit desktop |
| A6 | Detail inti, chart sentuh, cari, landscape | A4 | chart lancar di HP |
| A7 | Broker | A6 | cocok dengan desktop untuk 2 saham |
| A8 | Teknikal saham dan hitungan "Tidak ada" | A6 | tes desktop dan HP hijau |
| A9 | Analisa dan Rincian | A6 | status sama dengan desktop |
| A10 | Jurnal | A9 | angka sama dengan desktop |
| A11 | Berita | A4, A6, jawaban K16 | 0 dan "-" benar |
| A12 | Broker flow kumulatif | A7, jawaban K17 | cocok dengan panel desktop |
| A13 | Ikon, golden, APK rilis | tahap fase 1 | terpasang, daftar uji terisi jujur |

A3 dikerjakan sebelum A9, jadi tautan notifikasi ke rincian saham baru berfungsi penuh setelah A9. Urutan dokumen kebutuhan: A1, A2, A6, A7, A8, A9, A10, A4, A5, A11, A3, A13.

Setiap tahap diakhiri `flutter analyze` bersih, `flutter test` hijau, dan commit kecil `Ax-android: ...`, tanpa push. Uji: unit untuk hitungan dan cache, widget untuk lima status, ukuran 360x800 dan 412x915 pada teks 1,0, 1,3, 2,0 (R23), batas impor (R24), prototipe `DATA_MODE=sample` di HP sungguhan (R22), lalu uji dengan data live.

## 9. Keputusan

### PUTUSAN 6 Desember

| No | Isi |
|---|---|
| K1 | Android target resmi, tiga tab; `CLAUDE.md` aturan a diperbarui |
| K2 | Enum lima status; view database tidak diubah |
| K3 | Watchlist hanya dibaca di HP |
| K4 | Level swing yang disesuaikan tidak disimpan; HP hanya membaca |
| K5 | Cache berkas JSON, tanpa Drift |
| K6 | Tema gelap saja |
| K7 | Notifikasi lokal dengan pemeriksaan latar; FCM hanya bila terbukti sering terlambat |
| K8 | Bila FCM: topik, tanpa tulis ke Supabase |
| K9 | Satu ringkasan malam: status level, BIG dan RITEL, Perhatian, kesegaran |
| K10 | APK manual, HP Ikhsan saja |
| K11 | Chip Detail fase 1: Broker dan Teknikal saham; Fundamental fase 2 |
| K12 | Peta panas dan Pemindai di fase 2 |
| K13 | Logo konsep A |
| K14 | Cabang `fitur/android` dari pekerjaan yang sudah dikomit |
| K15 | Tanpa kunci app |

### PUTUSAN 7 Desember

- Ikon `basi` ◔.
- Teknikal saham: "Tidak ada" tidak dihitung netral, berlaku di desktop dan Android.
- Implementasi Android dikerjakan Ikhsan lewat Claude CLI.
- `applicationId` `id.zystock.zystock`.
- Cache bar harga disimpan paling banyak 30 saham.
- Batas tunggu satu permintaan ke server 20 detik.
- Nama kunci pengaturan seperti di bagian 4.
- Teks "diperbarui" menyertakan tanggal.
- Tombol keluar sementara hanya di tab IHSG.

### PUTUSAN 8 Desember (A4 dan A5)

Ikhsan: ketentuan disamakan dengan desktop, selebihnya mengikuti rekomendasi implementasi.

Disamakan dengan desktop:

- Angka chip Saring saham, termasuk "0", sama dengan chip Orbit.
- Urutan saham di Saring saham: perubahan terbesar dulu (menurut nilai mutlak), seperti daftar Orbit. Artboard 2 mengurutkan sinyal menurut skor; itu tidak dipakai.
- Kata MACD mengikuti tanda histogram: Menguat di atas nol, Melemah di bawah nol, Tetap tepat nol.
- Berita pasar paling banyak 12 judul.

Rekomendasi implementasi (khusus HP):

- Chip awal Saring saham "Akum"; urutan chip mengikuti artboard.
- Chip "Dist" menaruh kelompok Distribusi paling atas di layar lengkap.
- Ringkasan layar lengkap menulis "-" bila belum ada satu pun saham B yang terkelompok.
- Catatan sinyal menyebut broker ikut dihitung bila datanya lengkap.
- Kartu watchlist menulis "campur" bila 7D dan 1M berbeda.
- Rentang grafik IHSG: 21, 63, 126, 250, dan 1.300 bar.
- Status bursa di kepala layar: buka 09.00 sampai 16.00 WIB pada hari bursa.
- HP tidak membaca ulang analisa swing tiap 30 detik (desktop tetap); data dibaca ulang saat ditarik atau app dibuka lagi.

### Belum diputuskan

| No | Pertanyaan | Saran dokumen kebutuhan |
|---|---|---|
| K16 | Berita per saham dengan sentimen masuk fase 1? | PUTUSAN 8 Des 2026: ya. Hari tanpa berita ditulis "0" bila log sumber (`news_fetch_log`, `ticker` null) mencatat pengambilan dalam 5 hari bursa, selain itu "-" |
| K17 | Broker flow kumulatif, maksimal 8 garis? | PUTUSAN 8 Des 2026: ya |
| K18 | Rentang Latest, 7D, 1M, 3M di broker summary? | PUTUSAN 8 Des 2026: keempatnya tampil, rentang kosong "-" |
| K19 | Filter sektor? | tunda sampai tabel sektor terisi |
| K20 | Area sentuh 44 px atau 48 dp? | 48 dp di kode |
| K21 | Chip Sinyal naik dan turun yang belum di-backtest? | tampil dengan keterangan "belum diuji, bukan prediksi" |
| Lain | Ikon `dimatikan` ○ atau ⊘ | biarkan ○ sampai diputuskan |
| Lain | Teknikal di Detail: ringkasan (kanvas) atau 10 baris | ikuti kanvas |
| Lain | Pindah provider bersama ke `lib/bersama/` | lakukan di A1 |

### Rekomendasi R1 sampai R26 (disetujui 6 Desember)

| No | Isi | Tahap |
|---|---|---|
| R1 | Kartu "Watchlist saya" di IHSG | A4 |
| R2 | Ketuk notifikasi membuka tempat yang tepat | A3, A9 |
| R3 | Ringkasan malam menyimpan 10 terakhir | A3 |
| R4 | "Mendekati level" 2% | A3, A9 |
| R7 | Bisukan saham dari ringkasan | A3 |
| R9 | Ambil data di muka saat pemeriksaan malam | A3 |
| R10 | Cache dulu, lalu segarkan | A2 |
| R12 | Pemulihan saat data basi | A2 |
| R13 | Zona waktu tetap WIB | A2, A3 |
| R14 | Notifikasi sesi habis satu kali | A3 |
| R15 | Tautan pengaturan baterai, waktu pemeriksaan terakhir | A3 |
| R16 | Log galat lokal bisa disalin | A3 |
| R17 | Angka ringkas di layar sempit | A4 |
| R18 | Tidak ada geser antar tab | A1 |
| R19 | Label pembaca layar | semua |
| R21 | Tanggal data di kepala kartu | A4 dan seterusnya |
| R22 | Prototipe data contoh di HP sungguhan | A1 |
| R23 | Golden dua ukuran HP, tiga skala teks | A4, A13 |
| R24 | Tes batas impor | A1, A13 |
| R25 | Obfuscate, simbol debug, tampilkan versi dan commit | A3, A13 |

Ditunda ke fase 2: R5 (widget layar utama), R11 (hemat data), R20 (getar). Dibuang: R6 (bagikan analisa), R8 (catatan pribadi), R26 (cek pembaruan APK).

## 10. Risiko dan hal terbuka

| Risiko | Akibat | Tindakan |
|---|---|---|
| `anon` dan `authenticated` masih punya hak tulis tingkat tabel di `swing_analisa`, termasuk `TRUNCATE` yang tidak dibatasi RLS (temuan 3 Desember, `docs/kontrak-data.md` bagian 11) | kunci publishable ikut di dalam APK | putuskan pencabutan hak lewat SQL di repo ML sebelum APK dipasang |
| Status RLS Q2 tidak seragam di catatan (`CLAUDE.md` menulis belum diterapkan; cabang `origin/docs/q2-rls-terapan` menulis sudah) | data bisa ditulis dari luar bila belum | pastikan sebelum APK pertama |
| Penghemat baterai menahan WorkManager | ringkasan terlambat atau hilang | waktu pemeriksaan terakhir, uji seminggu |
| Secure storage di isolate latar belum diuji | notifikasi tidak jalan | uji di awal A3 |
| Platform Android 37 belum terpasang | build gagal | jalankan Persiapan |
| Kalender 2027 belum dicocokkan ke IDX, 2028 belum ada | notifikasi di hari yang salah atau diam | cocokkan 2027, tambah 2028 sebelum perlu |
| Pindah provider dari `shell` | desktop bisa rusak | tes penuh sebelum lanjut |
| Chart memuat banyak bar | boros memori dan kuota | muat bertahap |
| Data broker hanya sebagian saham | panel broker sering sebagian | tampilkan cakupan apa adanya |
| Tabel sektor kosong | filter sektor tidak berguna | disembunyikan |
| Keystore hilang | pembaruan APK ditolak Android | cadangkan di luar repo |

## 11. Fase 2

Jangan dikerjakan sebelum fase 1 selesai: Fundamental ringkas di Detail, peta panas dan Pemindai lengkap, widget layar utama, FCM bila notifikasi lokal tidak andal, filter sektor, mode hemat data, getar pada crosshair, dan sinkron level swing yang disesuaikan (butuh tabel baru dan perubahan aturan b). Rinciannya di `prompt-cli-android-f2-fase2.md`.
