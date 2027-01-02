# Rangkuman detail implementasi app mobile, 13 Desember 2026 (revisi 2)

Status: audit baca-saja, lalu koreksi sesuai putusan proyek. Tidak ada kode yang diubah, tidak ada build, tidak ada commit, tidak ada push.
Cabang yang dibaca: `fitur/android-ux-20261211` (cabang aktif), HEAD `19c1f07` plus REV13 `2e95bf5` dan REV14 `b973cd9`.
Acuan desain: kanvas mobile (artboard 1 sampai 35, kecuali 24 sampai 28 analisa otomatis; 29 dicek terpisah).
Dasar: `docs/2026-12-06/rangkuman-kanvas-mobile-2026-12-06.md`, `docs/2026-12-09/rangkuman-revisi-2026-12-09.md`, `docs/2026-12-11/rangkuman-fitur-mobile-2026-12-11.md`, `docs/2026-12-11/prompt-cli-android-ux-2026-12-11.md`, `docs/2026-12-13/rangkuman-status-revisi-2026-12-13.md`.

Arti status:
- **SUDAH**: kode ada dan terhubung. "Perlu cek visual" berarti kode ada, tampilan di HP belum dibandingkan dengan kanvas. Daftar cek visual ada di bagian 5.
- **SEBAGIAN**: ada, tetapi ada bagian yang kurang atau berbeda dari kanvas. Bagian yang kurang ditulis.
- **BELUM**: tidak ada di kode, atau ditunda sesuai keputusan.

## 0. Koreksi dari revisi 1

1. **Angka ringkas di HP sudah rb, jt, M, T.** Fungsi HP `teksRingkasHp` ada di `lib/core/seluler/tab_ihsg.dart:105-117` dengan satuan `rb`, `jt`, `M`, `T`. Revisi 1 keliru: yang saya baca adalah `lib/core/format/format_ringkas.dart` (K, M, B, T), fungsi desktop yang tidak dipakai HP. Tidak perlu perubahan di HP. Fungsi desktop tidak disentuh.
2. **Glif dimatikan di HP: ⊘** (PUTUSAN 7 Des 2026). Getter `ikon` di `lib/core/status/freshness_status.dart:66-74` dipakai sekitar 100 berkas, termasuk desktop. Getter itu tetap apa adanya. Perubahan hanya untuk widget HP.
3. **Target sentuh tetap 48 dp.** `lib/ui/tema_seluler/bentuk_seluler.dart:25`. Kanvas 44 px hanya gambar (rekomendasi K20). Tidak ada perubahan. Bukan keputusan terbuka lagi.
4. **Watchlist di Android hanya dibaca** (PUTUSAN K, 6 Des 2026). Keadaan pertama kali (artboard 2) tidak punya tombol tambah watchlist. Keadaan kosong menjelaskan bahwa watchlist diatur dari app desktop, dengan akses ke Cari dan Peta panas. Butir ini tidak lagi terbuka.
5. **Deep link notifikasi sudah tersambung.** `lib/features/seluler/kerangka_seluler.dart:80-88` memanggil `dengarkan(_ikuti)` dan `_ikuti(awal)` untuk peluncuran dingin. `_ikuti` membuka `rutRingkasanSeluler` (`/ihsg/ringkasan`) lewat `GoRouter`. Tes ketukan ada di `test/features/seluler/layar_notifikasi_test.dart:305`. Tes peluncuran dingin belum ada.
6. **Kalimat status level swing sudah masuk notifikasi.** `lib/core/seluler/teks_ringkasan.dart:64-76` (`potonganHal`) memuat status dan masuk ke `singkat` (baris 167-169).
7. **Perhatian baru belum masuk teks ringkas notifikasi.** Ada di `panjang` (baris 178-179), tetapi `potonganHal` tidak memuatnya, jadi `singkat` tidak menampilkan Perhatian. Ini kekurangan.
8. **Teks waktu belum konsisten dengan batas tunggu.** Kanal dan layar menulis "sekitar 22.00 WIB": `lib/data/seluler/pengirim_notifikasi.dart:93`, `lib/features/seluler/komponen_notifikasi.dart:160`, `lib/features/seluler/layar_pengaturan.dart:175`. Batas tunggu 22.30 ada di `lib/core/seluler/jadwal_ringkasan.dart:12`. Pemeriksaan mulai 21.30 (`jadwal_ringkasan.dart:7`) karena analisa swing dihitung pg_cron pada 14:30 UTC = 21.30 WIB (`zyStock-machine-learning/sql/012_swing_status_dan_arah.sql`). Data broker terisi 20.00 WIB (`docs/kontrak-data.md:44`). Jadi jam 21.00 tidak bisa dipakai tanpa memindah job swing. Putusan 13 Des: 21.45 WIB, batas tunggu 22.15 WIB (lihat bagian 3).
9. **Teks `prob_up` sudah benar secara isi.** `lib/core/seluler/istilah.dart:39-41`: "Peluang harga menyentuh batas atas lebih dulu sebelum batas bawah, bukan peluang naik. Bandingkan dengan base rate 0,27, bukan 0,5." Perlu satu penyesuaian kecil: "base_rate sekitar 0,27" sesuai aturan proyek. Tahap ini ada di SA1 bagian d (prompt).

