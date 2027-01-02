# Rangkuman: analisa swing otomatis versi B di desktop (Claude Code di laptop), 15 Desember 2026

Status: USULAN desain, belum implementasi dan belum ada kode. PUTUSAN Ikhsan 15 Des 2026 09.08 WIB: bukan cadangan, tetapi pembagian implementasi. Versi A (Supabase Edge Function + API key) untuk app mobile, versi B (Claude Code di laptop) untuk app desktop, karena app desktop berjalan di laptop yang otomatis menyala saat fitur dipakai. Desain dulu sebelum kode.

Artboard: kanvas desktop https://claude.ai/artifact/5eusEmVVVYphToKiGd5cvg , artboard "3d · Analisa otomatis Claude di laptop" (AnalisaLaptop), interaktif dengan lima keadaan: Siap, Konfirmasi, Berjalan, Selesai, Gagal (tujuh penyebab).

Dokumen terkait (folder sama): rangkuman-analisa-otomatis-2026-12-13.md dan rancangan-analisa-otomatis-2026-12-13.md (opsi A dan B versi 13 Des).

## 1. Jawaban atas pertanyaan Ikhsan

- Benar, dengan satu syarat: tombol di desktop bisa langsung menjalankan Claude Code lokal sebagai proses anak. Tidak perlu worker latar belakang dan tidak perlu tabel antrean `permintaan_analisa`. Alasannya: selama tombol ditekan di app desktop, laptop sudah menyala. (Opini saya, beralasan: lebih sederhana daripada antrean.)
- Mobile tidak bisa memicu B, karena laptop bisa mati. Jadi B hanya di desktop; mobile tetap memakai A bila uji A lolos.
- Koreksi: "tanpa antrean" tidak berarti "tanpa aturan". Hasil analisa tetap harus masuk `swing_analisa`, dan itu butuh jalur tulis yang melanggar aturan b CLAUDE.md (app hanya baca, kecuali `watchlist`). Lihat bagian 3.
- Koreksi kecil: laptop "menyala" belum berarti siap. Perlu juga Claude Code terpasang, login, dan Windows tidak tidur di tengah analisa (perlu dicek di laptop).

## 2. Fakta yang diverifikasi (sumber, dicek 15 Des 2026)

- Sumber 1: dokumentasi Claude Code, mode headless (code.claude.com/docs/en/headless). `claude -p "<prompt>"` berjalan non-interaktif. `--output-format json` dengan `--json-schema` mengembalikan field `structured_output`. Flag `--allowedTools`, `--permission-mode`, dan `--permission-prompts none` mengatur izin tanpa orang. Exit code 0 berarti sukses, non-nol berarti gagal.
- Sumber 1 (penting): `--bare` TIDAK memakai login langganan dan butuh `ANTHROPIC_API_KEY`. Jadi B harus berjalan TANPA `--bare` supaya memakai langganan.
- Sumber 1: bila SIGTERM dikirim, proses berhenti dengan exit code 143 dan turn yang sedang berjalan tidak selesai. Untuk menyelesaikan turn, kirim SIGINT dulu.
- Sumber 2, bantuan Claude untuk Pro dan Max (support.claude.com/en/articles/11145838-using-claude-code-with-your-pro-max-plan): ada batas sesi 5 jam dan batas mingguan, dan keduanya dipakai bersama Claude dan Claude Code. Bila `ANTHROPIC_API_KEY` ada di environment, Claude Code memakai kunci itu dan tagihan masuk ke API. Di laptop, variabel ini harus dipastikan kosong.
- Sumber 2: halaman itu TIDAK menyebut apakah pemakaian otomatis atau terjadwal diizinkan atau dihitung berbeda. BELUM DIVERIFIKASI. Perlu dibaca di ketentuan penggunaan (Usage Policy / ketentuan langganan) sebelum B diandalkan.
- BELUM DIVERIFIKASI: nama perintah `claude` di Windows (mungkin `claude.cmd`) dan perilaku `Process` di app Flutter Windows. Perlu dicoba di laptop.

## 3. Jalur tulis hasil

PUTUSAN Ikhsan 15 Des 2026 09.36 WIB (kartu): opsi 1, app memvalidasi lalu menyimpan lewat sesi login.

Teks pengecualian aturan b, PUTUSAN Ikhsan 15 Des 2026 13.39 WIB ("setuju"; belum masuk CLAUDE.md, dimasukkan saat implementasi): "Selain watchlist, app desktop boleh insert baris milik sendiri ke `swing_analisa`, hanya dari fitur analisa otomatis versi B dan hanya setelah hasil lolos pemeriksaan di app (tick IDX, urutan SL < zona < TP1 < TP2, keyakinan 1 sampai 5, nilai arah dan sumber sah). Update dan delete tetap dilarang."

Kebutuhan skema untuk thread ML (aturan k, lewat docs/permintaan-skema.md): kebijakan RLS insert di `swing_analisa` untuk role `authenticated`, hanya baris milik sendiri; rencana Q2 (authenticated hanya select) mendapat pengecualian ini. SQL ditampilkan dulu dan diterapkan setelah Ikhsan setuju. Kolom pemilik sudah dicek 15 Des: `user_id` (uuid, NOT NULL, default `auth.uid()`). Rincian dan SQL usulan: permintaan-skema-insert-swing-analisa-2026-12-15.md.

Opsi yang tadinya ditimbang:

Masalah: B harus menulis baris ke `swing_analisa`. Aturan b hanya mengizinkan tulis ke `watchlist`. Aturan c melarang `service_role` di kode atau repo. Rencana Q2 (RLS baca-saja) akan membuat role `authenticated` hanya bisa `select`.

