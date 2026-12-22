# Analisa otomatis versi B (desktop): persiapan dan batasan logika

Dibuat 15 Des 2026 untuk Ikhsan. Dasar: rangkuman-analisa-desktop-versi-b-2026-12-15.md, hasil Uji 1-4b, artboard 3d, permintaan-skema-insert-swing-analisa-2026-12-15.md.
Label: PUTUSAN = sudah disetujui Ikhsan. USULAN = saran saya, belum diputuskan. PERLU DICEK = belum diverifikasi.

## A. Yang perlu disiapkan sebelum coding

1. **SQL insert `swing_analisa`** (PUTUSAN 15 Des 14.35 WIB, "setuju"). Diterapkan oleh CLI di repo zyStock-machine-learning di laptop, seperti migrasi swing sebelumnya, lalu diverifikasi dengan kueri baca-saja (`pg_policies`, `information_schema.column_privileges`). Tidak diterapkan dari thread ini.
2. **Teks pengecualian aturan b** (PUTUSAN 13.39 WIB) dimasukkan ke `CLAUDE.md` dan `docs/fase1/keputusan-implementasi.md` repo dashboard pada commit pertama fitur ini.
3. **Prompt sistem dan skema JSON** (`sistem_swing.txt`, `skema_swing.json` versi Uji 4b) dimasukkan sebagai asset app dan dikunci versinya. App menulis keduanya ke folder kerja sementara saat dijalankan, jadi tidak bergantung pada file di folder uji.
4. **Pengaturan path `claude.exe`**: dicari otomatis (`%USERPROFILE%\.local\bin\claude.exe`, lalu `where.exe claude`). Kalau tidak ketemu, keadaan "tidakada" dan path bisa diisi manual di pengaturan.
5. **Nama `rule_version`** `swing-claude-cli-v1` (PUTUSAN 15 Des 14.55 WIB). Nama ini sudah tertulis di SQL policy. Kalau namanya diganti, SQL juga harus diganti sebelum diterapkan.
6. **Batas harian** 5 analisa per hari WIB (PUTUSAN 15 Des 14.55 WIB).
7. **Ketentuan langganan untuk pemakaian otomatis** (PERLU DICEK, keputusan Ikhsan). Halaman bantuan Anthropic tidak membahas pemakaian otomatis.

## B. Batasan logika (penjaga), urut sesuai alur

### Sebelum memanggil Claude
- **G1 Data segar.** Tanggal acuan adalah bar terakhir `price_history` untuk saham itu, dan harus sama dengan tanggal bursa terakhir (pakai cek kesegaran yang sudah ada). Kalau basi, tolak dengan penyebab "basi". Akhir pekan dan hari libur tidak dihitung basi.
- **G2 Bar cukup.** Minimal 60 bar, karena MA50 butuh 50 bar. Kalau kurang, tolak. Jangan mengisi indikator dengan angka pengganti (aturan d).
- **G3 Sudah ada analisa B** (PUTUSAN 14.33 WIB). Kalau baris `(user, ticker, tanggal acuan, swing-claude-cli-v1)` sudah ada, tolak sebelum memanggil Claude dan tampilkan analisa yang sudah ada.
- **G4 Satu proses aktif untuk seluruh app** (PUTUSAN 15 Des 14.55 WIB, lebih ketat dari "satu per saham" di rangkuman). Alasannya, kuota langganan dipakai bersama dan laptop cuma satu. Tombol mati selama berjalan, dan klik ganda diabaikan lewat penguncian di ViewModel, bukan cuma di tombol.
- **G5 Batas harian.** Dihitung dari baris B dengan `created_at` pada hari ini **WIB** (Asia/Jakarta), bukan UTC. Analisa yang gagal tidak dihitung.
- **G6 Login.** Sesi Supabase harus valid. Token di-refresh sebelum mulai dan sekali lagi tepat sebelum insert.
- **G7 Tagihan API.** `ANTHROPIC_API_KEY` dibuang dari environment proses anak (`includeParentEnvironment: false` plus salinan env tanpa kunci itu). Kalau variabel itu ada di Windows, app menampilkan peringatan. Tujuannya supaya tidak pernah jalan lewat tagihan API.

