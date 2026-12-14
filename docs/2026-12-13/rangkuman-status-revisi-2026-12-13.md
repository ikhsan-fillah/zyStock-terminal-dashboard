# Rangkuman status revisi app Android, 13 Desember 2026

Status: DRAF untuk ditinjau Ikhsan. Dibuat dari keadaan repo di laptop (hanya dibaca: git log, git show, git ls-tree, grep). Tidak ada kode yang diubah, tidak ada commit, tidak ada push.

Dasar: `docs/2026-12-09/rangkuman-revisi-2026-12-09.md` dan `docs/2026-12-09/prompt-cli-android-revisi-2026-12-09.md`, serta `docs/2026-12-11/` (UX).
Cabang aktif di laptop saat dibaca: `fitur/android-ux-20261211`.

## 1. Kesimpulan

Revisi 9 Des 2026 (REV1 sampai REV11) SUDAH DIKERJAKAN di cabang lokal `fitur/android-revisi-20261209` (commit REV0 sampai REV12). Cabang `fitur/android-ux-20261211` memuat semua commit itu, ditambah UX1 sampai UX5.

Akibatnya, prompt 9 Des untuk menjalankan REV1 sampai REV11 dari awal TIDAK perlu dijalankan lagi. Menjalankannya ulang akan menduplikasi pekerjaan dan bisa bentrok dengan commit yang sudah ada.

Yang masih terbuka ada di bagian 4.

## 2. Keadaan per langkah

Kolom "Bukti" berisi apa yang dibaca sesi ini. Yang bertulis "dari commit" belum dibaca ulang di kode.

| Langkah | Commit | Keadaan | Bukti |
|---|---|---|---|
| REV0 | `bff805b` | Rangkuman 9 Des dan entri permintaan skema L (freshness_harian) | Commit ada |
| REV1 | `e4d2286` | TimeoutException dipetakan ke server, bukan offline | `lib/data/seluler/lapisan_cache.dart` baris 38 |
| REV2 | `4c1a6fc` | Banner offline hanya dari kunci utama | Getter `offline` memakai `_sajianUtama` (baris 111). Daftar kunci dari commit |
| REV3 | `373af4e` | "Coba lagi" menghapus tanda gagal lama sebelum mengambil ulang | Dari commit |
| REV4 | `c5946ce` | Batas tunggu kesegaran 8 dtk, tidak menunda ringkasan IHSG | `lib/data/seluler/repositori_cache.dart` baris 57 |
| REV5 | `4e03fdc` | Acuan tanggal bursa dari `ref_date` server | `lib/core/berita/hari_bursa.dart` baris 45, `lib/core/status/sumber_status.dart` baris 68 sampai 80 |
| REV6 | `14d79bf` | Jalur baca memakai tulis async dan atomik | `tulisAsync` dipakai di `lapisan_cache.dart` baris 212. Catatan: `tulis()` sinkron (`writeAsStringSync`) masih dipakai `pemeriksa_malam.dart` dan `simpanan_ringkasan.dart`, bukan jalur baca |
| REV7 | `549db34` | Satu kunci cache per saham, tambah bar hanya mengunduh selisih, Maks mengunduh riwayat penuh | Dari commit |
| REV8 | `110577c` | Daftar memakai `ListView.builder`, watchlist dipecah per baris kartu | `lib/features/seluler/halaman_tab.dart` baris 149. `KartuTunggu` dari commit |
| REV9 | `2f02bf4` | Hasil pemeriksaan splash, tanpa perubahan kode | Bagian 10 rangkuman 9 Des |
| REV10 | `58368e6` | Kartu kesegaran di Detail, bisa ditutup, hilang saat segar | `lib/features/seluler/kartu_kesegaran_detail.dart` baris 113 (tombol Tutup) |
| REV11 | `615ef7d` | Catatan dan hasil analyze dan test | Klaim dari commit: analyze bersih, 2490 tes hijau. Tidak dijalankan ulang |
| REV12 | `01cc8a8` | Watchlist tab IHSG hanya saham dengan `broker_collect` | Di luar prompt 9 Des. Berasal dari pertanyaan CBRE (lihat bagian 4 G) |

Keputusan K-R1 sampai K-R5:

- K-R1 (kartu kesegaran bisa ditutup, hilang saat segar): sudah diterapkan, REV10.
- K-R2 (default chart tetap 250, tambah 250, maks 1300; Maks mengunduh riwayat penuh): sudah diterapkan, REV7 (dari commit).
- K-R3 (tanpa teks baru "SERVER LAMBAT"): terverifikasi. Teks itu tidak ada di `lib/`.
- K-R4 (batas tunggu kesegaran 8 dtk): terverifikasi di kode.
- K-R5 (skeleton tanpa paket baru): `KartuTunggu` yang sudah ada dipakai, tanpa animasi (REV8).

