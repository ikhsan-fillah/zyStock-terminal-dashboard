# zyStock — keputusan implementasi (dari thread desain, 18 Nov 2026)

Dokumen ini untuk thread pengembangan. Acuan visual: kanvas desain https://claude.ai/artifact/5eusEmVVVYphToKiGd5cvg (5 artboard; semua angka di sana DATA CONTOH).

Label tiap butir:
- **[PUTUSAN]** Ikhsan sudah memutuskan (kata-katanya di thread).
- **[USULAN]** rekomendasi Claude; belum disetujui, jangan dianggap final sebelum Ikhsan bilang OK.
- **[TERBUKA]** belum diputuskan.

## 1. Platform dan alur data
- **[PUTUSAN]** Flutter desktop, Windows dulu. macOS nanti lewat GitHub Actions (tidak ada Mac).
- **[PUTUSAN]** ML dan pengambilan data berjalan di server (Supabase Edge Function + cron). Aplikasi hanya membaca tabel keluarannya; kontrak data ditulis terpisah di thread ML.
- **[PUTUSAN]** Harga dari Yahoo, data akhir hari. Saham yang boleh dibuka detailnya dan dianalisa swing: semua yang sudah punya data harga Yahoo di zyStock; selain itu ditolak dengan pesan "KODE belum ada datanya di zyStock (harus ada dari Yahoo)".
- **[PUTUSAN, OK Ikhsan 18 Nov 2026]** Aplikasi tidak memanggil Yahoo, Google News, atau API AI secara langsung. Semua lewat Supabase, supaya satu pintu dan tidak ada kunci di aplikasi.

## 2. Kunci API dan rahasia
- **[PUTUSAN, OK Ikhsan 18 Nov 2026]** Aplikasi Windows hanya memegang publishable/anon key Supabase, dan tabel yang dibaca dibatasi RLS baca-saja. Alasan: file aplikasi desktop bisa dibongkar, jadi apa pun yang ada di dalamnya dianggap bocor.
- **[PUTUSAN, OK Ikhsan 18 Nov 2026]** `service_role`, kunci Gemini, dan kunci Claude/Haiku hanya sebagai secret Edge Function. Tidak ada kunci di repo, di aplikasi, atau di dokumen; `.env` masuk `.gitignore`.
- **[PUTUSAN]** Ikhsan tidak punya API key Claude. Analisa swing tetap dijalankan manual (lihat bagian 6).

## 3. Aturan tampilan data kosong dan kesegaran
- **[PUTUSAN, direvisi Ikhsan 21 Nov 2026]** Nilai yang ADA dan nol ditulis **"0"**; data yang TIDAK ADA ditulis **"-"** (contoh: Ringkasan teknikal untuk IHSG kalau data belum ada). Tidak ada angka pengisi dan tidak pernah ditulis 0 untuk "tidak ada data". Teks atau kalimat kosong ditulis "-". Menggantikan aturan lama "tidak pernah 0".
- **[PUTUSAN, direvisi 21 Nov 2026]** Hari tanpa berita: "0" bila pengambilan berjalan hari itu dan tidak ada berita; "-" bila datanya tidak ada. Karena tabel berita belum punya penanda pengambilan (Q8), aplikasi belum bisa membedakan keduanya dan menulis "-".
- **[PUTUSAN, 21 Nov 2026]** IHSG bukan saham: tidak ada di halaman Detail (tab cepat, "Cari kode", perintah `DETAIL IHSG`). IHSG hanya dilihat di Utama.
- **[USULAN]** Satu fungsi bersama untuk format tampilan: nilai null/NaN/belum dihitung menjadi "-"; angka 0 sungguhan tetap "0". Ada uji unit untuk pembedaan ini.
- **[USULAN]** Satu enum status yang dipakai semua panel: `segar`, `sebagian`, `basi`, `kosong`, `dimatikan`. Panel baru tidak boleh dibuat tanpa status kosong, sebagian, dan basi.
- **[PUTUSAN]** Warna bukan satu-satunya penanda: naik/turun selalu disertai ▲▼ dan kata; status dengan tag teks.
- **[PUTUSAN]** Format angka Indonesia: titik untuk ribuan, koma untuk desimal, minus sebenarnya "−". Satuan harga mengikuti tick size IDX (ada fungsi pembulatan).
- **[PUTUSAN]** (diubah Ikhsan 24 Des 2026) App desktop: area gulir tegak menampilkan bilah gulir hanya bila isinya melebihi tinggi, dengan ruang tersendiri di kanan; gulir mendatar dan app HP tanpa bilah. Sebelumnya: disembunyikan di semua halaman.

