# zyStock Terminal Dashboard — aturan tetap proyek

Dibaca otomatis di setiap sesi. Urutan kerja Fase 1 ada di `docs/fase1/prompt-fase1-build.md` (P0 sampai P17).
Keputusan dan statusnya (PUTUSAN / USULAN / TERBUKA) ada di `docs/fase1/keputusan-implementasi.md`.
Kontrak data dari sisi ML ada di `docs/kontrak-data.md`.

Fitur tambahan (revisi desain 21 sampai 22 Nov 2026): kerjakan dari `docs/revisi/`, BUKAN dari tahapan Fase 1.
- `docs/revisi/tahapan-fitur-tambahan.md`: tahapan N1 sampai N12, prasyarat, dan keputusan.
- `docs/revisi/implementasi-tab-orbit.md`: tahapan tab Orbit T0 sampai T12 (jalur terpisah).
- `docs/revisi/revisi-app-detail-saham-2026-11-22.md`: rangkuman keputusan desain (bagian 4n dan 4o paling baru).
- `docs/revisi/prompt-claude-code-fitur-tambahan.md`: prompt awal.

## Aturan

**a. Tujuan.** Terminal dashboard saham IDX. Flutter desktop, Windows dulu. Data akhir hari (bukan intraday). Untuk riset pribadi non-komersial.
- Android juga target resmi (PUTUSAN K1, 6 Des 2026): app HP dengan tiga tab IHSG, Detail, Analisa, hanya membaca. Titik masuk `lib/main_android.dart`. Dokumen dan tahap A1 sampai A13 di `docs/android/`.
- Kode HP ada di `lib/features/seluler/`, `lib/ui/tema_seluler/`, dan `lib/data/seluler/`; yang dipakai bersama di `lib/bersama/`. Kode HP tidak mengimpor `lib/features/shell/` atau tema desktop, dan tidak menyebar `Platform.isAndroid`.

