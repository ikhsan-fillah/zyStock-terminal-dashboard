# Laporan tahap C1: dasar chat dari HP (27 Des 2026)

## Selesai

Syarat tahap: SQL 026 diterapkan Ikhsan 27 Des 2026 dan diperiksa dengan kueri baca-saja (tabel, RLS, hak, pemicu, job cron 30, publikasi Realtime cocok dengan berkas). CLAUDE.md aturan b dan c sudah diubah (commit `3464aed`).

| Bagian | Berkas |
|---|---|
| Model, status, tahap, galat (CP11, CP12, CP16) | `lib/core/chat_hp/model_chat_hp.dart` |
| Repositori live, satu-satunya yang menulis dua tabel chat (CP2) | `lib/data/repositories/chat_hp_repository.dart` |
| Repositori contoh di memori, tanpa jaringan (CP3) | `lib/data/repositories/chat_hp_repository_contoh.dart` |
| Provider dan pemeriksaan "tabel ada" (CP3) | `lib/data/repositories/providers_chat_hp.dart` |
| Simpanan chat di HP, terhapus saat keluar akun (CP27) | `lib/data/seluler/chat_hp_cache.dart` |
| Pemasangan | `lib/main.dart`, `lib/data/seluler/providers_seluler.dart` |
| Pengecualian kebijakan untuk berkas persis itu | `test/kebijakan/hanya_membaca_test.dart` |

CP28: `GalatChatHp` hanya membawa jenis galat, tidak membawa teks dari server, pertanyaan, atau jawaban. Ada tesnya.

## Tidak dikerjakan

- Belum ada layar, tombol, atau pekerja desktop. Tidak ada yang berubah di tampilan.
- Belum ada satu pun permintaan ke Supabase sungguhan dari kode ini. Semua tes memakai klien HTTP tiruan atau repositori contoh.

## Beda dari gambar

Tidak ada gambar di tahap ini.

## PERLU DICEK

- Sinyal Realtime (`pertanyaanBaru`) belum diuji dengan server sungguhan. Bila tidak berbunyi, pekerja desktop (C2) tetap memeriksa berkala.
- Daftar chat dibatasi 200 baris terbaru. Dengan penghapusan otomatis 30 hari angka itu seharusnya cukup.
