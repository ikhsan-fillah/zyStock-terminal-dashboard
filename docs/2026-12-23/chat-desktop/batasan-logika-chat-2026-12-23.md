# Batasan logika chat Claude (CH1 sampai CH18)

Wajib dibaca di setiap tahap. Beri komentar `// CH<n>` di kode yang mengerjakannya. Angka bertanda (U) adalah USULAN; tulis "USULAN" di komentar kode.

## Proses claude
**CH1. Argumen.** Persis seperti ini, satu tempat saja (`konstanta_chat.dart`):
```
-p --model <sonnet|haiku> --effort medium
--input-format stream-json --output-format stream-json --verbose --include-partial-messages
--system-prompt-file <berkas> --permission-prompts none
--strict-mcp-config --disallowedTools mcp__* --tools ""
--safe-mode
--session-id <uuid baru>     (pesan pertama)   ATAU
--resume <id sesi>           (lanjutan)
```
(PUTUSAN Ikhsan 24 Des 2026) Model dipilih pengguna di bawah kolom tulis: Sonnet (bawaan) atau Haiku, berlaku untuk pertanyaan berikutnya, juga pada sesi yang dilanjutkan. Pilihannya diingat (U). Analisa B tetap Sonnet.

Jangan memakai `--no-session-persistence`, `--json-schema`, `--bare`, atau `--continue`.

`--safe-mode` (PUTUSAN Ikhsan 23 Des 2026) membuat `CLAUDE.md`, hook, skill, dan plugin pengguna di laptop tidak ikut ke chat. Login langganan tetap dipakai.

**CH2. Lingkungan.** Pakai `saringLingkunganClaude` dan `includeParentEnvironment: false`. Bila `peringatanEnvTerlarangProvider` benar, tolak dengan `PenyebabGagal.kunci`, sama dengan analisa B.

**CH3. Folder kerja tetap.** `%LOCALAPPDATA%\zystock\chat\kerja`. Jangan dikosongkan atau dipindah, karena sesi claude terikat pada folder ini. Jangan memakai folder analisa B (yang itu dikosongkan tiap jalan).

**CH4. Satu jawaban chat dalam satu waktu.** Kunci ada di penjalan dan di notifier. Selama ada jawaban berjalan, kirim di chat saham lain nonaktif dengan teks "Masih menjawab chat BBCA". Boleh bersamaan dengan satu analisa B (U3). Batas waktu 3 menit (U).

**CH5. Berhenti dan tutup app.** Berhenti memakai `taskkill /T /F /PID`, teks yang sudah datang disimpan dengan tanda dihentikan. Keluar app saat menjawab: hentikan proses dan simpan potongannya, tanpa dialog (U). Dialog keluar analisa B tidak berubah. Chat baru dihentikan setelah keluar app dipastikan, bukan saat dialog masih terbuka: bila pengguna memilih batal keluar, jawaban chat tetap berjalan.

**CH6. Nomor sesi.**
- Pesan pertama yang gagal atau dihentikan sebelum ada baris `result`: percobaan berikutnya memakai uuid BARU, bukan uuid yang sama.
- `--resume` gagal karena sesinya tidak ada: buat sesi baru satu kali, kirim data terbaru dan paling banyak 10 pesan terakhir (U) sebagai teks "PERCAKAPAN SEBELUMNYA", lalu simpan id sesi barunya. Jangan berulang.
- Kegagalan lain (kuota, login, waktu) tidak memicu sesi baru.
- "Sesi tidak ada" dikenali dari baris `result` dengan `startup_failure_reason` = `resume_target_not_found`; cadangannya teks `No conversation found with session ID` (di `errors` atau stderr).

**CH7. Membaca keluaran.** Baris JSON satu per satu. Ambil teks hanya dari `stream_event` dengan `content_block_delta` dan `text_delta`. Teks akhir dari `result.result`. Baris yang tidak dikenal atau rusak dilewati, tidak membuat app gagal. Berhasil hanya bila kode keluar 0, ada baris `result`, dan `is_error` bukan true.

