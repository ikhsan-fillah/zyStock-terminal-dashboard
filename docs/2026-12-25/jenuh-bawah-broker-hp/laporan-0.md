# Laporan 0: Jenuh bawah dan Broker di HP

25 Des 2026. Tahap 0 saja, tanpa kode app. Tidak ada SQL yang dijalankan.

## 1. Keadaan git

- Sebelum mulai: cabang `fitur/perapian-jenuh-20261225`, tidak ada berkas terlacak yang berubah.
- Berkas tak terlacak milik pekerjaan lain dibiarkan.

## 2. Cabang

- `origin/main` (`87ce34a`) memuat `aa0a12a`, jadi dipakai sebagai pangkal.
- Cabang `fitur/jenuh-bawah-broker-hp-20261225`, komit paket `7dd7ae0` "0: paket dokumen HP".
- **Tidak ikut:** `4a3e236` dan `a492a32` (perapian), hanya ada lokal. Lihat "Perbedaan" nomor 1.

## 3. Garis dasar

Flutter 3.47.5, Dart 3.13.4.

| Perintah | Hasil |
|---|---|
| `flutter analyze` | bersih |
| `flutter test` | 3.881 lulus, tidak ada gagal |

## 4. Nama yang dipakai dokumen

Semua ada. Jalur relatif terhadap `lib/`.

| Nama | Lokasi | Catatan |
|---|---|---|
| `BagianDetail` | `features/seluler/data_teknikal_hp.dart:28` | `broker`, `teknikal` ("Teknikal saham") |
| `BagianLompat`, `bagianTersedia` | `core/seluler/detail_navigasi.dart:7`, `:36` | belum ada Jenuh bawah |
| `BigVsRitelHp` | `features/seluler/panel_big_ritel_hp.dart:244` | rentang tertulis tetap `'1M'` |
| `NetHarianHp`, `GrafikNetHp` | `features/seluler/panel_net_harian_hp.dart:33`, `:133` | |
| `hariNetHp` | `core/seluler/broker_hp.dart:16` | 5 |
| `BrokerFlowHp` | `features/seluler/panel_flow_hp.dart:48` | |
| `RentangBroker` | `features/detail/broker/rentang_broker.dart:7` | |
| `hitungTop5` | `core/broker/top5_kelompok.dart:82` | |
| `susunSelNet` | `core/broker/sel_net.dart:15` | |
| `nilaiSelNet`, `skalaBarisNet`, `indeksSorot`, `geserSorot` | `core/broker/grafik_net.dart:17`, `:23`, `:47`, `:55` | |
| `hasilJenuhBawahProvider` | `features/detail/jenuh_bawah/data_jenuh_bawah.dart:35` | |
| `barisPemindaiProvider`, `kondisiSahamProvider` | `features/ihsg/data_pemindai.dart:24`, `:80` | |
| `kelompokSyaratJenuh`, `riwayatJenuh` | `features/detail/jenuh_bawah/model_tab_jenuh.dart:118`, `:231` | |
| `statusJenuh` | `model_tab_jenuh.dart:18` dan `core/pemindai/daftar_jenuh.dart:210` | nama sama, perlu awalan impor bila dipakai berdua |
| `urutJenuh` | `core/pemindai/daftar_jenuh.dart:165` | |
| `PilihanSaring` | `core/seluler/saring.dart:15` | terikat ke `FilterOrbit` |
| `LayarSaring` | `features/seluler/layar_saring.dart:34` | |
| `BagianSaring` | `features/seluler/panel_saring_ihsg.dart:48` | |
| `BagianWatchlist` | `features/seluler/panel_watchlist_ihsg.dart:32` | |
| `Istilah` | `core/seluler/istilah.dart:7` | |
| `SegmenSeluler`, `KartuSeluler` | `ui/tema_seluler/komponen_seluler.dart:388`, `:16` | |

Urutan bagian Broker sekarang (`layar_detail_seluler.dart:457-464`): summary, Big akum/ritel, Big player vs ritel, Net per hari, Broker flow. Sesuai HB1, hanya dua yang terakhir bertukar.