## 1. Tabel per artboard

| No | Nama | Status | Bukti (path:baris) | Yang kurang |
|---|---|---|---|---|
| 1 | Masuk | SEBAGIAN | `lib/features/seluler/layar_masuk.dart:19-20, 32-140` (email, kata sandi, tombol Masuk, pesan galat). | Logo Z naik belum ada di layar. Aset sudah ada sebagai ikon launcher: `android/app/src/main/res/drawable/ic_launcher_depan.xml` (konsep A "Z yang naik", K13). |
| 2 | Keadaan pertama kali | BELUM | Tidak ada layar atau keadaan kosong pertama. Pencarian `Pertama`, `onboarding`, `selamat` di `lib/features/seluler` dan router kosong. Teks kosong yang ada: `lib/features/seluler/layar_peta_panas.dart:372` ("Belum ada saham berdata broker di Watchlist saya."). | Keadaan kosong pertama: tanpa tombol tambah watchlist, dengan keterangan bahwa watchlist diatur dari app desktop, dan akses ke Cari dan Peta panas (`rutPetaPanasSeluler` = `/ihsg/peta`). PUTUSAN 13 Des (ikut rekomendasi): tampil di tab IHSG saat Watchlist saya kosong. |
| 3 | Izin notifikasi | SEBAGIAN | `lib/features/seluler/komponen_notifikasi.dart:110-125` (jelaskan dulu, lalu dialog sistem), `150-165` (teks penjelasan). `lib/data/seluler/pengaturan_seluler.dart:68-69, 364-369` (catat sudah ditanya). `lib/data/seluler/pengirim_notifikasi.dart:56-57, 138` (minta izin). Tes: `test/features/seluler/layar_notifikasi_test.dart:95` ("izin tidak diminta saat pertama dibuka"). | Penjelasan muncul sebagai dialog saat saklar pertama dinyalakan. Belum ada layar penjelasan sendiri yang muncul sekali. PUTUSAN 13 Des: disetujui, lihat bagian 3. |
| 4 | Tab IHSG | SUDAH (perlu cek visual) | `lib/features/seluler/data_tab_ihsg.dart:180-196` (Watchlist saya: `is_active` dan `broker_collect`). `lib/features/seluler/panel_peta_panas_ihsg.dart:1-2, 105-119` (8 naik dan 8 turun terbesar, bilah naik/datar/turun). `lib/features/seluler/panel_teknikal_ihsg.dart:152-156` (Stoch RSI dengan ikon info). `lib/core/seluler/saring.dart:17-29` (chip Akum, Sinyal naik, Sinyal turun, Perhatian). | Chip Sinyal naik dan turun ditandai "K21, belum diuji" (`saring.dart:22, 25`). Hero lavender, 5 baris, dan Lihat semua: cek visual. |
| 5 | Peta panas lengkap | SUDAH (perlu cek visual) | `lib/features/seluler/layar_peta_panas.dart:2` (grid 4 kolom), `42, 62, 75-79` (urut, cari, filter), `326-344` (chip Sektor nonaktif, menunggu data sektor). `lib/core/seluler/peta_panas.dart:29` (bingkai lavender Watchlist saya). `lib/ui/tema_seluler/warna_peta_panas.dart` (skala warna). | Jumlah tingkat skala (9 tingkat, D11-3): cek visual. |
| 6 | Tekan lama untuk intip | SUDAH | `lib/features/seluler/lembar_intip.dart:28-66` (`tampilkanIntip`, Buka Detail), `288-289` (arah Akum/Dist dengan ikon tren). `lib/features/seluler/data_intip.dart`. | Isi USULAN (BIG 7D, RITEL 7D, Stoch RSI, status analisa) belum diverifikasi satu per satu. |
| 7 | Saring saham lengkap | SUDAH | `lib/features/seluler/layar_saring.dart` (186 baris), `data_saring.dart`, `lib/core/seluler/saring.dart`. | Filter sektor disembunyikan sampai tabel sektor terisi (`layar_saring.dart:3`, K19). Sesuai kanvas. |
| 8 | Lembar pilih sektor | BELUM (ditunda) | Tidak ada lembar sektor. `layar_peta_panas.dart:326-329` ("menunggu data sektor, belum bisa dipilih"). `panel_kategori_saring.dart:24`. | Ditunda: tabel `sektor_master` dan `emiten_sektor` masih kosong (CLAUDE.md, status 22 Nov). Tunggu tabel sektor dan thread ML. |
| 9 | Lembar penjelasan istilah | SUDAH | `lib/core/seluler/istilah.dart:8-27` (Stoch RSI, prob_up, Akum dan Dist, BIG dan RITEL, Wilson 95%, R : R, Saham B). `lib/features/seluler/lembar_istilah.dart` (394 baris). | Penyesuaian kecil teks `prob_up` (koreksi 9). |
| 10 | Ketuk tab aktif ke atas | SUDAH | `lib/features/seluler/gulir_tab.dart:20, 35-44` (`gulirKeAtas`, 300 ms), `halaman_tab.dart:40`, `kerangka_seluler.dart:206`. | Tidak ada. |
| 11 | Cari, riwayat 5 saham | SUDAH | `lib/core/seluler/riwayat_cari.dart:8` (`batasRiwayatCari = 5`), `lib/features/seluler/lembar_cari.dart:130` (judul Watchlist saya), `315` (chip watchlist). Commit `a80aa9f` (UX1c). | Tidak ada. |
| 12 | Cari saat mengetik | SUDAH (perlu cek visual) | `lib/features/seluler/lembar_cari.dart` (ditambah di UX1c). | Tampilan saat mengetik: cek visual. |
| 13 | Detail saham | SUDAH (perlu cek visual) | `lib/features/seluler/layar_detail_seluler.dart`, `panel_ml_hp.dart:1, 84` (Sinyal ML tetap tampil sebagai pendukung minor), `komponen_analisa_hp.dart`, `panel_broker_summary_hp.dart`, `panel_teknikal_saham_hp.dart`. | Rentang chart 7H, 1B, 3B: cek visual. |
| 14 | Detail, kepala menempel, chip lompat | SUDAH | `lib/core/seluler/detail_navigasi.dart` (UX3, commit `7476801`). `lib/features/seluler/navigasi_detail.dart:9-24` (Chart, Analisa, Teknikal, Broker, Berita, ML). Tes `test/features/seluler/navigasi_detail_test.dart`. | Tidak ada. |
| 15 | Geser antar saham watchlist | SUDAH | `lib/features/seluler/layar_detail_seluler.dart:391-393` (hanya Watchlist saya dengan lebih dari satu saham), `576-582` (titik i/N), `lib/core/seluler/detail_navigasi.dart:79-91`. | Tidak ada. |
| 16 | Chart layar penuh (landscape) | SUDAH (perlu cek perangkat) | `lib/features/seluler/layar_chart_penuh.dart:1-3` (orientasi tidak dikunci, kolom angka di kiri saat miring), `27-45` (rentang 60H, 90H, 1T). | Belum diuji di perangkat dalam posisi miring. |
| 17 | Detail, tab Teknikal saham | SUDAH (perlu cek visual) | `lib/features/seluler/panel_teknikal_saham_hp.dart`, `grafik_teknikal_hp.dart`, `teks_teknikal_hp.dart`. | Cek visual. |
| 18 | Lembar broker flow | SUDAH | `lib/features/seluler/lembar_broker_hp.dart:139` (`dari $maksGaris`), `lib/core/broker/flow/pilihan_flow.dart:9` (`maksGaris = 8`), `panel_flow_hp.dart:188`. | Tidak ada. |
| 19 | Berita per saham dan sentimen | SUDAH | `lib/features/seluler/layar_berita_saham.dart` (373 baris), `komponen_berita_hp.dart:18-28` (Positif, Netral, Negatif, catatan label otomatis), `data_berita_hp.dart:37`, `panel_berita_saham_hp.dart`. | K16 masih TERBUKA (rangkuman 7 Des). |
| 20 | Tab Analisa, segmen Analisa | SUDAH (perlu cek visual) | `lib/features/seluler/layar_analisa_seluler.dart:1, 128, 295` (hero Perlu keputusan), `komponen_analisa_hp.dart:95-96` (ikon tren untuk Up dan Down). | Arah Sideways dan hero: cek visual. |
| 21 | Rincian analisa saham | SUDAH (perlu cek visual) | `lib/features/seluler/layar_rincian_hp.dart` (538 baris), `tangga_level_hp.dart:3, 68` (R:R), tes `test/features/seluler/analisa_seluler_test.dart:385-386` (360 dp, 1x dan 2x). | Kotak keyakinan ink: cek visual. |
| 22 | Tab Analisa, segmen Jurnal | SUDAH | `lib/features/seluler/layar_jurnal_hp.dart` (160 baris), `ringkasan_jurnal_hp.dart`, `grafik_jurnal_hp.dart`, `lib/core/swing/wilson.dart`. | Tidak ada. |
| 23 | Badge tab Analisa | SUDAH | `lib/features/seluler/dock_seluler.dart:38, 98, 134` (lencana), `data_analisa_hp.dart:194`. Commit `962c391` (UX1d). | Tidak ada. |
| 29 | Notifikasi di laci Android | SEBAGIAN | Lihat bagian 2. | Perhatian baru belum masuk teks ringkas. Teks waktu belum konsisten dengan batas 22.30. Tes peluncuran dingin belum ada. |
| 30 | Ringkasan malam (layar) | SUDAH (perlu cek visual) | `lib/features/seluler/layar_ringkasan.dart` (558 baris), `lib/core/seluler/ringkasan_malam.dart`, `teks_ringkasan.dart`, `layar_ringkasan.dart:383` (keterangan perlu keputusan). | Cek visual. |
| 31 | Pengaturan | SUDAH | `lib/features/seluler/layar_pengaturan.dart:175` (sekitar 22.00 WIB, lihat koreksi 8), `223-230` (Notifikasi yang mati bawaan, Sinyal ML), `281` (Izin notifikasi), `346` (Lainnya). `lib/data/seluler/pengaturan_seluler.dart:49-71` (saklar ML, berita, fundamental bawaan mati). | Tidak ada selain teks waktu. |
| 32 | Atur kartu tab IHSG | SUDAH | `lib/features/seluler/layar_atur_ihsg.dart:1-2` (saklar dan pegangan seret, kartu IHSG terkunci), `172, 212, 221-223`. `lib/data/seluler/pengaturan_seluler.dart:249-255` (simpan lokal). UX5. | Tidak ada. |
| 33 | Keadaan offline dan data basi | SEBAGIAN | `lib/core/status/freshness_status.dart:66-74`: ● segar, ◐ sebagian, ◔ basi, ○ kosong, dan dimatikan juga ○ (`:73`). `lib/features/seluler/spanduk_offline.dart` (103 baris), `kartu_kesegaran_detail.dart`. | Glif dimatikan di HP harus ⊘ (PUTUSAN 7 Des). Sekarang dimatikan dan kosong tampil sama, melanggar aturan e. |
| 34 | Teks sistem 200% | SEBAGIAN | Tes skala 2.0 ada untuk: analisa (`analisa_seluler_test.dart:385`), atur kartu (`atur_ihsg_test.dart:221`), berita (`berita_seluler_test.dart:441`), broker (`broker_seluler_test.dart:469`), detail (`detail_seluler_test.dart:253`), intip (`intip_istilah_test.dart:70`), kartu kesegaran (`kartu_kesegaran_detail_test.dart:65`), peta panas (`peta_panas_test.dart:60`), saring (`saring_seluler_test.dart:32`), tab IHSG (`tab_ihsg_seluler_test.dart:46`), dan notifikasi (`layar_notifikasi_test.dart:318`). | Ringkasan malam dan Pengaturan sudah tercakup (`layar_notifikasi_test.dart:318-330`, skala 1.3 dan 2.0). Belum ada tes skala 2.0 untuk Masuk dan Jurnal. |
| 35 | Logo app, widget, ikon notifikasi | SEBAGIAN | Ikon launcher: `android/app/src/main/res/mipmap-*/ic_launcher.png`, `drawable/ic_launcher_depan.xml` (konsep Z naik). Ikon notifikasi: `drawable/ic_notifikasi.xml` (UX1e, `fad27a1`). Titik badge: `lib/data/seluler/pengirim_notifikasi.dart:96, 105` (`showBadge: true`). Pintasan: `android/app/src/main/res/xml/shortcuts.xml`. | Widget layar utama belum ada (ditunda, harus native; tidak ada kode widget di `android/`). Logo Z naik di Masuk belum ada (artboard 1). |

