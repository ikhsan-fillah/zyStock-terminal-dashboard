# Prompt Claude CLI: uji coba analisa swing otomatis lewat Supabase, 13 Desember 2026

Pendamping: `rangkuman-analisa-otomatis-2026-12-13.md`. Prompt AO0-AO3 dijalankan di repo **zyStock-machine-learning** (skema dan Edge Function ada di sana, aturan k). Jalankan berurutan; tiap prompt berhenti dengan laporan dan menunggu Ikhsan bilang "lanjut". Tidak ada push.

## Aturan bersama (tempel di awal sesi)
```
Baca CLAUDE.md repo ini dan rangkuman-analisa-otomatis-2026-12-13.md.
- Jangan pernah menulis API key, service_role, atau kata sandi ke file, log, commit, atau chat. ANTHROPIC_API_KEY hanya dibaca dari secret Edge Function (Deno.env).
- Perubahan database hanya SQL aditif. Tampilkan SQL lengkap ke Ikhsan dan terapkan hanya setelah Ikhsan menjawab "setuju" untuk SQL itu. Verifikasi sesudahnya dengan kueri baca-saja.
- Jangan mengubah atau menghapus data swing_analisa, swing_status, ML, broker_group yang ada.
- Jangan menebak nama tabel, kolom, atau API pustaka. Bila tidak yakin, cek skema atau dokumentasi resmi; bila tetap tidak ada, tulis PERLU DICEK dan berhenti.
- Panggilan ke Claude memakai SDK resmi @anthropic-ai/sdk (npm: di Deno) dan dokumentasi resmi Anthropic. Model claude-opus-5-5, effort diatur eksplisit, keluaran terstruktur.
- Commit kecil "AOn: ringkasan". Tidak ada push.
```

## AO0 Persiapan dan pemeriksaan (tanpa perubahan)
```
1. git status; bila ada perubahan belum dikomit, berhenti dan tanya.
2. Buat cabang fitur/analisa-otomatis-20261213 dari cabang kerja terbaru (laporkan cabang mana).
3. Laporkan: struktur folder Edge Function dan cara deploy di repo ini; pola fungsi ml_invoke* dan secret yang dipakai; kolom swing_analisa (cek skema langsung, baca-saja); sumber data harga (price_history), ML (prob_up, base_rate, model aktif), broker BIG/RITEL 7D (view yang ada).
4. Cari prosedur analisa swing yang dipakai Claude Code sekarang (CLAUDE.md, docs, format-baris-swing_analisa.md, prosedur teknikal). Ringkas aturannya; ini akan jadi prompt sistem.
5. Cek apakah tabel antrean sudah ada (seharusnya belum) dan apakah tabel tick IDX ada (Q11). Bila tidak ada, fungsi pemeriksaan tick ditulis di kode berdasarkan aturan tick BEI yang berlaku; tandai sumber aturannya PERLU DICEK oleh Ikhsan.
Berhenti dan laporkan.
```

## AO1 Tabel antrean (SQL, perlu "setuju")
```
1. Tulis sql/NNN_permintaan_analisa.sql (nomor lanjutan) sesuai rangkuman bagian 4: tabel, CHECK status/tahap, indeks unik parsial satu permintaan aktif per user per ticker, fungsi before insert untuk batas harian 5 (USULAN; konstanta mudah diubah), RLS (select milik sendiri; insert milik sendiri status antre; update milik sendiri antre -> batal saja), dan publikasi Realtime untuk tabel ini.
2. Tulis juga job pg_cron penyapu tiap 2 menit (rangkuman bagian 3 butir 3) dalam file yang sama atau terpisah.
3. Uji di Postgres lokal bila ada. Tampilkan SQL lengkap ke Ikhsan. Terapkan HANYA setelah "setuju". Verifikasi: tabel, kebijakan RLS, cron terdaftar.
Berhenti dan laporkan.
```

## AO2 Edge Function analisa-swing
```
1. Buat Edge Function analisa-swing dengan verify_jwt = true. Masukan: { id } permintaan. Cek baris milik pengguna JWT dan berstatus antre; bila bukan, 403/409.
2. Balas 202 segera; kerja di EdgeRuntime.waitUntil. Perbarui status/tahap di tiap langkah (berjalan: ambil_data -> analisa -> periksa -> simpan).
3. ambil_data: 120 bar harga terakhir; hitung MA20, MA50, MACD, Stoch RSI, S/R sederhana; ML prob_up + base_rate (jelaskan di prompt bahwa prob_up = peluang menyentuh batas atas lebih dulu, bandingkan dengan base_rate, bukan 0,5; ML pendukung minor); broker BIG/RITEL 7D bila ada, "-" bila tidak. Tolak (ditolak, alasan) bila tidak ada bar pada hari bursa terakhir.
4. analisa: satu panggilan Messages API (streaming, ambil pesan akhir), prompt sistem = prosedur dari AO0, keluaran terstruktur dengan schema sesuai kolom swing_analisa (arah naik/sideways/turun, zona_bawah, zona_atas, sl, tp1, tp2, keyakinan 1-5, argumen [{sumber: teknikal|ml|broker|konteks, teks}], syarat_batal, level_batal). Tangani stop_reason refusal dan max_tokens sebagai gagal dengan alasan jelas. Pasang batas waktu internal ±120 detik agar sempat menulis status gagal sebelum 150 detik.
5. periksa: tick IDX, urutan level, nilai enum. Gagal -> status gagal, alasan "tidak lolos pemeriksaan", tidak disimpan.
6. simpan: insert swing_analisa (user_id eksplisit, tanggal = penutupan acuan, rule_version 'swing-claude-api-v1', bias sesuai aturan kolom lama, menggantikan_id = analisa terakhir saham itu milik pengguna). Update permintaan: selesai, swing_analisa_id, model, token_input, token_output, durasi_ms.
7. Jangan deploy dulu. Tunjukkan kode ke Ikhsan, minta Ikhsan memasukkan secret ANTHROPIC_API_KEY sendiri di dashboard, lalu deploy setelah Ikhsan bilang siap.
Berhenti dan laporkan.
```

## AO3 Uji coba 3-5 saham
```
1. Ikhsan memilih 3-5 saham dengan harga segar (contoh: BBCA, CUAN, MMIX, CBRE, satu saham non-broker).
2. Untuk tiap saham: insert permintaan sebagai Ikhsan (login dengan kunci publishable + akun Ikhsan yang diketik Ikhsan sendiri di terminal, tidak disimpan), panggil fungsi dengan JWT itu, tunggu status akhir.
3. Catat tabel: saham, status, durasi, token input/output, perkiraan biaya (harga daftar Opus 5.5, kurs yang Ikhsan tentukan), lolos pemeriksaan, arah dan level hasil.
4. Uji keadaan tolak: tekan ganda (permintaan kedua harus ditolak indeks unik), saham dengan harga basi, batas harian.
5. Tulis hasil ke docs/2026-12-13/hasil-uji-analisa-otomatis-2026-12-13.md. Rekomendasi: lanjut Supabase (semua < ±100 dtk) atau pindah/cadangan (VPS atau laptop). Ikhsan menilai mutu analisa dibanding analisa manual.
Berhenti. Tombol di app Android/desktop dikerjakan di prompt terpisah setelah hasil uji disetujui.
```