## 5. Jawaban dari kode

Dijawab dari membaca kode, bukan dari menjalankan app.

### a. Simpanan hanya sedikit, diminta 1.300 bar

**Ditambah**, bukan diunduh ulang seluruhnya.

- `HargaRepositoryCache.bar` (`data/seluler/repositori_cache.dart:159-191`) memanggil `_tambah`, yang mengunduh hanya bar yang lebih tua dari bar tersimpan pertama (`barSebelum`).
- Detail HP mulai dengan 250 bar (`barAwalDetail`), jadi unduhan tambahannya 1.050 bar. Dari simpanan 120 bar: 1.180. Tanpa simpanan: 1.300.
- Server memberi kurang dari yang diminta: kunci ditandai habis dan yang ada dikembalikan.

**Ukuran JSON (perkiraan, dari nama kolom dengan nilai contoh, bukan diukur dari server):** sekitar 200 byte per bar. 1.050 bar sekitar 0,21 MB, 1.300 bar sekitar 0,26 MB, sebelum kompresi. Ukuran terkompresi belum diukur.

Tiga hal yang mengikuti:

1. `_tambah` tidak menyegarkan bar terbaru. Di alur biasa 250 bar terbaru sudah disegarkan Detail, kecuali permintaan latarnya belum selesai.
2. Sesudah simpanan berisi 1.300 bar, tiap pembacaan ulang `dataChartProvider` mengunduh 1.300 bar terbaru lagi (`_segarkan` mengunduh sebanyak yang diminta).
3. **Gagal menambah (offline atau server lambat) mengembalikan simpanan pendek tanpa galat** (`lapisan_cache.dart:165-182`). Dengan 250 bar, hasilnya "Butuh 286 hari data, baru ada 250.", padahal sebabnya jaringan. H3 harus membedakannya, misalnya dari `lapisan.sajian(KunciCache.bar(kode))?.gagal`. Pada server lambat ada dua percobaan berurutan, masing-masing batas 20 detik.

### b. Entry point Android dan offline

Keduanya **berjalan**. Tidak ada kode khusus platform. Kode HP sekarang belum memakai keduanya.

- `hasilJenuhBawahProvider` → `dataChartProvider` → `HargaRepositoryCache` (dipasang `overridePenyimpanan`). Offline: dihitung dari bar tersimpan (lihat a.3), atau galat bila tidak ada simpanan.
- `kondisiJenuhProvider` → `KondisiJenuhRepositoryLive`, **tidak dibungkus cache**. Offline: galat (yang ditangkap hanya "tabel belum ada").
- `barisPemindaiProvider` juga membaca `harian_saham` tanpa cache. Offline: galat, jadi chip "-", tanpa pil dari server, tanpa penanda watchlist.

### c. Apakah `segarkanSemua` memuat ulang keduanya?

**Tidak** (`features/seluler/kontrol_cache.dart:152-174`).

- `dataChartProvider` tidak di-invalidate, jadi `hasilJenuhBawahProvider` tidak dihitung ulang.
- `kondisiJenuhProvider` tidak di-invalidate. `barisPemindaiProvider` kemungkinan terbangun ulang karena mengamati `kategoriBrokerProvider` (disimpulkan dari perilaku Riverpod, belum diuji), tetapi memakai kondisi lama. Sesudah hari berganti, tanggalnya tidak cocok dan JB17 menulis "belum dihitung".
- Hal yang sama pada `akhiriSesiData` (`:104-121`) dan `bacaUlangKunci` untuk kunci `bar` (`:70-92`).
- Yang sudah memuat ulang di HP hanya `pembaruLiveProvider` (`kerangka_seluler.dart:118`): `dataChartProvider` dibaca ulang saat Realtime mengabarkan perubahan `price_history`.
- Pembacaan ulang `kondisiJenuhProvider` saat hari berganti dan sesudah 21.40 ada di `penjagaJamProvider`, yang **hanya dipasang shell desktop** (`shell_page.dart:83`). Di HP tidak berjalan.

