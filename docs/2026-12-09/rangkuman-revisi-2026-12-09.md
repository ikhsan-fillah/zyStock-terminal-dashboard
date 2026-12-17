# Rangkuman revisi app Android, 9 Desember 2026

Status: DRAF untuk ditinjau Ikhsan. Belum ada kode yang diubah. Belum ada commit atau push.
Cabang saat ditulis: `fitur/android` (HEAD `8e31157`, A13). Dokumen ini hanya menambah berkas di `docs/2026-12-09/`.
Prompt pelaksanaan: `prompt-cli-android-revisi-2026-12-09.md` (folder yang sama).

Dasar: laporan Ikhsan pukul sekitar 12.03 WIB (05:03 UTC) saat memakai app di HP, dan pembahasan 9 Des 2026.

## 1. Masalah yang dilaporkan

- Di HP, data lama butuh waktu lama untuk muncul.
- Muncul tanda OFFLINE. Tombol "Coba lagi" tetap menampilkan OFFLINE.
- Di dashboard Supabase tercatat `504` pada `GET /rest/v1/v_price_freshness`.

## 2. Temuan dan status buktinya

Status: TERBUKTI (dibaca dari kode atau database), DILAPORKAN (dari pembahasan, belum diukur ulang), BELUM TERBUKTI (dugaan).