## 2. Lintas layar

| Aturan | Status | Bukti | Catatan |
|---|---|---|---|
| ▲ ▼ diganti ikon garis tren (PUTUSAN 6 Des) | SUDAH | `lib/ui/tema_seluler/ikon_seluler.dart:10-14, 161-173`. Tidak ada ▲ atau ▼ di `lib/features/seluler`. | Cek `lib/ui/komponen` yang dipakai bersama. |
| Font Bricolage Grotesque dan Plus Jakarta Sans | SUDAH | `lib/ui/tema_seluler/huruf_seluler.dart:1, 14`. | Cek `pubspec.yaml` untuk berkas font. |
| Palet ink, lavender, kunyit, naik, turun | SUDAH | `lib/ui/tema_seluler/warna_seluler.dart`. | Tidak ada. |
| Dock pil mengambang, 3 tab | SUDAH (perlu cek visual) | `lib/features/seluler/dock_seluler.dart:16-18` (IHSG, Detail, Analisa). | Bentuk pil: cek visual. |
| Target sentuh 48 dp | SUDAH | `lib/ui/tema_seluler/bentuk_seluler.dart:25`. | Tetap 48 dp (koreksi 3). |
| Angka ringkas rb, jt, M, T | SUDAH | `lib/core/seluler/tab_ihsg.dart:105-117` (`teksRingkasHp`). Dipakai di `panel_big_ritel_hp.dart:321-322` dan `panel_broker_summary_hp.dart:354`. | Fungsi desktop `lib/core/format/format_ringkas.dart` (K, M, B, T) tidak disentuh (koreksi 1). |
| Glif status: dimatikan ⊘ di HP | SEBAGIAN | `lib/core/status/freshness_status.dart:73` masih ○. Getter dipakai desktop. | Lihat artboard 33. Desktop tetap. |

