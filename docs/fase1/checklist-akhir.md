# Checklist akhir Fase 1 (P16)

Tanggal: 21 Nov 2026. Dibuat di cabang `fase1/build`, kini sudah di `main` (PR #1). Diperbarui 21 Nov 2026 untuk Q2 dan jumlah uji. Status: **Terpenuhi** / **Sebagian** / **Belum**. Butir yang hanya terpenuhi di mode contoh ditulis Sebagian. Setiap "Sebagian" atau "Belum" adalah pekerjaan fase berikutnya, bukan kegagalan.

Keadaan build: `flutter analyze` bersih, build rilis berhasil. 995 uji hijau saat P16 (dijalankan ulang oleh `scripts/build_windows.ps1`); 1.000 uji hijau setelah P17 (angka dari `docs/hasil-tes-fase1.md` dan laporan Ikhsan, tidak dijalankan ulang untuk pembaruan dokumen ini).

## Tabel PUTUSAN

| Butir | Sumber | Status | Bukti | Catatan |
|---|---|---|---|---|
| Flutter desktop Windows | keputusan 1 | Sebagian | `dist/zyStock-2026-11-21/zystock.exe` | `.exe` dijalankan dari `dist`, tetap hidup dan responsif 8 detik, jendela berjudul "zyStock". Login dari `.exe` dan kelancaran di jendela sungguhan sudah diuji Ikhsan (21 Nov 2026): aman dan lancar. Ikhsan melaporkan hasilnya tanpa angka frame time. |
| App hanya membaca Supabase; tidak memanggil Yahoo, Google News, AI | keputusan 1 | Terpenuhi | `test/kebijakan/hanya_membaca_test.dart`, `tanpa_panggilan_luar_test.dart`, `tanpa_rahasia_test.dart` | Satu-satunya penulisan: `watchlist`. Klaim "baca-saja" di sisi server kini terpenuhi lewat RLS (lihat baris RLS di bawah). |
| Hanya kunci publishable di app; tidak ada `service_role`, Gemini, Claude di repo | keputusan 2 | Terpenuhi | `tanpa_rahasia_test.dart`; pemindaian `dist` (di bawah) | `env/app.json` tidak dilacak git. |
| RLS baca-saja di Supabase | keputusan 2 / Q2 | Terpenuhi | SQL `q2-rls-baca-saja.sql` (folder berkas proyek), dijalankan Ikhsan di SQL Editor 21 Nov 2026; verifikasi kueri baca-saja ke `pg_policy` | 17 tabel `public` hanya punya policy SELECT untuk `authenticated`; `watchlist` punya SELECT, INSERT, UPDATE (tanpa DELETE). Pipeline ML memakai `service_role` (4 Edge Function dibaca) dan `pg_cron` sebagai `postgres`, jadi tidak terpengaruh. Belum dilakukan: pengecekan di app oleh Ikhsan (panel terbaca, watchlist tambah dan nonaktifkan) dan `REVOKE` hak tulis atau `TRUNCATE` dari `authenticated` (di luar RLS, butuh izin baru). |
| Data kosong "-", 0 tetap 0, berita kosong bukan 0 | keputusan 3 | Sebagian | `core/format/aturan_strip_test.dart`, `perubahan_test.dart` | Aturan angka terpenuhi. Hari tanpa berita tetap "-" karena tabel berita belum punya penanda pengambilan (Q8). |
| Warna bukan satu-satunya penanda (▲▼, tag teks) | keputusan 3 | Sebagian | `ui/komponen/zy_change_text_test.dart`, `zy_tag_test.dart`, `kebijakan/warna_hanya_di_tema_test.dart` | Tinjau visual di jendela sungguhan belum dilaporkan. Glyph ▲▼ tampil kotak di render uji (fonta uji). |
| Angka Indonesia (titik, koma, "−"), tick IDX | keputusan 3 | Sebagian | `core/format/format_angka_test.dart`, `core/idx/tick_size_test.dart` | Tabel fraksi harga masih PERLU DICEK terhadap sumber resmi BEI (Q11). |
| Scrollbar tersembunyi, area tetap bisa digulir | keputusan 3 | Sebagian | Konfigurasi tema | Belum ada uji otomatis khusus; tinjau visual belum dilaporkan. |
| Dibuka di IHSG; IHSG tersemat hanya di app | keputusan 4 | Terpenuhi | `features/watchlist/panel_watchlist_test.dart`, `features/shell/alur_menyeluruh_test.dart` | IHSG tidak ada di Detail dan swing (keputusan 21 Nov). |
| Panel mengikuti saham terpilih; tata letak Utama (3 baris) | keputusan 4 | Sebagian | `features/utama/layar_utama_test.dart` | Kesesuaian dengan kanvas belum ditinjau Ikhsan. |
| Utama memakai MACD; Detail punya Bollinger | keputusan 4 | Sebagian | `features/detail/layar_detail_test.dart`, `features/utama/chart/chart_harga_test.dart` | Tinjau visual belum dilaporkan. |
| Broker summary dua sisi, Semua/Asing, net semua dan net asing, net 10 hari | keputusan 5 | Sebagian | `features/detail/panel_broker_test.dart`, `format_broker_test.dart` | Hanya mode contoh; live menampilkan "-" (Q5, tabel broker kosong). |
| Saham di luar watchlist broker: tampilan sama, kolom "-" | keputusan 5 | Terpenuhi | `features/watchlist/galat_dan_broker_test.dart`, `panel_broker_test.dart` | Per uji widget. |
| Tombol swing menyalin kalimat, tidak memanggil Claude | keputusan 6 | Terpenuhi | `features/swing/layar_swing_test.dart`, `core/swing/swing_test.dart` | Target simpan di kalimat masih konstanta tunggal (Q7). |
| Keyakinan 5 tingkat, zona bisa diubah, DISESUAIKAN, donat hanya analisa selesai | keputusan 6 | Sebagian | `core/swing/swing_p12_test.dart`, `layar_swing_test.dart` | Hanya mode contoh; live "-" (Q6). `evaluasiHasil`, ambang donat n < 30 masih USULAN. |
| Berita: dimatikan dan "? belum dinilai" (garis putus-putus) | keputusan 7 | Sebagian | `features/berita/layar_berita_test.dart`, `logika_berita_test.dart` | UI dan status terpenuhi; data live kosong, pengambilan dimatikan, Gemini key belum dicek (Q8). |
| ML: model produksi `ml-logit-ta-tb10`; rekam jejak dengan peringatan; kandidat tidak aktif | keputusan 8 | Sebagian | `features/utama/ml/panel_ml_test.dart`, `kebijakan/ml_klaim_test.dart` | Kesesuaian skor panel dengan data belum dilaporkan Ikhsan; arti "Hasil 10H" (`outcome_win`) belum diputuskan (Q9). |
| Satu enum status; panel punya kosong, sebagian, basi | keputusan 3 (USULAN) | Sebagian | `core/status/sumber_status_test.dart`, `features/shell/panel_status_test.dart` | USULAN belum disetujui. Panel analisa swing belum ikut sapuan `panel_status_test`; peredupan basi hanya di teknikal dan broker. Hari libur BEI: Harga tampil basi karena kalender libur belum ada (PERLU DICEK). |
| Kriteria rencana: indikator cocok dengan acuan untuk 3 tanggal | rencana | Terpenuhi | `core/indikator/acuan_stockbit_test.dart`, `indikator_acuan_test.dart` | MACD BBCA cocok dengan Stockbit pada 9 tanggal (termasuk 10, 13, 17 Nov), selisih ≤ 0,005 (pembulatan acuan). Stoch RSI sudah dibandingkan Ikhsan dengan TradingView (21 Nov 2026): aman. Cakupan acuan Stockbit tetap hanya MACD dan BBCA. |
| Kriteria rencana: 5 tahun data terasa lancar | rencana | Terpenuhi | `features/utama/chart/performa_chart_test.dart` | Ikhsan menguji di jendela sungguhan (21 Nov 2026): lancar. Pengamatan manual, bukan pengukuran frame time. |

## Pertanyaan yang masih terbuka

| # | Status |
|---|---|
| Q1 login | Terpenuhi: diuji Ikhsan dari `.exe` (21 Nov 2026), aman. |
| Q2 RLS baca-saja | Terpenuhi di sisi database (21 Nov 2026, lihat baris RLS). Pengecekan di app menunggu laporan Ikhsan. |
| Q3 tanda "B" | Belum: kolom `watchlist.broker_collect` belum dibuat di thread ML; tombol dinonaktifkan. |
| Q4 backfill saham baru | Belum: kalimat permintaan, tanpa pemicu otomatis. |
| Q5 sumber net semua/asing | Belum. |
| Q6, Q7 skema swing | Belum. |
| Q8 skema berita | Belum. |
| Q9 arti `outcome_win` | Belum. |
| Q11 tabel tick IDX | Sebagian: dipakai, belum dicek ke sumber BEI. |
| Q12 split/dividen | Belum diverifikasi. |
| Q13 izin data bila dibagikan | Pengingat; tercatat di README. |

## Pemindaian hasil build (`dist/zyStock-2026-11-21`)

Pemindaian byte semua berkas (hanya hitungan, nilai tidak dicetak).
- Tidak ditemukan: `service_role`, `sk-ant-`, `AIza`, `GEMINI_API_KEY`, `ANTHROPIC_API_KEY`, `generativelanguage`, `news.google`.
- `data/app.so` memuat: `sb_publishable_` (kunci publishable, memang diharapkan); `sb_secret_` (penjaga di paket supabase 2.16.5, bukan kunci); `eyJ` satu kali, tetapi hanya 3 karakter berdiri sendiri tanpa lanjutan, jadi bukan JWT; "yahoo" 4 kali dan "cnbc" 2 kali, semuanya teks tampilan atau label sumber ("data Yahoo akan diambil", "Harga (Yahoo)", "CNBC"), bukan domain atau panggilan; tidak ada URL Yahoo, CNBC, Gemini, atau Anthropic.
- Pemindaian P16 memakai kata telanjang, lebih luas dari P15 yang mencari domain; selisih hitungan itu bukan kebocoran baru.

## Runtime Visual C++ di komputer lain
Folder `dist` tidak menyertakan `vcruntime140.dll`, `msvcp140.dll`, atau sejenisnya (hanya `flutter_windows.dll` dan plugin). Karena itu komputer tanpa Microsoft Visual C++ Redistributable 2015–2022 (x64) kemungkinan gagal membuka `zystock.exe`. Ini dugaan dari isi folder. Ikhsan melaporkan `.exe` aman (21 Nov 2026) tanpa merinci apakah diuji di komputer yang redistributable-nya benar-benar tidak terpasang, jadi dicatat sebagai laporan, bukan bukti. Cara menguji: jalankan zip di Windows tanpa Visual Studio atau redistributable. Tidak relevan selama dipakai di komputer ini.
