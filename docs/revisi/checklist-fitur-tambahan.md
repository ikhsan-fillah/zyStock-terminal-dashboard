# Checklist fitur tambahan (N1 sampai N12)

Tanggal: 22 Nov 2026. Cabang `revisi/fitur-tambahan-2026-11-22`. Status: **Terpenuhi** / **Sebagian** / **Belum**. Butir yang hanya berjalan di mode contoh (sample) ditulis Sebagian. Setiap "Sebagian" atau "Belum" mencatat blokirnya (S atau K dari `tahapan-fitur-tambahan.md`).

Keadaan build: `flutter analyze` bersih, 1184 uji hijau, `scripts/build_windows.ps1` berhasil (`dist/zyStock-2026-11-22/zystock.exe`). Build dijalankan dan lolos; `.exe` baru ini belum dibuka dan ditinjau Ikhsan.

Yang BELUM diperiksa terhadap server sungguhan: semua kueri baru (`news_item`, `news_ticker`, `news_fetch_log`, `broker_capture_batch`, `broker_summary_row`) diuji dengan data tiruan; tabelnya butuh login (role `authenticated`) dan nama kolomnya dicek lewat SELECT baca-saja pada 22 Nov 2026. Tinjau visual oleh Ikhsan terhadap kanvas belum dilaporkan untuk tahap mana pun.

## Tahap

| Tahap | Status | Commit | Bukti | Catatan dan blokir |
|---|---|---|---|---|
| N1 aturan bersama (kategori broker, Perhatian, cakupan hari) | Terpenuhi | `c325143` | `test/core/broker/` | Ambang Perhatian USULAN (K11). |
| N2 S/R pivot dan Fibo | Terpenuhi | `f8dca4e` | `test/core/indikator/` | Parameter USULAN (K10). Belum dibandingkan dengan hitungan independen Ikhsan. |
| N3 chart Detail (chip, zoom, overlay) | Terpenuhi | `5f874c0` | `test/features/detail/`, `test/features/utama/chart/` | Tinjau visual belum dilaporkan. |
| N4 watchlist Detail dan universe | Sebagian | `e161c62` | `test/features/detail/panel_watchlist_test.dart`, `test/features/watchlist/` | Tombol B aktif karena `broker_collect` sudah ada. Ambang universe 1000 bar USULAN (K5). Tombol B hanya diuji dengan repositori tiruan. |
| N5 layout Detail, Teknikal, Broker summary | Sebagian | `9ac7f07`, `4d25ad8`, (N6, lihat git log) | `test/features/detail/`, `test/core/broker/info_data_hilang_test.dart` | Broker summary live memakai batch `Latest`. Baris info data hilang (strip 20 hari, teks Bolong, perlu cek, berturut-turut) kini dibaca dari `v_broker_coverage` dan `v_broker_streak`. Rentang 7D, 1M, 3M kosong (S3). Baris Sinyal belum ada (K3). |
| N6 broker lanjutan (bar tiga batang, net per hari) | Sebagian | (lihat git log) | `test/core/broker/top5_kelompok_test.dart`, `test/features/detail/panel_n6_test.dart` | Bar BIG, RITEL, BELUM dari net top 5 (K2: dijumlahkan app dari `broker_summary_row`; kelompok dari `broker_group`) hanya untuk rentang Latest; 7D, 1M, 3M kosong (S3). Net per hari 15H dan 30H: net semua = beli dikurangi jual dari batch investor `all`; net asing dari batch investor `foreign` (USULAN, Q5), belum ada isinya jadi "-". Hari janggal tidak digambar (belum ada penanda ✕ terpisah di grafik net). Hanya satu hari data live (20 Nov). "Top 5" memakai 5 lot terbesar per sisi; peringatan "urutan bisa berubah" muncul bila broker terbaca kurang dari total. |
| N7 Berita Detail dan halaman Berita | Sebagian | `3d04712`, `4d25ad8` | `test/features/berita/` | Live kini membaca `news_item` dan `news_ticker`. Hari tanpa berita "0" bila log `news_fetch_log` mencatat pengambilan (aturan USULAN), selain itu "-". Label sentimen belum dipetakan (`sentiment_label` selalu null, kosakata belum diketahui, S9). Nama perusahaan CUAN untuk pencocokan belum ada. Log berita baru ada sejak 21 Nov. |
| N8 tab IHSG: hero, strip, Teknikal | Sebagian | `0a7609c` | `test/features/ihsg/`, `test/core/teknikal/` | Rentang awal 3B USULAN. ATR 14 dihitung di app. Kalender libur BEI belum ada (K12): hari libur tampil basi. |
| N9 Pemindai dan Peta panas | Sebagian | `188d937` | `test/core/pemindai/`, `test/features/ihsg/` | Di mode live KOSONG: `v_orbit_harian` dan `sinyal_harian` belum ada (S5, K3). Draf SQL ada di `zyStock-machine-learning/sql/004_angka_harian_fitur_tambahan.sql` (belum diterapkan). Kolom kategori kosong (S3). Kolom Sinyal belum ada. Virtualisasi daftar ratusan belum diputuskan. |
| N10 Kondisi pasar, Pasar global, Status data, Berita pasar, Swing dan ML | Sebagian | `df04335`, `4d25ad8` | `test/core/pemindai/kondisi_pasar_test.dart`, `test/features/ihsg/` | Kondisi pasar live kosong (S5, K3). Pasar global hanya 10 simbol yang sudah di-ingest; Nasdaq, Nikkei, Straits Times, WTI belum di-ingest (S7). `BZ=F` dilabel "Minyak (BZ=F)", VERIFIKASI. Status data: jumlah "perlu cek" broker belum ditampilkan. ML IHSG: "Belum ada model aktif" (F6). Kondisi pasar belum bisa berstatus basi (daftar harian belum membawa tanggal). Tabel swing hanya berisi saham ber-B dengan analisa; analisa swing live belum ada (Q6, K14). |
| N11 navigasi dan pemensiunan Utama | Sebagian | (lihat di bawah) | `test/features/utama/layar_utama_test.dart`, `test/features/shell/perintah_service_test.dart`, `test/kebijakan/tanpa_teks_utama_test.dart` | Tab pertama kini "Orbit" dengan tag SEMENTARA, isinya layar Utama lama (keputusan Ikhsan 22 Nov). Perintah `KODE` membuka Detail saham, `IHSG` membuka tab IHSG. Layar Utama BELUM dihapus: menunggu Orbit T0 sampai T12 (K6 dan N11). Fundamental tetap tersembunyi/nonaktif DITUNDA (K13). |
| N12 uji, dokumen, penutup | Sebagian | (lihat di bawah) | `test/golden/golden_1440x900_test.dart`, `test/kebijakan/` | Golden 1440x900 untuk IHSG dan Detail pada segar, kosong, basi. Font uji menyebabkan glyph ▲▼ tampil kotak; golden menjaga tata letak, bukan bentuk huruf. Dibuat di Windows; platform lain bisa berbeda. Uji kebijakan baru: tidak ada teks "Utama" di string UI. Uji kebijakan lama (hanya baca, tanpa panggilan luar, tanpa "bagus/waspada") berlaku untuk kode baru. README belum diperbarui. |