## 3. Keputusan

**Sudah diputuskan (tidak terbuka lagi):**
- Angka ringkas HP rb, jt, M, T (sudah di kode).
- Glif dimatikan di HP: ⊘ (PUTUSAN 7 Des). Desktop tetap.
- Target sentuh tetap 48 dp (tidak ada perubahan).
- Watchlist di Android hanya dibaca (PUTUSAN K, 6 Des). Tidak ada tombol tambah watchlist di HP.
- Pilih sektor ditunda sampai tabel sektor terisi dan sumber diverifikasi. Widget layar utama ditunda, harus native.
- CBRE tetap `broker_collect = true` (dikonfirmasi Ikhsan 13 Des).

**PUTUSAN 13 Des 2026 (Ikhsan):**
- **Izin notifikasi (artboard 3). DISETUJUI.** Layar penjelasan sendiri yang muncul sekali saat pertama kali menyalakan notifikasi atau setelah login pertama, lalu dialog sistem. Android 12 ke bawah dilewati. Label kini PUTUSAN 13 Des (bukan USULAN lagi).
- **Keadaan pertama kali (artboard 2).** Ikut rekomendasi: keadaan kosong di tab IHSG saat Watchlist saya kosong, tanpa tombol tambah, dengan tombol Buka Cari dan Buka Peta panas.