Opsi:
1. App memvalidasi JSON hasil (tick IDX, SL < zona bawah <= zona atas < TP1 < TP2, keyakinan 1 sampai 5, nilai `arah` dan `sumber` argumen) lalu insert ke `swing_analisa` memakai sesi login Ikhsan. Perlu pengecualian aturan b yang sempit (satu tabel, baris milik sendiri) dan kebijakan insert untuk `swing_analisa` di Q2. Tidak ada `service_role` di laptop. REKOMENDASI saya (opini): kunci `service_role` tidak perlu keluar dari server, dan cakupan pengecualiannya sama dengan usulan untuk opsi A.
2. Proses Claude di laptop menulis langsung memakai `service_role` dari environment laptop. Tidak perlu ubah RLS, tetapi kunci dengan hak penuh ada di laptop dan dipicu dari app. TIDAK direkomendasikan.
3. Hasil hanya tampil di app, lalu Ikhsan menyalinnya ke Supabase secara manual. Tidak melanggar aturan, tetapi tidak otomatis.

## 4. Rancangan alur B di desktop (USULAN)

1. Tombol "Analisa dengan Claude" di panel Minta analisa, di samping "Salin permintaan" yang tetap ada.
2. App menyusun data dari Supabase dengan kueri baca-saja seperti sekarang: 120 bar terakhir, indikator, `prob_up` dan `base_rate`, broker 7D bila ada. Harga basi ditolak sebelum dikirim.
3. App menjalankan `claude -p` tanpa `--bare` dan tanpa `ANTHROPIC_API_KEY` di environment. Prompt memakai prosedur analisa yang sama. Flag: `--output-format json`, `--json-schema` dengan skema kolom `swing_analisa`, `--permission-prompts none`, dan tanpa alat (analisa tidak perlu Bash atau baca file). Cara mematikan semua alat perlu dicek di dokumen CLI.
4. Batas waktu di app (PUTUSAN 15 Des 14.55 WIB: 3 menit; menggantikan usulan 6 menit). Bila lewat: kirim SIGINT, lalu SIGTERM bila perlu. Tandai "gagal: batas waktu". Kegagalan ini tidak menghabiskan kuota.
5. App memeriksa `structured_output`. Bila lolos, app menulis sesuai pilihan di bagian 3. Bila gagal, app menampilkan alasan.
6. Progres di layar: tahap (ambil data, analisa, periksa, simpan), waktu berjalan. Tombol nonaktif selama berjalan (PUTUSAN 15 Des 14.55 WIB: satu analisa aktif untuk seluruh app). Tombol keluar app diberi peringatan bila analisa sedang berjalan.
7. Hasil tampil di tab Analisa dan Detail sebagai baris baru (`menggantikan_id` ke analisa terakhir), dengan `rule_version = 'swing-claude-cli-v1'` (PUTUSAN 15 Des 14.55 WIB).
8. Kuota 5 per hari WIB (PUTUSAN 15 Des 14.55 WIB) dihitung dari baris `swing_analisa` hari ini dengan `rule_version` B. Ini tanpa tabel antrean.

## 5. Risiko dan batasan

- Laptop harus menyala, sudah login Claude Code, dan app terbuka selama analisa. Cegah laptop tidur selama analisa perlu dicek.
- Kuota langganan dipakai bersama. Batas 5 jam bisa habis di tengah analisa; dokumen Claude menyebut "wrapping up" untuk kasus itu.
- Ketentuan penggunaan untuk otomatisasi belum diverifikasi (lihat bagian 2).
- Hasil bisa berbeda dari analisa manual, karena prosedurnya sama tetapi pelaksananya berbeda.
- Data Stockbit dikirim ke Claude untuk riset pribadi, sama seperti sekarang. Tidak dipublikasikan.
- Analisa ini bersifat edukatif dan teknis, bukan saran investasi.

## 6. Catatan memori proyek

- Memori proyek mencatat "Analisa Claude dijalankan MANUAL dari terminal". B mengubah itu menjadi tombol otomatis di desktop. Ini sesuai permintaan Ikhsan, tetapi catatan memori perlu diperbarui setelah keputusan.
- Sudah diputuskan 15 Des: A dan B sama-sama dipakai (A di mobile, B di desktop). Karena dua jalur menulis ke tabel yang sama, `rule_version` membedakan asalnya (USULAN: `swing-claude-api-v1` untuk A, `swing-claude-cli-v1` untuk B).

## 7. Terbuka, menunggu Ikhsan

1. Pilihan jalur tulis (bagian 3).
2. Pengecualian aturan b untuk insert `swing_analisa` (teks usulan mengikuti pilihan 1).
3. Uji di laptop: `claude -p` jalan dari app Windows, `ANTHROPIC_API_KEY` kosong, satu analisa uji tanpa menulis ke database.
4. Kuota 5 per hari: terpisah untuk A dan B, atau satu kuota bersama (USULAN: terpisah, karena biayanya beda: A memakai kredit API, B memakai kuota langganan).

## 8. Langkah berikutnya (tanpa kode sebelum putusan)

- Artboard 3d sudah dibuat (lihat atas). Revisi mengikuti komentar Ikhsan.
- Setelah putusan jalur tulis: prompt CLI untuk uji `claude -p` di laptop (tanpa menulis ke database), lalu prompt implementasi desktop.
- Versi A tetap jalan lewat Supabase untuk mobile (dokumen 13 Des).