## Keputusan yang masih TERBUKA

| ID | Isi | Memblokir |
|---|---|---|
| K4 | Sumber klasifikasi sektor (IDX-IC atau 10 kelompok) | Orbit T0 |
| K9 | Lebar minimum jendela 1100 atau 1280 | Tata letak sempit |
| K10, K11 | Parameter S/R, Fibo, dan ambang Perhatian masih USULAN | Kalibrasi dengan data nyata |
| K12 | Kalender hari libur BEI | Status basi saat libur |
| K13 | Tab Fundamental disembunyikan atau tampil DITUNDA | N11 |
| K14 | Tempat simpan hasil analisa swing | Tidak memblokir tahap N |
| S3 | Rentang broker 7D, 1M, 3M | Kategori BIG dan RITEL per rentang, bar top 5 selain Latest, kolom kategori Pemindai |
| Q5 | Definisi net asing (kini USULAN: batch Foreign) | Konfirmasi Ikhsan |
| S5 (K3) | Angka harian dan sinyal di server | N9 dan N10 live, kolom Sinyal, Orbit T1 |
| S7 | Simbol makro tambahan | Pasar global lengkap |
| S9 | Kosakata `news_item.sentiment_label` | Bar sentimen live |

## Catatan teknis

- Satu berita satu kode: saham didahulukan; 14 berita bertag saham dan IHSG kehilangan kaitan IHSG-nya (saat dicek tidak ada berita dengan dua saham).
- Kualitas broker dari batch baru (USULAN, dari data 22 Nov): terbaca = `n_buy + n_sell`, total = `buyer + seller` di ringkasan sumber. Mohon dikoreksi bila artinya lain.
- `HarianSahamRepositoryContoh` mengimpor dari `lib/features` (pelanggaran lapisan kecil, hanya sample). Pindahkan perhitungannya ke `lib/core` bila mau.