**PUTUSAN 13 Des 2026 (jam notifikasi ringkasan malam):**
- Notifikasi dikirim pukul 21.45 WIB. Batas tunggu bila data belum lengkap: 22.15 WIB.
- Alasan: status level swing dihitung cron 21.30 WIB (14:30 UTC) dan sinyal masuk 21.05 WIB, jadi isi notifikasi tetap lengkap. Ikhsan memilih 21.45 (usul awal 21.00 belum bisa karena swing baru siap 21.30).
- Titik perubahan kode (dikerjakan di SA3 b, belum sekarang): `lib/core/seluler/jadwal_ringkasan.dart:9` (`menitMulaiPeriksa` 21.45) dan `:12` (`menitBatasTunggu` 22.15), komentar di `:7`, `:11`, `:22`, `:41`; `test/core/seluler/jadwal_ringkasan_test.dart`; `lib/data/seluler/pemeriksa_malam.dart:118` dan `:174`; teks "21.45-22.15 WIB" di `lib/data/seluler/pengirim_notifikasi.dart:93`, `lib/features/seluler/komponen_notifikasi.dart:160`, `lib/features/seluler/layar_pengaturan.dart:175`.

**Masih terbuka:**
- **K16, K17, K18, K19.** Masih TERBUKA (rangkuman 7 Des).
- **K21.** Sinyal naik dan turun belum diuji (`lib/core/seluler/saring.dart:22, 25`).