## 3. Yang belum diverifikasi ulang

- `flutter analyze` dan `flutter test` di HEAD `fitur/android-ux-20261211` belum dijalankan oleh sesi dokumen ini. Angka 2490 tes berasal dari REV11, sebelum UX1 sampai UX5.
- Belum ada APK uji untuk keadaan sekarang. Tidak ada langkah yang membangunnya.

## 4. Yang masih terbuka

A. Database (skema L, `freshness_harian`): draf `sql/015_freshness_tabel.sql` ada di repo ML pada commit `3d7a4dc`, cabang `fase2/berita-rss`, dengan tulisan "draf, belum diterapkan". Dokumen ini belum memeriksanya ke Supabase. Sebelum penerapan, cek bahwa komentar definisi lama masih sama dengan `pg_get_viewdef` hari ini. Penerapan dibahas di thread ML setelah Ikhsan setuju dan SQL-nya ditampilkan (aturan k).

B. Pengukuran di HP (bagian 8 rangkuman 9 Des): belum ada hasilnya. Berkas `docs/2026-12-09/hasil-ukur-2026-12-09.md` tidak ada. Ikhsan yang mengukur. Template kosong disiapkan di `docs/2026-12-13/`.

C. Penyebab 504 belum terbukti (T3, D1 sampai D3 di rangkuman 9 Des). Perbaikan database tidak otomatis menghilangkan 504. Perbaikan di app (klasifikasi galat, banner, kesegaran) tetap berlaku.

D. Bentuk galat 504 dari paket `postgrest` belum dibaca dari sumber paket (T6).

E. Pembaca data yang belum lewat `RepositoriCache` belum diperiksa ulang (T12).

F. Definisi status di view memakai selisih hari kalender, sedangkan app memakai hari bursa. Belum dicek apakah ada kasus yang salah tampil (T15).

G. REV12 (watchlist hanya `broker_collect`): perlu konfirmasi Ikhsan. Catatan proyek mencatat CBRE masih `broker_collect = true` di Supabase, dan pertanyaan ini belum dijawab.

H. Cabang: semua cabang Android hanya lokal. `git branch -r` untuk android kosong. Keputusan push dan PR draft ada di tangan Ikhsan.

I. Working tree laptop: cabang aktif `fitur/android-ux-20261211`. Ada berkas tak terlacak `.claude/` dan `flutter_01.png`. Jangan di-add.

## Hasil verifikasi 13 Des

Tanggal: 13 Des 2026. HEAD `19c1f07`, 15 commit sejak `615ef7d`. Saat verifikasi tidak ada perubahan kode dan tidak ada kueri ke Supabase. Sesudahnya, atas persetujuan Ikhsan, butir 1 diperbaiki di `2e95bf5` (REV13). Nomor baris di bagian ini merujuk ke `19c1f07`.

- `flutter analyze`: "No issues found!".
- `flutter test`: 2690 lulus, 0 gagal ("All tests passed!"). Sesudah REV13: 2692 lulus, analyze bersih. Sesudah REV14: 2697 lulus, analyze bersih.
- REV1 sampai REV10 dan K-R1 sampai K-R5: ada di kode (REV9 memang hanya dokumen).

Selisih dan tambahan:

1. **5xx saat penyegaran token dianggap offline (DIPERBAIKI, REV13 `2e95bf5`).** Jalurnya: token login kedaluwarsa, penyegaran dijawab status 500 ke atas, `gotrue` 2.27.3 melempar `AuthRetryableFetchException`, lalu `jenisGagal` memetakannya ke offline. Sekarang galat berkode status masuk galat server.
   - Diuji dengan `SupabaseClient` asli dan server tiruan 504: bacaan lewat cache tidak pernah terkena, karena batas 8 atau 20 detik habis lebih dulu (sudah galat server). Yang terkena hanya bacaan tanpa cache (pesan di panel broker), sesudah sekitar 57 detik. Catatan verifikasi awal yang menyebut tampilan OFFLINE secara umum terlalu luas.
   - Pesan layar login dan label log galat sudah diperbaiki di `b973cd9` (REV14): status 500 ke atas sekarang "Server sedang bermasalah" dan dicatat "server (auth) <kode>". Belum diubah: tulis watchlist di desktop yang meminta masuk ulang (`lib/data/repositories/watchlist_galat.dart` baris 35 sampai 39).
