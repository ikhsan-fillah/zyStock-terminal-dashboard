# zyStock Terminal Dashboard — aturan tetap proyek

Dibaca otomatis di setiap sesi. Urutan kerja ada di `docs/fase1/prompt-fase1-build.md` (P0 sampai P16).
Keputusan dan statusnya (PUTUSAN / USULAN / TERBUKA) ada di `docs/fase1/keputusan-implementasi.md`.
Kontrak data dari sisi ML ada di `docs/kontrak-data.md`.

## Aturan

**a. Tujuan.** Terminal dashboard saham IDX. Flutter desktop, Windows dulu. Data akhir hari (bukan intraday). Untuk riset pribadi non-komersial.

**b. Hanya membaca.** Aplikasi hanya membaca Supabase memakai kunci publishable dan sesi login pengguna. Satu-satunya penulisan yang diizinkan: tabel `watchlist` (tambah dan nonaktifkan baris milik sendiri). Selain itu dilarang: insert, update, delete, upsert, dan rpc yang menulis.

**c. Rahasia dan panggilan luar.**
- Dilarang ada di repo atau kode: `service_role`, kunci Gemini, kunci Claude atau Anthropic, kata sandi, token.
- Dilarang memanggil Yahoo, Google News, CNBC, Gemini, atau Anthropic dari kode aplikasi. Semua lewat Supabase.
- `env/app.json` tidak boleh masuk git. Hanya `env/app.example.json` (nilai kosong) yang dikomit.

**d. Nol sungguhan vs tidak ada data.** Dibedakan dengan tegas (revisi Ikhsan 21 Nov 2026):
- Nilai yang ADA dan hasilnya nol ditulis "0" (mis. volume saham 0 lot, 0 berita pada hari yang datanya terambil, selisih tepat nol).
- Data yang TIDAK ADA (belum terambil, belum dihitung, kolom null, tidak berlaku) ditulis "-". Tidak ada angka pengisi dan tidak pernah 0 untuk "tidak ada data".
- Teks atau kalimat yang kosong ditulis "-".
- Hari tanpa berita yang datanya belum pernah terambil ("tidak ada data") ditulis "-"; hari yang pengambilannya berjalan tetapi tidak ada berita ditulis "0". Selama tidak bisa dibedakan, tulis "-".

**e. Satu enum status.** `segar`, `sebagian`, `basi`, `kosong`, `dimatikan`. Panel baru wajib punya tampilan untuk tiap status.

**f. Warna bukan satu-satunya penanda.** Naik/turun selalu pakai ▲ ▼ dan tanda +/−. Status pakai tag teks.

**g. Format angka Indonesia.** Titik untuk ribuan, koma untuk desimal, minus sebenarnya "−" (U+2212). Harga saham mengikuti tick IDX.

**h. Scrollbar.** Disembunyikan di semua halaman, area tetap bisa digulir.

**i. Jangan mengarang nama tabel atau kolom.** Rujukan hanya `docs/kontrak-data.md` dan Lampiran B di `docs/fase1/prompt-fase1-build.md`. Kalau tidak ada di sana: tandai PERLU DICEK, berhenti, dan tanyakan.

**j. Dokumen vs kenyataan.** Kalau dokumen berbeda dari kenyataan (nama kolom, perilaku paket, versi), berhenti dan laporkan. Jangan menebak.

**k. Skema database.** Perubahan skema tidak dikerjakan di repo ini. Tulis kebutuhannya ke `docs/permintaan-skema.md` untuk dibawa ke thread ML.

**l. Akhir tiap tahap.** `flutter analyze` bersih, `flutter test` hijau, commit kecil berpesan "pNN: ringkasan". Tidak ada push kecuali diminta (P16 membuka PR draft).

**m. PUTUSAN vs USULAN.** USULAN yang belum disetujui Ikhsan jangan dianggap final. Kalau dipakai di kode, tulis catatan "USULAN" di komentar.

