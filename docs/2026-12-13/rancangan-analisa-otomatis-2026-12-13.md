# Rancangan tombol "Analisa dengan Claude" (otomatis), 13 Des 2026

Status: USULAN desain, belum implementasi. Riwayat putusan 13 Des: 10.26 WIB pilih B (laptop), lalu 10.45 WIB diganti ke A (Supabase + API key Ikhsan) sebagai uji coba; kanvas kembali ke versi Supabase. Lihat rangkuman-analisa-otomatis-2026-12-13.md. Kanvas mobile: https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4 , baris "Analisa swing", artboard 24-28 (AntreanAnalisa, MintaAnalisa, ProsesAnalisa, HasilAnalisa, GagalAnalisa) dan tombol baru di Detail (13). Nomor artboard 24-30 lama bergeser jadi 29-35.

## 1. Alur manual sekarang (dicek 13 Des)
- App hanya menyalin kalimat (`lib/core/swing/kalimat_permintaan.dart`, `TombolSalinSwing` di `panel_minta_analisa.dart`): kode, tanggal penutupan data, minta bias/zona entry/SL/TP1/TP2/keyakinan/argumen/syarat batal. Konstanta `targetSimpanSwing` masih `analysis_result` (PERLU DICEK, data baru ditulis ke `swing_analisa`).
- Ikhsan menempel kalimat ke Claude Code, yang membaca Supabase dan menulis baris ke `swing_analisa` dengan service role (format: `zystock/swing/format-baris-swing_analisa.md`).
- Supabase (kueri baca-saja 13 Des): `swing_analisa` 4 baris (BBCA, MMIX 23 Nov; CBRE 26 Nov; COCO 27 Nov). Belum ada tabel antrean. Tabel terkait hanya `swing_analisa` dan `swing_status`. Ada 19 Edge Function, tidak ada yang memanggil Claude.

## 2. Desain (ringkas)
- Detail: tombol lavender "Analisa ulang dengan Claude" di bawah kartu analisa (atau "Minta analisa Claude" bila belum ada), keterangan analisa terakhir dan perkiraan waktu.
- Tab Analisa: tombol "Analisa ulang" langsung di kartu Perlu keputusan (Batal, Terlewat, Kedaluwarsa), daftar "Permintaan analisa" (status, waktu, lama proses), pemakaian hari ini dan biaya bulan ini, tombol "Minta analisa saham lain".
- Lembar konfirmasi: data yang dipakai dengan status segar/sebagian/basi, perkiraan waktu, biaya, kuota hari ini, catatan bahwa analisa lama tidak dihapus (baris baru, `menggantikan_id`), saklar notifikasi, tombol cara lama (salin kalimat) tetap ada.
- Berjalan: 5 tahap (Antre, Mengambil data, Claude menganalisa, Memeriksa dan menyimpan, Selesai), waktu berjalan, batal hanya saat antre, tombol nonaktif selama berjalan (cegah tekan ganda; satu permintaan aktif per saham).
- Selesai: notifikasi "Analisa BBCA siap", kartu analisa baru bertanda Baru, perbandingan dengan analisa lama, catatan permintaan, pemeriksaan otomatis sebelum simpan (tick IDX, SL < zona < TP1 < TP2, keyakinan 1-5, sumber argumen valid).
- Gagal: tidak menjawab (batas waktu), data harga basi (ditolak sebelum dikirim), hasil tidak lolos pemeriksaan, sudah berjalan, batas harian, laptop mati (opsi B saja).

## 3. Dasar teknis dan koreksi
Kedua opsi memakai tabel antrean baru (mis. `permintaan_analisa`: ticker, status, tahap, dibuat, selesai, galat, id hasil). Nama tabel USULAN, dibuat lewat repo ML (aturan k).

PERLU PUTUSAN IKHSAN, berlaku untuk kedua opsi: app harus MENULIS satu baris permintaan (dan membatalkan miliknya saat antre). Ini melanggar aturan b CLAUDE.md (hanya watchlist yang boleh ditulis), jadi perlu pengecualian sempit seperti Q2. Panggilan Edge Function dari app juga termasuk "menulis" secara efek.

Opsi A, Edge Function + Anthropic API (rekomendasi koordinator):
- Kunci API disimpan sebagai secret Edge Function (tidak di app atau repo, jadi aturan c tetap terpenuhi). Butuh akun Claude Console berbayar per token, terpisah dari langganan Claude.
- Perkiraan biaya (harga daftar per 3 Nov 2026: Opus 5.5 $4 input / $20 output per juta token): sekitar 25 ribu token input + 8 ribu output termasuk thinking ≈ $0,26 ≈ Rp4.300 (kurs Rp16.500 diasumsikan, belum dicek). Sonnet 5.5 ($2/$10) sekitar separuhnya. Ini dugaan; ukur dari `usage` setelah uji pertama.
- Batas Edge Function (docs Supabase): wall clock 150 dtk di paket Free, 400 dtk di paket berbayar; CPU 2 dtk (I/O tidak dihitung). Analisa dengan thinking bisa lebih dari 150 dtk, jadi di paket Free ada risiko terputus. PERLU DICEK paket Supabase Ikhsan; mitigasi: streaming + `EdgeRuntime.waitUntil`, effort lebih rendah, atau pekerja pg_cron yang memecah langkah.
- Prosedur analisa harus dipindah ke kode (prompt tetap + perakitan data), bukan Claude Code interaktif. Hasil bisa sedikit berbeda dari cara sekarang; dipakai structured output + pemeriksaan sebelum insert.

Opsi B, pekerja di laptop dengan Claude Code:
- Skrip di laptop memantau antrean lalu menjalankan Claude Code mode non-interaktif dengan prosedur yang sama seperti sekarang. Kualitas paling dekat dengan analisa manual dan memakai langganan (batas pemakaian paket berlaku). Kesesuaian otomatisasi dengan ketentuan langganan PERLU DICEK.
- Laptop harus menyala, tersambung, dan login; dari HP saat laptop mati, permintaan hanya menunggu.

Notifikasi saat app ditutup: rencana Android sekarang hanya notifikasi lokal (WorkManager) dan Realtime berhenti di latar belakang. WorkManager periodik minimal 15 menit, jadi "notifikasi 2-4 menit" butuh tugas sekali jalan dengan jeda (mis. cek di menit ke-4 dan ke-10, tidak tepat waktu saat Doze) atau FCM (keputusan lama: FCM bila perlu). USULAN: tugas sekali jalan dulu.

Batas: USULAN 5 analisa per hari, satu permintaan aktif per saham, batas waktu 6 menit; permintaan yang gagal karena batas waktu tidak menghabiskan kuota.

Desktop: tombol yang sama di panel Minta analisa, di samping "Salin permintaan" yang tetap ada. Desain desktop menyusul setelah opsi diputuskan.

Analisa ini bahan belajar, bukan saran investasi.
