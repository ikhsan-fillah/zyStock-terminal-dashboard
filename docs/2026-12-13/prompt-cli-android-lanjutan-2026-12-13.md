# Prompt CLI: lanjutan revisi app Android, 13 Desember 2026

Untuk Ikhsan. Jalankan di repo `zyStock-terminal-dashboard` (laptop: `D:\PROJECT\zystock\zyStock-terminal-dashboard`).

Baca dulu `docs/2026-12-13/rangkuman-status-revisi-2026-12-13.md`. Prompt REV1 sampai REV11 dari 9 Des TIDAK dijalankan lagi, karena sudah dikerjakan di cabang `fitur/android-revisi-20261209`.

Prompt ini hanya memeriksa dan mencatat. Tidak ada perubahan kode.

---

## Aturan

- Cabang: `fitur/android-ux-20261211`. Cek dengan `git branch --show-current`. Jangan pindah ke `main`.
- Jangan push. Jangan buat PR. Jangan commit.
- Jangan add `env/app.json`, `flutter_01.png`, atau folder `.claude/`.
- Jangan ubah `lib/` atau `test/`. Bila ada yang perlu diubah, tulis di laporan dan berhenti untuk item itu.
- Jangan membuat APK.
- Hanya baca Supabase. Tidak ada insert, update, delete, upsert, atau rpc tulis. Tidak ada kunci atau rahasia di repo.
- Nama tabel dan kolom hanya dari `docs/kontrak-data.md` dan Lampiran B. Bila ada beda dengan kode, laporkan dan berhenti (aturan j di CLAUDE.md).

## L1: keadaan dan tes dasar

1. `git status --short` dan `git log --oneline -n 30`. Catat commit HEAD.
2. `flutter analyze`. Catat hasilnya apa adanya.
3. `flutter test`. Catat jumlah lulus dan gagal. Bila ada yang gagal, jangan perbaiki. Catat nama tes dan pesan galatnya.

## L2: cek klaim REV1 sampai REV10 dan K-R1 sampai K-R5

Untuk tiap butir, cari dengan grep dan baca bagiannya. Tulis "ADA" atau "TIDAK" dengan `path:baris`.

- REV1: `TimeoutException` masuk `JenisGagal.server`, di `lib/data/seluler/lapisan_cache.dart`.
- REV2: getter `offline` hanya dari kunci utama. Kunci kesegaran tidak memicu banner.
- REV3: `segarkanSemua` menghapus tanda gagal sebelum mengambil ulang, di `kontrol_cache.dart`.
- REV4: `batasTungguKesegaran` = 8 dtk. Ringkasan IHSG tidak menunggu lebih lama dari itu.
- REV5: acuan tanggal dari `ref_date` (`hari_bursa.dart`, `sumber_status.dart`). Di libur, tidak ada unduh ulang bila `ref_date` sama dengan hari bursa terakhir.
- REV6: jalur baca memakai `tulisAsync`. Penulisan memakai `writeAsString` dengan `flush` lalu `rename`.
- REV7: kunci bar per saham (`bar|TICKER`). Default `barAwalDetail` 250, langkah 250, maks 1300.
- REV8: `ListView.builder` di `halaman_tab.dart`.
- REV10: tombol "Tutup" di `kartu_kesegaran_detail.dart`. Kartu hilang saat status segar.
- K-R3: teks "SERVER LAMBAT" tidak ada di `lib/` (hasil grep harus kosong).

Bila ada yang TIDAK ADA atau berbeda dari rangkuman, catat sebagai selisih dan lanjut ke item berikutnya.

## L3: galat 504 dari paket `postgrest` (T6)

- Baca versi `postgrest` di `pubspec.lock`.
- Baca sumber paketnya di pub cache (cek variabel `PUB_CACHE`; bila kosong, pakai `%LOCALAPPDATA%\Pub\Cache`). Cari bagian yang membentuk `PostgrestException` dari respons non-JSON.
- Tulis hasilnya: respons 504 non-JSON jadi `PostgrestException` atau tidak, dengan path dan baris. Bila tidak bisa dibaca, tulis "BELUM TERBUKTI". Jangan menebak.

## L4: pembaca data yang belum lewat cache (T12)

- Grep `lib/` untuk pemanggilan Supabase langsung (`.from(`) dan untuk `hargaRepositoryProvider`.
- Daftar pembaca yang tidak lewat `RepositoriCache`, dengan `path:baris`. Jangan ubah apa pun.

## L5: definisi status kalender vs hari bursa (T15)

- Baca bagian `v_price_freshness` di `docs/kontrak-data.md`, serta `lib/core/berita/hari_bursa.dart`.
- Tulis apakah app memakai `ref_date` dan `lag_days` (selisih hari kalender) atau hari bursa, dan di titik mana. Laporkan saja.

## L6: perbarui rangkuman bila ada selisih

- Bila L2 sampai L5 menemukan selisih, tambahkan bagian "Hasil verifikasi 13 Des" di `docs/2026-12-13/rangkuman-status-revisi-2026-12-13.md` dengan tanggal hari ini.
- Jangan mengubah berkas di `docs/2026-12-09/` atau `docs/2026-12-11/`.

## L7: template hasil ukur HP

- Buat `docs/2026-12-13/hasil-ukur-2026-12-13.md`. Isinya tabel dari bagian 8 rangkuman 9 Des (Muat pertama, Muat kedua, Mode pesawat, 504, Coba lagi). Kolom "Hasil" dibiarkan kosong.
- JANGAN mengisi angka. Ikhsan yang mengukur di HP.

## Laporan akhir ke Ikhsan

- HEAD dan daftar commit baru sejak `615ef7d` (bila ada).
- Hasil `flutter analyze` dan `flutter test` apa adanya.
- Tabel L2 (ADA atau TIDAK, dengan `path:baris`).
- Hasil L3, L4, dan L5.
- Berkas baru yang dibuat (path). Tidak ada commit dan tidak ada push.
- Keputusan yang masih terbuka dari bagian 4 rangkuman status: database (draf `sql/015` di repo ML), pengukuran HP, konfirmasi CBRE untuk REV12, dan keputusan push atau PR.

Tidak ada langkah database di prompt ini. Penerapan `sql/015_freshness_tabel.sql` dibahas di thread ML setelah Ikhsan setuju.