## 4. Layar utama dan watchlist
- **[PUTUSAN]** Aplikasi dibuka di **IHSG**. IHSG disematkan paling atas watchlist, **hanya di aplikasi**; tidak masuk tabel watchlist Supabase.
- **[PUTUSAN]** Chart, Ringkasan teknikal, ML, panel analisa swing, dan Berita semua mengikuti saham yang diklik.
- **[PUTUSAN]** Tata letak Utama: baris 1 = watchlist (setinggi chart dan panel analisa Claude), chart, panel analisa swing. Baris 2 (tinggi sama) = Ringkasan teknikal (kiri), ML (kanan, lebih sempit), Berita (lebar). Baris 3 = tabel Pemindai watchlist (dipertahankan).
- **[PUTUSAN]** Utama memakai MACD, bukan Bollinger (Detail masih punya tombol Bollinger).
- **[PUTUSAN]** Watchlist broker maksimal 10 saham (dinaikkan dari 7 oleh Ikhsan 22 Des 2026). Saham baru butuh backfill riwayat 5 tahun sebelum chart dan ML jalan. Watchlist saat ini: BBCA, CUAN, DOOH, MMIX.
- **[USULAN]** Indikator ditulis sebagai fungsi murni dengan uji unit terhadap nilai yang diketahui: SMA, EMA, RSI Wilder 14, MACD 12/26/9, ATR 14. Dan generator data contoh deterministik per kode untuk mode pengembangan tanpa Supabase.

## 5. Detail saham dan broker summary
- **[PUTUSAN]** Broker summary lengkap dua sisi (beli dan jual), tombol Semua / Asing, tabel bisa digulir, ada baris "Net semua (beli − jual)" dan "Net asing".
- **[PUTUSAN]** Panel "Broker · net 10 hari": dua grafik bertumpuk tanpa tombol. Atas = net semua broker, bawah = net broker asing.
- **[PUTUSAN]** Rumus **net semua** dihitung oleh fungsi Python yang akan ditambahkan Ikhsan dari broker summary. Aplikasi hanya menampilkan hasilnya.
- **[PUTUSAN]** Saham di luar watchlist broker tetap bisa dibuka; panel broker diberi keterangan saja, tampilannya tidak diubah (kolom diisi "-").
- **[PUTUSAN]** Data Stockbit untuk riset pribadi non-komersial, tidak dipublikasikan. Kalau aplikasi nanti dibagikan ke orang lain, soal izin data Yahoo dan Stockbit harus dicek ulang.
- **[USULAN, belum diputuskan]** Tiga cek kualitas data broker: tanggal terbaru, kelengkapan baris, total beli = total jual.

## 6. Analisa swing
- **[PUTUSAN]** Tombol "Minta analisa" **menyalin kalimat permintaan ke clipboard**. Tidak memanggil Claude. Ikhsan menjalankannya manual di terminal.
- **[PUTUSAN]** Hasil analisa memuat field Keyakinan Claude (5 tingkat), dan zona entry, SL, TP1, TP2 bisa diubah dengan R:R yang ikut berubah serta penanda "DISESUAIKAN".
- **[PUTUSAN]** Ringkasan hasil selesai: donat TP1 / TP2 / Sideways / Cut loss, ditambah riwayat yang bisa digulir. Analisa yang belum selesai tidak dihitung di donat.
- **[PUTUSAN]** Jangan hapus data analisa swing, ML, dan broker_group di Supabase.
- **[TERBUKA]** Menjalankan Claude Code dari tombol (OAuth) belum diputuskan; ditunda ke fase lanjut. Ketentuan layanannya belum diperiksa.