## Status berjalan (diperbarui 21 Nov 2026)
- Fase 1 (P1 sampai P16) selesai, ditambah P17 (Stoch RSI mengganti RSI di chart Utama). PR #1 (`fase1/build` ke `main`) di-merge ke `main` atas izin Ikhsan 21 Nov 2026 supaya revisi bisa dikerjakan dari titik yang stabil. Revisi dari Ikhsan menyusul Minggu 22 Nov 2026 (ada yang di luar keputusan yang tercatat); kerjakan di cabang baru dari `main`. Checklist jujur: `docs/fase1/checklist-akhir.md`; hasil tes: `docs/hasil-tes-fase1.md`.
- P15 tugas 3 selesai: MACD BBCA cocok dengan Stockbit pada 9 tanggal (selisih <= 0,005). Izin kueri baca-saja ke `price_history` sudah dipakai dan HABIS.
- Sudah dicek Ikhsan (21 Nov 2026): `.exe` dan login aman, lancar di jendela sungguhan, `.exe` aman tanpa Visual C++ Redistributable (laporan, tanpa rincian), Stoch RSI cocok dengan TradingView, panel ML aman, kalimat "Salin permintaan" aman, tag basi saham lama (mis. AALI) benar.
- Q2 (RLS baca-saja) SELESAI 21 Nov 2026: SQL dijalankan Ikhsan di SQL Editor Supabase (percobaan lewat MCP kena batas waktu konfirmasi, jadi tidak diterapkan dari sini), lalu diverifikasi lewat kueri baca-saja ke `pg_policy`. 17 tabel `public` kini hanya punya policy SELECT untuk `authenticated`; `watchlist` punya SELECT, INSERT, UPDATE (tanpa DELETE). SQL ada di `/mnt/project-files/zystock/q2-rls-baca-saja.sql` (folder berkas proyek). Pengecekan di app (panel terbaca, watchlist tambah dan nonaktifkan) menunggu laporan Ikhsan.
- Masih terbuka: skema Q3 sampai Q9 menunggu thread ML; tabel tick IDX (Q11) dan split/dividen (Q12) belum diverifikasi; revisi Ikhsan Minggu 22 Nov 2026.

## Izin Supabase untuk Q2 (Ikhsan, 21 Nov 2026) — SUDAH DIPAKAI, HABIS
Pengecualian sempit atas aturan b dan k untuk RLS baca-saja (Q2) sudah terpakai dan tidak berlaku lagi. Pekerjaan Supabase berikutnya, termasuk `REVOKE` hak tulis atau `TRUNCATE` dari `authenticated` (belum dilakukan, butuh izin baru dari Ikhsan), kembali tunduk pada aturan b dan k.

Catatan yang berlaku seterusnya:
- Pipeline ML menulis memakai `SUPABASE_SERVICE_ROLE_KEY` di Edge Function (`market-ml`, `market-ml-cycle-run`, `market-ml-drivers5`, `market-ml-volprod` dibaca langsung) dan `pg_cron` sebagai `postgres`, jadi tidak terpengaruh RLS baca-saja. Sembilan Edge Function lain tidak diperiksa.
- Penulis lain yang memakai sesi login (`authenticated`), mis. skrip analisa swing atau impor Stockbit, akan ditolak. Bila ada penulisan yang gagal dengan galat RLS, itu penyebabnya.
- Server Supabase MCP meminta konfirmasi untuk SQL yang mengubah, dan konfirmasi itu kena batas waktu. SQL yang mengubah dijalankan Ikhsan di SQL Editor; verifikasinya baru lewat kueri baca-saja.

## Hal yang sering terlewat
- `prob_up` bukan peluang naik. Itu peluang menyentuh batas atas lebih dulu. Bandingkan dengan `base_rate` (sekitar 0,27), bukan 0,5.
- `price_history.volume` dalam LEMBAR. 1 lot = 100 lembar.
- Semua tabel butuh login (role `authenticated`). Kunci publishable saja tidak cukup.
- IHSG (`^JKSE`) hanya ada di aplikasi, tidak masuk tabel `watchlist`.
- Jangan membaca kolom `ml_model.params` dan jangan memakai `select('*')` untuk ML.
- Teks antarmuka dan komentar penjelas dalam Bahasa Indonesia.