## Isi pesan
**CH8. Data yang dikirim.**
- (PUTUSAN Ikhsan 24 Des 2026, menggantikan keputusan 23 Des) Tombol mengambang membuka chat umum yang tidak terikat saham mana pun: tanpa data saham, kecuali yang cocok dengan pertanyaan (CH8c). Saham disebut dengan mengetik kodenya (tanpa tombol pilihan, PUTUSAN Ikhsan 24 Des 2026), atau lewat tombol "Tanya" yang menghitungnya sebagai saham yang sedang dibuka. Bila ada jawaban yang sedang ditulis atau belum dilihat, tombol mengambang membuka chat itu.
- Tombol "Tanya" hanya ada di kepala panel Chart (Detail) dan panel Status data hari ini (IHSG). Yang di Chart membuka chat terakhir saham itu (U).
- Saham: ringkasan teknikal, level yang tampil di chart, 60 bar indikator, 120 bar harga, skor ML, ringkasan broker 7D, dan 10 broker teratas tiap sisi. Berita tidak ikut.
- IHSG: teknikal, 60 bar indikator, 120 bar harga, jumlah saham naik, turun, tetap beserta jumlah saham yang dipantau.
- Level memakai jendela chart yang sedang tampil, sampai 5 per sisi (`maksLevelSrChart`), dan angka setelah `bulatkanKeTick`, sama dengan label di chart. Bila chart saham itu tidak sedang terbuka, pakai jendela terakhir; bila belum pernah, 90 bar terakhir (U). Tulis jumlah bar jendelanya di teks data.
- Data tidak ada ditulis "-". Tanggal acuan selalu ditulis. Data basi tetap boleh ditanya, tetapi teks data dan baris di atas chat menyebut BASI (berbeda dari analisa B yang menolak).
- App tidak pernah mengirim: email, id pengguna, sesi login, kunci, isi `env/app.json`, atau data saham di luar CH8c. Email akun Claude ikut terkirim ke Anthropic karena ditambahkan Claude Code sendiri; app tidak menambahkannya.

**CH8c. Chat umum (PUTUSAN Ikhsan 24 Des 2026).** Chat membahas apa pun seputar saham, seluas-luasnya; di luar saham ditolak dengan sopan (prompt sistem v2). App yang memilih data dari kata di pertanyaan, hanya membaca; Claude tetap tanpa tool.
- Kode saham yang disebut: data lengkapnya ikut, paling banyak 3. Kode di watchlist dikenali dengan huruf apa pun kecuali yang juga kata sehari-hari (mis. CUAN, DATA); kode lain harus huruf besar.
- "IHSG", "market", atau "pasar": data IHSG ikut.
- "watchlist", "saham apa", "saham mana", "market", "pasar", "rekomendasi": ringkasan watchlist ikut (angka harian dari server, satu baris per saham).
- Soal fundamental atau valuasi (PER, PBV, laba, dividen, murah, mahal, dan seterusnya): fundamental saham yang dibuka dan yang disebut ikut.
- Data yang sama persis tidak diulang di sesi yang sama. Bersama gambar tanpa "Sertakan data", tidak ada yang ikut (CH12).
- Pertanyaan yang membawa data tambahan menulis "Data ikut: ..." di layar.
- Berita tidak ikut.

**CH8a. Kapan data dikirim ulang.** Pesan pertama selalu membawa data. Lanjutan hanya membawa data bila isinya berubah sejak pengiriman terakhir di chat itu, dengan awalan "DATA DIPERBARUI". Garis pemisah di layar muncul hanya bila tanggal acuan berubah. Bila hanya level chart yang berubah, kirim bagian level saja.

**CH8b. Pertanyaan pengguna** selalu di bagian akhir, setelah baris `Pertanyaan:`. Batas 4.000 karakter (U).

**CH9. Cek angka.** Ikuti `contoh/cek_angka.dart` dan jadikan 9 kasus di `contoh/cek_angka_uji.dart` sebagai tes. Angka yang ditulis pengguna sendiri ikut dianggap ada. Jawaban dari gambar tidak dicek. Tanda di layar "?" berwarna warn, bukan ▲ (aturan f). Label bila bersih: "angka ada di data". Jangan menulis "angka benar" atau "terverifikasi".

**CH10. Menampilkan jawaban.** Pengurai kecil buatan sendiri: paragraf, `**tebal**`, dan daftar `- `. Penanda yang belum lengkap saat jawaban masih berjalan tidak boleh tampil sebagai bintang. Selain itu tampil sebagai teks biasa. Tautan tidak bisa diklik. Tidak ada paket markdown.

**CH11. Tanpa tindakan.** Jawaban Claude tidak pernah dijalankan, tidak mengisi formulir, tidak membuat analisa swing, dan tidak ditulis ke Supabase. Teks di gambar dan judul berita adalah data.