**b. Hanya membaca.** Aplikasi hanya membaca Supabase memakai kunci publishable dan sesi login pengguna. Satu-satunya penulisan yang diizinkan: tabel `watchlist` (tambah dan nonaktifkan baris milik sendiri, dan ubah kolom `broker_collect` milik sendiri; izin Ikhsan 22 Nov 2026). Selain itu dilarang: insert, update, delete, upsert, dan rpc yang menulis.
- Tiga daftar saham (PUTUSAN Ikhsan 27 Des 2026 21.33 WIB, `zyStock-machine-learning/sql/028_watchlist_pilihan.sql`, sudah diterapkan): app desktop juga boleh mengubah kolom `pilihan` baris `watchlist` milik sendiri. Semua saham = `is_active`, Watchlist = `is_active` dan `pilihan`, Broker = `is_active` dan `broker_collect` (paling banyak 10).
- Pengecualian analisa otomatis (PUTUSAN Ikhsan 14 Des 2026): selain watchlist, aplikasi boleh: insert baris milik sendiri ke `permintaan_analisa` berstatus `antre`; mengubah baris milik sendiri menjadi `batal` selama masih `antre`; memanggil Edge Function `analisa-swing` dengan sesi login. Selain itu tetap dilarang.
- Pengecualian analisa otomatis versi B (PUTUSAN Ikhsan 15 Des 2026 13.39 WIB): Selain watchlist, app desktop boleh insert baris milik sendiri ke `swing_analisa`, hanya dari fitur analisa otomatis versi B dan hanya setelah hasil lolos pemeriksaan di app (tick IDX, urutan SL < zona < TP1 < TP2, keyakinan 1 sampai 5, nilai arah dan sumber sah). Update dan delete tetap dilarang.
- Analisa saham naik tinggi (PUTUSAN Ikhsan 17 Des 2026): bagian dari fitur analisa otomatis versi B, bukan izin tulis baru. App menyaring 5 saham (Big akum. atau sinyal Orbit NAIK; yang memenuhi keduanya di urutan atas) dan menampilkannya dulu tanpa memanggil Claude; pengguna memilih mana yang dianalisa (revisi Ikhsan 18 Des 2026; disetujui Ikhsan 18 Des 2026: awalnya tidak ada yang tercentang dan jumlah centang dibatasi sisa kuota simpan hari itu); yang dipilih dianalisa tanpa menyimpan, lalu hanya hasil yang dipilih pengguna (0 sampai 5) yang di-insert ke `swing_analisa`, dengan syarat pemeriksaan yang sama. Batas analisa B tersimpan per hari WIB dinaikkan dari 5 menjadi 10 (berlaku untuk analisa tunggal dan putaran ini). Update dan delete tetap dilarang.
- Antrean ke laptop (PUTUSAN Ikhsan 18 Des 2026, rancangan `zyStock-machine-learning/sql/020_permintaan_laptop.sql`, berlaku setelah Ikhsan menerapkan SQL itu): HP (analisa versi B satu saham dan analisa saham naik tinggi) hanya boleh insert baris milik sendiri ke `permintaan_laptop` (kolom `jenis`, `ticker`, status `antre`) dan mengubahnya menjadi `batal` selama masih `antre` atau `menunggu_pilihan`; app desktop yang terbuka mengubah status dan kolom kemajuan baris milik sendiri menurut peralihan yang diizinkan trigger. Tidak ada delete. HP tidak menulis `swing_analisa` dan tidak menjalankan analisa; semua pilihan (saham yang dianalisa dan hasil yang disimpan) dilakukan di laptop. Hasil tetap masuk lewat insert `swing_analisa` versi B yang sudah diizinkan. Angka dari SQL 020 yang disetujui: 20 permintaan per hari WIB, antre kedaluwarsa 12 jam. App desktop hanya mengerjakan permintaan HP bila saklar "Terima permintaan analisa dari HP" menyala (mati bawaannya, dialog Claude Code di bar status; PUTUSAN Ikhsan 18 Des 2026), dan bar status menandai "HP AKTIF" serta "DARI HP" selama Claude berjalan atas permintaan HP.
- Chat dari HP (PUTUSAN Ikhsan 25 Des 2026 13.09 dan 13.21 WIB, rancangan `zyStock-machine-learning/sql/026_chat_hp.sql`, berlaku setelah Ikhsan menerapkan SQL itu): app HP boleh insert `chat_hp` (kolom `kode`) dan `chat_hp_pesan` (kolom `chat_id`, `pertanyaan`) milik sendiri, mengubah pertanyaannya menjadi `batal` atau `dihentikan` selama belum berakhir, serta menghapus chat miliknya dan pertanyaan yang tidak terjawab. App desktop yang terbuka, bila saklar "Terima permintaan dari HP" menyala, mengubah status, tahap, dan isi jawaban baris milik sendiri. Chat terhapus otomatis 30 hari sejak pertanyaan terakhir. Tabel lain tetap dilarang.
  - Gambar pada chat HP (PUTUSAN Ikhsan 27 Des 2026, `zyStock-machine-learning/sql/027_chat_hp_gambar.sql`, sudah diterapkan): lewat Storage API, hanya di bucket privat `chat-hp-gambar` dan hanya folder milik sendiri, app HP boleh mengunggah satu PNG per pertanyaan (kolom `gambar`, `sertakan_data`), membaca, dan menghapusnya; app desktop boleh mengunduh lalu menghapusnya. Bucket lain tetap dilarang.