## 4. Yang belum diverifikasi

- Tidak ada `flutter analyze`, `flutter test`, atau build pada audit ini.
- Tampilan di perangkat belum dibandingkan dengan kanvas (bagian 5).
- Artboard 24 sampai 28 (analisa otomatis) dilewati sesuai permintaan.

## 5. Daftar periksa manual untuk Ikhsan di HP

Ini bukan tahap kode. Cek di HP dan bandingkan dengan kanvas:
- Artboard 4: hero lavender, 5 baris Watchlist, tombol Lihat semua, chip Saring.
- Artboard 5: skala warna, jumlah tingkat (9 tingkat).
- Artboard 9: teks istilah.
- Artboard 12: tampilan Cari saat mengetik.
- Artboard 13: rentang chart 7H, 1B, 3B.
- Artboard 16: chart saat miring.
- Artboard 17: tab Teknikal saham.
- Artboard 20: arah Sideways dan hero Perlu keputusan.
- Artboard 21: kotak keyakinan ink.
- Artboard 30: Ringkasan malam.
- Dock pil 3 tab.

## 6. Riwayat

- 13 Des 2026: audit artboard 1 sampai 35 (kecuali 24 sampai 28), baca-saja.
- 13 Des 2026 (revisi 2): koreksi sesuai putusan proyek (angka ringkas, glif, target sentuh, watchlist baca-saja, deep link, notifikasi). Berkas ini diperbarui.
- 13 Des 2026 15.11 WIB: putusan Ikhsan dicatat (izin notifikasi disetujui, keadaan pertama kali ikut rekomendasi, CBRE tetap true). Jam notifikasi diputuskan 21.45 WIB, batas tunggu 22.15 WIB (pilihan kartu keputusan 08.11Z).
- Prompt lanjutan: `docs/2026-12-13/prompt-cli-android-sisa-artboard-2026-12-13.md`.
