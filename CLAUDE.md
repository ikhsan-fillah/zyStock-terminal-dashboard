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

**d. Data kosong.** Ditulis "-" (bukan 0, bukan angka pengisi). Angka 0 sungguhan tetap "0". Hari tanpa berita kosong, bukan 0.

**e. Satu enum status.** `segar`, `sebagian`, `basi`, `kosong`, `dimatikan`. Panel baru wajib punya tampilan untuk tiap status.

**f. Warna bukan satu-satunya penanda.** Naik/turun selalu pakai ▲ ▼ dan tanda +/−. Status pakai tag teks.

**g. Format angka Indonesia.** Titik untuk ribuan, koma untuk desimal, minus sebenarnya "−" (U+2212). Harga saham mengikuti tick IDX.

**h. Scrollbar.** Disembunyikan di semua halaman, area tetap bisa digulir.

**i. Jangan mengarang nama tabel atau kolom.** Rujukan hanya `docs/kontrak-data.md` dan Lampiran B di `docs/fase1/prompt-fase1-build.md`. Kalau tidak ada di sana: tandai PERLU DICEK, berhenti, dan tanyakan.

**j. Dokumen vs kenyataan.** Kalau dokumen berbeda dari kenyataan (nama kolom, perilaku paket, versi), berhenti dan laporkan. Jangan menebak.

**k. Skema database.** Perubahan skema tidak dikerjakan di repo ini. Tulis kebutuhannya ke `docs/permintaan-skema.md` untuk dibawa ke thread ML.

**l. Akhir tiap tahap.** `flutter analyze` bersih, `flutter test` hijau, commit kecil berpesan "pNN: ringkasan". Tidak ada push kecuali diminta (P16 membuka PR draft).

**m. PUTUSAN vs USULAN.** USULAN yang belum disetujui Ikhsan jangan dianggap final. Kalau dipakai di kode, tulis catatan "USULAN" di komentar.

## Hal yang sering terlewat
- `prob_up` bukan peluang naik. Itu peluang menyentuh batas atas lebih dulu. Bandingkan dengan `base_rate` (sekitar 0,27), bukan 0,5.
- `price_history.volume` dalam LEMBAR. 1 lot = 100 lembar.
- Semua tabel butuh login (role `authenticated`). Kunci publishable saja tidak cukup.
- IHSG (`^JKSE`) hanya ada di aplikasi, tidak masuk tabel `watchlist`.
- Jangan membaca kolom `ml_model.params` dan jangan memakai `select('*')` untuk ML.
- Teks antarmuka dan komentar penjelas dalam Bahasa Indonesia.
