# zyStock Fase 1: prompt bertahap untuk membangun aplikasi di Claude Code CLI

Disusun 19 Nov 2026. Untuk Ikhsan. Aplikasi: terminal dashboard saham IDX, Flutter desktop, Windows dulu.
Repo aplikasi: https://github.com/ikhsan-fillah/zyStock-terminal-dashboard
Repo ML dan kontrak data: https://github.com/ikhsan-fillah/zyStock-machine-learning
Rencana: https://claude.ai/artifact/JhGjUmzsjA1F4viewh7bLV · Kanvas desain: https://claude.ai/artifact/5eusEmVVVYphToKiGd5cvg
(Keduanya privat. Claude Code di komputermu tidak bisa membukanya, jadi isi pentingnya sudah dirangkum di Lampiran C file ini.)

---

## 0. Baca dulu: lima hal yang saya temukan saat menyusun file ini

Ini hasil pengecekan langsung ke Supabase dan repo ML pada 19 Nov 2026. Beberapa di antaranya bertentangan dengan asumsi di rencana atau desain, jadi saya tulis di depan.

1. **Aplikasi tidak bisa membaca apa pun tanpa login.** Semua tabel yang dibutuhkan hanya punya kebijakan RLS untuk role `authenticated`, tidak ada untuk `anon`. Kunci publishable saja tidak cukup. Aplikasi harus punya layar login email dan password (Supabase Auth). Saat ini ada 1 pengguna terdaftar dengan penyedia login `email` dan kata sandi terpasang; saya tidak mencantumkan emailnya di sini.
2. **RLS saat ini bukan "baca-saja".** PUTUSAN 18 Nov bilang tabel yang dibaca aplikasi dibatasi RLS baca-saja. Kenyataannya tabel milik pengguna (`ml_prediction`, `ml_cycle`, `analysis_result`, `watchlist`, tabel broker, dst.) memakai kebijakan `ALL` untuk `authenticated`. Aplikasi yang login bisa menulis dan menghapus datamu. Yang aman: aplikasi disiplin hanya `select` (diuji), dan kamu menimbang Lampiran D (usulan 003) yang mengubah kebijakan menjadi `SELECT` saja. Itu keputusanmu; saya tidak menjalankan apa pun.
3. **Beberapa panel belum punya tabel yang cocok.** Hasil analisa swing (zona entry, SL, TP1, TP2, keyakinan, hasil), kode saham dan label sentimen pada berita, serta angka "net semua" broker tidak ada di skema sekarang. Tahapnya tetap dibangun, tetapi di atas antarmuka repositori dengan data contoh untuk pengembangan, dan di mode live menampilkan "-" atau status kosong. Rinciannya di bagian 3.
4. **Desain dan kontrak data berselisih soal skor ML.** Kanvas menulis "skala 0–1 · 0,50 = netral". Kontrak data (`docs/kontrak-data.md`) menulis bahwa `prob_up` adalah peluang menyentuh batas atas lebih dulu, bukan peluang naik, dan pembandingnya `base_rate` (sekitar 0,27), bukan 0,5. Prompt di file ini mengikuti kontrak.
5. **Angka "8 dari 15 benar" adalah potret lama.** Per 19 Nov, untuk model `ml-logit-ta-tb10-2026-11-01` ada 19 prediksi yang sudah selesai dengan 10 menang (hitung saya dari `ml_prediction`, termasuk 3 baris CBRE yang sudah keluar dari watchlist). Aplikasi harus menghitung angka ini langsung dari data, bukan menuliskannya.

Satu kehati-hatian soal versi: halaman setup Flutter yang saya baca (diperbarui 10 Sep 2026) menyebut dokumentasinya merujuk Flutter 3.50. Saya tidak memverifikasi bahwa itu rilis stable terbaru hari ini. Pasang stable terbaru, catat hasil `flutter --version`, dan pakai itu. Untuk `supabase_flutter`: changelog Supabase (6 Nov 2026) menyebut v3 direncanakan stable 11 Nov 2026, sedangkan halaman pub.dev yang terbaca masih menampilkan 2.18.3 sebagai terbaru dan 3.0.0-dev sebagai prarilis. Saya tidak bisa memastikan v3 sudah rilis. Prompt 4 menyuruh Claude Code memeriksa sendiri.

---

## 1. Cara memakai file ini

1. Kerjakan tahap berurutan, P0 sampai P16. Satu tahap = satu prompt = satu sesi `claude`. Mulai sesi baru (`/clear` atau tutup lalu buka lagi) di antara tahap supaya konteks tidak membengkak; `CLAUDE.md` yang dibuat di P0 mengingatkan aturan penting di tiap sesi.
2. Tiap prompt ada dalam kotak kode. Tempel isi kotaknya saja.
3. Di akhir tiap tahap ada **TITIK BERHENTI**: daftar yang kamu cek sendiri sebelum lanjut. Jangan lanjut kalau ada yang gagal; tempel pesan galatnya ke Claude Code di sesi yang sama.
4. Label yang dipakai (sama dengan `keputusan-implementasi.md`):
   - **PUTUSAN**: sudah kamu putuskan. Wajib dipatuhi.
   - **USULAN**: rekomendasi, belum kamu setujui. Prompt menyebutnya sebagai usulan; kamu boleh menolaknya.
   - **TERBUKA / PERLU DICEK**: belum diputuskan atau belum diverifikasi. Jawab dulu sebelum tahap yang disebut.
5. Bila Claude Code menemukan bahwa dokumen berbeda dari kenyataan (nama kolom, perilaku paket), ia diminta berhenti dan melapor, bukan menebak. Kalau kamu melihatnya mengarang nama tabel atau kolom, hentikan dan minta ia merujuk ke Lampiran B.

### Peta tahap

| Tahap | Isi | Hasil yang bisa kamu lihat |
|---|---|---|
| P0 | Siapkan repo, dokumen, `CLAUDE.md`, cek lingkungan | `flutter doctor` bersih, aturan tertulis |
| P1 | Scaffold dan arsitektur | Jendela kosong Windows terbuka |
| P2 | Design system dan token | Galeri komponen sesuai kanvas |
| P3 | Fungsi inti murni dan uji (format, "-", tick size, indikator, R:R) | `flutter test` hijau |
| P4 | Klien Supabase, login, mode contoh | Login berhasil, hitung bar IHSG |
| P5 | Model data dan kontrak | Uji parsing hijau |
| P6 | Shell dan layar Utama (IHSG pertama) | Utama terbuka di IHSG |
| P7 | Watchlist input manual | Tambah dan hapus saham |
| P8 | Chart candlestick dengan indikator | Chart 5 tahun lancar |
| P9 | Ringkasan teknikal, aturan "-", pemindai watchlist | Panel teknikal dan tabel pemindai |
| P10 | Panel ML | Skor selalu bersama base rate dan rekam jejak |
| P11 | Detail saham dan broker summary | Halaman Detail lengkap |
| P12 | Analisa swing dan tombol salin | Kalimat tersalin ke clipboard |
| P13 | Halaman Berita | Status dimatikan dan "belum dinilai" |
| P14 | Indikator kesegaran data | Bar status akurat |
| P15 | Tes menyeluruh dan uji kebocoran kunci | Semua tes hijau |
| P16 | Build Windows dan checklist akhir | `.exe` jalan, satu perintah build |

---

## 2. Prasyarat dan environment (dikerjakan sekali, di komputer Windows-mu)

### 2.1 Perangkat

| Kebutuhan | Keterangan | Cara cek |
|---|---|---|
| Windows | Claude Code mensyaratkan Windows 10 versi 1809 atau lebih baru (halaman setup Claude Code). Untuk Flutter, ikuti halaman setup Windows di bawah. | `winver` |
| Git for Windows | Untuk clone dan commit. Bagi Claude Code sendiri Git bersifat opsional, tetapi dengan Git Bash ia punya alat Bash. | `git --version` |
| Flutter SDK (stable) | Pasang dari https://docs.flutter.dev/get-started/install/windows/desktop . Catat versi. Dart ikut terpasang. | `flutter --version` |
| Visual Studio (bukan VS Code) | Beban kerja **Desktop development with C++** (ID `Microsoft.VisualStudio.Workload.NativeDesktop`). Halaman setup Flutter tidak menyebut versi atau edisi tertentu; pakai versi terbaru. | `flutter doctor -v` bagian "Visual Studio - develop Windows apps" |
| Mode Developer Windows | Tidak tertulis di halaman setup yang saya baca; ini dari pengalaman umum. Kalau `flutter pub get` mengeluh soal symlink, aktifkan Settings → For developers → Developer Mode. | Galat symlink hilang |
| Claude Code CLI | Instal sesuai halaman https://code.claude.com/docs/en/setup (perintah instalasi ada di halaman itu; saya tidak berhasil mengutipnya persis, jadi salin dari sana). Login lewat `claude` dan ikuti prompt browser. Perlu akun Pro, Max, Team, Enterprise, atau Console; paket gratis claude.ai tidak termasuk. | `claude --version`, `claude doctor` |
| Editor | Opsional (VS Code dengan ekstensi Flutter dan Dart). Tidak wajib untuk prompt di bawah. | |

Urutan: Visual Studio dulu, lalu Flutter, lalu `flutter doctor -v` sampai bagian Windows tanpa tanda silang. Fonts dan paket diambil lewat internet, jadi jaringan harus terbuka ke pub.dev dan GitHub.

Catatan: kamu tidak butuh API key Claude untuk membangun aplikasi ini. Claude Code memakai loginmu sendiri. Aplikasi yang dibangun juga tidak memegang kunci AI apa pun.

### 2.2 Koneksi Supabase

| Variabel | Nilai | Catatan |
|---|---|---|
| `SUPABASE_URL` | `https://kktdetgwahzpjwjzbeek.supabase.co` | Project `kktdetgwahzpjwjzbeek`, region eu-west-1 |
| `SUPABASE_PUBLISHABLE_KEY` | `sb_publishable_SfpgTLlLb4Ogxk3eL9-aHg_MpsTfenN` | Kunci publishable, memang dirancang boleh ada di aplikasi klien. Dari Dashboard → Project Settings → API Keys. Ada juga kunci `anon` lama (JWT); jangan dipakai kecuali smoke test P4 menunjukkan paket menolak format `sb_publishable_`. |

Kamu juga butuh **email dan kata sandi akun Supabase Auth-mu** untuk login di layar login aplikasi. Keduanya diketik di layar login saat dijalankan. Jangan masukkan ke `.env`, file JSON, repo, atau prompt.

Cara aplikasi membaca konfigurasi (**USULAN**): `--dart-define-from-file=env/app.json`, bukan `flutter_dotenv`. Alasannya: `flutter_dotenv` memasukkan `.env` sebagai aset yang ikut terkemas di aplikasi, sehingga menyiratkan "ini rahasia yang disimpan" padahal ia tetap bisa dibongkar. Dengan `--dart-define-from-file` nilainya masuk saat kompilasi dan tidak ada file konfigurasi yang dikirim bersama aplikasi. Fitur `--dart-define-from-file` ada sejak Flutter 3.7 (dari ingatan saya; P1 meminta Claude Code memverifikasinya di versimu).

File di repo:

```
env/app.example.json   (dikomit)   {"SUPABASE_URL": "", "SUPABASE_PUBLISHABLE_KEY": ""}
env/app.json           (DIABAIKAN git)   isi nilai asli di atas
```

### 2.3 Yang TIDAK boleh ada di aplikasi, repo, atau dokumen (**PUTUSAN**, OK Ikhsan 18 Nov 2026)

- Kunci `service_role` Supabase.
- Kunci Gemini (Google AI Studio) dan kunci Claude/Haiku. Kunci AI hanya sebagai secret Edge Function.
- Kata sandi atau token loginmu (selain sesi yang dikelola paket Supabase).
- Pemanggilan langsung ke Yahoo, Google News, CNBC, Gemini, atau Anthropic dari kode aplikasi. Semua lewat Supabase. (Tautan sumber berita dibuka di browser pengguna; itu tautan data, bukan panggilan API aplikasi.)
- File `env/app.json` di git.

P15 menambahkan uji otomatis yang memindai kode untuk string terlarang ini.

### 2.4 Setup repo (sekali)

Jalankan di PowerShell, di folder kerjamu (misalnya `C:\dev`):

```
git clone https://github.com/ikhsan-fillah/zyStock-terminal-dashboard.git
git clone https://github.com/ikhsan-fillah/zyStock-machine-learning.git
cd zyStock-machine-learning
git fetch origin fase0/import-v7-kontrak-data
git checkout fase0/import-v7-kontrak-data
cd ..\zyStock-terminal-dashboard
mkdir docs\fase1
copy ..\zyStock-machine-learning\docs\kontrak-data.md docs\kontrak-data.md
```

Lalu salin dua file dari project zyStock di claude.ai ke `docs\fase1\`: `prompt-fase1-build.md` (file ini) dan `keputusan-implementasi.md`. Kalau repo ML sudah di-merge ke `main`, checkout `main` saja. Kontrak data versi 0.1 (18 Nov 2026) ada di branch Fase 0 sampai PR #1 di-merge.

Terakhir jalankan Claude Code di folder aplikasi:

```
cd C:\dev\zyStock-terminal-dashboard
claude
```

---

## 3. Pertanyaan yang harus kamu jawab sebelum tahap terkait

Jawab di sesi Claude Code yang bersangkutan, atau tulis jawabannya ke `docs/fase1/jawaban.md` supaya sesi berikutnya bisa membacanya.

| # | Sebelum | Pertanyaan | Status dan saran |
|---|---|---|---|
| Q1 | P4 | Apakah kamu bisa login dengan email dan kata sandi akunmu di Supabase (Dashboard → Authentication → Users)? Kalau lupa kata sandi, reset dulu. | PERLU DICEK. Penyedia `email` terpasang dan kata sandi ada; belum diuji dari aplikasi. |
| Q2 | P4 | Setujukah kamu mengubah RLS menjadi baca-saja (Lampiran D)? Sebelum menjalankannya, pastikan tidak ada proses yang menulis ke tabel itu memakai sesi penggunamu (misalnya sesi pengambilan broker di browser). Edge Function memakai `service_role` yang melewati RLS, jadi tidak terpengaruh. | USULAN, belum diputuskan. Tidak memblokir pembangunan; yang memblokir hanya klaim "baca-saja" yang jujur. |
| Q3 | P7 | Di mana tanda "B" (ikut koleksi broker, maks. 7) disimpan? Tabel `watchlist` tidak punya kolom untuk itu (hanya `is_active` dan `note`). | TERBUKA. Usulan: tambah kolom `broker_collect boolean not null default false` lewat thread ML. Sampai ada, tombol B di aplikasi dinonaktifkan dengan keterangan. |
| Q4 | P7 | Siapa yang memicu backfill riwayat 5 tahun untuk saham baru? Aplikasi tidak bisa memanggil fungsi `ingest` (butuh `service_role`). | TERBUKA. Usulan: aplikasi menampilkan "BELUM ADA RIWAYAT" dan tombol yang menyalin kalimat permintaan backfill (pola yang sama dengan analisa swing). |
| Q5 | P11 | Dari mana angka broker berasal: struktur tabel hasil fungsi Python "net semua" milikmu, definisi "asing" (kolom `broker_group.grp = 'asing'`, atau tabel `foreign_panel_daily`), dan tiga cek kualitas (tanggal terbaru, kelengkapan baris, total beli = total jual)? | TERBUKA. Semua tabel broker kosong sejak 18 Nov dan fungsi Pythonnya belum ada. P11 membangun UI di atas antarmuka dengan data contoh; mode live menampilkan "-". |
| Q6 | P12 | Skema hasil analisa swing: tabel dan kolom untuk zona entry, SL, TP1, TP2, keyakinan 5 tingkat, tanggal, hasil (kena TP, kena SL, kedaluwarsa 10 hari bursa). Apakah zona yang kamu ubah di aplikasi disimpan, dan di mana? | TERBUKA. `analysis_result` sekarang hanya punya `kondisi`, `technical_note`, `broker_note`, tanpa angka level. Definisi hasil analisa masih USULAN. |
| Q7 | P12 | Isi kalimat permintaan: kalimat contoh di kanvas menutup dengan "Simpan hasilnya ke analysis_result". Kalau skema Q6 berubah, kalimatnya harus ikut. | PERLU DICEK. Sampai Q6 jelas, target simpan dibuat konstanta tunggal yang gampang diganti. |
| Q8 | P13 | Skema berita: `market_news` tidak punya kolom kode saham, cuplikan RSS, label sentimen (kolom `sentiment` bertipe numerik), ringkasan AI, nama model, atau versi prompt. Pengambilan berita dimatikan sejak `market-ml` v7 dan Gemini API key belum dicek. | TERBUKA. Tahap ini membangun UI dan status "dimatikan"; data live tetap kosong sampai pipeline berita dibangun di thread lain. |
| Q9 | P10 | Definisi "benar" untuk kolom "Hasil 10H": `outcome_win` (return bersih setelah biaya 0,4% lebih dari 0) atau `outcome_hit_upper` (batas atas tersentuh lebih dulu)? Kanvas memakai arah naik atau turun, yang tidak ada di kontrak. | TERBUKA. Usulan: pakai `outcome_win` dan beri keterangan, sesuai kontrak. |
| Q10 | P9 | Volume 0 pada IHSG: 9 dari 2.425 bar `^JKSE` bervolume 0. Apakah ditampilkan 0 atau "-"? | PERLU DICEK. Usulan: untuk indeks (kode berawalan `^`), volume 0 dianggap tidak ada data ("-"); untuk saham, 0 tetap 0. |
| Q11 | P3 | Tabel fraksi harga IDX di kanvas (di bawah 200: 1; 200 sampai kurang dari 500: 2; 500 sampai kurang dari 2.000: 5; 2.000 sampai kurang dari 5.000: 10; 5.000 ke atas: 25). | PERLU DICEK terhadap sumber resmi BEI sebelum dipakai membulatkan SL dan TP. Saya mengambilnya dari kode mockup, bukan dari dokumen BEI. |
| Q12 | P9 | Apakah harga Yahoo di `price_history` sudah disesuaikan untuk split dan dividen? | Belum diverifikasi (kontrak data). Indikator di tepi aksi korporasi bisa menyimpang; tampilkan catatan. |
| Q13 | P16 | Kalau aplikasi nanti dibagikan ke orang lain, izin data Yahoo dan Stockbit harus dicek ulang. | PUTUSAN (pengingat). Aplikasi ini untuk riset pribadi non-komersial. |

---

## 4. Prompt bertahap

Aturan umum yang berlaku di semua prompt (sudah masuk `CLAUDE.md` di P0): Bahasa Indonesia untuk teks antarmuka dan komentar penjelas; jangan mengarang nama tabel atau kolom; kalau sesuatu tidak ada di Lampiran B, tandai `PERLU DICEK` dan berhenti bertanya; commit kecil per tahap.

---

### P0 · Siapkan repo, dokumen, aturan proyek

Buka `claude` di folder `zyStock-terminal-dashboard`.

```
TUJUAN
Menyiapkan repo zyStock-terminal-dashboard supaya semua sesi berikutnya punya konteks dan aturan yang sama. Belum ada kode aplikasi di tahap ini.