### Saat Claude berjalan
- **G8 Flag wajib** (terbukti di Uji 4b): `-p --model sonnet --output-format json --json-schema <skema> --system-prompt-file <file> --tools "" --strict-mcp-config --disallowedTools "mcp__*" --no-session-persistence --permission-prompts none`. Tanpa `--strict-mcp-config` dan `--disallowedTools`, token naik dari ±10 ribu ke 220-310 ribu per saham. Jangan pakai `--bare`.
- **G9 Folder kerja khusus.** Proses dijalankan di folder kosong milik app (mis. `%LOCALAPPDATA%\zystock\analisa-b\`), bukan di folder repo. Dugaan (belum diuji): kalau dijalankan dari folder repo, `CLAUDE.md` atau `.mcp.json` di sana bisa ikut terbaca.
- **G10 Prompt lewat stdin** dengan `stdin.encoding = utf8`, karena panjang baris perintah Windows terbatas dan ada karakter "−".
- **G11 Batas waktu.** 3 menit (PUTUSAN 15 Des 14.55 WIB) (Uji 4/4b selesai dalam 18-25 detik; rangkuman masih menulis 6 menit). Kalau lewat, proses di-kill dan penyebabnya "waktu".
- **G12 Batal dan tutup app.** Tombol Batal dan penutupan app sama-sama membunuh proses anak. Hasil proses yang sudah dibatalkan tidak pernah disimpan, meskipun sempat keluar (cek token pembatalan sebelum insert).

### Setelah Claude selesai
- **G13 Baca hasil.** Wajib: kode keluar 0, `is_error` false, `structured_output` tidak null. Kalau `structured_output` null, ulang sekali saja (seperti di uji), lalu tandai gagal "periksa". Pesan batas kuota atau rate limit dipetakan ke penyebab "langganan", bukan galat umum.
- **G14 Validasi isi** (semua harus lolos, kalau tidak, gagal "periksa" dan tidak disimpan):
  - Semua level kelipatan tick IDX sesuai harganya masing-masing (tabel tick Q11 belum diverifikasi resmi).
  - `sl < zona_bawah <= zona_atas < tp1 < tp2`, semuanya > 0.
  - `keyakinan` bilangan bulat 1-5. `arah`, `bias`, dan `sumber` sesuai CHECK di database.
  - `argumen` berisi 2-5 butir, teksnya tidak kosong, dan minimal satu bersumber `teknikal`.
  - `level_batal` null, atau > 0, sesuai tick, dan <= `zona_bawah` (PUTUSAN 16 Des 2026; semula `<`, diubah karena 3 dari 6 hasil uji memakai nilai yang sama dengan dasar zona).
  - `bias = naik` hanya kalau `arah = naik` (aturan format swing_analisa).
  - USULAN: `arah` dicek ulang dengan aturan MA20 yang dihitung app (naik/turun/sideways). Kalau tidak cocok, tolak.
  - USULAN: zona entry berada dalam ±15% dari harga tutup acuan, untuk menangkap angka yang tidak masuk akal.
- **G15 Insert.**
  - `tanggal` diisi **tanggal bar acuan data, bukan tanggal hari ini**. Ini sumber bug paling mungkin, karena analisa yang dijalankan malam hari atau di akhir pekan memakai data hari bursa sebelumnya.
  - `user_id`, `id`, dan `created_at` tidak dikirim (diisi default). `hasil` tidak dikirim.
  - `rule_version` diambil dari konstanta di satu tempat.
  - `menggantikan_id` diisi id analisa terakhir milik sendiri untuk saham itu, dari versi apa pun, atau null.
  - Galat 23505 (unique) diartikan "sudah ada" seperti G3, bukan galat umum. Galat 42501 (RLS) diartikan "kebijakan belum terpasang".
- **G16 Satu sumber kebenaran.** Setelah insert, daftar analisa dibaca ulang dari Supabase. Jangan menampilkan objek lokal yang mungkin berbeda dari isi database.

### Lain-lain
- **G17 Log lokal.** Stdout mentah dan argumen (tanpa token sesi) disimpan ke file log per jalan untuk debugging. Hapus otomatis setelah 30 hari (USULAN).
- **G18 Hasil tidak deterministik.** Menjalankan ulang dengan data yang sama memberi angka yang sedikit berbeda (Uji 4 vs 4b). Tidak ada jalan ulang otomatis.
- **G19 Pemantauan status.** Baris B dievaluasi cron `swing_status` pukul 21.30 WIB seperti baris lain. PERLU DICEK: fungsi `evaluasi_swing_status` sudah menangani `menggantikan_id` (baris lama berhenti dipantau) atau belum. DICEK 16 Des 2026 (baca-saja): BELUM. Fungsi mengevaluasi semua baris `swing-claude%`, jadi baris yang sudah digantikan tetap dipantau. Mengubahnya butuh SQL baru dan persetujuan.

## C. Tes yang disarankan
- Unit test validator memakai 9 JSON hasil uji (harus lolos), ditambah kasus rusak: tick salah, urutan terbalik, keyakinan 0, argumen tanpa teknikal, level_batal di atas zona.
- Unit test penentuan tanggal acuan: Jumat malam, Sabtu, Senin pagi sebelum data masuk, hari libur.
- Tes proses dengan `claude` palsu (skrip): sukses, keluar ≠ 0, JSON rusak, `structured_output` null dua kali, menggantung sampai batas waktu, dan pembatalan di tengah jalan.
- Tes insert: 23505 dan 42501 dipetakan ke pesan yang benar.
- Satu uji nyata di laptop: satu saham dari awal sampai baris muncul di tab Analisa.