| No | Temuan | Status | Sumber |
|---|---|---|---|
| T1 | View `v_price_freshness` memindai seluruh `price_history` dua kali per panggilan: CTE `ref` (`max(trade_date)`) dan CTE `last_bar` (`GROUP BY ticker`). Isi sekarang 209.304 baris, 168 ticker. | TERBUKTI | `pg_get_viewdef`, baca saja, 9 Des 2026 |
| T2 | Dijalankan manual, view butuh sekitar 0,19 dtk. | DILAPORKAN | Catatan pembahasan; tidak diukur ulang |
| T3 | Penyebab 504 BELUM TERBUKTI. Cron tidak tampak sebagai penyebab: semua job 8 sampai 9 Des tercatat `succeeded`. Job `news-12` pukul 05:00 UTC (dekat waktu laporan) berjalan 0,08 dtk. Satu-satunya yang lama adalah `sinyal-harian` (8 Des 14:05 UTC) sekitar 12 dtk. | TERBUKTI (cron), BELUM TERBUKTI (penyebab) | `cron.job_run_details`, baca saja |
| T4 | Log edge function tidak merekam panggilan itu. | DILAPORKAN | Pembahasan; belum dicek ulang |
| T5 | Batas tunggu satu permintaan di app 20 detik. `TimeoutException` diklasifikasikan sebagai `JenisGagal.offline`. | TERBUKTI | `lib/data/seluler/lapisan_cache.dart` (`batasWaktu`, `jenisGagal`) |
| T6 | `PostgrestException` diklasifikasikan sebagai `JenisGagal.server`, bukan offline. Jadi 504 yang sampai sebagai `PostgrestException` seharusnya tampil "GAGAL MEMPERBARUI", bukan OFFLINE. Bentuk galat 504 dengan badan non-JSON belum diperiksa di paket `postgrest` (versi di `pubspec.lock`). | SEBAGIAN; perlu baca sumber paket | `lapisan_cache.dart`, `pubspec.lock` |
| T7 | Banner OFFLINE muncul bila SATU kunci gagal offline. `LapisanCache.offline` memeriksa semua kunci, termasuk kunci `kesegaran|<ticker>`. Satu view yang lambat membuat seluruh app tampil OFFLINE. | TERBUKTI | `lapisan_cache.dart` (getter `offline`) |
| T8 | "Coba lagi" menjalankan `segarkanSemua`. Fungsi itu membuang provider dan hasil tunggu, tetapi TIDAK menghapus tanda gagal yang lama. Tanda hanya hilang bila ada kunci yang berhasil diambil dari server (`_pulihkan`). Jika view tetap lambat, OFFLINE tetap muncul. Ini cocok dengan gejala "Coba lagi masih offline". | TERBUKTI (mekanisme); cocok dengan gejala | `kontrol_cache.dart` (`segarkanSemua`), `lapisan_cache.dart` (`_pulihkan`) |
| T9 | Ringkasan IHSG menunggu kesegaran selama kesegaran masih memuat (sampai batas 20 dtk). Jadi view yang lambat MENUNDA ringkasan IHSG. Bar IHSG sendiri tidak diblokir. | TERBUKTI | `lib/features/seluler/data_ihsg_seluler.dart` (sekitar baris 100 sampai 114) |
| T10 | Chart Detail: default 250 bar (`barAwalDetail`), tambah 250 per langkah, maks 1300 (`barMaksDetail`). Bukan 60 bar. Kunci cache bar dibuat per jumlah (`KunciCache.bar(ticker, jumlah)`), sehingga setiap langkah membuat entri cache baru. | TERBUKTI | `lib/core/seluler/detail_saham.dart`, `lib/data/seluler/repositori_cache.dart` |
| T11 | Tulis cache sudah atomik (berkas `.tmp` lalu `renameSync`), tetapi memakai `writeAsStringSync` di isolate utama, dipanggil dari jalur baca. Untuk JSON besar ini bisa membuat UI tersendat. Dampaknya belum diukur. | TERBUKTI (kode); dampak BELUM DIUKUR | `lib/data/seluler/cache_json.dart` (sekitar baris 92 sampai 102) |
| T12 | Satu pintu data sudah ada sebagian: `RepositoriCache` membungkus `HargaRepository`, dan `providers_seluler.dart` (baris 111) mengganti `hargaRepositoryProvider` dengan versi cache. Pembaca yang belum lewat cache perlu dicek di tahap app. | SEBAGIAN | `lib/data/seluler/providers_seluler.dart`, `repositori_cache.dart` |
| T13 | Write-through dan cache JSON tanpa Drift sudah ada sejak A2. | TERBUKTI | Riwayat commit `4fc7bec`, `d3e7981` |
| T14 | Belum ada cek tanggal bursa terakhir di server. Acuan "data terlambat" memakai jam HP (`hariBursaSeharusnya(sekarang)`) dan kalender libur 2026 yang tercatat di kode. Padahal `ref_date` dari view sudah tersedia sebagai acuan server. | TERBUKTI | `lib/data/seluler/...` dan `lib/core/berita/hari_bursa.dart`, `data_ihsg_seluler.dart` |
| T15 | Definisi status di view memakai selisih hari KALENDER: `lag_days <= 0` segar, `<= 4` terlambat, selain itu basi. Aturan hari bursa di app dipisah. Definisi ini dipertahankan, tetapi perlu dicek ulang saat tahap app. | TERBUKTI (definisi) | `pg_get_viewdef`, baca saja |
| T16 | Skeleton loader TIDAK ADA (pencarian `skeleton` dan `shimmer` kosong). `ListView` di tab IHSG (`halaman_tab.dart` baris 106) bukan builder. Watchlist memakai `Column` (`panel_watchlist_ihsg.dart` baris 52). | TERBUKTI | Pencarian kode |
| T17 | Di Detail TIDAK ADA kartu kesegaran tersendiri. Yang ada: `TagStatus` di kepala Detail (`layar_detail_seluler.dart` baris 333). Kartu kesegaran yang ada berada di Ringkasan malam (`layar_ringkasan.dart`, `_KartuKesegaran`). Maksud Ikhsan sudah dikonfirmasi (K-R1). | DIJAWAB Ikhsan 9 Des: ya, kartu bisa ditutup (K-R1) | Pencarian kode |
| T18 | `layar_masuk.dart` tidak menunggu pemuatan data. Apa saja yang ditunggu splash belum diperiksa. | BELUM DIPERIKSA | Tahap app |