H3 dan H5 perlu menambahkan provider ini ke tiga fungsi tersebut.

### d. Persen Big dan Ritel di `NetHarianBroker`

**Ada:** `netBigPct` dan `netRitelPct`, dari `v_broker_net_harian.net_big_pct` dan `net_ritel_pct`, `investor = 'all'` (`broker_lanjutan_repository_live.dart:199-244`). Desktop memakainya di `panel_net_per_hari.dart:80` dan `:90`. HP memakai `netHarianProvider` yang sama, sudah 30 hari. View gagal dibaca: nilainya null ("-").

## Perbedaan dari dokumen dan PERLU DICEK

1. **PERLU DICEK.** Paket gerak dan chat mensyaratkan `a492a32` ikut, sedangkan aturan pangkal paket ini (`origin/main`) membuatnya tidak ikut. `4a3e236` mengubah `features/utama/panel_chart.dart`; `a492a32` mencatat SQL 025 sudah diterapkan. Usul: cherry-pick keduanya ke cabang HP sebelum H1.
2. **HJ8 dan JB13.** `kalimatKondisiJenuh` dan `barisIhsgJenuh` ada di `ui/komponen/penanda_jenuh.dart`, sedangkan `test/kebijakan/batas_impor_seluler_test.dart` melarang kode HP mengimpor `ui/komponen/`. Usul: pindahkan ke `lib/core` dan ekspor ulang dari berkas lama.
3. **HJ7.** `jenuhBawahDimatikanProvider` ada di `tab_jenuh_bawah.dart`, berkas widget desktop yang mengimpor tema desktop. Tes impor hanya melihat impor langsung sehingga akan lolos, tetapi tema desktop ikut terbawa. Usul: pindahkan ke `data_jenuh_bawah.dart`.
4. **HJ3 dan H3.** Simpanan Detail HP (250 bar) di bawah 286; lihat jawaban a.3.
5. **HJ9.** `barisPemindaiProvider` belum dipakai HP, jadi ini pembacaan baru. `BarisChipSaring` memutar `PilihanSaring.values` dan `pilihanSaringProvider` bertipe `PilihanSaring`, jadi chip Jenuh bawah perlu state terpisah.
6. **HJ10.** "Dekat support" tidak menyebut arah untuk jarak negatif. `urutJenuh` menurut jarak naik menaruh Batal (negatif) paling atas. Belum diputuskan.

## Berkas per tahap (perkiraan)

Jalur relatif terhadap `lib/`. Tiap tahap juga menambah tes, dan golden bila layarnya berubah.

| Tahap | Diubah | Baru |
|---|---|---|
| H1 | `core/seluler/broker_hp.dart`, `features/seluler/panel_big_ritel_hp.dart`, `data_broker_hp.dart`, `layar_detail_seluler.dart` | - |
| H2 | `features/seluler/panel_net_harian_hp.dart`, `data_broker_hp.dart`, `core/seluler/broker_hp.dart` | pelukis grafik bila dipisah |
| H3 | `features/seluler/data_teknikal_hp.dart`, `layar_detail_seluler.dart`, `kontrol_cache.dart`, `core/seluler/detail_navigasi.dart`, `ui/tema_seluler/warna_seluler.dart`, `features/detail/jenuh_bawah/data_jenuh_bawah.dart`, `tab_jenuh_bawah.dart`, `ui/komponen/penanda_jenuh.dart` | panel Jenuh bawah HP, tampilan kondisi di `ui/tema_seluler/`, kalimat dan baris IHSG di `core/pemindai/` |
| H4 | `features/seluler/layar_detail_seluler.dart`, `kartu_chart.dart`, `lembar_istilah.dart`, `core/seluler/istilah.dart` | - |
| H5 | `features/seluler/data_saring.dart`, `panel_saring_ihsg.dart`, `layar_saring.dart`, `panel_watchlist_ihsg.dart`, `kontrol_cache.dart` | daftar Jenuh bawah HP |
| Z | `docs/`, `CLAUDE.md` | `hasil-uji.md` |