**c. Rahasia dan panggilan luar.**
- Dilarang ada di repo atau kode: `service_role`, kunci Gemini, kunci Claude atau Anthropic, kata sandi, token.
- Dilarang memanggil Yahoo, Google News, CNBC, Gemini, atau Anthropic dari kode aplikasi. Semua lewat Supabase.
- (PUTUSAN Ikhsan 23 Des 2026 15.33 WIB) Pengecualian chat Claude: app desktop boleh menjalankan `claude.exe` di laptop pengguna, dengan login langganan pengguna sendiri, untuk fitur chat. Yang boleh dikirim hanya pesan pengguna, gambar yang ditempel pengguna, dan data zyStock yang relevan dengan pertanyaan: saham atau panel yang sedang dibuka, saham yang disebut di pertanyaan (paling banyak 3), dan ringkasan watchlist bila pertanyaannya soal pasar atau watchlist (data saham itu termasuk fundamentalnya bila ditanya). Chat hanya membahas seputar saham, seluas-luasnya. (diperluas PUTUSAN Ikhsan 24 Des 2026) Semua tool dan MCP dimatikan. Riwayat disimpan di laptop. Chat tidak menulis apa pun ke Supabase. (Pengecualian PUTUSAN 25 Des 2026: chat yang dimulai dari HP, menurut aturan b. Chat yang dibuat di laptop tetap hanya di laptop.) Memanggil API Anthropic langsung dan menyimpan kunci atau token tetap dilarang. Email akun Claude ikut terkirim ke Anthropic karena ditambahkan Claude Code sendiri; app tidak menambahkannya.
- `env/app.json` tidak boleh masuk git. Hanya `env/app.example.json` (nilai kosong) yang dikomit.

**d. Nol sungguhan vs tidak ada data.** Dibedakan dengan tegas (revisi Ikhsan 21 Nov 2026):
- Nilai yang ADA dan hasilnya nol ditulis "0" (mis. volume saham 0 lot, 0 berita pada hari yang datanya terambil, selisih tepat nol).
- Data yang TIDAK ADA (belum terambil, belum dihitung, kolom null, tidak berlaku) ditulis "-". Tidak ada angka pengisi dan tidak pernah 0 untuk "tidak ada data".
- Teks atau kalimat yang kosong ditulis "-".
- Hari tanpa berita yang datanya belum pernah terambil ("tidak ada data") ditulis "-"; hari yang pengambilannya berjalan tetapi tidak ada berita ditulis "0". Selama tidak bisa dibedakan, tulis "-".

**e. Satu enum status.** `segar`, `sebagian`, `basi`, `kosong`, `dimatikan`. Panel baru wajib punya tampilan untuk tiap status.

**f. Warna bukan satu-satunya penanda.** Naik/turun selalu pakai ▲ ▼ dan tanda +/−. Status pakai tag teks.
- Pengecualian Android (PUTUSAN 6 Des 2026): ▲ ▼ diganti ikon garis tren naik/turun berlabel pembaca layar "naik"/"turun"; tanda +/− tetap dan netral tetap ◆. Desktop tidak berubah.
- Di HP warna lavender mirip warna ML desktop, jadi tanda ML wajib berteks atau berikon, tidak hanya warna.

**g. Format angka Indonesia.** Titik untuk ribuan, koma untuk desimal, minus sebenarnya "−" (U+2212). Harga saham mengikuti tick IDX.

**h. Scrollbar.** (diubah PUTUSAN Ikhsan 24 Des 2026) App desktop: area yang bisa digulir tegak menampilkan bilah gulir hanya bila isinya melebihi tinggi; bila muat, tidak ada bilah. Bilah tidak boleh menimpa isi (ruang disisihkan di kanan; judul kolom di luar daftar ikut digeser). Gulir mendatar tanpa bilah. App HP tetap tanpa bilah.

**i. Jangan mengarang nama tabel atau kolom.** Rujukan hanya `docs/kontrak-data.md` dan Lampiran B di `docs/fase1/prompt-fase1-build.md`. Kalau tidak ada di sana: tandai PERLU DICEK, berhenti, dan tanyakan.

**j. Dokumen vs kenyataan.** Kalau dokumen berbeda dari kenyataan (nama kolom, perilaku paket, versi), berhenti dan laporkan. Jangan menebak.

