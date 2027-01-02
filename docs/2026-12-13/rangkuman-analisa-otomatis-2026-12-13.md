# Rangkuman: analisa swing Claude otomatis lewat Supabase (uji coba), 13 Desember 2026

Sumber: thread "Desain kanvas mobile Android zyStock" (13 Des 2026). Desain: kanvas https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4 , baris Analisa swing: AntreanAnalisa, MintaAnalisa, ProsesAnalisa, HasilAnalisa, GagalAnalisa, dan tombol di Detail. Prompt: `prompt-cli-analisa-otomatis-2026-12-13.md` di folder yang sama.

## 1. Putusan
- PUTUSAN Ikhsan 13 Des 10.45 WIB: jalur Supabase + API key Claude milik Ikhsan, mulai dengan UJI COBA. Opsi laptop (Claude Code) dan VPS gratis dicadangkan bila uji gagal.
- Paket Supabase: Free (dicek 13 Des). Batas Edge Function 150 detik wall clock per pemanggilan, CPU 2 detik (I/O tidak dihitung), kuota 500.000 pemanggilan/bulan. Pemakaian sekarang diperkirakan 1.000-2.000/bulan, jadi kuota aman; yang berisiko hanya batas 150 detik.
- Kriteria uji (USULAN): 3-5 saham; lanjut bila semua selesai di bawah ±100 detik dan lolos pemeriksaan. Bila sering lewat batas: pindah ke VPS (Oracle Always Free) atau laptop sebagai cadangan.

## 2. Perlu persetujuan Ikhsan sebelum kode
1. Pengecualian aturan b CLAUDE.md (usulan teks): "Selain watchlist, aplikasi boleh: insert baris milik sendiri ke `permintaan_analisa` berstatus `antre`; mengubah baris milik sendiri menjadi `batal` selama masih `antre`; memanggil Edge Function `analisa-swing` dengan sesi login. Selain itu tetap dilarang."
2. Tabel antrean baru `permintaan_analisa` (SQL aditif di repo ML, aturan k). SQL ditampilkan dulu, diterapkan setelah "setuju".
3. Secret `ANTHROPIC_API_KEY` dimasukkan sendiri oleh Ikhsan di dashboard Supabase (Edge Functions > Secrets). Kunci tidak pernah ditulis di chat, repo, atau app.

## 3. Arsitektur
1. App: insert baris `permintaan_analisa` (ticker, status `antre`), lalu panggil Edge Function `analisa-swing` dengan JWT pengguna dan id permintaan.
2. Edge Function (`verify_jwt = true`, cek pemilik baris): balas 202 segera, kerja lanjut di latar (`EdgeRuntime.waitUntil`), tetap di dalam batas 150 detik.
   - Tahap `ambil_data`: harga 120 bar terakhir dari `price_history`, indikator (MA20, MA50, MACD, Stoch RSI, S/R) dihitung di fungsi, ML (`prob_up` dan `base_rate`; ML hanya pendukung minor), broker BIG/RITEL 7D bila ada. Tolak bila harga basi (tidak ada bar pada hari bursa terakhir).
   - Tahap `analisa`: satu panggilan Messages API, SDK resmi `@anthropic-ai/sdk` lewat `npm:`, model `claude-opus-5-5`, effort diatur eksplisit, keluaran terstruktur (JSON schema sesuai kolom `swing_analisa`). Prompt sistem = prosedur analisa yang sekarang (arah 3 nilai, aturan MA20, keyakinan menilai rencana, DOWN TREND tetap punya rencana pantul, level_batal).
   - Tahap `periksa`: tick IDX, SL < zona_bawah <= zona_atas < TP1 < TP2, keyakinan 1-5, `arah` dan `sumber` argumen dalam nilai yang diizinkan. Gagal = tidak disimpan.
   - Tahap `simpan`: insert `swing_analisa` baris baru (user_id eksplisit, `rule_version = 'swing-claude-api-v1'`, `menggantikan_id` = analisa terakhir saham itu), update permintaan `selesai` + `swing_analisa_id`, durasi, token input/output.
3. pg_cron penyapu tiap 2 menit: permintaan `antre` lebih dari 2 menit dipanggil ulang; `berjalan` lebih dari 3 menit ditandai `gagal` ("terputus di batas waktu").
4. App: Realtime saat terbuka; saat tertutup, WorkManager sekali jalan di menit ke-4 dan ke-10 untuk notifikasi.

## 4. Kolom `permintaan_analisa` (USULAN, nama final di SQL)
id uuid, user_id uuid (default auth.uid()), ticker text, status (`antre`, `berjalan`, `selesai`, `gagal`, `ditolak`, `batal`), tahap (`ambil_data`, `analisa`, `periksa`, `simpan`), dibuat, mulai, selesai timestamptz, alasan text, swing_analisa_id uuid, model text, token_input int, token_output int, durasi_ms int.
- RLS: authenticated select milik sendiri; insert milik sendiri hanya status `antre`; update milik sendiri hanya `antre` -> `batal`. Penulisan lain hanya service role (Edge Function).
- Indeks unik parsial: satu permintaan aktif (`antre`/`berjalan`) per user per ticker.
- Batas harian (USULAN 5) dicek di fungsi `before insert`; gagal karena batas waktu tidak dihitung.

## 5. Keamanan
- 17 dari 19 Edge Function yang ada tidak memeriksa JWT (temuan 13 Des, belum diubah; keputusan terpisah). `analisa-swing` WAJIB `verify_jwt = true` dan cek pemilik baris, karena memakai kredit API.
- Data Stockbit (broker) dikirim ke API Claude untuk analisa pribadi; tidak dipublikasikan.
- Analisa bersifat edukatif, bukan saran investasi.

## 6. Biaya (dugaan, diukur saat uji)
Opus 5.5 $4 input / $20 output per juta token (daftar harga 3 Nov 2026). Perkiraan ±25 ribu token input + ±8 ribu output (termasuk thinking) ≈ $0,26 ≈ Rp4.300 (kurs Rp16.500 diasumsikan). Angka nyata dari kolom token di `permintaan_analisa`.

## 7. Belum termasuk
- Tombol di app Android dan desktop: setelah uji lolos (prompt terpisah nanti).
- Desain desktop untuk tombol ini: setelah uji.