Ringkasan: permintaan (a) satu pintu, (b) write-through, dan (c) cache JSON SEBAGIAN atau SUDAH ADA. Masalah utama ada di klasifikasi galat (T5, T6), banner global (T7), cara "Coba lagi" (T8), dan kunci kesegaran yang menunda ringkasan (T9). Itu bukan karena cache belum ada.

## 3. Penyebab yang mungkin (dugaan, BELUM TERBUKTI)

- D1. View lambat saat database sibuk atau jaringan HP lambat, sehingga gateway menjawab 504. Angka 0,19 dtk diukur di kondisi lain.
- D2. Galat 504 sampai ke app sebagai `TimeoutException` (20 dtk), lalu tampil OFFLINE (T5, T7).
- D3. Batas waktu statement untuk role `authenticated` di Supabase memotong query. Belum diverifikasi; perlu baca dokumentasi Supabase.

Keputusan sementara: dua perbaikan tetap dikerjakan. Keduanya mengurangi kerja view dan memperbaiki salah tampil, apa pun penyebab 504-nya. Perbaikan database tidak otomatis menjamin 504 hilang. Karena itu perbaikan app (klasifikasi galat dan banner) penting juga.

## 4. Keputusan dari pembahasan 9 Des 2026

Keputusan Ikhsan yang sudah dicatat di koordinator:

- DB: view diganti menjadi tabel kecil (sekitar 168 baris, satu per saham) yang diperbarui setelah ingest harian. Definisi status dipertahankan.
- DB: SQL hanya dirancang, TIDAK diterapkan ke Supabase tanpa persetujuan Ikhsan. Menurut aturan k `CLAUDE.md`, perubahan skema dikerjakan di thread ML (repo `zyStock-machine-learning`, folder `sql/`).
- App: satu pintu data, write-through, cache JSON (bukan SQLite, Hive, atau Drift).
- App: cek tanggal bursa di server, bukan tanggal hari ini. Akhir pekan dan libur tidak mengunduh dan tidak menghapus apa pun. Tampilkan "data per <tanggal>". Data lama diganti hanya setelah unduhan baru sukses utuh.
- App: chart memakai rentang default di cache. Pilihan Maks mengunduh riwayat penuh sekali per saham lalu disimpan. Bukan batas 60 bar.
- App: splash hanya memuat hal kecil (tanggal, watchlist, IHSG). Saham lain dimuat saat dibuka.
- App: lazy loading (`ListView.builder`) dan skeleton. Nama paket diperiksa di pub.dev, tidak dikarang.
- App: kartu kesegaran di Detail harus hilang otomatis saat data segar dan punya tombol tutup. (Disetujui Ikhsan 9 Des, lihat K-R1.)
- App: bedakan galat server (504 atau timeout) dari offline sungguhan. Jangan blokir data lain karena cek kesegaran gagal.
- Ukur waktu muat pertama dan kedua di HP, laporkan angkanya, jangan menjanjikan angka.

## 5. Daftar perubahan yang direncanakan

### 5.1 Database (repo ML, bagian 1 prompt)

- Ganti view menjadi tabel `freshness_harian` plus fungsi `refresh_freshness_harian()`. Fungsi dijadwalkan lewat `pg_cron` setelah ingest harian (USULAN: 13:25 UTC, setelah `ingest-50-saham-daily` pukul 13:20 UTC).
- `v_price_freshness` dipertahankan namanya dengan `security_invoker = true`, supaya app tidak perlu berubah. USULAN: tabel plus view biasa, BUKAN materialized view, karena materialized view tidak mengikuti RLS.
- Kolom dan tipe identik dengan view lama. `n_bars` harus `bigint` (hasil `count(*)`), supaya `create or replace view` tidak gagal.
- Fungsi refresh TIDAK boleh dipanggil dari app (aturan b, rpc yang menulis dilarang).
- Rollback disiapkan: definisi lama disimpan dari `pg_get_viewdef` sebelum perubahan.