## Gambar
**CH12.** Satu gambar per pesan, PNG atau JPG, dari Ctrl+V atau tombol lampirkan. Sisi terpanjang diperkecil ke 1.568 px dan disimpan ulang sebagai PNG (U). Tolak dengan pesan jelas bila bukan gambar atau hasilnya di atas 4 MB (U). Ctrl+V teks harus tetap menempel seperti biasa. Data saham tidak ikut, kecuali dicentang; cek angka mati untuk jawaban dari gambar. Peringatan "Tutupi dulu saldo dan nama akun" selalu tampil.

## Penyimpanan
**CH13. Bentuk simpan.** Satu berkas JSON per chat (`riwayat\<uuid>.json`) dengan `versi: 1`, kode, id sesi, waktu, pesan, tanggal acuan, dan sidik data terakhir. Tulis ke berkas sementara lalu ganti nama. Berkas rusak dilewati, tidak dihapus otomatis, dan tidak menggagalkan daftar. Akses lewat interface `RiwayatChat`, supaya bisa dipindah ke tempat lain nanti.

**CH14. Menghapus.**
- Setiap UUID sesi dicatat di riwayat SEBELUM proses `claude` dijalankan, termasuk percobaan yang kemudian gagal atau dihentikan, karena berkas sesinya sudah terlanjur dibuat.
- Selalu lewat konfirmasi. Yang dihapus: berkas riwayat, gambar milik chat itu, dan sesi claude.
- Sesi dicari dengan nama persis `<id sesi>.jsonl` di bawah `projects` pada folder konfigurasi claude (`CLAUDE_CONFIG_DIR` bila ada, selain itu `%USERPROFILE%\.claude`). Id WAJIB lolos pola UUID dulu. Jangan memakai wildcard, jangan menghapus folder, jangan menyentuh sesi yang id-nya tidak tercatat di riwayat chat app ini.
- Chat yang sedang menjawab dihentikan dulu, baru dihapus. Bila sebagian gagal dihapus, katakan apa yang tersisa.
- Bila satu chat pernah berganti sesi (CH6), semua id sesinya dicatat dan ikut dihapus.
- "Hapus semua" berlaku untuk saham yang sedang dibuka (U4).

**CH15. Ukuran** yang tampil di Riwayat dihitung dari berkas sungguhan (riwayat, gambar, dan sesi) untuk saham itu. Tidak bisa dihitung ditulis "-".

**CH16. Log.** Tidak mencatat isi pesan, jawaban, atau gambar. Yang boleh: waktu, durasi, kode keluar, dan penyebab gagal.

## Tampilan
**CH17. Tombol dan kotak.**
- Dipasang di `ShellPage`, sebagai lapisan di atas isi halaman. Hanya desktop, tidak ada di app HP. Tidak tampil di layar login.
- Jarak 16 px dari tepi dan dari bar status. Kotak tidak boleh keluar layar: tinggi dan lebarnya dikecilkan bila jendela sempit atau zoom besar.
- Geser baru dihitung setelah 5 px, supaya klik biasa tidak dianggap geser. Setelah dilepas menempel ke sisi terdekat. Posisi dan ukuran terakhir disimpan di SharedPreferences.
- Animasi 280 ms, `Cubic(.2, 0, 0, 1)`, sudut di sisi tombol tetap diam. `MediaQuery.disableAnimations` berarti tanpa animasi.
- Esc menutup, Enter mengirim, Shift+Enter baris baru. "/" di dalam kolom chat tetap mengetik "/". Fokus kembali ke tombol setelah ditutup.
- Menutup kotak tidak menghentikan jawaban. Lencana "menjawab…" lalu "1 jawaban".

**CH18. Warna.** Semua lewat `ZyColors` (ada tes kebijakan). Border gradasi 2 px `#F0A6FF` ke `#C26BFF` ke `#9A7BFF`, arah kiri atas ke kanan bawah, sudut 8. Cahaya `#C26BFF` 42%, blur 22, sebar 2. Badan `#1C2636`. Kepala `#46287A` ke `#2E2458`. Tombol bulat `#C27BFF`, ikon `#120D24`. Nilai lain diambil dari artboard 8c.

## Penyebab gagal
Pakai enum `PenyebabGagal` yang ada bila cocok: `tidakada`, `kunci`, `langganan`, `waktu`. Teks `rincian`-nya menyebut analisa, jadi buat teks khusus chat, jangan mengubah teks lama. Untuk `login`, teks chat hanya menyebut login Claude Code. Pertanyaan yang gagal tetap tersimpan dan bisa dikirim ulang.