BACA DULU
- docs/fase1/prompt-fase1-build.md (terutama bagian 0, 2.3, 3, dan Lampiran A sampai D)
- docs/fase1/keputusan-implementasi.md
- docs/kontrak-data.md
Kalau salah satu tidak ada, berhenti dan katakan file mana yang hilang.

TUGAS
1. Jalankan `git status`, `git branch -a`, dan `git log --oneline -5`, lalu laporkan keadaan repo (kosong atau tidak, branch default).
2. Jalankan `flutter --version` dan `flutter doctor -v`. Tampilkan hasilnya ringkas. Jika ada yang gagal pada bagian Windows atau Visual Studio, JANGAN memperbaikinya sendiri; jelaskan apa yang kurang dan berhenti.
3. Buat branch `fase1/build` dari branch default dan pindah ke sana.
4. Buat file CLAUDE.md di akar repo berisi aturan tetap proyek, ditulis ringkas dalam Bahasa Indonesia. Isinya wajib memuat:
   a. Tujuan: terminal dashboard saham IDX, Flutter desktop Windows, data akhir hari, riset pribadi non-komersial.
   b. Aplikasi HANYA membaca Supabase memakai kunci publishable dan sesi login pengguna. Satu-satunya penulisan yang diizinkan: tabel `watchlist` (tambah dan nonaktifkan baris milik sendiri). Selain itu dilarang insert, update, delete, upsert, rpc yang menulis.
   c. Dilarang ada di repo atau kode: service_role, kunci Gemini, kunci Claude atau Anthropic, kata sandi, token. Dilarang memanggil Yahoo, Google News, CNBC, Gemini, atau Anthropic dari kode aplikasi.
   d. Data kosong ditulis "-" (bukan 0, bukan angka pengisi). Angka 0 sungguhan tetap "0". Hari tanpa berita kosong, bukan 0.
   e. Status panel memakai satu enum: segar, sebagian, basi, kosong, dimatikan. Panel baru wajib punya tampilan untuk tiap status.
   f. Warna bukan satu-satunya penanda: naik/turun selalu pakai ▲ ▼ dan tanda +/−; status pakai tag teks.
   g. Format angka Indonesia: titik ribuan, koma desimal, minus sebenarnya "−" (U+2212).
   h. Scrollbar disembunyikan di semua halaman, area tetap bisa digulir.
   i. Jangan mengarang nama tabel atau kolom. Rujukan hanya docs/kontrak-data.md dan Lampiran B di docs/fase1/prompt-fase1-build.md. Kalau tidak ada di sana, tandai PERLU DICEK, berhenti, dan tanyakan.
   j. Kalau dokumen berbeda dari kenyataan (nama kolom, perilaku paket, versi), berhenti dan laporkan, jangan menebak.
   k. Perubahan skema database tidak dikerjakan di repo ini. Tulis kebutuhan ke docs/permintaan-skema.md untuk dibawa ke thread ML.
   l. Setiap tahap diakhiri: `flutter analyze` bersih, `flutter test` hijau, commit kecil berpesan "pNN: ringkasan".
   m. Daftar PUTUSAN dan USULAN ada di docs/fase1/keputusan-implementasi.md. USULAN yang belum disetujui Ikhsan jangan dianggap final; tulis di kode sebagai catatan "USULAN" bila dipakai.
5. Buat docs/versi.md berisi hasil `flutter --version`, versi Dart, tanggal, dan baris kosong untuk versi paket yang akan diisi tiap tahap.
6. Perbarui .gitignore: tambahkan env/app.json, *.env, build/, .dart_tool/, dan berkas IDE. Buat env/app.example.json dengan dua kunci kosong: SUPABASE_URL dan SUPABASE_PUBLISHABLE_KEY.

KRITERIA SELESAI
- Branch fase1/build ada. CLAUDE.md, docs/versi.md, env/app.example.json, .gitignore sudah dikomit.
- `git status` bersih. `git check-ignore env/app.json` menyebut file itu diabaikan.

CARA TES
Jalankan `git check-ignore -v env/app.json` dan tampilkan hasilnya. Tampilkan isi CLAUDE.md.

COMMIT
"p00: dokumen proyek, CLAUDE.md, aturan env". Jangan push dulu.
```

**TITIK BERHENTI P0:** Buka `CLAUDE.md` dan baca. Kalau ada aturan yang salah, minta ubah sekarang. Pastikan `flutter doctor` bersih untuk Windows. Buat sendiri `env/app.json` dengan nilai dari bagian 2.2.

---

### P1 · Scaffold dan arsitektur

```
TUJUAN
Membuat proyek Flutter desktop Windows dengan struktur folder yang jelas, sehingga tahap berikutnya hanya menambah isi.

BACA DULU
CLAUDE.md, docs/versi.md, docs/fase1/prompt-fase1-build.md bagian 2.2 dan Lampiran A.

TUGAS
1. Di akar repo (bukan subfolder), buat proyek Flutter hanya untuk Windows: `flutter create --platforms=windows --project-name zystock .` lalu rapikan bila ia menimpa README atau .gitignore (gabungkan, jangan hilangkan aturan yang sudah ada). Jangan membuat platform lain.
2. Tambahkan paket dengan `flutter pub add` supaya versi yang kompatibel terpilih otomatis: flutter_riverpod, go_router, supabase_flutter, url_launcher, flutter_secure_storage. Dev: flutter_lints, mocktail.
   PENTING untuk supabase_flutter: cek di pub.dev versi stable terbaru. Pakai versi STABLE saja, bukan prarilis. Jika stable terbaru adalah seri 2.x, pakai itu. Jika seri 3.x sudah stable, baca panduan migrasinya dulu, lalu laporkan perbedaan yang memengaruhi kita (parameter publishableKey/anonKey, urutan order(), API bertipe) sebelum memutuskan. Pakai API `from('tabel').select(...)` yang tidak bertipe agar kode tahan terhadap kedua seri. Catat versi terpilih di docs/versi.md.
3. Catat versi semua paket di docs/versi.md.
4. Susun folder lib/ seperti berikut dan isi tiap folder dengan file README.md satu baris (atau file kecil) agar terlacak git:
   lib/main.dart, lib/app.dart
   lib/core/config/ (pembaca env), lib/core/format/ (angka, tanggal, "-"), lib/core/idx/ (kode saham, tick size), lib/core/indikator/, lib/core/status/ (enum kesegaran), lib/core/swing/
   lib/data/supabase/, lib/data/models/, lib/data/repositories/ (antarmuka + implementasi live + implementasi contoh)
   lib/features/shell/, features/utama/, features/watchlist/, features/detail/, features/swing/, features/berita/
   lib/ui/tema/, lib/ui/komponen/
   test/ cermin dari lib/, plus test/kebijakan/ untuk uji pemindai kode
   tool/, scripts/
5. Arsitektur: tiga lapis. UI (features dan ui) hanya bicara ke provider Riverpod. Provider bicara ke antarmuka repositori (abstract class) di lib/data/repositories. Implementasi live memakai supabase_flutter; implementasi contoh memakai generator deterministik. Pilihan implementasi ditentukan satu tempat oleh `--dart-define=DATA_MODE=live|sample` (default live). Tulis keputusan ini di docs/arsitektur.md (satu halaman).
5b. Pembaca konfigurasi lib/core/config/env.dart: membaca SUPABASE_URL dan SUPABASE_PUBLISHABLE_KEY lewat `String.fromEnvironment`. Kalau kosong, aplikasi menampilkan layar galat jelas "env/app.json belum diisi" dan tidak crash. Jangan mencetak nilai kunci ke log.
6. Verifikasi bahwa `flutter run -d windows --dart-define-from-file=env/app.json` memang menerima flag itu di versi Flutter ini. Kalau tidak, laporkan dan usulkan alternatif.
7. Windows: atur judul jendela "zyStock", ukuran awal 1440x900, ukuran minimum 1100x700 (ubah di windows/runner/main.cpp). Jelaskan perubahan C++ yang kamu buat dalam dua kalimat.
8. Buat main.dart yang menampilkan layar placeholder gelap berjudul "zyStock" dengan dua teks: versi Flutter dan mode data (live atau sample).
9. Aktifkan analysis_options.yaml dengan flutter_lints, ditambah aturan: prefer_const_constructors, avoid_print, unawaited_futures, use_build_context_synchronously (sebagai peringatan keras).

KRITERIA SELESAI
- `flutter analyze` tanpa peringatan. `flutter test` (satu uji asap yang menampilkan app) hijau.
- `flutter run -d windows --dart-define-from-file=env/app.json --dart-define=DATA_MODE=sample` membuka jendela 1440x900.
- docs/versi.md, docs/arsitektur.md terisi.

CARA TES
Jalankan perintah di atas dan lapor apa yang tampil. Jalankan juga tanpa env/app.json (ganti nama sementara) dan pastikan muncul layar galat env, bukan crash.

COMMIT
"p01: scaffold flutter windows dan arsitektur tiga lapis".
```

**TITIK BERHENTI P1:** Jalankan sendiri `flutter run -d windows --dart-define-from-file=env/app.json --dart-define=DATA_MODE=sample`. Jendela gelap berjudul zyStock harus terbuka. Cek `docs/versi.md` untuk versi yang terpilih, terutama seri `supabase_flutter`.

---

### P2 · Design system dan token dari kanvas

```
TUJUAN
Menerjemahkan token desain zyStock ke kode Flutter sekali saja, lalu memakainya di semua layar. Belum ada data.

BACA DULU
docs/fase1/prompt-fase1-build.md Lampiran C (token, tipografi, komponen). Itu satu-satunya sumber visual yang tersedia di komputer ini; kanvas aslinya tidak bisa dibuka.

TUGAS
1. Fonta: bundel IBM Plex Sans (400, 500, 600) dan IBM Plex Mono (400, 500, 600) sebagai aset lokal di assets/fonts/ dan daftarkan di pubspec.yaml. Jangan memakai paket google_fonts yang mengambil dari internet saat jalan. Ambil berkas dari Google Fonts (lisensi SIL OFL); simpan berkas lisensinya di assets/fonts/LICENSE. Kalau tidak bisa mengunduh dari lingkungan ini, berhenti dan minta saya menaruh berkas fonta di assets/fonts/ (sebutkan nama berkas persisnya).
2. lib/ui/tema/zy_colors.dart: kelas ZyColors dengan semua nilai Lampiran C.1 (bg0, bg1, panel, rowSel, line, lineControl, text, dim, mute, up, down, warn, accent, ml, serta warna tag dan latar peringatan).
3. lib/ui/tema/zy_text.dart: kelas ZyText dengan gaya sesuai skala C.2. Angka dan kode memakai IBM Plex Mono dengan FontFeature.tabularFigures().
4. lib/ui/tema/zy_theme.dart: ThemeData gelap yang memakai kelas di atas. Matikan efek ripple/overlay berlebihan; fokus keyboard memakai cincin biru accent 2 px.
5. Scrollbar disembunyikan di semua halaman tapi area tetap bisa digulir: buat ScrollBehavior kustom (tanpa scrollbar, tetap menerima mouse, wheel, dan drag) dan pasang di app.
6. Komponen di lib/ui/komponen/, masing-masing satu file, memakai token saja (tanpa hex di luar tema):
   - ZyPanel (kotak panel dengan header 28 px berhuruf kapital, border 1 px, radius 4, isi bisa digulir)
   - ZyTag (tag 16 px) dengan varian: segar, sebagian, basi, kosong, dimatikan, info, ml, kandidat, gagal, manual, faseBerikutnya, belumDinilai (garis putus-putus)
   - ZyStatusTag (menerima enum FreshnessStatus dari lib/core/status/ ... enum dibuat di P3; untuk tahap ini buat enum sementara di lib/core/status/freshness_status.dart dengan lima nilai segar, sebagian, basi, kosong, dimatikan, dan ikon bentuk ● ◐ ○)
   - ZyKvRow (baris label-nilai 21 sampai 24 px)
   - ZyChangeText (teks perubahan harga: ▲ hijau + "+", ▼ merah + "−", ◆ abu untuk nol; selalu ada kata atau simbol, bukan hanya warna)
   - ZyButton (utama, sekunder, toggle terpilih, kecil), ZyToggleGroup (aria-pressed setara: pakai Semantics selected)
   - ZyHonestWarning (kotak amber untuk peringatan n kecil)
   - ZyEmptyState (kotak status kosong dengan judul dan penjelasan)
   - ZyCommandBar (kolom input dengan awalan ">" dan petunjuk tombol "/")
7. Buat rute debug /galeri (hanya aktif di mode debug, dengan kDebugMode) yang memamerkan semua komponen dan seluruh varian tag, dengan data tetap. Halaman ini setara artboard "Sistem desain" di kanvas.
8. Aksesibilitas: setiap tombol ikon punya Semantics label; target klik minimum 20 px (keputusan desain desktop dengan mouse); fokus keyboard terlihat.