### 5.2 App (repo terminal, bagian 2 prompt)

| Langkah | Perubahan | Berkas utama |
|---|---|---|
| L1 | `TimeoutException` dan galat 5xx tidak lagi disebut OFFLINE. Keduanya masuk kategori server dan memakai tanda GAGAL MEMPERBARUI yang sudah ada. Tidak ada teks baru (K-R3). | `lapisan_cache.dart` |
| L2 | Banner OFFLINE hanya dari kunci utama (bar, watchlist). Kunci kesegaran yang gagal cukup tampil "-" di tag (aturan d). | `lapisan_cache.dart`, `spanduk_offline.dart` |
| L3 | "Coba lagi" menghapus tanda gagal kunci yang diulang sebelum mengambil ulang, sehingga banner mengikuti percobaan terbaru. | `kontrol_cache.dart`, `lapisan_cache.dart` |
| L4 | Kesegaran punya batas tunggu sendiri (8 dtk, K-R4) dan tidak lagi menunda ringkasan IHSG. | `data_utama.dart`, `data_ihsg_seluler.dart` |
| L5 | Cek tanggal bursa memakai `ref_date` dari kesegaran sebagai acuan, bukan jam HP. Di akhir pekan atau libur, app tidak mengunduh ulang bila `ref_date` sudah sama dengan hari bursa terakhir. Label "data per <tanggal>". | `hari_bursa.dart`, `data_ihsg_seluler.dart` |
| L6 | Tulis cache async dan tetap atomik (`writeAsString` dengan `flush`, lalu rename). Tidak memblokir UI. | `cache_json.dart` |
| L7 | Default chart TIDAK diubah: 250 bar awal, tambah 250 per langkah, maks 1300 (K-R2). Satu kunci cache per saham berisi jumlah terbesar. Langkah tambah bar memakai cache. Saat Maks dipilih, data riwayat penuh diunduh dan berkas JSON cache saham itu diperbarui. | `detail_saham.dart`, `repositori_cache.dart`, `data_detail.dart` |
| L8 | Daftar panjang memakai `ListView.builder` atau sliver. | `halaman_tab.dart`, `panel_watchlist_ihsg.dart` |
| L9 | Skeleton: kotak placeholder tanpa animasi, tanpa paket baru (disetujui K-R5). Diberi label Semantics "memuat". | komponen baru di `lib/ui/tema_seluler/` |
| L10 | Kartu kesegaran di Detail: bisa ditutup, muncul saat status bukan segar, hilang otomatis saat segar. Tag di kepala tetap. Disetujui K-R1 (9 Des). | `layar_detail_seluler.dart` |
| L11 | Splash hanya memuat tanggal, watchlist (cache), dan IHSG (cache). Hasil pemeriksaan dicatat. | `app_seluler.dart`, `layar_masuk.dart`, `kontrol_cache.dart` |

## 6. Keputusan Ikhsan (9 Des 2026, sore)

| No | Pertanyaan | Keputusan |
|---|---|---|
| K-R1 | Kartu kesegaran di Detail | Ya: kartu bisa ditutup, hilang saat segar. Tag di kepala tetap. |
| K-R2 | Default rentang chart | Tetap seperti sekarang: 250 bar awal, tambah 250, maks 1300. Pilihan Maks: data riwayat penuh diunduh dan JSON cache saham itu diperbarui. |
| K-R3 | Teks galat | Keterangan tetap sama. Tidak ada teks baru "SERVER LAMBAT". Timeout dan galat server memakai GAGAL MEMPERBARUI yang sudah ada. |
| K-R4 | Batas tunggu kesegaran | Ya: 8 dtk. |
| K-R5 | Skeleton | Ya: kotak sederhana, tanpa paket baru. |