### Analisa swing otomatis versi B (desktop, 15 Des 2026)
Rancangan dan penjaga: `docs/2026-12-15/analisa-b/` (rangkuman, `batasan-logika-analisa-b-2026-12-15.md` G1-G19, `laporan-b0.md`). Versi B khusus desktop; versi A (Edge Function) untuk HP.
- **[PUTUSAN 15 Des 2026 09.08 WIB]** Pembagian implementasi: versi A (Supabase Edge Function + API key) untuk app HP, versi B (Claude Code di laptop) untuk app desktop.
- **[PUTUSAN 15 Des 2026 09.36 WIB]** Jalur tulis hasil: app memvalidasi hasil lalu menyimpannya lewat sesi login (bukan `service_role`).
- **[PUTUSAN 15 Des 2026 13.39 WIB]** Teks pengecualian aturan b ("setuju"), sudah masuk `CLAUDE.md` aturan b.
- **[PUTUSAN 15 Des 2026 14.33 WIB]** Tolak analisa ulang untuk saham dan tanggal acuan yang sama (G3).
- **[PUTUSAN 15 Des 2026 14.35 WIB]** SQL insert `swing_analisa` disetujui ("setuju"); diterapkan lewat repo `zyStock-machine-learning` (ML-B1), bukan dari kode app.
- **[PUTUSAN 15 Des 2026 14.55 WIB]** `rule_version = swing-claude-cli-v1`; batas 5 analisa per hari WIB; batas waktu 3 menit; satu analisa berjalan untuk seluruh app (G4). Model: Sonnet.
- **[PUTUSAN 16 Des 2026]** G14: `level_batal` boleh sama dengan `zona_bawah` (`level_batal <= zona_bawah`). Prompt sistem v1 tidak diubah.
- **[PUTUSAN 16 Des 2026]** AB1: cek arah MA20 di validator analisa B diaktifkan. Ambang 0 dan pembulatan MA20 2 desimal masih USULAN.
- **[PUTUSAN 16 Des 2026]** AB2 dan AB2b: data Teknikal saham (S/R, Fibonacci, pola) dan berita masuk prompt analisa B; fundamental tidak. Keduanya di belakang saklar yang mati sampai AB4. Isi berita: jumlah positif/netral/negatif saham dan IHSG, paling banyak 5 judul saham, hanya konteks. USULAN: jendela 7 hari kalender sampai 23.59 WIB tanggal acuan, panjang judul 160, dan aturan status berita.
- **[AB4, 16 Des 2026]** `rule_version = swing-claude-cli-v2` dan prompt sistem v2 (`sistem_swing.v2.txt`); kedua saklar (Teknikal saham, berita) menyala. Ini menggantikan nilai v1 pada entri 14.55 WIB dan keadaan "saklar mati" pada entri di atas. SQL 018 (menerima v1 dan v2) sudah diterapkan dan diverifikasi. Belum diputuskan: butir pembulatan tick di prompt v2 (tambahan di luar dua butir pada prompt AB4) dan tiga teks antarmuka baru (USULAN).
- **[PUTUSAN 16 Des 2026]** Sesudah AB4, sebelum ada analisa v2 tersimpan: (1) prompt v2 menyebut batas zona ±15% harga tutup (angka batasnya, G14, tetap USULAN); (2) pola tidak menentukan arah; (3) butir pembulatan tick dipertahankan; (4) G3 dan G5 menghitung analisa B v1 dan v2; (5) tiga teks antarmuka baru disetujui. Baris "Berita: dimatikan" di HP dibereskan bersama rilis HP berikutnya.
- **[PUTUSAN 17 Des 2026]** Prompt v2 juga menyebut bahwa level_batal tidak boleh di atas zona_bawah (boleh sama) dan mengikuti tick, sesuai pemeriksaan validator. Ditambahkan sebelum ada analisa v2 tersimpan.
- **[PUTUSAN 17 Des 2026]** Gap harga (v3): app menghitung daftar gap yang BELUM tertutup (gap yang sudah tertutup penuh hilang dari daftar; yang tersentuh sebagian tampil dengan sisa zonanya). Ukuran minimal 3%; kelas kecil 3 sampai 5%, sedang 5 sampai 10%, besar 10% ke atas. Dasarnya pengukuran baca-saja `docs/2026-12-16/ukur-gap-5-tahun.md` (gap hanya petunjuk, bukan kepastian). Gap dipakai di chart Detail (tombol Gap, v3c) dan di prompt v3 (v3d).
- **[PUTUSAN 17 Des 2026]** Gap v3 (Ikhsan setuju memakai angka ini): dicari dari 500 bar terakhir (data lama belum terverifikasi split dan bonus, Q12); gerakan buka atau tutup lebih dari 35% sehari dan jeda lebih dari 6 hari kalender dilewati; prompt memuat 3 gap di bawah dan 2 di atas tutup, chart 5 dan 3.
- **[PUTUSAN 17 Des 2026]** Label Fundamental di pemeriksaan data menjadi "tidak dipakai" (bukan "ditunda"); baris Berita di HP memakai data nyata seperti desktop (pemeriksaan HP memakai `pemeriksaanAnalisaBProvider`). Catatan: analisa HP diproses server, jadi baris itu menunjukkan keadaan data, bukan bukti bahwa server memakainya.
- **[PUTUSAN 17 Des 2026]** Prompt sistem v3 (`sistem_swing.v3.txt`) = v2 + tiga butir: "-" berarti tidak diketahui (bukan "tidak ada"); persen jarak dari tutup acuan kecuali titik acuan lain disebut; aturan memakai gap. SQL 019 (`docs/permintaan-skema.md` bagian O) disetujui Ikhsan dan diterapkan 17 Des 2026, jadi `rule_version = swing-claude-cli-v3`, prompt sistem v3, dan saklar `sertakanGapAnalisaB` menyala (v3e). v1 dan v2 tidak diubah; G3 dan G5 menghitung v1, v2, dan v3. Belum diuji nyata: uji ulang MMIX, DOOH, PACK menunggu Ikhsan menjalankan app.
- **[TERBUKA]** Ketentuan langganan untuk pemakaian otomatis `claude -p` belum diperiksa (Batasan A.7).
- **[USULAN, belum disetujui]** Satu kalimat penjelas bahwa app menjalankan `claude.exe` lokal milik pengguna dan tidak memanggil API Anthropic, supaya tidak bertentangan dengan aturan c. Belum dimasukkan ke `CLAUDE.md`.
- **[USULAN, belum disetujui]** Jawaban bawaan atas 14 pertanyaan di `laporan-b0.md` bagian 5 dipakai sampai Ikhsan memutuskan lain; tiap pemakaiannya diberi komentar USULAN di kode.
- **[TERBUKA]** Definisi hasil analisa (kena TP, kena SL, kedaluwarsa 10 hari) dan apakah tombol cukup mencatat permintaan lalu menampilkan perintah terminal.
- **[USULAN, dikerjakan di P12, belum disetujui]** Aturan penilaian hasil (`evaluasiHasil`: SL menang bila satu bar menyentuh SL dan TP1; setelah TP1 tersentuh SL tidak dihitung; zona entry tidak diperiksa), ambang "n kecil" donat di bawah 30 analisa selesai, peringatan umur analisa mulai 1 hari bursa, arti `1.500` yang diketik di kolom level (1500, bukan 1,5; format Indonesia), dan rute `/swing` memakai saham terpilih global (bukan `/swing/:kode`). Rincian dan kebutuhan skema: permintaan-skema B1, B2, B6, B7, B8.
- **[PUTUSAN 17 Des 2026]** Analisa saham naik tinggi: app menyaring 5 saham (Big akum. ATAU sinyal Orbit NAIK, revisi Ikhsan 17 Des 2026 karena Big akum. hanya terisi untuk saham yang brokernya di-collect) dan menampilkannya dulu; pengguna memilih mana yang dianalisa Claude (revisi Ikhsan 18 Des 2026: tidak semua langsung dianalisa; disetujui Ikhsan 18 Des 2026: bawaan tidak ada yang tercentang dan jumlah centang dibatasi sisa kuota simpan hari itu); yang dipilih dianalisa tanpa menyimpan, lalu pengguna memilih 0 sampai 5 untuk disimpan (0 = buang semua). Batas analisa B tersimpan per hari WIB naik dari 5 menjadi 10. Tombol "Salin permintaan" di header panel Analisa diganti tombol "Analisa naik tinggi" (salin permintaan tetap ada sebagai "cara lama" di dialog Analisa dengan Claude). Izin tulis termasuk pengecualian analisa otomatis versi B (CLAUDE.md aturan b), tanpa SQL baru. Urutan peringkat kandidat adalah USULAN (keduanya dulu, lalu NAIK saja, lalu Big akum. saja; tiap tingkat menurut rasio skor/maks, skor, rasio volume, kode; Big akum. saja tidak menyaring sinyal netral atau turun). Rincian: `docs/2026-12-17/analisa-naik-tinggi.md`.
- **[PUTUSAN 18 Des 2026]** Antrean ke laptop: HP (analisa versi B satu saham dan analisa saham naik tinggi) hanya mengantrekan dan membatalkan permintaan di tabel baru `permintaan_laptop`; app desktop yang terbuka mengerjakannya dengan `claude.exe`. Rancangan `zyStock-machine-learning/sql/020_permintaan_laptop.sql` disetujui apa adanya (20 permintaan per hari WIB, antre kedaluwarsa 12 jam); BELUM DITERAPKAN, Ikhsan yang menjalankannya. Pengecualian aturan b dicatat di CLAUDE.md. Pilihan saham yang dianalisa dan hasil yang disimpan dilakukan di laptop, bukan di HP. Putusan Ikhsan 18 Des 2026 (setuju atas usulan): analisa versi B dari HP berjalan di laptop tanpa dialog konfirmasi, dengan pengaman: saklar "Terima permintaan analisa dari HP" di dialog Claude Code (bar status), mati bawaannya dan disimpan per komputer; penanda "HP AKTIF" (saklar menyala) dan "DARI HP" (Claude sedang berjalan atas permintaan HP) di bar status. Selang periksa desktop 10 detik, selang pantau HP 3 detik, jangkauan daftar 2 hari, dan hasil akhir tampil 1 hari di kartu HP ikut disetujui. Rincian: `docs/permintaan-skema.md` bagian P.