KRITERIA SELESAI
- Tidak ada warna hex di luar lib/ui/tema/zy_colors.dart (cek dengan grep dan laporkan hasilnya).
- Galeri menampilkan semua varian tag dan komponen tanpa overflow pada ukuran 1440x900 dan 1100x700.
- flutter analyze bersih, ada uji widget kecil untuk ZyTag dan ZyChangeText (arah, simbol, tanda).

CARA TES
Jalankan `flutter run -d windows --dart-define-from-file=env/app.json --dart-define=DATA_MODE=sample` lalu buka /galeri. Ambil screenshot jendela kalau bisa, atau jelaskan tampilannya.

COMMIT
"p02: token desain, tema, komponen dasar, galeri".
```

**TITIK BERHENTI P2:** Buka rute `/galeri` dan bandingkan dengan artboard "Sistem desain" di kanvas (palet, tag kesegaran, baris watchlist, kotak peringatan). Kalau warnanya terasa jauh, sebutkan bagian yang beda.

---

### P3 · Fungsi inti murni dan uji

Tahap ini tanpa UI dan tanpa jaringan. Semua fungsi murni dan diuji. Ini fondasi aturan "-", format Indonesia, dan indikator.

```
TUJUAN
Menulis fungsi bersama yang dipakai semua layar, dengan uji unit terhadap nilai yang diketahui. Tidak ada UI di tahap ini.

BACA DULU
CLAUDE.md, docs/fase1/keputusan-implementasi.md bagian 3, 4, 9, dan docs/fase1/prompt-fase1-build.md Lampiran A dan C.5. Pertanyaan terbuka Q10, Q11, Q12 ada di bagian 3 file itu.

TUGAS (semua di lib/core/, uji di test/core/)
1. Format angka dan tanggal Indonesia (lib/core/format/):
   - Ribuan titik, desimal koma, minus "−" (U+2212). Fungsi: formatInt, formatDesimal(n, digit), formatPersen(x, digit) dengan tanda "+" untuk positif, formatTanda(x, digit), formatHarga (bilangan bulat), formatLot (dari lembar: lot = lembar / 100, dibulatkan ke bawah; harga.volume di database dalam LEMBAR bukan lot).
   - Tanggal: "17 Nov 2026" dengan singkatan bulan Jan Feb Mar Apr Mei Jun Jul Agu Sep Okt Nov Des; hari Sen Sel Rab Kam Jum Sab Min ("Penutupan Sel 17 Nov 2026"). Waktu WIB: "20:00 WIB".
   - Aturan "-": semua pemformat menerima nilai nullable dan mengembalikan "-" untuk null, NaN, dan infinity. Angka 0 sungguhan tetap "0" (atau "0,00" sesuai digit). Fungsi terpisah `adaNilai(x)` menentukan itu. Tulis uji yang membedakan null vs 0 vs NaN untuk SETIAP pemformat.
2. lib/core/idx/:
   - validasiKode(String): hanya 4 huruf A-Z (case-insensitive, dinormalkan ke huruf besar). Pesan galat sama dengan desain: "Kode IDX harus 4 huruf."
   - pesanTidakAdaData(kode) = "KODE belum ada datanya di zyStock (harus ada dari Yahoo)." dengan KODE diganti.
   - tickSize(harga) dan bulatkanKeTick(harga) memakai tabel di Q11 (di bawah 200:1; 200 sampai kurang dari 500:2; 500 sampai kurang dari 2000:5; 2000 sampai kurang dari 5000:10; 5000 ke atas:25). Beri komentar "PERLU DICEK ke sumber resmi BEI" pada tabel. Uji batas: 199, 200, 499, 500, 1999, 2000, 4999, 5000.
   - kode IHSG internal: konstanta kodeIhsgYahoo = '^JKSE' dan label tampilan 'IHSG'. Fungsi isIndeks(kode) = kode berawalan '^'. IHSG tidak dibulatkan ke tick dan ditampilkan 2 desimal (USULAN).
3. lib/core/status/freshness_status.dart: enum FreshnessStatus { segar, sebagian, basi, kosong, dimatikan } dengan label teks Indonesia, ikon bentuk (● ◐ ○), dan fungsi pemetaan dari v_price_freshness: 'segar' -> segar; 'terlambat' -> basi untuk saham IDX; 'terlambat' dengan is_macro true dan lag_days <= 1 -> segar; 'basi' -> basi. Beri catatan "pemetaan USULAN" di kode.
4. lib/core/indikator/ (fungsi murni di atas List<double>, mengembalikan List<double?> sejajar input dengan null untuk bar yang belum cukup data):
   - sma(n)
   - ema(n): benih = SMA n bar pertama (gaya TA-Lib); dokumentasikan. (Mockup memakai nilai pertama sebagai benih; jangan ikuti itu tanpa alasan.)
   - rsiWilder(14): rata-rata awal sederhana dari 14 perubahan pertama, lalu penghalusan Wilder. Jika rata-rata untung dan rugi sama-sama 0 (harga datar), hasilnya null, BUKAN 100.
   - macd(12, 26, 9): garis = EMA12 - EMA26, sinyal = EMA9 dari garis (mulai saat garis ada), histogram = garis - sinyal.
   - atrWilder(14) dari high, low, close.
   - bollinger(20, 2) memakai simpangan baku populasi (dokumentasikan pilihan ini).
   - supportResist(20): rendah dan tinggi 20 bar terakhir.
   - volumeVsRataRata(20).
5. Uji indikator:
   - Nilai kecil yang bisa dihitung tangan (SMA dari 1..5, EMA dengan k = 2/(n+1) pada deret pendek, RSI 100 untuk deret naik terus, RSI null untuk deret datar, MACD nol untuk deret konstan).
   - JANGAN mengarang nilai acuan. Untuk acuan independen, tulis skrip tool/acuan_indikator.py (pandas, hitung sendiri dari rumus) atau tool/acuan_indikator.dart terpisah, jalankan, dan simpan keluarannya di test/fixtures/ dengan komentar cara membuatnya. Jika memakai contoh dari sumber luar (misalnya contoh RSI dari StockCharts), sebutkan URL dan tulis bila kamu tidak bisa memverifikasinya.
   - Uji toleransi (selisih absolut kurang dari 1e-9 untuk acuan buatan sendiri).
6. lib/core/swing/:
   - hitungRR(zonaBawah, zonaAtas, sl, tp1, tp2): entry = tengah zona; risiko = entry - sl; RR1 = (tp1 - entry) / risiko, RR2 serupa; jika risiko <= 0 kembalikan hasil galat "SL harus di bawah entry". Format tampilan "1:1,5 / 1:2,5". Uji beberapa kasus, termasuk risiko nol dan negatif.
   - bangunKalimatPermintaan(kode, tanggalPenutupan): kalimat dari Lampiran C.7 (templat). Tanggal berasal dari parameter (tanggal hari bursa terakhir di data), bukan jam komputer. Konstanta `targetSimpanSwing` dipisahkan supaya mudah diganti (lihat Q7). Uji bahwa kode dan tanggal masuk ke kalimat.
   - wilsonInterval(menang, total, z=1.96): interval Wilson 95%. Uji dengan rumus yang kamu tuliskan di komentar. Untuk 8 dari 15 hasilnya sekitar 0,30 sampai 0,75 (cocok dengan "sekitar 30–75%" di kanvas); hitung nilai tepatnya dari rumus, jangan salin angka kanvas.
7. lib/core/data_contoh/: generator data contoh deterministik per kode saham (seed dari hash kode): deret bar harian OHLCV (default 1300 bar), dibulatkan ke tick, tanggal hari kerja mundur dari tanggal tetap. Plus generator berita contoh, analisa swing contoh, dan broker contoh dengan seed serupa, kelak dipakai mode sample. Untuk sekarang cukup deret harga; yang lain dibuat di tahap masing-masing. Uji: kode sama menghasilkan deret sama; kode berbeda menghasilkan deret berbeda; semua harga kelipatan tick.

KRITERIA SELESAI
- `flutter test` hijau, termasuk uji pembeda null vs 0 vs NaN untuk tiap pemformat, uji batas tick, uji RR, uji Wilson, uji indikator.
- Tidak ada import dari Flutter UI (package:flutter/material) di lib/core/ kecuali yang benar-benar perlu.
- Tabel nilai acuan indikator tersimpan di test/fixtures/ beserta cara pembuatannya.

CARA TES
`flutter test --reporter expanded` dan tampilkan ringkasannya (jumlah uji, lulus, gagal).

COMMIT
"p03: fungsi inti murni (format Indonesia, tanda -, tick IDX, indikator, RR, Wilson) + uji".
```

**TITIK BERHENTI P3:** `flutter test` hijau. Buka `test/core/format/` dan pastikan ada uji eksplisit "0 tetap 0, null jadi -". Tanyakan ke diri sendiri Q10, Q11, dan Q12 dari bagian 3; catat jawabanmu di `docs/fase1/jawaban.md`.

---

### P4 · Klien Supabase, login, dan mode contoh

Sebelum tahap ini: jawab Q1 (bisa login?) dan pertimbangkan Q2 (Lampiran D).

```
TUJUAN
Menyambungkan aplikasi ke Supabase memakai kunci publishable dan sesi login pengguna, hanya untuk membaca. Menyediakan mode contoh untuk pengembangan tanpa jaringan.

BACA DULU
CLAUDE.md, docs/arsitektur.md, docs/kontrak-data.md, docs/fase1/prompt-fase1-build.md bagian 2.2, 2.3, Lampiran B.1 dan B.2.

TUGAS
1. lib/data/supabase/supabase_client_provider.dart: inisialisasi Supabase memakai Env.supabaseUrl dan Env.supabasePublishableKey. Baca dokumentasi versi supabase_flutter yang terpasang (docs/versi.md) untuk nama parameter yang benar (publishableKey atau anonKey). Jangan menebak nama kelas atau opsi; buka sumber paket di .pub-cache atau dokumentasi pub.dev bila ragu.
2. Penyimpanan sesi: gunakan penyimpanan aman agar token login tidak tersimpan sebagai teks biasa. Pakai flutter_secure_storage lewat mekanisme penyimpanan lokal kustom milik paket Supabase (cari nama opsinya di dokumentasi versi terpasang). Jika build Windows gagal karena flutter_secure_storage (dugaan saya dari ingatan: bisa butuh komponen C++ ATL di Visual Studio), laporkan galat persisnya dan tawarkan dua pilihan: pasang komponen itu, atau pakai penyimpanan bawaan paket dengan catatan risiko di docs/arsitektur.md. Jangan memilih diam-diam.
3. Layar login (lib/features/shell/login_page.dart): email dan kata sandi, tombol Masuk, pesan galat dalam Bahasa Indonesia (kredensial salah, tidak ada jaringan, tak terduga). Tidak ada tombol daftar. Sesi dipulihkan otomatis saat aplikasi dibuka kembali. Tombol Keluar di bar atas (cukup placeholder; dipasang di P6). Jangan mencetak email, kata sandi, atau token ke log atau galat.
4. Router go_router dengan pengalihan: belum login -> /login; sudah login -> /.
5. Mode contoh: kalau DATA_MODE=sample, lewati Supabase dan login; layar menampilkan tag "DATA CONTOH · MOCKUP" di bar atas (tag amber seperti kanvas).
6. Smoke test layar "Cek koneksi" (rute /cek, hanya mode debug): setelah login, jalankan:
   a. hitung jumlah bar price_history untuk ticker '^JKSE' dan tanggal terakhirnya;
   b. baca satu baris v_price_freshness;
   c. baca 1 baris watchlist milikmu.
   Tampilkan hasil dan jumlah baris. Ini bukti bahwa RLS dan kunci bekerja.