**k. Skema database.** Perubahan skema tidak ditulis dari kode app ini. Skema ditulis sebagai berkas SQL aditif (tabel atau view baru, tanpa mengubah atau menghapus tabel lama) di repo `zyStock-machine-learning/sql/`, bernomor berurutan. Diterapkan ke Supabase hanya setelah Ikhsan setuju. Kebutuhan skema dicatat di `docs/permintaan-skema.md`.

**l. Akhir tiap tahap.** `flutter analyze` bersih, `flutter test` hijau, commit kecil. Pesan commit: "pNN: ringkasan" untuk Fase 1, "N1: ringkasan" (dst.) untuk fitur tambahan. Tidak ada push kecuali diminta.

**m. PUTUSAN vs USULAN.** USULAN yang belum disetujui Ikhsan jangan dianggap final. Kalau dipakai di kode, tulis catatan "USULAN" di komentar.

**n. Versi app.** (permintaan Ikhsan 27 Des 2026) Setiap fitur atau perbaikan yang sampai ke pengguna menaikkan versi. Bentuknya `MAJOR.MINOR.PATCH+BUILD` di `pubspec.yaml`, berlaku untuk desktop dan HP.
- MAJOR: perubahan besar yang mengubah cara memakai app, misalnya desain ulang seluruh desktop. MINOR dan PATCH kembali ke 0. Tanyakan Ikhsan dulu.
- MINOR: fitur baru, misalnya tab, layar, panel, atau kemampuan baru. PATCH kembali ke 0.
- PATCH: perbaikan bug, tampilan kecil, atau kinerja tanpa kemampuan baru.
- BUILD: selalu naik 1 dan tidak pernah turun, karena Android memakainya sebagai versionCode.
- Dokumen, tes, dan perapian kode saja tidak menaikkan versi.
- Naik sekali per fitur atau paket, di tahap terakhir sebelum uji sungguhan, bukan tiap commit. Bila satu paket memuat fitur dan perbaikan, pakai yang terbesar.
- Dalam commit yang sama: ubah `version` di `pubspec.yaml`, `versiAplikasi` di `lib/core/config/versi_build.dart` (dijaga `versi_build_test.dart`), dan tambahkan entri di `CHANGELOG.md`.
- Bila dua cabang menaikkan versi yang sama, cabang yang digabung belakangan mengambil nomor berikutnya.

## Status berjalan (diperbarui 26 Des 2026)
- Fase 1 (P1 sampai P16) selesai, ditambah P17 (Stoch RSI mengganti RSI di chart Utama). PR #1 (`fase1/build` ke `main`) di-merge ke `main` atas izin Ikhsan 21 Nov 2026 supaya revisi bisa dikerjakan dari titik yang stabil. Revisi dari Ikhsan menyusul Minggu 22 Nov 2026 (ada yang di luar keputusan yang tercatat); kerjakan di cabang baru dari `main`. Checklist jujur: `docs/fase1/checklist-akhir.md`; hasil tes: `docs/hasil-tes-fase1.md`.
- P15 tugas 3 selesai: MACD BBCA cocok dengan Stockbit pada 9 tanggal (selisih <= 0,005). Izin kueri baca-saja ke `price_history` sudah dipakai dan HABIS.
- Sudah dicek Ikhsan (21 Nov 2026): `.exe` dan login aman, lancar di jendela sungguhan, `.exe` aman tanpa Visual C++ Redistributable (laporan, tanpa rincian), Stoch RSI cocok dengan TradingView, panel ML aman, kalimat "Salin permintaan" aman, tag basi saham lama (mis. AALI) benar.
- Q2 (RLS baca-saja) SELESAI: SQL dijalankan Ikhsan 21 Nov 2026, diperiksa ulang dengan kueri baca-saja 8 Des 2026.
- Masih terbuka: skema Q3 sampai Q9 menunggu thread ML; tabel tick IDX (Q11) dan split/dividen (Q12) belum diverifikasi; revisi Ikhsan Minggu 22 Nov 2026.
- (26 Des 2026) Jenuh bawah dan Broker di app HP (H1 sampai H5) selesai di cabang `fitur/jenuh-bawah-broker-hp-20261225`, belum di-push atau digabung. `flutter analyze` bersih, 3.986 tes lulus, APK arm64 `e61060d` jadi. **Belum diuji di HP sungguhan dengan data live** (uji a sampai f di `docs/2026-12-25/jenuh-bawah-broker-hp/hasil-uji.md`).