2. **T6 terjawab (dari sumber paket).** `postgrest` 2.9.1: status bukan 2xx dengan isi bukan JSON menjadi `PostgrestException` berkode status, mis. `'504'` (`lib/src/postgrest_builder.dart` baris 551 sampai 571). App mengelompokkannya sebagai galat server. Paket hanya mengulang otomatis 503 dan 520, jadi 504 tidak diulang.
3. **Pilihan "Maks" hanya ada di chart IHSG** (`lib/core/seluler/tab_ihsg.dart` baris 25, 1.300 bar). Chart Detail tidak punya tombol Maks; bar bertambah 250 saat digulir ke kiri sampai 1.300. "Riwayat penuh" berarti paling banyak 1.300 bar.
4. **REV5 berlaku saat app dibuka lagi dari latar.** Pada buka dingin, data tersimpan tetap ditampilkan lalu disegarkan di belakang, juga di hari libur (`lib/data/seluler/lapisan_cache.dart` baris 149 sampai 154).
5. **T12: pembaca yang tidak lewat `RepositoriCache`.** Yang lewat cache hanya harga (bar, kesegaran), watchlist, dan swing (`lib/data/seluler/providers_seluler.dart` baris 181 sampai 204). Di layar HP tanpa cache berkas (nomor = baris `.from()` di `lib/data/repositories/`; tidak semua metodenya dipastikan terpanggil dari HP):
   - `universe_repository_live.dart` 18 (membaca `v_price_freshness` semua baris; dipakai Cari dan Saring)
   - `orbit_repository_live.dart` 103, 112, 120
   - `broker_repository_live.dart` 133, 149, 182, 194, 282, 305
   - `broker_lanjutan_repository_live.dart` 135, 152, 170, 205, 250, 257
   - `broker_master_repository_live.dart` 16
   - `kategori_broker_repository_live.dart` 53
   - `ml_repository_live.dart` 37, 55, 72, 85, 94, 110
   - `berita_repository_live.dart` 72, 86, 100, 119
   - `log_berita_repository_live.dart` 50
   - `penanda_berita_repository.dart` 17

   Isolate latar (ringkasan malam) juga memakai repositori live langsung (`lib/data/seluler/sesi_latar.dart` baris 182 sampai 186), termasuk `ringkasan_repository_live.dart` 18 dan 29.
6. **T15.** View memakai hari kalender: `lag_days = ref_date − last_date`, `<= 0` segar, `<= 4` terlambat, selain itu basi (draf `sql/015` commit `3d7a4dc`, yang menyalin definisi lama; definisi di database tidak dibaca ulang). Ambang ini tidak tertulis di `docs/kontrak-data.md`. App memakai keduanya:
   - `status` dan `lag_days` dari view: `lib/core/status/freshness_status.dart` baris 37 sampai 55 (`lag_days` hanya untuk makro, `<= 1`). App tidak membaca kolom itu untuk hal lain.
   - Hari bursa: `lib/core/status/sumber_status.dart` baris 119 sampai 129, `lib/features/seluler/data_ihsg_seluler.dart` baris 71 sampai 88, `lib/features/ihsg/data_pasar.dart` baris 45 sampai 57 (Pasar global), `lib/data/models/freshness_row.dart` baris 66 sampai 68.
   - Saham IDX: tidak ditemukan salah tampil, karena `terlambat` dan `basi` sama-sama menjadi basi.
   - Makro AS: lewat pemetaan view, hari Senin (`lag_days` 3) akan menjadi basi. Di HP, Pasar global tidak memakai pemetaan itu, jadi tidak terdampak.
7. Butir I: `git status` hanya menampilkan `docs/2026-12-13/` dan `flutter_01.png`; `.claude/` tidak muncul.
8. **Mode pesawat dengan token kedaluwarsa tidak menampilkan OFFLINE.** Di probe: bar lewat cache habis waktu di 20 detik dan ditandai galat server (GAGAL MEMPERBARUI). Dengan token masih berlaku: gagal di 7 detik dan ditandai offline. Perilaku lama sejak REV1 (batas waktu dianggap galat server), bukan akibat REV13. Probe mematikan penyegaran otomatis, jadi waktu di HP bisa berbeda; perlu dilihat saat mengukur. Belum diubah.

## 5. Riwayat

- 13 Des 2026: REV13 (`2e95bf5`) dikerjakan, butir 1 dikoreksi, butir 8 ditambahkan.
- 13 Des 2026: REV14 (`b973cd9`) dikerjakan: pesan login dan label log galat untuk 5xx.
- 13 Des 2026: hasil verifikasi L1 sampai L5 ditambahkan.
- 13 Des 2026: dokumen ini dibuat. Bagian 5 dan 7 rangkuman 9 Des belum mencerminkan keadaan sekarang. Bagian 10 sampai 12 di sana sudah mencatat REV9 sampai REV11.