7. Batas baris: Supabase API biasanya membatasi 1.000 baris per permintaan (nilai default; PERLU DICEK di setelan project). 5 tahun harga harian sekitar 1.250 bar. Buat helper `ambilBerhalaman` yang memakai range() dan menggabungkan halaman sampai habis, dan uji dengan Supabase tiruan. Dipakai kelak untuk price_history.
8. Pastikan semua panggilan di lib/data/supabase/ hanya select. Tambahkan komentar dan uji kebijakan sederhana di test/kebijakan/ yang gagal bila ada pemanggilan .insert( .update( .upsert( .delete( .rpc( di luar lib/data/repositories/watchlist_*. (Penulisan watchlist dibuat di P7.)

KRITERIA SELESAI
- Login dengan email dan kata sandi akun benar berhasil; salah menampilkan galat Indonesia.
- Rute /cek menampilkan jumlah bar ^JKSE (harusnya lebih dari 2.400 per 18 Nov 2026) dan tanggal terakhir.
- Jika kunci sb_publishable_ ditolak paket, laporkan galat persisnya, jangan langsung pindah ke kunci anon JWT; tanyakan dulu.
- Tidak ada kata sandi atau token di log. `flutter test` dan `flutter analyze` bersih.

CARA TES
Jalankan app (mode live) dan login. Buka /cek. Laporkan angka yang tampil. Tutup dan buka lagi: sesi harus pulih tanpa login ulang.

COMMIT
"p04: klien supabase, login email, sesi aman, cek koneksi, helper halaman".
```

**TITIK BERHENTI P4:** Login benar-benar berhasil dengan akunmu dan `/cek` menampilkan bar `^JKSE`. Kalau data tidak muncul tetapi tidak ada galat, kemungkinan RLS (kamu belum login sebagai pemilik data); jangan diakali dengan `service_role`. Putuskan Q2 sekarang kalau mau menerapkan Lampiran D (jalankan manual di SQL Editor Supabase, jangan lewat Claude Code).

---

### P5 · Model data dan kontrak

```
TUJUAN
Membuat model Dart untuk setiap tabel atau view yang dibaca aplikasi, dengan parsing defensif dan uji terhadap contoh JSON dari kontrak data.

BACA DULU
docs/kontrak-data.md (seluruhnya), docs/fase1/prompt-fase1-build.md Lampiran B (peta tabel ke layar dan kolom PERLU DICEK).

TUGAS
1. Di lib/data/models/ buat model tak-berubah (final fields, const constructor) dengan fromJson untuk:
   - PriceBar (price_history: ticker, trade_date, open_price, high_price, low_price, close_price, volume, source, fetched_at). Angka numeric dari JSON bisa int, double, atau String: tulis helper `toDoubleOrNull` yang menangani ketiganya dan mengembalikan null untuk nilai kosong. Volume dalam LEMBAR.
   - FreshnessRow (v_price_freshness: ticker, is_macro, last_date, ref_date, lag_days, n_bars, status).
   - WatchlistItem (watchlist: id, ticker, is_active, note, created_at). user_id tidak perlu dibaca.
   - MlPrediction (ml_prediction): kolom di Lampiran B.4. prob_up adalah peluang menyentuh batas ATAS lebih dulu, bukan peluang naik; beri komentar dokumentasi. drivers: list objek {feature, value, contribution}. Kolom outcome_* nullable.
   - MlModelInfo (ml_model): version, trained_at, horizon_days, is_active, dan metrics sebagai Map<String,dynamic>?. JANGAN membaca kolom params (besar, tidak perlu). Query harus menyebut kolom satu per satu, bukan select('*').
   - MlCycle (ml_cycle) hanya kolom yang kita pakai untuk panel ML (Lampiran B.4); sisanya jangan dimuat.
   - MarketSignal (market_signal): tabel boleh kosong.
   - AnalysisResult (analysis_result: id, ticker, trade_date, range_label, kondisi, technical_note, broker_note, rule_version, created_at). Catatan di dokumentasi: tabel ini TIDAK memuat entry/SL/TP/keyakinan (lihat Q6).
   - NewsItem (market_news: id, url, title, source, published_at, query, sentiment, pos_hits, neg_hits, topics, fetched_at). Tidak ada kolom kode saham, cuplikan, label sentimen, ringkasan AI di tabel sekarang (Q8). Tambahkan di model field nullable `kodeSaham`, `cuplikan`, `label` (enum SentimenLabel: positif, negatif, netral, belumDinilai), `ringkasanAi`, `namaModel`, `versiPrompt` yang untuk sementara hanya terisi dari implementasi contoh, dan beri komentar "PERLU SKEMA (Q8)".
   - BrokerRow dan BrokerRingkasan untuk antarmuka broker (lihat Q5). Untuk sekarang definisikan bentuk yang dibutuhkan UI (kode broker, sisi beli/jual, lot, nilai, rata-rata harga, flag asing, tanggal) dan beri komentar "bentuk ini USULAN sampai Q5 dijawab; tabel broker_daily, broker_range_snapshot, foreign_panel_daily kosong sejak 18 Nov".
   - SwingAnalisa (hasil analisa swing: bias, tanggal, zona entry bawah dan atas, sl, tp1, tp2, keyakinan 1 sampai 5, argumen, syarat batal, hasil). Seluruhnya "PERLU SKEMA (Q6)"; hanya dipakai oleh implementasi contoh.
2. Antarmuka repositori (abstract class) di lib/data/repositories/, masing-masing dengan implementasi live dan implementasi contoh (contoh dibuat bertahap; sekarang cukup kerangka yang melempar UnimplementedError dengan pesan jelas untuk yang belum dibuat):
   HargaRepository (bar per kode dengan jumlah bar, kesegaran), WatchlistRepository, MlRepository, BrokerRepository, SwingRepository, BeritaRepository.
3. Implementasi live HargaRepository dan WatchlistRepository.baca (baca-saja dulu) memakai helper ambilBerhalaman dari P4. Urutan kolom: ambil terbaru dulu (order descending) dengan batas, lalu balik ke urutan naik di Dart. Perhatikan: arah urutan default berbeda antar versi paket; tulis eksplisit `ascending:` pada setiap order().
4. Uji dengan contoh JSON yang kamu tulis tangan berdasarkan KOLOM kontrak (taruh di test/fixtures/json/). Uji: angka sebagai int, double, String; nilai null; kolom ekstra diabaikan; kolom wajib hilang menghasilkan galat parsing yang jelas (bukan crash diam-diam).

KRITERIA SELESAI
- Semua nama kolom di model cocok dengan Lampiran B / kontrak. Daftar kolom yang berasal dari tebakan = nol; yang tidak ada di sumber ditandai PERLU SKEMA/PERLU DICEK di komentar.
- `flutter test` dan `flutter analyze` bersih.

CARA TES
Jalankan uji, lalu di /cek (mode debug) tambahkan tombol "Muat 5 tahun BBCA" yang memakai HargaRepository live dan menampilkan jumlah bar dan tanggal awal-akhir. Laporkan angkanya (BBCA punya sekitar 1.200 bar per 18 Nov 2026).

COMMIT
"p05: model data, antarmuka repositori, parsing defensif, baca harga live".
```

**TITIK BERHENTI P5:** Tombol di `/cek` memuat BBCA 5 tahun (sekitar 1.200 bar lebih dari satu halaman) tanpa terpotong di 1.000. Periksa `docs/permintaan-skema.md` kalau Claude Code membuatnya.

---

### P6 · Shell dan layar Utama (IHSG pertama)

```
TUJUAN
Membangun kerangka aplikasi (bar perintah, tab halaman, bar status) dan layar Utama dengan tata letak final, dibuka pada IHSG. Panel yang datanya belum ada diisi kerangka dengan status kosong, bukan angka pengisi.

BACA DULU
docs/fase1/prompt-fase1-build.md Lampiran C.3 (tata letak Utama) dan C.4 (shell), docs/fase1/keputusan-implementasi.md bagian 3, 4.

TUGAS
1. lib/features/shell/: Shell dengan
   - bar perintah 40 px: nama "zyStock" + "IDX", ZyCommandBar, tag "DATA AKHIR HARI" + teks "Penutupan <hari> <tanggal>" (tanggal = ref_date dari v_price_freshness, bukan jam komputer), tombol Keluar. Di mode contoh tampilkan tag amber "DATA CONTOH · MOCKUP".
   - tab halaman 30 px: Utama, Detail saham, Analisa swing, Berita, "Fundamental" nonaktif dengan tag DITUNDA, dan "Sistem desain" (hanya mode debug, mengarah ke /galeri).
   - bar status 26 px di bawah: "KESEGARAN DATA" + lima penanda (Harga, ML, Broker, Berita, Analisa Claude). Isi nyata di P14; sekarang tampilkan status kosong yang jujur.
2. Perintah di bar perintah (USULAN; tata bahasa perintah belum diputuskan). Dukung minimal: "KODE" memilih saham dan membuka Utama; "DETAIL KODE", "SWING KODE", "NEWS KODE" membuka halaman terkait dengan saham itu. Kode tidak dikenal menampilkan pesan dari fungsi pesanTidakAdaData; kode tidak valid menampilkan "Kode IDX harus 4 huruf.". Fokus bar dengan tombol "/". Cantumkan di docs/arsitektur.md bahwa ini USULAN.
3. State saham terpilih (provider Riverpod `sahamTerpilih`), awalnya IHSG ('^JKSE', tampil "IHSG"). Semua panel di Utama mengikuti saham terpilih (PUTUSAN).
4. Layar Utama sesuai tata letak PUTUSAN:
   Baris 1 (tinggi 580 px): watchlist (lebar 290), chart (fleksibel), panel analisa swing (lebar 370).
   Baris 2 (tinggi 340 px): Ringkasan teknikal (lebar 290), ML (lebar 560), Berita (fleksibel).
   Baris 3: tabel Pemindai watchlist.
   Layar boleh panjang dan digulir; fitur utama di atas. Semua panel memakai ZyPanel. Pada lebar jendela kurang dari 1440, kolom fleksibel menyusut; di bawah 1100 area horizontal digulir (jangan overflow).
5. Watchlist (baca saja dulu): IHSG disematkan paling atas, HANYA di aplikasi, tidak dari tabel watchlist (PUTUSAN). Di bawahnya saham dari tabel watchlist yang is_active = true. Kolom: Kode, grafik mini 20 hari, Tutup, Ubah (▲▼ dan %), penanda B (nonaktif; Q3). Memilih baris mengganti saham terpilih. Header kolom: Kode, 20 hari, Tutup, Ubah.
6. Setiap panel kosong menampilkan ZyEmptyState dengan alasan spesifik, bukan placeholder lorem. Contoh: panel analisa swing "Belum ada analisa swing untuk <kode>"; Berita "Pengambilan berita dimatikan". Panel yang belum diisi hingga P8 sampai P13 memakai status kosong sementara dengan tag "FASE BERIKUTNYA" (hanya selama pengembangan).
7. Dibuka di IHSG: data harga IHSG dipakai untuk judul harga di atas chart (kode, harga tutup, ▲▼ perubahan). Format harga IHSG 2 desimal.
8. Mode sample: semua yang di atas jalan memakai generator data contoh dan tag "DATA CONTOH".

KRITERIA SELESAI
- Aplikasi (mode live) membuka Utama di IHSG dengan harga tutup terakhir yang benar (cocokkan dengan Supabase: harga tutup ^JKSE pada tanggal terakhir).
- Memilih BBCA di watchlist mengubah judul harga dan saham terpilih di semua panel.
- Tidak ada overflow pada 1440x900 dan 1100x700. Uji widget: IHSG selalu baris pertama dan tidak ikut dihitung sebagai baris tabel watchlist.

CARA TES
Jalankan mode live dan mode sample. Laporkan screenshot atau deskripsi.

COMMIT
"p06: shell, perintah, layar utama dengan ihsg pertama".
```

**TITIK BERHENTI P6:** Bandingkan tata letak dengan artboard "Utama" (tinggi baris 580 dan 340 px, kolom 290 / fleksibel / 370, lalu 290 / 560 / fleksibel). Cek sendiri harga tutup IHSG terakhir di Supabase atau sumber lain dan bandingkan dengan yang tampil.

---

### P7 · Watchlist dengan input manual

Sebelum tahap ini: jawab Q3 (tanda B) dan Q4 (backfill) atau terima usulannya.

```
TUJUAN
Menambah dan menghapus saham di watchlist langsung dari terminal, dengan validasi yang jujur dan keadaan "belum ada riwayat" untuk saham baru.

BACA DULU
docs/fase1/keputusan-implementasi.md bagian 1, 4; docs/kontrak-data.md bagian 2 (watchlist, batasan backfill); jawaban Q3 dan Q4 di docs/fase1/jawaban.md bila ada.

TUGAS
1. Tombol "+ Tambah" di header panel watchlist membuka kolom input kode. Validasi berurutan:
   a. 4 huruf (validasiKode) -> kalau tidak: "Kode IDX harus 4 huruf."
   b. Sudah ada di watchlist aktif -> "<KODE> sudah ada di watchlist."
   c. Bukan IHSG (IHSG sudah tersemat).
   d. Cek ke price_history (jumlah bar > 0) lewat HargaRepository. Kalau belum punya data harga Yahoo di zyStock: tolak dengan pesanTidakAdaData. Saham ber-data yang bukan watchlist tetap boleh dibuka di Detail dan dianalisa swing tanpa masuk watchlist (PUTUSAN).
   e. Kalau lolos, tulis ke tabel watchlist (satu-satunya penulisan yang diizinkan): insert baris {ticker: KODE, is_active: true}. user_id terisi otomatis oleh default auth.uid() di database; jangan mengirim user_id dari klien. Kalau baris dengan ticker sama sudah ada tetapi is_active=false, update menjadi true.
2. Menghapus saham dari watchlist = menonaktifkan (update is_active=false), bukan menghapus baris (USULAN; riwayat tetap utuh dan cron berhenti meng-ingest). Beri konfirmasi satu klik.
3. Status riwayat per baris, dihitung dari v_price_freshness.n_bars (atau jumlah bar bila view tak punya baris untuk kode itu):
   - n_bars kurang dari 60: baris tampil "backfill" berwarna amber dan "-" untuk harga/ubah, grafik kosong; model butuh minimal sekitar 60 bar (kontrak), dan 2 tahun lebih aman untuk prediksi. Panel chart dan ML saham ini menampilkan ZyEmptyState "BELUM ADA RIWAYAT · <KODE> baru ditambahkan. Chart dan prediksi ML belum bisa ditampilkan. Aplikasi tidak menebak data yang belum ada."
   - Tambahkan tombol "Salin permintaan backfill" (USULAN, Q4) yang menyalin kalimat permintaan ke clipboard: "Backfill riwayat harga 5 tahun untuk saham <KODE> di zyStock (mode ingest, range 5y) lalu pastikan ml_cycle dan prediksi bisa jalan." Aplikasi TIDAK memanggil fungsi ingest.
4. Penanda B (ikut koleksi broker, maks. 7): jangan menyimpan ke tabel mana pun sebelum kolom tersedia (Q3). Tampilkan penanda hanya bila kolom `broker_collect` ada di baris yang dibaca; kalau tidak, tombol B nonaktif dengan tooltip "Kolom penyimpanan belum ada (lihat docs/permintaan-skema.md)". Tulis kebutuhan kolom itu di docs/permintaan-skema.md. Hitung "Broker n/7" dari data yang ada.
5. Kesalahan jaringan atau RLS ditangkap dan ditampilkan sebagai pesan Indonesia di kolom input, tanpa menelan galat. Setiap await di handler diikuti pengecekan mounted.
6. Perbarui uji kebijakan P4: pengecualian penulisan hanya di lib/data/repositories/watchlist_live_repository.dart (nama berkas bisa disesuaikan) dan hanya terhadap tabel 'watchlist'.

KRITERIA SELESAI
- Menambah kode valid yang punya data (misalnya BBRI jika ada di price_history) berhasil dan muncul; menambah "ZZZZ" ditolak dengan pesan resmi; "BCA" ditolak karena bukan 4 huruf.
- Setelah dinonaktifkan, saham hilang dari daftar; baris di database tetap ada dengan is_active=false.
- Uji widget untuk semua cabang validasi di atas memakai repositori tiruan.

CARA TES
Mode live dengan akunmu: tambahkan dan nonaktifkan satu saham yang BUKAN salah satu dari BBCA, CUAN, DOOH, MMIX supaya data produksimu tidak terganggu. Setelah tes, kembalikan keadaan semula (nonaktifkan lagi) dan beri tahu saya baris apa saja yang kamu ubah.

COMMIT
"p07: input manual watchlist, validasi, status riwayat, permintaan backfill".
```

**TITIK BERHENTI P7:** Cek di Supabase (Table Editor) bahwa hanya baris `watchlist` yang berubah dan `user_id` terisi otomatis. Pastikan watchlist produksimu (BBCA, CUAN, DOOH, MMIX) tidak berubah.

---

### P8 · Chart candlestick dengan indikator

```
TUJUAN
Menggambar chart harga harian dengan candlestick, MA, volume, RSI, dan MACD memakai CustomPainter. Harus terasa lancar dengan 5 tahun data.

BACA DULU
docs/fase1/prompt-fase1-build.md Lampiran C.3 (chart) dan C.6 (aturan indikator), docs/fase1/keputusan-implementasi.md bagian 4. Fungsi indikator ada di lib/core/indikator/ (P3).

TUGAS
1. lib/features/utama/chart/: widget ChartHarga yang menerima list PriceBar dan konfigurasi tampilan. Digambar dengan CustomPainter, bukan paket chart (catatan desain di artboard Sistem: supaya candlestick, penanda harga terakhir, dan garis level analisa terkendali penuh). Satu painter per area: harga, volume, RSI, MACD, dengan pembagian tinggi mengikuti Lampiran C.3.
2. Candle: badan dan sumbu; hijau bila close lebih besar dari open, merah bila lebih kecil, abu bila sama. Kotak terpilih tidak boleh mengandalkan warna saja untuk membedakan: tooltip hover menampilkan Tanggal, B/T/R/P (Buka, Tinggi, Rendah, Penutupan), Vol lot, dan ▲▼ perubahan.
3. Indikator: MA20 (amber), MA50 (aksen biru), Volume (batang redup hijau/merah), RSI 14 (ungu, pita 30 sampai 70), MACD 12/26/9 (garis, sinyal, histogram). Tombol toggle tiap indikator (default: MA20, MA50, Volume, RSI, MACD hidup). Utama memakai MACD, bukan Bollinger (PUTUSAN). Bollinger dibuat sebagai opsi yang disembunyikan di Utama dan ditampilkan di Detail (P11); siapkan sekarang saja kodenya.
4. Rentang tampilan: 60H, 90H, 120H (sesuai kanvas) ditambah 1Y (250 bar) sebagai USULAN. Data yang dimuat dan indikator yang dihitung memakai SEMUA bar yang tersedia (maks. sekitar 1.300), supaya MA50 dan MACD benar di tepi kiri jendela; baru dipotong untuk digambar. Cache hasil indikator per kode dan rentang: jangan hitung ulang di setiap build.
5. Sumbu: garis grid 6 baris dengan label harga (IBM Plex Mono 10), label tanggal di bawah, tag harga terakhir berwarna sesuai arah. Harga saham dibulatkan sesuai tick IDX; IHSG 2 desimal.
6. Tag kesegaran di atas chart: "● HARGA SEGAR" atau "◐ HARGA BASI" dan teks "Yahoo · <tanggal> · EOD" dari bar terakhir dan v_price_freshness.
7. Keadaan: memuat (kerangka), kosong (ZyEmptyState "BELUM ADA RIWAYAT"), galat (pesan + coba lagi), data kurang dari yang dibutuhkan indikator (garis indikator tidak digambar di bar yang null; legenda menulis "-").
8. Performa: sasaran 60 fps saat hover dan ganti rentang dengan 1.300 bar. Ukur dengan `flutter run --profile -d windows` dan DevTools; laporkan angka frame time. Kalau tidak bisa mengukur di lingkungan ini, katakan dengan jelas dan sediakan langkah ukur untuk saya. Hindari rebuild seluruh pohon saat mouse bergerak (pisahkan lapisan crosshair dengan RepaintBoundary).
9. Uji: uji painter berbasis golden TIDAK wajib (perbedaan render antar mesin). Wajib: uji unit fungsi pemetaan koordinat (harga ke y, indeks ke x), uji widget bahwa keadaan kosong, galat, dan kurang data tampil benar.

KRITERIA SELESAI
- Chart IHSG dan BBCA tampil dengan 5 indikator; ganti rentang dan saham responsif.
- Legenda memakai "-" untuk indikator yang belum punya nilai.
- Laporan frame time (atau langkah ukur) tersedia.

CARA TES
Mode live: IHSG, BBCA, lalu ganti rentang 60H sampai 1Y. Mode sample: sama. Laporkan hasil.

COMMIT
"p08: chart candlestick (CustomPainter) dengan MA, volume, RSI, MACD".
```

**TITIK BERHENTI P8:** Buka BBCA dengan data 5 tahun dan geser-geser rentang. Kriteria rencana: "membuka 1 saham dengan data 5 tahun terasa lancar". Kalau patah-patah, laporkan sebelum lanjut. Cek visual terhadap artboard Detail (warna garis MA20 amber dan MA50 biru).

---

### P9 · Ringkasan teknikal, aturan "-", dan pemindai watchlist

Sebelum tahap ini: jawab Q10 (volume 0 IHSG) dan baca Q12 (penyesuaian aksi korporasi).

```
TUJUAN
Panel Ringkasan teknikal dan tabel Pemindai watchlist yang dihitung sepenuhnya di aplikasi dari harga harian, dengan aturan data kosong "-".

BACA DULU
docs/fase1/keputusan-implementasi.md bagian 3 dan 4; docs/fase1/prompt-fase1-build.md Lampiran C.3 (daftar baris dan kolom) dan jawaban Q10, Q12 di docs/fase1/jawaban.md.

TUGAS
1. lib/features/utama/teknikal/: provider yang menghitung RingkasanTeknikal dari list PriceBar (memakai fungsi P3). Panel Utama menampilkan 7 baris sesuai kanvas: Tutup vs MA20, MA20 vs MA50, RSI 14, MACD histogram, ATR 14, Volume vs rata² 20h, Support / Resist 20h. Panel Detail (P11) memakai 10 baris; sediakan model yang cukup untuk keduanya (tambah: MACD/sinyal, Bollinger %B).
2. Aturan data kosong: bila bar kurang dari yang dibutuhkan (misal RSI butuh minimal 15 bar, MA50 butuh 50) atau hasilnya NaN/null, tampil "-" dengan warna teks netral. Tidak ada angka pengisi, tidak ada 0 untuk "tidak ada data". Seluruh panel kosong (tidak ada bar) memakai ZyEmptyState. Uji unit: deret 10 bar -> RSI "-", MA50 "-"; deret 100 bar -> semua terisi; bar volume null -> baris volume "-".
3. Warna dan simbol: nilai di atas atau di bawah acuan memakai hijau/merah DAN tanda atau kata (▲ ▼ "di atas MA20"). RSI di atas 70 atau di bawah 30 memakai kata "jenuh beli" atau "jenuh jual" selain warna.
4. Volume 0 pada indeks: ikuti jawaban Q10 (usulan: untuk kode berawalan '^', volume 0 = tidak ada data -> "-"; untuk saham 0 tetap 0). Tulis aturan itu di satu fungsi yang diuji.
5. Catatan aksi korporasi (Q12): bila dua bar berurutan berubah lebih dari 40% (ambang USULAN), tampilkan tag kecil "CEK AKSI KORPORASI" pada panel. Jangan menyesuaikan harga sendiri.
6. Pemindai watchlist (baris 3 Utama): tabel dengan kolom Kode, Tutup, Ubah, RSI 14, Tutup vs MA20, MACD, Vol / rata², Skor ML, Broker, Analisa swing. Baris: IHSG di paling atas lalu saham watchlist aktif. Klik baris memilih saham. Dihitung dari harga harian (pakai 150 bar terakhir per saham, bukan 5 tahun, agar ringan). Kolom Skor ML, Broker, Analisa swing diisi dari repositori masing-masing; selama belum tersedia tampil "-". Keterangan di header: "semua kolom dihitung dari harga harian · klik baris untuk memilih saham" dan tag "FUNDAMENTAL: DITUNDA".
7. Panel Berita dan lainnya tidak disentuh di tahap ini.

KRITERIA SELESAI
- Panel teknikal IHSG dan BBCA menampilkan angka yang konsisten dengan chart (RSI di legenda chart sama dengan panel).
- Semua uji aturan "-" lulus. `flutter test` dan `flutter analyze` bersih.
- Pemindai menampilkan IHSG + 4 saham watchlist tanpa lambat.

CARA TES
Mode live dan mode sample. Tambahkan satu saham baru berstatus "backfill" dan pastikan barisnya tampil "-" bukan 0.

COMMIT
"p09: ringkasan teknikal, aturan '-', pemindai watchlist".
```

**TITIK BERHENTI P9:** Bandingkan RSI dan MACD satu saham dengan TradingView atau Stockbit pada tanggal yang sama. Selisih kecil di awal deret wajar (benih EMA), tetapi di bar akhir seharusnya dekat. Catat selisihnya; ini bahan uji P15.

---

### P10 · Panel ML

Sebelum tahap ini: jawab Q9 (arti "benar").

```
TUJUAN
Panel ML yang selalu menampilkan skor bersama base rate dan rekam jejak nyata, dengan peringatan jujur bahwa sampel kecil. Aplikasi hanya membaca keluaran ML.

BACA DULU
docs/kontrak-data.md bagian 3 sampai 6 (WAJIB, terutama arti prob_up), docs/fase0-temuan.md di repo ML (..\zyStock-machine-learning\docs\fase0-temuan.md, bagian 3, 5, 6), docs/fase1/keputusan-implementasi.md bagian 8, Lampiran C.8, dan jawaban Q9.

CATATAN PENTING (periksa kenyataan, jangan percaya kanvas)
Kanvas menulis "skala 0–1 · 0,50 = netral" dan tag "CONDONG NAIK/TURUN". Kontrak data berbeda: prob_up = peluang harga menyentuh batas ATAS lebih dulu daripada batas bawah dalam horizon_days hari bursa; BUKAN peluang naik. Pembanding adalah base_rate (sekitar 0,27), bukan 0,5. signal bernilai 'peluang' (prob >= base + 0,05), 'risiko' (prob <= base - 0,05), atau 'netral'. Ikuti kontrak, bukan kanvas. Jangan menampilkan 0,50 sebagai garis netral.

TUGAS
1. MlRepository live: untuk saham terpilih ambil ml_prediction terbaru dari model produksi. Tiga model berstatus is_active = true di ml_model (ml-logit-ta-tb10-2026-11-01 horizon 10, ml-ta5-2026-11-06 horizon 5, ml-rev10-2026-11-06 horizon 10). Yang menjadi "model produksi" (PUTUSAN) adalah ml-logit-ta-tb10; pilih berdasarkan awalan versi 'ml-logit-ta-tb10' dan is_active, bukan sekadar horizon. Tulis pemilihan model di satu fungsi dan uji, karena versi berganti tiap retrain (aktivasi manual lewat sql/002_aktifkan_kandidat.sql di repo ML).
2. Panel (lebar 560 di Utama): tag MODEL AKTIF + nama versi, "Horizon 10 hari bursa · diperbarui <tanggal>"; skor ditampilkan sebagai "Peluang menyentuh batas atas lebih dulu: 0,357 vs base 0,272" (angka dari data); label signal (peluang/netral/risiko) dengan simbol dan kata, bukan warna saja; batas atas dan bawah (upper_pct, lower_pct) dalam persen; "Pendorong skor": drivers (4 fitur, kontribusi log-odds) sebagai batang berarah kiri-kanan dengan nama fitur dan nilai. Setiap angka prediksi selalu satu layar dengan base rate dan rekam jejaknya (kriteria selesai Fase 3 di rencana).
3. Rekam jejak live: hitung dari ml_prediction milik model yang sama: jumlah prediksi selesai (outcome_win tidak null), jumlah menang, persen, dan interval Wilson 95% (fungsi P3). Jangan menuliskan "8 dari 15"; per 19 Nov hasilnya berbeda (10 dari 19 untuk ta-tb10 termasuk CBRE) dan akan terus berubah. Tampilkan dengan ZyHonestWarning: "Rekam jejak live: X dari N (P%). Interval 95% sekitar a–b%, jadi belum bisa disimpulkan model ini lebih baik dari tebakan." Kalau N < 30 (ambang USULAN) tambahkan kata "terlalu sedikit". Jika N = 0: "-".
4. Definisi "benar/menang" mengikuti jawaban Q9 (usulan: outcome_win = return bersih setelah biaya 0,4% lebih dari 0). Beri label kolom "Hasil 10H" dan keterangan definisi di bawah tabel.
5. Riwayat prediksi (dipakai di Detail, P11): tabel 6 baris terakhir dengan tanggal, skor, signal, hasil 10H; baris yang belum selesai ditulis "berjalan" (bukan benar/salah).
6. Kandidat (belum aktif): daftar dari ml_model dengan is_active = false atau versi berakhiran '-cand', diberi tag KANDIDAT. Tag GAGAL GATE HANYA bila ada data yang menyatakannya: kolom metrics.gate ada pada ml-ta5 dan ml-rev10 tetapi bentuk isinya belum saya lihat dan model IHSG kandidat hanya punya metrics.folds. Baca bentuk metrics.gate di data sebenarnya (tampilkan JSON di mode debug), jangan mengarang kunci; kalau tidak jelas, tulis "gate: PERLU DICEK" dan jangan tampilkan GAGAL GATE. Tulis keterangan "Aktivasi kandidat manual lewat repo, bukan dari aplikasi ini."
7. ml-rev10: bila ditampilkan, beri label "perkiraan mekanis dari jalur harga 5 hari", bukan "akurasi model" (fase0-temuan bagian 5; AUC 0,79 sebagian besar jarak harga ke batas). Jangan tampilkan angka AUC-nya sebagai bukti kualitas.
8. IHSG: market_signal kosong (0 baris; model ml-ihsg hanya kandidat yang gagal gate). Panel ML IHSG menampilkan "-" untuk semua angka dan keterangan "Belum ada model IHSG yang lolos gate". Saham tanpa prediksi (misalnya baru/tanpa riwayat): "belum ada prediksi" dan alasannya (riwayat kurang), bukan angka.
9. Status panel: kosong bila tak ada prediksi; basi bila trade_date prediksi terbaru tertinggal dari ref_date harga; segar bila sama. Gunakan FreshnessStatus.
10. Bagian peringatan wajib di panel: "Bukan saran investasi." (kontrak: sinyal selalu disertai base_rate dan label itu).
11. Uji: pemilihan model produksi, penghitungan rekam jejak (tabel input kecil), tampilan "-" untuk IHSG, tidak ada tampilan skor tanpa base rate (uji widget yang gagal bila base rate tidak ikut).

KRITERIA SELESAI
- Untuk BBCA panel menampilkan skor dan base rate dari ml_prediction terbaru; rekam jejak dihitung dari data.
- Tidak ada teks "0,50 = netral" di kode panel (uji kebijakan P15 memeriksanya).
- IHSG menampilkan "-" dan keterangan.

CARA TES
Mode live untuk BBCA, MMIX, IHSG. Bandingkan angka dengan query manual di Supabase SQL Editor (saya tidak menjalankannya untukmu dari app).

COMMIT
"p10: panel ML sesuai kontrak (base rate, rekam jejak, kandidat)".
```

**TITIK BERHENTI P10:** Bandingkan satu skor di panel dengan satu baris `ml_prediction` di Supabase. Pastikan tidak ada klaim "model akurat". Kalau tampil "GAGAL GATE" untuk kandidat, tanyakan ke Claude Code dari kolom mana datangnya.

---

### P11 · Detail saham dan broker summary (Semua / Asing)

Sebelum tahap ini: jawab Q5 (sumber data broker). Selama tabel broker kosong, mode live menampilkan "-" dan keterangan; UI tetap dibangun penuh di atas antarmuka dan data contoh.

```
TUJUAN
Halaman Detail saham: chart besar, panel teknikal, ML riwayat, broker summary lengkap dua sisi (Semua/Asing), panel "Broker · net 10 hari", dan berita.

BACA DULU
docs/fase1/keputusan-implementasi.md bagian 5, docs/fase1/prompt-fase1-build.md Lampiran B.6 (broker), C.9 (Detail), jawaban Q5.

TUGAS
1. Halaman /detail/:kode memakai ChartHarga (P8) dengan tinggi besar dan tombol Bollinger aktif di sini, kolom pencarian "Cari kode" + tombol "Buka" di atas chart. Aturan buka: kode harus 4 huruf; kalau tidak ada data harga Yahoo di zyStock, tampilkan pesanTidakAdaData. Semua saham yang punya data harga bisa dibuka, termasuk bukan watchlist (PUTUSAN). Baris tab cepat di atas chart berisi watchlist + IHSG.
2. Tata letak (kanvas): baris 1 tinggi 860 px: chart (fleksibel) + kolom kanan 396 px berisi panel Teknikal (10 baris, tinggi 268) dan panel Broker summary. Baris 2 tinggi 330 px: Berita (fleksibel) | ML · riwayat prediksi (420) | Broker · net 10 hari (420).
3. Broker summary: header "Broker summary · Stockbit" dengan tag tanggal data dan kesegaran; baris tag kualitas (kelengkapan broker, total beli = total jual, net asing). Tombol toggle "Semua broker" / "Asing" (aria-pressed setara). Tabel dua sisi (Beli dan Jual): kolom kode broker, Net lot, Rata² harga; bisa digulir; baris penutup "Net semua (beli − jual)" pada mode Semua dan "Net asing" pada mode Asing. Kode broker asing diberi warna ungu DAN dibedakan dengan tag atau huruf (bukan warna saja).
4. Rumus "net semua" dihitung oleh fungsi Python milik Ikhsan (PUTUSAN). Aplikasi TIDAK menghitung ulang rumusnya; ia hanya menampilkan hasil. Bentuk datanya belum ada (Q5): buat antarmuka BrokerRepository.ringkasan(kode, tanggal) -> BrokerRingkasan? yang mengembalikan data siap tampil (baris beli, baris jual, netSemua, netAsing, status kualitas, seri net 10 hari). Implementasi live sementara membaca broker_daily dan mengembalikan null bila kosong; implementasi contoh memakai data deterministik. Jangan menghitung "net semua" dari broker_daily di klien untuk sekadar mengisi angka.
5. Keadaan broker (semuanya harus ada): lengkap, sebagian ("7/10 broker terbaca"; baris tak terbaca ditulis "-", bukan 0), basi (diredupkan, tag "tertinggal N hari bursa"), kosong (watchlist broker tapi data belum masuk: "Koleksi dimulai ulang 18 Nov 2026"), dan bukan watchlist broker (tampilan SAMA, kolom diisi "-", keterangan "Saham ini tidak ada di watchlist broker..." sesuai PUTUSAN). Tiga cek kualitas (tanggal terbaru, kelengkapan baris, total beli = total jual) ditampilkan sebagai tag jika datanya ada; ini masih USULAN, jangan menyebutnya final.
6. Panel "Broker · net 10 hari": dua grafik batang bertumpuk tanpa tombol; atas = net semua broker, bawah = net broker asing; batang hijau/merah dengan penanda arah di label atau tooltip; hari yang datanya belum lengkap digambar batang kosong (outline), bukan net 0; hari yang hilang digambar garis datar abu dengan keterangan "tidak ada data, bukan net 0".
7. Panel teknikal Detail memakai RingkasanTeknikal (P9) dengan 10 baris. Panel ML riwayat memakai hasil P10. Panel Berita memakai BeritaRepository (P13); sampai P13 selesai tampilkan ZyEmptyState dengan tag FASE BERIKUTNYA.
8. Status kesegaran di bar status mengikuti saham terbuka.
9. Uji widget untuk lima keadaan broker, toggle Semua/Asing, pesan tolak kode tak dikenal, "-" untuk bukan watchlist broker.

KRITERIA SELESAI
- Mode sample: semua lima keadaan broker bisa dilihat (sediakan pemilih keadaan di mode debug).
- Mode live: BBCA tampil "BELUM ADA DATA" dengan keterangan yang benar karena broker_daily kosong; saham bukan watchlist broker tampilannya sama, kolom "-".
- Tidak ada nama kolom broker yang dikarang di luar Lampiran B.6.

CARA TES
Mode sample dan live. Buka BBCA, BBRI (jika ada datanya), dan kode palsu "ZZZZ".

COMMIT
"p11: halaman detail, broker summary semua/asing, net 10 hari".
```

**TITIK BERHENTI P11:** Bandingkan dengan artboard "Detail saham" (kolom kanan 396 px, baris 2 tiga panel). Putuskan Q5 bersama thread ML kapan data broker mulai terisi. Aplikasi tidak akan salah menampilkan 0 selama "-" dipakai.

---

### P12 · Analisa swing dengan tombol salin

Sebelum tahap ini: baca Q6 dan Q7. Aplikasi hanya menyalin kalimat; analisa dijalankan manual di Claude Code oleh Ikhsan (PUTUSAN).

```
TUJUAN
Halaman Analisa swing dan panel ringkas di Utama: daftar saham, pemeriksaan data sebelum jalan, tombol yang MENYALIN kalimat permintaan ke clipboard, tampilan hasil analisa, donat hasil selesai, dan riwayat.

BACA DULU
docs/fase1/keputusan-implementasi.md bagian 6, docs/fase1/prompt-fase1-build.md Lampiran C.10 (swing), Q6 dan Q7 di bagian 3, lib/core/swing/ (P3).

TUGAS
1. Halaman /swing/:kode, tiga kolom: daftar saham 300 px (kolom cari + tombol Pilih, tiap baris: kode, umur analisa, tag), tengah (Minta analisa + Hasil analisa), kanan 360 px (donat Hasil analisa selesai + Riwayat bergulir).
2. Aturan saham: semua yang punya data harga di zyStock bisa dianalisa, termasuk yang bukan watchlist broker; selain itu ditolak. Pesan tolak: "<KODE> belum ada datanya di zyStock, jadi belum bisa dianalisa. Tambahkan dulu ke watchlist di layar Utama; data Yahoo akan diambil." Kode tidak 4 huruf: "Kode IDX harus 4 huruf."
3. "Pemeriksaan data sebelum jalan": baris centang untuk Harga (Yahoo, tanggal, kesegaran), Skor ML (tersedia atau tidak), Broker summary (lengkap / sebagian dan diabaikan / kosong / bukan watchlist broker, tak masalah), Berita (dimatikan, dilewati), Fundamental (ditunda, dilewati). Isi dari data nyata; bukan teks tetap.
4. Tombol utama "Salin permintaan analisa": menyalin kalimat dari bangunKalimatPermintaan(kode, tanggalPenutupan) memakai Clipboard.setData (Flutter services). Setelah itu tampilkan kartu "MENUNGGU · MANUAL" berisi kalimat itu dan pesan "Tersalin ke clipboard ✓" (hijau + simbol ✓); bila gagal: "Gagal menyalin. Blok teks di atas lalu Ctrl+C." Teks di bawah tombol: "Tombol ini tidak memanggil Claude secara langsung. Ia menyalin kalimat permintaan; kamu yang menjalankannya." Tanggal dalam kalimat = tanggal penutupan data terakhir (ref_date), bukan jam komputer. Tombol "Simulasikan hasil masuk" hanya ada di mode sample.
5. Status permintaan hanya disimpan di memori aplikasi dan disetel ulang bila hasil analisa baru terbaca. Aplikasi TIDAK menulis permintaan ke database (Q6/TERBUKA: apakah tombol sebaiknya juga mencatat permintaan; sekarang tidak).
6. Hasil analisa (SwingRepository): implementasi live sementara hanya bisa membaca analysis_result (tidak punya level, Q6) sehingga mengembalikan "belum ada analisa" untuk semua; JANGAN menafsirkan teks kondisi/technical_note menjadi level harga. Seluruh tampilan hasil dibangun penuh di atas data contoh: kartu Keyakinan Claude (5 tingkat: Rendah, Rendah–sedang, Sedang, Sedang–tinggi, Tinggi, tampil "· n/5" dengan 5 segmen), Zona entry (dua kolom angka), Stop loss, TP 1, TP 2, R : R (TP1 / TP2) dari hitungRR, bias (▲ BIAS NAIK atau ◆ MENUNGGU KONFIRMASI), tanggal analisa, kotak peringatan umur analisa ("Harga bergerak ±x% sejak analisa (N hari bursa). Cek ulang level..."), chart 45 hari dengan zona dan garis SL/TP, "Dasar argumen" (tag sumber TEKNIKAL / ML / BROKER / KONTEKS), "Batal bila", dan keterangan: "Skenario, bukan saran investasi. Fundamental dan berita tidak dipakai; keputusan tetap di kamu. Keyakinan dilaporkan Claude sendiri dan belum terkalibrasi; nilainya baru berarti setelah dicocokkan dengan hasil nyata di riwayat."
7. Zona entry, SL, TP1, TP2 bisa diubah di aplikasi: R:R ikut berubah; bila nilai berbeda dari saran Claude tampil tag amber DISESUAIKAN dan tombol "Setel ulang ke saran Claude". Validasi: angka saja (titik atau koma desimal), SL harus di bawah entry (R:R menampilkan "SL harus di bawah entry"). Penyimpanan perubahan: hanya di memori (Q6, belum diputuskan); catat di docs/permintaan-skema.md.
8. Donat dan riwayat: hitung dari daftar hasil; hanya analisa SELESAI yang dihitung (TP1 tercapai, TP2 tercapai, Sideways, Cut loss); yang berjalan disebut terpisah ("N analisa masih berjalan dan belum dihitung"). Definisi selesai dan hasil (kena TP, kena SL, kedaluwarsa 10 hari bursa = Sideways) adalah USULAN, tulis begitu di UI. Tampilkan "n = N" dengan kotak peringatan bahwa n kecil (ambang USULAN: n < 30). Riwayat: tabel Tanggal, Kode, Bias, Hasil, bergulir. Di mode live tanpa data: donat menampilkan "-" dan ZyEmptyState, bukan lingkaran kosong berangka 0.
9. Panel ringkas di Utama (kolom kanan baris 1, lebar 370): judul "Analisa swing · Claude" + kode + tag MANUAL, bias, tanggal analisa, baris level (zona, SL, TP1, TP2, R:R) atau status "Belum ada analisa", donat ringkas, kalimat permintaan, tombol "Salin permintaan analisa swing", tautan "Buka" ke halaman /swing/:kode.
10. Uji: pembangun kalimat, validasi kode, R:R pada penyuntingan, DISESUAIKAN muncul dan hilang, donat tidak menghitung analisa berjalan, "-" saat kosong. Uji widget tombol salin dengan clipboard tiruan (mock channel 'flutter/platform').

KRITERIA SELESAI
- Menekan tombol menyalin kalimat yang benar (tempel di Notepad dan periksa). Tidak ada panggilan jaringan ke Claude.
- Mode sample menampilkan seluruh hasil dan donat; mode live menampilkan "Belum ada analisa" yang jujur.

CARA TES
Mode sample dan live. Tempel kalimat hasil salinan ke editor teks dan baca.

COMMIT
"p12: analisa swing (salin permintaan, hasil, donat, riwayat)".
```

**TITIK BERHENTI P12:** Tempel kalimat ke Notepad. Pertimbangkan Q7: apakah kalimat itu menunjuk target simpan yang benar. Catat kebutuhan skema di `docs/permintaan-skema.md` untuk dibawa ke thread ML.

---

### P13 · Halaman Berita (status dimatikan dan belum dinilai)

Pengambilan berita dimatikan sejak `market-ml` v7 dan `market_news` kosong. Tahap ini membangun UI penuh dan status yang jujur.

```
TUJUAN
Halaman Berita lengkap dan panel Berita di Utama dan Detail, dengan keadaan nyata saat ini (dimatikan), dan penanda "belum dinilai" yang tidak terbaca sebagai netral.

BACA DULU
docs/fase1/keputusan-implementasi.md bagian 7, docs/fase1/prompt-fase1-build.md Lampiran C.11 (Berita) dan Q8.

TUGAS
1. BeritaRepository: implementasi live membaca market_news dengan kolom yang ADA (url, title, source, published_at, query, sentiment, topics, fetched_at). Karena tidak ada kolom kode saham, cuplikan, label, ringkasan AI, nama model, versi prompt (Q8), pemetaan ke NewsItem mengisinya null; konversi `sentiment` numerik menjadi label HANYA jika kamu bisa menunjukkan aturan konversinya di dokumentasi; kalau tidak, label = belumDinilai. Tulis kebutuhan skema di docs/permintaan-skema.md (kode saham per berita, cuplikan, label, ringkasan, model, versi prompt, waktu penilaian).
2. Status "dimatikan" tidak bisa diturunkan dari database (tidak ada kolom penanda). Buat konstanta konfigurasi satu tempat (lib/core/config/fitur.dart): `beritaDinyalakan = false` (USULAN) yang membuat semua panel berita menampilkan status dimatikan; bila true dan tabel kosong, statusnya kosong; bila ada baris, segar/basi berdasar waktu pengambilan terakhir. Jelaskan pilihan ini di docs/arsitektur.md.
3. Halaman /berita (kanvas): tiga kolom di baris 1 (tinggi 640): Filter 290 px (Saham: Semua, IHSG, watchlist, kolom "Kode lain"; Sentimen: Semua, ▲ Positif, ▼ Negatif, ◆ Netral, ? Belum dinilai; Periode: 1H, 3H, 7H, 14H hari bursa; Sumber: Semua, Google News, CNBC), Feed (tabel Terbit WIB, Judul · sumber, Saham, Sentimen; baris bisa dipilih dengan keyboard), Pratinjau 420 px. Baris 2 (tinggi 322): "Sentimen 7 hari · IHSG & watchlist" (jumlah berita, bukan skor, tag SEDIKIT bila n < 5, KOSONG bila 0), "Berita per hari · 14 hari bursa" (hari tanpa berita KOSONG, bukan 0; PUTUSAN), "Kualitas & kesegaran".
4. Berita pasar umum diberi kode IHSG dan ada di filter IHSG. Tidak ada tab "tanpa kode saham" (PUTUSAN). Berita yang tak menyebut kode: kolom saham "-".
5. Penanda sentimen: ▲ positif (hijau), ▼ negatif (merah), ◆ netral (abu), dan "? belum dinilai" dengan garis putus-putus (tanpa isi warna) supaya tidak terbaca netral (PUTUSAN, OK Ikhsan 18 Nov 2026). Kalau pemanggilan AI gagal atau kena batas laju, berita tetap muncul dengan tag ini; tautan sumber selalu bisa dibuka.
6. Pratinjau: judul, sumber, waktu WIB, kode saham, tag sentimen, kotak CUPLIKAN RSS (hanya bila ada; isi artikel tidak disalin), kotak RINGKASAN AI dengan tag "USULAN · MODEL AI" HANYA bila ada ringkasan (tersimpan bersama nama model, versi prompt, waktu), tombol "Buka di situs sumber ↗", dan "Harga di sekitar berita" (sparkline dengan penanda tanggal berita + dua baris perubahan) dengan keterangan wajib: "Hanya urutan waktu. Ini bukan bukti bahwa berita yang menggerakkan harga." Berita tanpa kode saham: "tidak ada harga yang dikaitkan".
7. Keamanan tautan: URL berasal dari data yang tidak tepercaya. Buka hanya bila skemanya http atau https; selain itu nonaktifkan tombol dengan pesan. Buka lewat url_launcher di browser sistem (mode eksternal). Jangan membuat WebView.
8. Panel Berita di Utama dan Detail: 5 berita terbaru untuk saham terpilih (hari bursa terbaru), tautan "Lihat semua →" ke /berita?saham=KODE. Kosong: "Tidak ada berita yang menyebut KODE dalam 7 hari bursa terakhir. Kosong berarti tidak ada yang terambil, bukan berarti tidak ada kabar." Dimatikan: "Pengambilan berita dimatikan. Data dikosongkan 18 Nov 2026; tidak ada angka pengisi."
9. Tag "JUDUL CONTOH" hanya di mode sample. Mode sample memakai generator berita deterministik (sebaran ▲ ▼ ◆ ? dan sumber GN/CNBC) termasuk kasus "belum dinilai".
10. Uji: tombol dan filter, tag "belum dinilai" berbeda dari netral, validasi skema tautan (javascript: dan file: ditolak), hari tanpa berita kosong bukan 0, panel Utama memakai 5 item, keadaan dimatikan.

KRITERIA SELESAI
- Mode live: semua panel berita menampilkan "dimatikan" tanpa error. Mode sample: filter, pratinjau, dan "? belum dinilai" bekerja.
- Kode tidak memanggil Google News, CNBC, Gemini, atau Anthropic.

CARA TES
Mode sample dan live. Coba filter Sentimen "? Belum dinilai".

COMMIT
"p13: halaman berita, status dimatikan, belum dinilai, tautan aman".
```

**TITIK BERHENTI P13:** Bandingkan dengan artboard "Berita". Pastikan tag "? belum dinilai" jelas berbeda dari "◆ netral". Pipeline berita sebenarnya (Gemini tier gratis, Q8) dikerjakan di thread lain; Gemini API key belum dicek apakah bisa dibuat dengan akunmu.

---

### P14 · Indikator kesegaran data

```
TUJUAN
Bar status dan tag kesegaran yang jujur dan konsisten di semua panel, memakai satu enum dan satu aturan.

BACA DULU
docs/fase1/keputusan-implementasi.md bagian 3, docs/fase1/prompt-fase1-build.md Lampiran C.4 dan C.12, docs/kontrak-data.md bagian 1 (v_price_freshness).

TUGAS
1. lib/core/status/: kembangkan FreshnessStatus (segar, sebagian, basi, kosong, dimatikan). Buat kelas SumberStatus {status, tanggalData, keterangan} dan provider per sumber:
   - Harga: dari v_price_freshness untuk saham terpilih dan ref_date. segar bila last_date = ref_date; basi bila tertinggal; kosong bila tak ada bar. Selain itu tampilkan "tertinggal N hari bursa" (selisih hari kerja antara last_date dan ref_date).
   - Kesegaran global: bandingkan ref_date dengan hari bursa terakhir yang SEHARUSNYA (hari kerja terakhir sebelum hari ini WIB, dengan pembatas jam 20:00 WIB karena cron harian; kalender libur BEI belum ada -> tulis catatan "libur bursa tidak diperhitungkan" dan tandai PERLU DICEK). Jangan menandai basi bila selisihnya hanya akhir pekan.
   - ML: dari trade_date prediksi terbaru vs ref_date.
   - Broker: kosong/sebagian/basi/segar sesuai antarmuka broker (P11); saat ini kosong.
   - Berita: dimatikan (dari konfigurasi fitur, P13).
   - Analisa Claude: tanggal analisa terakhir; saat ini kosong (live) karena tidak ada skema (Q6).
2. Bar status bawah: "KESEGARAN DATA" + lima penanda dengan bentuk ● ◐ ○ dan kata, misalnya "● Harga · Yahoo · 17 Nov", "● ML · 17 Nov 20:00", "◐ Broker · sebagian", "○ Berita · dimatikan", "◐ Analisa Claude · terakhir 14 Nov". Warna bukan satu-satunya penanda.
3. Aturan dua arah: SETIAP panel (chart, teknikal, ML, broker, analisa swing, berita) memiliki ZyStatusTag atau penjelasan setara untuk lima status. Buat uji widget "panel_status_test" yang mengiterasi semua panel dan semua lima status dan memastikan tidak ada yang crash atau tampil kosong tanpa penjelasan.
4. Tabel yang basi diredupkan (opacity), bukan disembunyikan; tag menyebut tertinggal berapa hari bursa.
5. Simbol makro dan saham berbeda: simbol makro AS wajar "terlambat" 1 hari; aturannya ada di pemetaan P3, jangan membuat aturan baru.
6. Uji: pemetaan status dari baris v_price_freshness (segar/terlambat/basi, is_macro), "hanya akhir pekan bukan basi", format tanggal Indonesia.

KRITERIA SELESAI
- Bar status mencerminkan kenyataan: Harga ●/◐ sesuai data, Berita ○ dimatikan, Broker ○ kosong, Analisa Claude ○ kosong (mode live).
- uji panel_status_test hijau.

CARA TES
Mode live. Bandingkan status Harga dengan v_price_freshness untuk satu saham basi (misalnya satu dari 59 saham lama bila bisa dibuka).

COMMIT
"p14: kesegaran data (enum tunggal, bar status, uji panel)".
```

**TITIK BERHENTI P14:** Buka satu saham lama (dari 59 yang tidak di-ingest, misalnya AALI) untuk melihat tag basi. Pastikan tidak ada panel yang kosong tanpa kata penjelas.

---

### P15 · Tes menyeluruh dan uji kebocoran kunci

```
TUJUAN
Memastikan kebenaran angka, kepatuhan terhadap PUTUSAN, dan tidak ada rahasia di kode.

BACA DULU
CLAUDE.md, docs/fase1/prompt-fase1-build.md bagian 2.3 dan Lampiran A.

TUGAS
1. Uji kebijakan di test/kebijakan/ yang memindai lib/, tool/, scripts/, windows/, pubspec.yaml, env/app.example.json, dan test/fixtures/ (JANGAN memindai docs/, CLAUDE.md, README.md, dan berkas uji kebijakan itu sendiri, karena dokumen itu sah menyebut kata terlarang sebagai larangan). Gagal bila ada:
   - "service_role", "sk-ant-", "AIza" (awalan kunci Google), "GEMINI_API_KEY", "ANTHROPIC_API_KEY", "eyJ" (awalan JWT; harus nol karena kita memakai kunci sb_publishable_, bukan JWT anon), kata sandi terpampang.
   - Domain pemanggilan data langsung di kode Dart (lib/ saja): query1.finance.yahoo.com, query2.finance.yahoo.com, news.google.com/rss, cnbcindonesia.com/rss, generativelanguage.googleapis.com, api.anthropic.com. Data berita contoh di test/fixtures boleh memuat tautan sumber contoh.
   - Pemanggilan tulis ke Supabase di luar pengecualian watchlist.
   - Teks "0,50 = netral" atau "0,5 = netral" di lib/features/, dan angka rekam jejak hardcode "8 dari 15" di lib/.
2. Uji aturan "-": satu uji pusat yang menjalankan semua pemformat dengan null, NaN, infinity, 0, dan angka biasa.
3. Uji acuan indikator: bandingkan hasil fungsi P3 terhadap nilai acuan INDEPENDEN pada 3 tanggal sampel untuk satu saham (kriteria rencana Fase 1). Acuan yang tersedia di Supabase: tabel teknikal_terminal_daily memuat MACD (macd_line, macd_signal, macd_hist) dan stoch_k/stoch_d hasil pembacaan dari terminal Stockbit untuk BBCA, CUAN, DOOH, MMIX (9 hari: 4 sampai 17 Nov 2026). Mintalah saya menjalankan di SQL Editor:
   select ticker, trade_date, close_price, macd_line, macd_signal, macd_hist from teknikal_terminal_daily where ticker='BBCA' order by trade_date;
   lalu saya tempel hasilnya ke test/fixtures/acuan_stockbit.json. Pilih 3 tanggal. Jangan mengarang nilai. Catat selisih dan jelaskan sumbernya (parameter Stockbit bisa berbeda dari 12/26/9; benih EMA berpengaruh). Jika selisih lebih dari toleransi yang masuk akal, laporkan dan jangan melonggarkan toleransi diam-diam.
4. Uji integrasi tipis tanpa jaringan: ProviderScope dengan repositori contoh, jalankan alur: buka Utama (IHSG pertama) -> pilih BBCA -> buka Detail -> salin permintaan swing -> buka Berita. Tidak boleh ada exception.
5. Jalankan `flutter analyze`, `flutter test --coverage`, dan laporkan cakupan untuk lib/core/ (target USULAN: lebih dari 85% untuk lib/core/, tanpa target untuk UI).
6. Jalankan pemindaian manual pada hasil build (P16 akan mengulang): `flutter build windows --release --dart-define-from-file=env/app.json` lalu cari string terlarang di folder build/windows/x64/runner/Release (kunci publishable memang akan ada; yang lain tidak). Laporkan apa yang ditemukan.
7. Laporan: tulis docs/hasil-tes-fase1.md berisi jumlah uji, hasil, selisih indikator, cakupan, dan daftar temuan (nama dan keparahan).

KRITERIA SELESAI
- Semua uji hijau. Laporan hasil tes tersimpan. Tidak ada string terlarang.
- Selisih indikator terhadap acuan tercatat jujur.

CARA TES
`flutter test` dan `flutter analyze`; tampilkan ringkasan.

COMMIT
"p15: uji kebijakan, uji acuan indikator, laporan tes".
```

**TITIK BERHENTI P15:** Baca `docs/hasil-tes-fase1.md`. Perhatikan selisih indikator; kalau besar, kemungkinan perbedaan parameter atau benih EMA, bukan bug otomatis. Jangan lanjut kalau ada temuan keparahan tinggi yang belum dijelaskan.

---

### P16 · Build Windows dan checklist akhir

```
TUJUAN
Build rilis Windows yang bisa diulang dengan satu perintah, dan pemeriksaan akhir terhadap semua PUTUSAN.

BACA DULU
CLAUDE.md, docs/hasil-tes-fase1.md, docs/fase1/prompt-fase1-build.md Lampiran A dan bagian 5 (checklist akhir).

TUGAS
1. scripts/build_windows.ps1: skrip PowerShell satu perintah yang (a) memeriksa env/app.json ada dan berisi dua kunci tak kosong, (b) menjalankan flutter pub get, flutter analyze, flutter test, (c) flutter build windows --release --dart-define-from-file=env/app.json, (d) menyalin hasil dari build/windows/x64/runner/Release ke dist/zyStock-<tanggal>/ dan membuat zyStock-<tanggal>.zip, (e) mencetak ukuran dan lokasi. Berhenti dengan pesan jelas pada kegagalan langkah mana pun. Jangan mencetak isi env/app.json. Tambahkan dist/ ke .gitignore.
2. Jalankan skrip itu. Jalankan .exe hasilnya (di luar `flutter run`) dan pastikan login dan layar Utama berfungsi dari folder dist. Catat apakah dibutuhkan runtime Visual C++ di komputer lain (jelaskan; jangan menyimpulkan tanpa uji; kalau tidak bisa diuji, katakan).
3. Jalankan pemindaian string terlarang pada folder dist (seperti P15 langkah 6). Laporkan.
4. Tulis README.md repo: cara menyiapkan lingkungan (ringkas), cara menjalankan (live dan sample), cara build, struktur folder, daftar yang belum ada (Q3 sampai Q8: tombol B, backfill, data broker, hasil swing, pipeline berita), dan catatan lisensi data (Q13: riset pribadi non-komersial; bila dibagikan, izin Yahoo dan Stockbit harus dicek ulang). Singkat; tautkan docs/.
5. Tulis docs/fase1/checklist-akhir.md dengan tabel PUTUSAN dari docs/fase1/keputusan-implementasi.md dan status tiap butir: Terpenuhi / Sebagian / Belum, bukti (berkas atau uji), dan catatan. Jujur: bila sebuah butir hanya terpenuhi di mode contoh, tulis Sebagian.
6. Push branch fase1/build ke origin dan buka pull request DRAFT ke branch default dengan ringkasan, tautan ke checklist-akhir.md, dan daftar hal yang belum ada. Jangan merge.

KRITERIA SELESAI
- `scripts\build_windows.ps1` berjalan dari awal sampai akhir; .exe berjalan.
- checklist-akhir.md ada dan jujur. PR draft terbuka.

CARA TES
Jalankan dari PowerShell: powershell -ExecutionPolicy Bypass -File scripts\build_windows.ps1 . Lalu buka .exe dari dist.

COMMIT
"p16: build windows satu perintah, README, checklist akhir".
```

**TITIK BERHENTI P16:** Jalankan `.exe` dari folder `dist`. Baca `checklist-akhir.md`; setiap "Sebagian" atau "Belum" adalah pekerjaan fase berikutnya, bukan kegagalan. Periksa PR draft sebelum merge.

---

## 5. Checklist akhir Fase 1 (untuk kamu)

Kriteria selesai dari rencana: aplikasi berjalan di Windows, membuka 1 saham dengan data 5 tahun terasa lancar, dan indikatornya cocok dengan acuan untuk 3 tanggal sampel. Ditambah semua PUTUSAN di bawah.

| Butir | PUTUSAN / sumber | Bukti |
|---|---|---|
| Flutter desktop Windows | keputusan 1 | `.exe` di `dist/` |
| App hanya membaca Supabase; tidak memanggil Yahoo, Google News, AI | keputusan 1 | uji kebijakan P15 |
| Hanya kunci publishable di app; tidak ada `service_role`, Gemini, Claude di repo | keputusan 2 | pemindaian P15 dan P16 |
| Data kosong "-", 0 tetap 0, berita kosong bukan 0 | keputusan 3 | uji aturan "-" |
| Warna bukan satu-satunya penanda (▲▼, tag teks) | keputusan 3 | uji widget, tinjau visual |
| Angka Indonesia (titik, koma, "−"), tick IDX | keputusan 3 | uji format, uji tick (Q11 PERLU DICEK) |
| Scrollbar tersembunyi, area tetap bisa digulir | keputusan 3 | tinjau visual |
| Dibuka di IHSG; IHSG tersemat hanya di app | keputusan 4 | uji widget watchlist |
| Panel mengikuti saham terpilih; tata letak Utama (3 baris) | keputusan 4 | tinjau terhadap kanvas |
| Utama memakai MACD; Detail punya Bollinger | keputusan 4 | tinjau |
| Broker summary dua sisi, Semua/Asing, net semua dan net asing, net 10 hari | keputusan 5 | mode sample; live "-" (Q5) |
| Saham di luar watchlist broker: tampilan sama, kolom "-" | keputusan 5 | uji widget |
| Tombol swing menyalin kalimat, tidak memanggil Claude | keputusan 6 | uji clipboard |
| Keyakinan 5 tingkat, zona bisa diubah, DISESUAIKAN, donat hanya analisa selesai | keputusan 6 | mode sample; live "-" (Q6) |
| Berita: dimatikan dan "? belum dinilai" (garis putus-putus) | keputusan 7 | uji widget |
| ML: model produksi `ml-logit-ta-tb10`; rekam jejak dengan peringatan; kandidat tidak aktif | keputusan 8 | tinjau panel |
| Satu enum status; panel punya kosong, sebagian, basi | keputusan 3 (USULAN) | uji panel_status_test |

Yang SENGAJA belum ada di Fase 1 (butuh keputusan atau pekerjaan di thread lain): penyimpanan tanda B, pemicu backfill, data broker dan fungsi "net semua", skema hasil swing dan penyimpanan zona, pipeline berita (Gemini tier gratis, key belum dicek), menjalankan Claude Code dari tombol (OAuth; ketentuan layanan belum diperiksa), macOS, fundamental.

---

## Lampiran A. Aturan tegas (ringkasan PUTUSAN dan batas)

1. Platform Windows dulu. macOS nanti lewat GitHub Actions; hindari kode khusus Windows yang tidak perlu (path pakai paket `path`).
2. ML dan pengambilan data di server (Supabase Edge Function + cron). Aplikasi membaca keluarannya. Pengujian ML di thread ML.
3. Harga Yahoo, data akhir hari. Saham yang boleh dibuka dan dianalisa swing: yang punya data harga di zyStock; selain itu ditolak dengan "KODE belum ada datanya di zyStock (harus ada dari Yahoo)."
4. Aplikasi tidak memanggil Yahoo, Google News, atau API AI. Semua lewat Supabase.
5. Aplikasi hanya memegang publishable key + sesi login pengguna. Tidak ada `service_role`, kunci Gemini, kunci Claude di repo, aplikasi, atau dokumen. `.env` dan `env/app.json` masuk `.gitignore`.
6. Data kosong = "-". Tidak pernah 0 untuk "tidak ada data". Hari tanpa berita kosong.
7. Naik/turun disertai ▲▼ dan kata; status dengan tag teks.
8. Format Indonesia: titik ribuan, koma desimal, "−". Harga mengikuti tick IDX.
9. Scrollbar tersembunyi, area tetap bisa digulir.
10. IHSG di atas watchlist, hanya di aplikasi, tidak masuk tabel `watchlist`; layar pertama.
11. Watchlist broker maksimal 7; saham baru butuh backfill 5 tahun.
12. Jangan hapus data analisa swing, ML, dan `broker_group` di Supabase.
13. Rumus "net semua" dari fungsi Python milikmu. Aplikasi hanya menampilkan.
14. Data Stockbit: riset pribadi non-komersial; jangan dipublikasikan.
15. Tombol swing menyalin kalimat; tidak memanggil Claude.
16. Berita gagal dinilai = tag "? belum dinilai", bukan netral dan bukan angka.
17. Kandidat ML (`-cand`) tidak aktif; aktivasi manual lewat `sql/002_aktifkan_kandidat.sql` di repo ML, bukan dari aplikasi.
18. Perubahan skema Supabase tidak dikerjakan di repo aplikasi.

## Lampiran B. Peta tabel ke layar dan kolom (dari kontrak data v0.1 dan pengecekan 19 Nov 2026)

Sumber: `docs/kontrak-data.md` (repo ML, branch `fase0/import-v7-kontrak-data`) dan `list_tables` Supabase 19 Nov 2026. Kolom yang tidak ada di sumber ditandai.

Semua tabel di bawah dibaca dengan role `authenticated` (butuh login). Kebijakan RLS saat ini: tabel milik pengguna `ALL` untuk pemilik (`user_id = auth.uid()`); `price_history`, `ml_model`, `market_signal`, `market_news`, `broker_master` `SELECT` untuk semua pengguna login.

**B.1 `price_history`** (SELECT semua login). Kunci `(ticker, trade_date)`. Kolom: `ticker`, `trade_date`, `open_price`, `high_price`, `low_price`, `close_price` (numeric), `volume` (bigint, LEMBAR), `source` (`yahoo`), `fetched_at`. IHSG: ticker `^JKSE` (2.425 bar, terakhir 18 Nov 2026 per pengecekan; 9 bar bervolume 0). Simbol makro memakai kode Yahoo (`^GSPC`, `BZ=F`, `IDR=X`, `DX-Y.NYB`, `^TNX`, `GC=F`, `^HSI`, `^VIX`, `EIDO`, `EEM`). Hanya 44 saham universe, saham watchlist aktif, dan 11 simbol makro diperbarui harian; 59 saham lama basi (diabaikan, PUTUSAN thread ML). Penyesuaian split/dividen belum diverifikasi.

**B.2 `v_price_freshness`** (view, `security_invoker`). Kolom: `ticker`, `is_macro`, `last_date`, `ref_date`, `lag_days`, `n_bars`, `status` (`segar` | `terlambat` | `basi`). `ref_date` = hari bursa terbaru di antara saham IDX.

**B.3 `watchlist`** (pemilik). Kolom: `id`, `user_id`, `ticker` (huruf besar, ada check), `is_active`, `note`, `created_at`. Watchlist aktif sekarang: BBCA, CUAN, DOOH, MMIX. TIDAK ada kolom penanda broker (Q3).

**B.4 ML.**
- `ml_prediction` (pemilik): `id`, `user_id`, `ticker`, `trade_date`, `model_version`, `horizon_days`, `prob_up`, `base_rate`, `signal` (`peluang`|`netral`|`risiko`), `upper_pct`, `lower_pct`, `close_price`, `drivers` (jsonb: `{feature, value, contribution}`), `created_at`, `outcome_date`, `outcome_entry`, `outcome_exit`, `outcome_ret_net`, `outcome_win`, `outcome_hit_upper`, `outcome_checked_at`. Probabilitas pecahan 0-1.
- `ml_cycle` (pemilik): kolom utama `cycle_start`, `close0`, `model10`, `prob10`, `base10`, `signal10`, `upper10`, `lower10`, `model5`, `prob5`, `base5`, `signal5`, `upper5`, `lower5`, `rev_*`, `out5_*`, `out10_*`, `drivers5`. Hanya 5 siklus (mulai 5 Nov), siklus baru menunggu retrain mingguan. Jangan tampilkan `rev_prob` sebagai akurasi.
- `ml_model` (SELECT semua login): `version`, `trained_at`, `horizon_days`, `barrier_k`, `features`, `params` (JANGAN dibaca), `metrics` (jsonb; kunci yang terlihat: `folds`, `backtest`, `gate`), `universe`, `is_active`. Tiga model `is_active = true`: `ml-logit-ta-tb10-2026-11-01` (produksi), `ml-ta5-2026-11-06`, `ml-rev10-2026-11-06`. Kandidat IHSG: `ml-ihsg-tb5-2026-10-31-cand` (tidak aktif).
- `market_signal` (SELECT semua login): 0 baris. Kolom `trade_date`, `model_version`, `horizon_days`, `prob_up`, `base_up`, `prob_down`, `base_down`, `kondisi`, `upper_pct`, `lower_pct`, `close_price`, `drivers`, `news_*`, `note`, `created_at`. Anggap boleh kosong.
- `ml_vol` (pemilik; belum diaudit): `ticker`, `as_of`, `model_version`, `forecast_move`.

**B.5 `analysis_result`** (pemilik, 117 baris): `id`, `user_id`, `ticker`, `trade_date`, `range_label` (`Latest`|`7D`|`1M`|`3M`), `kondisi`, `technical_note`, `broker_note`, `rule_version`, `created_at`. Isinya catatan aturan dan ML otomatis (`rule_version` seperti `broker-rule-v1` dan versi model ML). TIDAK ada kolom entry, SL, TP1, TP2, keyakinan, hasil. Jangan dihapus.

**B.6 Broker** (semua kosong sejak 18 Nov 2026; cadangan di schema `backup_20261118`):
- `broker_daily` (pemilik): `ticker`, `trade_date`, `broker_code`, `side` (`buy`|`sell`), `rank_in_side`, `value_idr`, `lot`, `avg_price`, `captured_at`.
- `broker_range_snapshot` (pemilik): `ticker`, `range_label` (`Latest`|`7D`|`1M`|`3M`|`custom`), `range_start`, `range_end`, `broker_code`, `side`, `value_idr`, `value_is_approx`, `lot`, `avg_price`, `captured_at`.
- `foreign_panel_daily` (pemilik): `ticker`, `trade_date`, `range_label`, `side`, `broker_code`, `rank_in_side`, `value_idr`, `lot`, `avg_price`, `source_file`, `captured_at`.
- `broker_flow_check` (pemilik): `ticker`, `trade_date`, `range_label`, `brokers_shown`, `top3_buy_shown`, `top3_sell_shown`, `mismatch_note`, `brokers_buy_shown`, `brokers_sell_shown`, `captured_at`.
- `broker_group` (pemilik, 35 baris): `broker_code`, `grp` (`ritel`|`bandar`|`asing`|`belum_diklasifikasi`|`big_player`), `rule_version`. `broker_master` (SELECT semua login, 89 baris): `broker_code`, `nama_sekuritas`.
- PERLU DICEK: dari mana "net semua" dan "net asing" per hari berasal (fungsi Python milikmu, belum ada), dan definisi "asing" (Q5). `broker_daily` mungkin hanya memuat sebagian broker teratas per sisi, sehingga net semua tidak bisa diturunkan darinya.

**B.7 Berita `market_news`** (SELECT semua login, 0 baris): `id`, `url` (unik), `title`, `source`, `published_at`, `query`, `sentiment` (numerik), `pos_hits`, `neg_hits`, `topics`, `fetched_at`. TIDAK ada: kode saham per berita, cuplikan RSS, label sentimen, ringkasan AI, nama model, versi prompt, waktu penilaian (Q8).

**B.8 Lain:** `daily_snapshot` (414 baris; kolom `stoch_rsi_a/b`, `macd_a/b` belum jelas maknanya), `teknikal_terminal_daily` (45 baris: BBCA, CBRE, CUAN, DOOH, MMIX, 4 sampai 17 Nov 2026; kolom `stoch_k`, `stoch_d`, `macd_line`, `macd_signal`, `macd_hist`, `close_price`, dst.), `run_log`. Ketiganya dibiarkan; yang dipakai aplikasi hanya `teknikal_terminal_daily` sebagai bahan uji acuan (P15).

## Lampiran C. Spesifikasi desain (ringkasan kanvas, 18 Nov 2026)

Semua angka di kanvas adalah DATA CONTOH. Acuan jendela 1440x900. Fonta IBM Plex Sans dan IBM Plex Mono.

**C.1 Palet.** bg0 `#0A0E13` (latar jendela, kolom input); bg1 `#0D1319` (bar atas, tab, bar status); panel `#10161D`; rowSel `#17212C` (baris terpilih, tombol aktif); line `#222C38` (garis panel; kontrol `#2C3846`); teks utama `#DCE4EE`; dim `#93A1B3`; mute `#7D8B9E`; teks terang sekunder `#B9C5D3`; up `#3DD68C`; down `#FF6B6B`; warn `#F2B544` (sebagian, MA20); aksen `#5AAEFF` (MA50); ml `#B49CFF` (ML, RSI). Garis grid chart `#1A232E`; garis baris `#18212B`. Tag: segar latar `#10281D` teks `#3DD68C`; sebagian latar `#3A2B0E` teks `#F2B544`; basi/negatif latar `#3A1717` teks `#FF8A8A`; kosong/info latar `#1B2430` teks `#93A1B3`; ML latar `#1E1A33` teks `#B49CFF`; teknikal latar `#16283D` teks `#5AAEFF`. Peringatan jujur: latar `#2A2410`, garis `#4A3D14`, teks `#E6D3A0`. Batang volume/histogram redup: naik `#2A7A56`, turun `#8F4343`.

**C.2 Tipografi.** Sans: teks dan label. Mono (tabular): semua angka dan kode. Skala: 26 atau 22 (kode dan harga utama), 13 sampai 14 (judul isi dan angka kunci), 12 atau 11,5 (isi tabel), 11 (judul panel HURUF KAPITAL, tebal 600, jarak huruf 0,07em), 10 sampai 10,5 (catatan, sumber, tag).

**C.3 Tata letak dan kerapatan.** Bar perintah 40, tab halaman 30, bar status 26, jarak panel 6, sudut 4. Header panel 28. Baris data 24 sampai 28. Target klik minimum 20 (desktop dengan mouse). Satu tampilan tanpa tumpuk jendela.
- Utama (referensi tinggi 1350): baris 1 tinggi 580: watchlist 290 | chart fleksibel | analisa swing 370. Baris 2 tinggi 340: Ringkasan teknikal 290 | ML 560 | Berita fleksibel. Baris 3: Pemindai watchlist (kolom: Kode, Tutup, Ubah, RSI 14, Tutup vs MA20, MACD, Vol / rata², Skor ML, Broker, Analisa swing). Watchlist: kolom Kode, grafik mini 20 hari, Tutup, Ubah, tanda B, tombol hapus; header "Watchlist · N saham + IHSG", "Broker n/7", tombol "+ Tambah".
- Chart (Utama dan Detail): area harga lalu Volume (tinggi 52), RSI (64), MACD (76); grid 6 baris; tag harga terakhir; legenda di atas chart (MA20, MA50, BB, RSI, MACD); tag "● HARGA SEGAR" + "Yahoo · tanggal · EOD". Judul: kode (26), harga (26), ▲▼ perubahan (14), "B T R P Vol ... lot" di kanan.
- Ringkasan teknikal Utama (7 baris): Tutup vs MA20, MA20 vs MA50, RSI 14, MACD histogram, ATR 14, Volume vs rata² 20h, Support / Resist 20h.
- Detail (referensi tinggi 1310): baris 1 tinggi 860: chart | kolom kanan 396 (Teknikal 268 tinggi, 10 baris: Tutup vs MA20, MA20 / MA50, RSI 14, MACD / sinyal, Histogram, Bollinger %B, ATR 14, Volume vs rata² 20h, Support 20h, Resist 20h; lalu Broker summary). Baris 2 tinggi 330: Berita | ML · riwayat prediksi 420 | Broker · net 10 hari 420.

**C.4 Shell.** Bar perintah: "zyStock" + IDX, kolom input berawalan ">" dengan petunjuk "/", placeholder "Ketik kode atau perintah — mis. BBCA, BBCA GP, SWING BBCA" (tata bahasa belum diputuskan), tag "DATA AKHIR HARI", "Penutupan Sel 17 Nov 2026". Tab: Utama, Detail saham, Analisa swing, Berita, Fundamental (tag DITUNDA), Sistem desain (di kanan). Bar status: "KESEGARAN DATA" + penanda ● ◐ ○ per sumber + versi di kanan.

**C.5 Komponen kesegaran.** ● SEGAR (hijau), ◐ SEBAGIAN (amber), ◐ BASI (merah muda), ○ KOSONG (abu), FASE BERIKUTNYA, MANUAL. "Segar = tanggal data sama dengan hari bursa terakhir. Basi = tertinggal satu hari bursa atau lebih; tabelnya diredupkan, bukan disembunyikan." Sinyal: ▲ CONDONG NAIK, ◆ NETRAL, ▼ CONDONG TURUN (LIHAT P10: ikuti istilah kontrak "peluang/netral/risiko"), MODEL AKTIF, KANDIDAT, GAGAL GATE.

**C.6 Indikator di kanvas.** MA20 amber, MA50 biru, Bollinger (20,2) abu putus-putus di Detail, RSI 14 ungu dengan pita 30 sampai 70, MACD 12·26·9 (garis biru, sinyal amber, histogram). Rentang 60H, 90H, 120H.

**C.7 Kalimat permintaan swing (templat dari kanvas).** "Analisa swing saham {KODE} (IDX) dari data zyStock per penutupan {tanggal}: harga Yahoo, skor ML model aktif, dan broker summary bila ada. Beri bias, zona entry, stop loss, TP1, TP2, tingkat keyakinan, dasar argumen per sumber, dan syarat batal. Simpan hasilnya ke analysis_result." Kalimat terakhir PERLU DICEK (Q7).

**C.8 ML.** Kartu: tag MODEL AKTIF + versi; "Horizon 10 hari bursa · diperbarui <tanggal>, 20:00 WIB"; skor besar dengan label; "Pendorong skor" (batang); peringatan jujur amber; kandidat (ml-rev10 dengan bintang "belum dibandingkan dengan pembanding yang adil", ml-ihsg-cand); "Aktivasi kandidat manual lewat repo, bukan dari aplikasi ini." Tabel riwayat (Detail): Tanggal, Skor, Arah, Hasil 10H.

**C.9 Broker summary Detail.** Header "Broker summary · Stockbit" + tag tanggal. Tag kualitas: kelengkapan ("10/10 broker terbaca"), rekonsiliasi ("Total beli = total jual ✓" atau "Selisih beli–jual 2,1%"), asing ("Net asing terbaca" atau "Net asing belum ada"). Toggle "Semua broker" / "Asing". Tabel dua sisi: Beli (kode, Net, Rata²) | Jual (kode, Net, Rata²). Baris penutup "Net semua (beli − jual)" atau "Net asing". Panel net 10 hari: dua grafik, atas "Net semua broker · lot", bawah "Net broker asing · lot" (ungu), batang 24 px, label tanggal. Status: LENGKAP, SEBAGIAN (batang outline), BASI (batang datar), BELUM ADA DATA, BUKAN WATCHLIST BROKER.

**C.10 Swing.** Kolom 300 | fleksibel | 360. Kartu hasil: Keyakinan Claude (5 segmen), Zona entry (2 input), Stop loss, TP 1, TP 2, R : R (TP1 / TP2). Donat 120 px: arc TP1 hijau, TP2 hijau muda `#A8F0CF`, Sideways abu `#7D8B9E`, Cut loss merah; angka n di tengah dan kata "selesai". Hasil riwayat: berjalan (abu), ✓ TP1 tercapai (hijau), ✓ TP2 tercapai (hijau muda), ✗ Cut loss (merah), ◆ Sideways (abu terang).

**C.11 Berita.** Lihat P13. Label sentimen: ▲ positif (hijau), ▼ negatif (merah), ◆ netral (abu), ? belum dinilai (garis putus-putus `#2C3846`, teks `#93A1B3`). Sumber: Google News RSS, CNBC RSS.

**C.12 Catatan implementasi Flutter dari kanvas.** Token dipetakan ke satu kelas `ZyColors` dan `ZyText` di `ThemeData`; komponen tag, panel, baris data dibuat sekali dan dipakai ulang; chart digambar dengan `CustomPainter`, bukan paket grafik.

## Lampiran D. Usulan 003: RLS baca-saja (USULAN, belum disetujui, belum dijalankan)

Tujuan: sesuaikan kenyataan dengan PUTUSAN "tabel yang dibaca aplikasi dibatasi RLS baca-saja". Jalankan SETELAH kamu membaca dan memutuskan, lewat SQL Editor Supabase (bukan lewat Claude Code), idealnya lebih dulu di cabang (branch) database atau di jam sepi. Edge Function memakai `service_role` yang melewati RLS, jadi tidak terpengaruh. Pengecualian: apa pun yang menulis memakai sesi penggunamu (misalnya sesi pengambilan broker di browser) akan berhenti bisa menulis; cek dulu (Q2). Skrip saya tidak dijalankan dan belum diuji.

```sql
begin;

-- 1. Ganti kebijakan ALL milik pemilik menjadi SELECT saja untuk tabel yang hanya dibaca aplikasi.
--    watchlist DIKECUALIKAN (aplikasi perlu menambah dan menonaktifkan baris).
do $$
declare
  t text;
  p record;
begin
  foreach t in array array[
    'analysis_result','broker_daily','broker_flow_check','broker_group',
    'broker_range_snapshot','daily_snapshot','foreign_panel_daily',
    'ml_cycle','ml_prediction','ml_vol','run_log','teknikal_terminal_daily'
  ] loop
    for p in
      select policyname from pg_policies
      where schemaname = 'public' and tablename = t and cmd = 'ALL'
    loop
      execute format('drop policy %I on public.%I', p.policyname, t);
    end loop;
    execute format(
      'create policy %I on public.%I for select to authenticated using (user_id = (select auth.uid()))',
      t || '_app_baca', t);
  end loop;
end $$;

-- 2. Cabut hak yang tidak pernah dipakai REST dan tidak dilindungi RLS (TRUNCATE dkk.).
revoke truncate, trigger, references on all tables in schema public from anon, authenticated;
-- Anon tidak punya kebijakan di tabel mana pun; cabut juga hak tulisnya sebagai lapisan kedua.
revoke insert, update, delete on all tables in schema public from anon;

commit;
-- Uji: login sebagai aplikasi, coba insert ke ml_prediction -> harus ditolak; select tetap jalan.
-- Pemulihan bila perlu: buat kembali kebijakan ALL per tabel (nama lama tercatat di pg_policies sebelum dijalankan; simpan dulu hasil
--   select tablename, policyname, cmd, qual, with_check from pg_policies where schemaname='public';)
```

Catatan tindak lanjut: kebijakan tabel `teknikal_terminal_daily` sekarang berperan `public` (bukan `authenticated`); skrip di atas menggantinya dengan kebijakan `authenticated`. Tabel `watchlist` tetap memakai kebijakan `ALL` pemilik; kalau mau lebih sempit, pisahkan menjadi `insert` dan `update` saja dan hapus izin `delete`.