Tafsir K-R3: "tetap sama" dibaca sebagai tidak menambah teks baru. Timeout tetap dibedakan dari offline (tidak lagi memakai OFFLINE), tetapi memakai tanda yang sudah ada.

## 7. Yang belum diverifikasi

- Penyebab 504 (T3, D1 sampai D3).
- Bentuk galat 504 yang dilempar paket `postgrest` (T6).
- Apakah 0,19 dtk manual mewakili waktu di HP (T2).
- Apa saja yang ditunggu splash (T18).
- Pembaca data yang belum lewat cache (T12).
- Batas statement Supabase untuk role `authenticated` (D3). Perlu dokumentasi Supabase.
- Kesesuaian definisi kalender di view dengan aturan hari bursa app (T15).
- Versi paket yang dipakai app di HP (APK 0.2.0, commit `86569cb`, dibangun 9 Des 2026 dengan kunci uji). Konfirmasi Ikhsan.

## 8. Cara mengukur di HP (dilakukan Ikhsan)

Catat angka apa adanya. Jangan dibulatkan ke angka yang lebih enak.

| Uji | Cara | Catat |
|---|---|---|
| Muat pertama | Tutup app dari recents, buka lagi, hitung dari layar pembuka sampai tag harga muncul | Detik |
| Muat kedua | Buka lagi tanpa menutup app dan tanpa jaringan berubah | Detik |
| Mode pesawat | Setelah data pernah tampil, aktifkan mode pesawat, buka app | Apakah data lama tampil dan banner apa yang muncul |
| 504 | Catat jam saat app gagal, lalu cek log Supabase di jam itu | Jam, status, pesan |
| Coba lagi | Tekan "Coba lagi" saat OFFLINE | Berubah atau tidak |

## 9. Riwayat

- 9 Des 2026: rangkuman dan prompt dibuat dari pembahasan. Belum ada kode yang diubah.
- 9 Des 2026 (sore): keputusan K-R1 sampai K-R5 dicatat. Default chart tetap 250 bar.

## 10. Hasil pemeriksaan splash (T18, REV9)

Dibaca dari kode pada cabang `fitur/android-revisi-20261209`, sebelum ada perubahan REV9. BELUM diukur di HP.

Yang ditunggu SEBELUM frame pertama (`lib/bootstrap.dart`, `lib/main_android.dart`, layar pembuka bawaan sistem):
- `Supabase.initialize` (`inisialisasiSupabase`): memulihkan sesi dari penyimpanan aman. Bila token sudah kedaluwarsa paket mencoba menyegarkannya lewat jaringan di tahap ini; berapa lama bila jaringan lambat BELUM diukur dan BELUM dibaca dari sumber paket.
- `getApplicationSupportDirectory` dan `PengaturanSeluler.buka` (SharedPreferences): lokal dan kecil.
- Tidak ada pembacaan data pasar sebelum `runApp`.

Yang terjadi SESUDAH frame pertama:
- `app_seluler.dart` dan `layar_masuk.dart` tidak menunggu data. `layar_masuk.dart` hanya menjalankan login saat tombol ditekan (tidak di-await). Router langsung ke `/ihsg` bila sesi ada (`AuthNotifier` tidak punya keadaan "memuat").
- Tab IHSG (`LayarIhsgSeluler`) memuat sekaligus saat dibuka: bar IHSG, kesegaran IHSG, watchlist, bar dan kesegaran SETIAP saham watchlist (kartu), swing, kategori broker, teknikal IHSG, status data, pasar global, dan berita pasar. Bagian di bawah layar sebenarnya sudah ikut malas (`ListView(children)` hanya membangun yang dekat layar), tetapi seluruh kartu watchlist ada dalam satu `Column` di satu bagian, jadi semua kartunya (masing-masing membaca bar dan kesegaran) dibangun serentak begitu bagian itu mendekati layar (T16).
- `kontrol_cache.dart` tidak ikut menunggu apa pun saat awal; `segarkanSemua` hanya menunggu bar IHSG.