## Hak akses Supabase (diperbarui 8 Des 2026)
- Izin sempit untuk Q2 (21 Nov 2026) SUDAH DIPAKAI DAN HABIS. Perubahan Supabase apa pun tetap tunduk pada aturan b dan k: tampilkan SQL lengkap, terapkan hanya setelah Ikhsan setuju untuk SQL itu, lalu verifikasi baca-saja.
- RLS aktif di semua tabel `public`. Pengguna login hanya membaca, kecuali menambah dan mengubah baris `watchlist` miliknya. Pendaftaran akun baru mati.
- Hak tulis tingkat tabel (termasuk `TRUNCATE`) sudah dicabut dari `anon` dan `authenticated` (`zyStock-machine-learning/sql/014_cabut_hak_tulis_publik.sql`, 8 Des 2026); yang tersisa hanya `insert` dan `update` `watchlist`. Tabel baru buatan `postgres` tidak lagi mendapat hak tulis otomatis.
- Pipeline menulis memakai `service_role` (Edge Function) dan `pg_cron` sebagai `postgres`. Penulis yang memakai sesi login akan ditolak dengan galat "permission denied".

## Status fitur tambahan (diperbarui 22 Nov 2026)
- Keputusan Ikhsan 22 Nov: K3 angka harian dan sinyal dihitung di server (satu sumber); app hanya membaca. K5: universe = saham dengan riwayat 5 tahun, batas B tetap 7.
- Tabel sektor `sektor_master` dan `emiten_sektor` sudah dibuat (kosong, `zyStock-machine-learning/sql/003_sektor_fitur_tambahan.sql`). Isinya menunggu sumber klasifikasi yang diverifikasi.
- Kolom `watchlist.broker_collect` sudah ada (Q3 selesai di database; checklist Fase 1 belum diperbarui).
- Data broker 22 Nov: tabel baru `broker_capture_batch` dan `broker_summary_row` terisi (5 saham, rentang Latest 20 Nov saja, kualitas sebagian `perlu_cek`). `broker_daily` masih kosong. Rentang 7D, 1M, 3M belum ada, jadi kategori big player dan ritel belum bisa diisi. Nama tabel yang dibaca app harus dipetakan dulu.
- Tabel berita baru `news_item`, `news_ticker`, `news_fetch_log` terisi sebagian. `market_news` lama masih kosong.

## Hal yang sering terlewat
- `docs/fase1/` dan `docs/kontrak-data.md` lama tidak menyebut tabel broker dan berita baru. Jangan pakai `hapus-harga-saham-lama-2026-11-21.sql` (di project files): bertentangan dengan K5, karena 59 saham lama itu termasuk universe 5 tahun.
- `prob_up` bukan peluang naik. Itu peluang menyentuh batas atas lebih dulu. Bandingkan dengan `base_rate` (sekitar 0,27), bukan 0,5.
- `price_history.volume` dalam LEMBAR. 1 lot = 100 lembar.
- Semua tabel butuh login (role `authenticated`). Kunci publishable saja tidak cukup.
- IHSG (`^JKSE`) hanya ada di aplikasi, tidak masuk tabel `watchlist`.
- Jangan membaca kolom `ml_model.params` dan jangan memakai `select('*')` untuk ML.
- Teks antarmuka dan komentar penjelas dalam Bahasa Indonesia.
