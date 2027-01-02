# Status audit bug dan batasan zyStock (2 Jan 2027)

Sumber daftar: `batasan-logika-keamanan-2026-12-16.md` (73 batasan, BUG-01 sampai BUG-12).
Dicek terhadap `origin/main` dashboard `a8ee342` dan repo ML `main` `f3e2023`. Cabang laptop bisa lebih maju dan belum dicek dari sini.

## Bagian C: bug

| Bug | Status | Bukti (lokasi kode) |
|---|---|---|
| BUG-01 jam desktop tidak maju | Sudah beres | `lib/bersama/pembaru_live.dart` `penjagaJamProvider` (timer periodik, invalidate `waktuSekarangProvider` saat hari berganti) |
| BUG-02 analisa versi berbeda saling menutupi | Sudah beres | `lib/data/repositories/swing_repository_live.dart` kunci dedupe memuat `rule_version`, urutan ber-tiebreak `id` |
| BUG-03 batas 200 baris memotong jurnal | Sebagian | Sudah berhalaman (`ambilBerhalaman`, batas 5000 di `swing_repository.dart`). Belum ada tanda "sebagian" bila batas tercapai |
| BUG-04 "basi" palsu 20.00 sampai 20.25 | Sudah beres | `lib/core/status/sumber_status.dart` `jamBatasCronWib = 21` |
| BUG-05 analisa A lolos meski data basi | Belum | `supabase/functions/analisa-swing/index.ts` hanya `last_date < ref_date`. Perbaikan perlu hari bursa seharusnya (kalender libur). Perubahan di Edge Function, belum dikerjakan |
| BUG-06 batas 7 (sekarang 10) broker hanya di UI | Sebagian | Invalidate di `finally` sudah ada (`panel_watchlist_detail.dart`). Batas hanya di UI (`bolehTambahB`, `maksBrokerWatchlist = 10`). Trigger atau CHECK di database belum diverifikasi |
| BUG-07 Realtime putus tanpa tanda | Sebagian | `lib/bersama/pembaru_live.dart` callback status dan baca ulang saat tersambung lagi. Tanda "terputus" di UI belum diverifikasi |
| BUG-08 total berita menghitung hari kosong sebagai 0 | Diperbaiki (1.12.1) | `lib/features/berita/panel_statistik_berita.dart`: total tampil "-" bila ada hari belum terambil |
| BUG-09 grafik menggambar "tidak ada data" sebagai nol | Sebagian | Bar win rate HP diperbaiki (`kelompok_jurnal_hp.dart`, 1.12.1). Volume null di `lib/features/teknikal_saham/adaptor/adaptor_grafik.dart` (`?? 0`) belum: perlu ubah tipe `BarContoh` dan painter |
| BUG-10 hari volume 0 dibuang saat ingest | Belum diperiksa | `market-ml` tidak ada di repo ML `main`. [KEPUTUSAN] pertahankan atau simpan dengan tanda |
| BUG-11 perbandingan rahasia tidak waktu-konstan | Sebagian | `news-ingest` diperbaiki (ML commit `55d4405`, butuh deploy ulang). `broker-ingest` sudah aman. `makro-ingest` dan `market-ml` tidak ada di repo ML `main` |
| BUG-12 ekspor jurnal ke folder Unduhan salah | Sudah beres | `lib/features/swing/jurnal/ekspor_jurnal.dart` memakai `getDownloadsDirectory` dengan cadangan |

## Bagian A dan B yang sudah saya lihat di kode

- Penulisan dari app hanya ke tabel yang diizinkan CLAUDE.md (`watchlist`, `permintaan_analisa`, `permintaan_laptop`, `chat_hp`, `chat_hp_pesan`, `swing_analisa` insert). Tidak ada `rpc` yang menulis di `lib/`.
- Tidak ada `select('*')` di `lib/`. Tidak ada `service_role`, kunci Anthropic, atau kunci Gemini di `lib/`, `env/`, `scripts/`.

## Belum dicek dari sini (perlu setelan dasbor atau sumber yang tidak ada di repo)

- K-M1: `verify_jwt` dan rahasia 13 Edge Function yang tidak ada sumbernya di repo.
- K-M3: pendaftaran akun baru harus tetap mati (setelan Auth).
- K-S1, K-S2: perlindungan kata sandi bocor dan MFA.
- K-S10: grant per kolom untuk `watchlist` (perlu SQL, disetujui Ikhsan dulu).

## Keputusan yang perlu Ikhsan

- BUG-10: hari volume 0 dibuang atau disimpan dengan tanda.
- BUG-05: sumber kalender libur untuk pemeriksaan data basi di Edge Function.
- K-S10 dan BUG-06 (database): SQL grant per kolom dan trigger batas 10 broker, ditampilkan dulu sebelum diterapkan.