Kesimpulan: yang "ditunggu" saat awal sudah kecil, jadi bagian lambat bukan splash melainkan pemuatan serentak isi tab IHSG. REV8 (daftar lazy) yang mengurangi itu. Perubahan REV9 dibatasi pada hal yang terbukti; lihat catatan REV9 di bawah bila ada.

### Catatan REV9
Tidak ada perubahan kode di luar REV8. Bagian splash sudah kecil (lihat di atas) dan tidak ada pembacaan data pasar sebelum frame pertama, jadi tidak ada yang dipindahkan. Lama `Supabase.initialize` pada jaringan lambat belum terbukti dan belum diubah; itu perlu diukur di HP (REV11).

## 11. Catatan REV7 dan REV8 (9 Des 2026)

REV7 (cache bar):
- Satu kunci per saham: `bar|T` atau `makro|T`, berisi jumlah bar terbesar yang pernah diambil. Pembaca kecil (sparkline 120) mengambil ekornya; berkas tidak menyusut.
- Langkah "muat bar lebih lama" memakai antarmuka opsional `HargaBarLama.barSebelum` (dipasang di `HargaRepositoryLive`, `trade_date < tanggal terlama yang dimiliki`) dan hanya mengunduh selisihnya. Tanpa kemampuan itu, jatuh ke unduhan penuh. Interface `HargaRepository` tidak diubah.
- Maks mengunduh selisih sampai 1.300 bar, lalu seterusnya dari cache. Riwayat yang sudah habis diingat dan tidak diminta lagi.
- `pangkas` mengelompokkan per saham (dua segmen pertama nama berkas), kompatibel dengan berkas lama `bar|T|N`. Berkas lama tidak dihapus otomatis; terpangkas oleh batas 30 saham.
- Penyegaran belakang layar yang tersusul pembaca lain pada kunci yang sama kini tetap memberi tahu UI (sebelumnya UI bisa tertinggal pada data lama).
- Tes: `bar_per_saham_test.dart`.

REV8 (daftar malas):
- `HalamanTab` memakai `ListView.builder`. Bagian yang mengimplementasikan `BagianBerbutir` (kini hanya watchlist) dipecah per baris kartu, jadi kartu di luar layar tidak dibangun dan tidak membaca bar atau kesegarannya.
- Daftar lain (Saring, Berita saham, Cari) sudah builder; Jurnal dibatasi `take(batas)`.
- Skeleton: `KartuTunggu` yang sudah ada (kotak polos berteks "Memuat…", terbaca pembaca layar) dipertahankan; tidak ada animasi baru.
- Tes: `halaman_malas_test.dart`. Dua tes lama disesuaikan (mencari watchlist lewat judulnya, dan tombol "Coba lagi" pada spanduk).

REV10 (kartu kesegaran di Detail, K-R1):
- `kartu_kesegaran_detail.dart`: kartu di bawah kepala saham untuk status sebagian, basi, kosong, dimatikan; segar tidak punya kartu (hilang sendiri). Tombol "Tutup" menyimpan penutupan per saham hanya selama sesi app; ditutup lalu data segar melupakan penutupan itu. Tag status di kepala tetap. Enum `FreshnessStatus` tidak diubah. Saat data memuat atau gagal dimuat tidak ada status, jadi kartu tidak tampil.

## 12. Hasil verifikasi REV11 (9 Des 2026, komputer, bukan HP)
- `flutter analyze`: bersih. `flutter test` penuh: 2490 tes hijau.
- Tidak ada APK yang dibangun. Pengukuran di HP (waktu buka, kelancaran gulir, nilai 504) BELUM dilakukan; hasilnya dicatat Ikhsan di `docs/2026-12-09/hasil-ukur-2026-12-09.md`.