## 7. Berita dan AI
- **[PUTUSAN]** Sumber: Google News RSS dan CNBC RSS. Panel Berita di Utama dan Detail menampilkan 5 berita terbaru untuk saham terpilih dan tautan "Lihat semua" ke halaman Berita. Berita pasar umum diberi kode IHSG (filter IHSG ada). Tidak ada tab "tanpa kode saham".
- **[USULAN]** Yang disimpan hanya judul, cuplikan RSS, waktu, sumber, tautan. Isi artikel tidak disalin (hak cipta penerbit; ini penilaian, bukan hasil cek ketentuan tiap sumber). Kode saham dicocokkan dari judul dan bisa meleset; duplikat dibuang.
- **[PUTUSAN]** AI untuk ringkasan dan sentimen: **mulai dengan Gemini API tier gratis** (rekomendasi Claude, disetujui Ikhsan dengan "okey mantap"). Haiku dari kredit platform ketiga menjadi cadangan. Pindah ke Haiku bila kuota gratis sering habis atau label meleset.
- **[USULAN]** Pemanggilan AI dari Edge Function berita (cron 20:00), bukan dari aplikasi. Hasil disimpan bersama nama model, versi prompt, dan waktu. Hanya judul dan cuplikan berita publik yang dikirim; jangan kirim data broker atau catatan analisa.
- **[PUTUSAN, OK Ikhsan 18 Nov 2026]** Kalau pemanggilan gagal atau kena batas laju, berita tetap muncul dengan tag "? belum dinilai" (garis putus-putus), bukan netral dan bukan angka pengisi. Berita selalu bisa dibuka lewat tautan sumber.
- **[USULAN]** Sebelum label AI dipercaya: ambil 50 sampai 100 judul, beri label manual, bandingkan. Akurasinya belum diketahui.
- **[TERBUKA]** Apakah API key Gemini bisa dibuat di Google AI Studio dengan akun Ikhsan (belum dicek), dan angka batas laju tier gratis. Syarat data kredit platform ketiga belum diketahui.
- **Fakta bersumber** ([terms](https://ai.google.dev/terms), [billing](https://ai.google.dev/gemini-api/docs/billing), dibaca 18 Nov 2026; bagian billing sebagian dari ringkasan halaman): API untuk pengembang dan ditagih terpisah dari langganan konsumen; tidak ditemukan tulisan bahwa langganan konsumen memberi kuota API. Di tier gratis, konten yang dikirim boleh dipakai Google untuk memperbaiki produk dan bisa dibaca peninjau manusia; di tier berbayar tidak. Pindah ke berbayar: tautkan billing dan prepay minimal 5 dolar AS.

## 8. ML
- **[PUTUSAN]** Model produksi `ml-logit-ta-tb10`. Rekam jejak langsung 8 dari 15 selesai; tampil dengan peringatan bahwa jumlahnya terlalu kecil untuk menilai model. Kandidat (`-cand`) tidak aktif; aktivasi manual lewat sql/002_aktifkan_kandidat.sql di repo ML. Detail: lihat catatan Fase 0 di repo `zystock-machine-learning` (docs/fase0-temuan.md).
- **[PUTUSAN]** Pengujian ML dilakukan di thread ML terpisah; aplikasi hanya membaca keluarannya.

## 9. Daftar fungsi bersama yang disarankan
Semuanya **[USULAN]**: pemformat angka/tanggal Indonesia, pembulatan tick size IDX, validasi kode 4 huruf, pemformat "-", enum status kesegaran, fungsi indikator murni, perhitungan R:R, pembuat kalimat permintaan swing, generator data contoh deterministik, enum sentimen dengan nilai `belumDinilai`.
