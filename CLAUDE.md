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
- Fase 2 sisi aplikasi (cabang `fase2/app-broker-berita`, 22 Nov 2026): panel broker membaca `broker_capture_batch`/`broker_summary_row` (Asing = bacaan investor `foreign`), panel berita membaca `news_item`/`news_ticker`/`news_fetch_log`, `beritaDinyalakan = true`. Kontrak di `docs/kontrak-data.md` bagian 9. Belum: panel big player vs ritel (`broker_group`), pembacaan `broker_collect`, rentang 7D/1M/3M.
- Masih terbuka: RLS baca-saja (Q2) belum diterapkan (Ikhsan sudah menyetujui perubahannya; lihat izin Q2 di bawah); skema Q3 sampai Q9 menunggu thread ML; tabel tick IDX (Q11) dan split/dividen (Q12) belum diverifikasi; revisi Ikhsan Minggu 22 Nov 2026.

## Izin Supabase untuk Q2 (Ikhsan, 21 Nov 2026)
Pengecualian SEMPIT atas aturan b dan k, hanya untuk RLS baca-saja (Q2):
- Boleh lewat Supabase MCP: memeriksa kebijakan RLS yang ada (baca-saja) dan menerapkan migrasi yang membatasi role `authenticated` menjadi `select` saja, kecuali `watchlist` (insert dan nonaktifkan baris milik sendiri).
- Wajib: tampilkan SQL lengkap dan keadaan kebijakan sekarang ke Ikhsan SEBELUM menerapkan; terapkan hanya setelah Ikhsan membalas setuju untuk SQL itu; verifikasi sesudahnya dengan kueri baca-saja.
- Tetap dilarang: mengubah tabel, kolom, atau data; menyentuh `service_role` atau kunci; apa pun di luar RLS. Pekerjaan skema lain (Q3 sampai Q9) tetap lewat `docs/permintaan-skema.md` ke thread ML.
- Sebelum menerapkan, periksa dulu apakah pipeline ML memakai `service_role` (melewati RLS); bila ada yang tergantung pada role `authenticated` untuk menulis, berhenti dan laporkan.

## Hal yang sering terlewat
- `prob_up` bukan peluang naik. Itu peluang menyentuh batas atas lebih dulu. Bandingkan dengan `base_rate` (sekitar 0,27), bukan 0,5.
- `price_history.volume` dalam LEMBAR. 1 lot = 100 lembar.
- Semua tabel butuh login (role `authenticated`). Kunci publishable saja tidak cukup.
- IHSG (`^JKSE`) hanya ada di aplikasi, tidak masuk tabel `watchlist`.
- Jangan membaca kolom `ml_model.params` dan jangan memakai `select('*')` untuk ML.
- Teks antarmuka dan komentar penjelas dalam Bahasa Indonesia.
