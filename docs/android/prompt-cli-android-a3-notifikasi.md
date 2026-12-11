# A3: Notifikasi lokal, ringkasan malam, Pengaturan (tahap 2)

---

Repo zyStock-terminal-dashboard, cabang `fitur/android`. Baca `CLAUDE.md`. A2 harus hijau. Commit `A3-android: ...`. Tidak push.

## Rancangan: baca dulu
Baca `docs/2026-12-07/rangkuman-implementasi-mobile-2026-12-07.md` bagian 4 (fakta swing_status), 6 (notifikasi), dan 10 (risiko). Bila prompt ini berbeda dengan rangkuman, ikuti `CLAUDE.md` lalu rangkuman, dan laporkan bedanya.

## Desain: lihat dulu sebelum menulis UI
Sebelum membuat atau mengubah widget apa pun, buka SEMUA gambar ini dengan alat Read dan jelaskan singkat apa yang kamu lihat:
- `docs/android/desain/png/09-ringkasan-bagian1.png`
- `docs/android/desain/png/09-ringkasan-bagian2.png`
- `docs/android/desain/png/10-pengaturan-bagian1.png`
- `docs/android/desain/png/10-pengaturan-bagian2.png`
- `docs/android/desain/png/14-notifikasi.png`
- `docs/android/desain/png/15-izin.png`
Ukuran, warna, dan jarak persisnya ada di HTML/CSS artboard yang sama di `docs/android/desain/sumber/`. Aturan bila berbeda ada di `docs/android/desain/README.md`.
Setelah layar jadi, ambil tangkapan layar app (`adb exec-out screencap -p`), bandingkan dengan gambar di atas, dan laporkan bedanya.

## Tujuan
Satu notifikasi ringkasan per hari bursa sekitar 22.00 WIB (K9), tanpa Firebase (K7), tanpa tulis apa pun ke Supabase. Layar Ringkasan malam (artboard 9, 14, 15) dan Pengaturan (artboard 10).

## Pemeriksaan lebih dulu
1. `swing_status` sudah terpasang (3 Des, `zyStock-machine-learning/sql/012`) dan dibaca lewat `SwingRepository.statusSemua()`; kolomnya di `docs/kontrak-data.md` bagian 12. Evaluasi server jalan 21.30 WIB Senin sampai Jumat. Pakai kolom `mendekati_level` apa adanya; jangan menghitung ambang 2% sendiri.
2. `v_orbit_harian` menyimpan 11 hari (`hari_ke` 0 sampai 10, 0 terbaru), jadi perubahan bisa dibandingkan dari view. Apakah kode `big_akum`, `big_dist`, `ritel_akum`, `ritel_dist` terisi untuk hari lampau: PERLU DICEK. Bila tidak, simpan keadaan malam sebelumnya secara lokal dan laporkan.
3. Sebelum APK dipasang di HP, minta Ikhsan memastikan RLS Q2 dan hak tulis tingkat tabel pada `swing_analisa` (rangkuman bagian 10). Jangan menjalankan kueri atau SQL tanpa izin tertulis.

## Paket dan Android
`flutter_local_notifications: ^23.0.4`, `workmanager: ^0.10.10` (periksa pub.dev lagi). Ikuti halaman paket: compileSdk 37, AGP 9.1.1, desugaring `desugar_jdk_libs` 2.1.4, Java 17. Izin `POST_NOTIFICATIONS`. Tanpa `SCHEDULE_EXACT_ALARM`. Panggil `launchUrl` langsung, bukan `canLaunchUrl`.

## Langkah

**A3.1 Logika murni** di `lib/core/seluler/` (tanpa Flutter):
- Boleh bertindak hanya setelah 21.30 WIB pada hari bursa: bukan Sabtu/Minggu, bukan `liburBursa`, dan `kalenderLiburTersedia` benar. Tahun tanpa kalender: diam (jangan menebak). Kalender 2027 belum dicocokkan ke IDX: PERLU DICEK, laporkan.
- Dedup: satu ringkasan per tanggal bursa.
- Saham yang dibisukan tidak ikut ringkasan (R7).
- Penyusun ringkasan, urutan: status level yang berubah (ENTRY, TP1, TP2, SL, TERLEWAT, BATAL, AMBIGU, KEDALUWARSA; yang menuntut keputusan diberi tanda), mendekati level (`swing_status.mendekati_level`, dihitung server), analisa kedaluwarsa besok (batas 10 bar sebelum entry, parameter fungsi server; USULAN; hitung bar harian, bukan hari kalender), BIG/RITEL berubah jadi konsisten AKUM/DIST (7D dan 1M searah, saham B, hanya saat berubah), Perhatian baru (Stoch RSI >95 atau <5, ubah harian ≥4%), jumlah yang perlu keputusan, kesegaran data.
- Teks memakai tanggal data ("data Jum, 5 Des"), bukan "hari ini". Tanpa perubahan tetap dikirim: "Tidak ada perubahan status; data segar". Sampai 22.30 data belum masuk: sebut. Data basi/sebagian ditulis begitu. Status "dari bar harian", bukan peringatan seketika.

**A3.2 Pemeriksaan latar.** WorkManager periodik tiap 1 jam dengan syarat jaringan. Isolate latar menginisialisasi Supabase dengan konfigurasi `--dart-define` yang sama dan sesi dari secure storage. Perilaku secure storage di isolate latar: PERLU DIUJI di HP, laporkan hasilnya. Hanya `select` kolom eksplisit. Sekalian prefetch cache watchlist dan analisa (R9).
Gagal (offline): tidak ada notifikasi palsu. Sesi habis: satu notifikasi "Masuk ulang untuk melanjutkan ringkasan", lalu berhenti (R14).

**A3.3 Notifikasi.** Satu channel per jenis. Ketuk ringkasan membuka layar Ringkasan malam; ketuk satu saham membuka `/analisa?kode=BBCA` (R2). Teks tidak memuat token atau data broker rinci.

**A3.4 Layar Ringkasan malam.** Menyimpan 10 ringkasan terakhir lokal (R3). Tampilan kosong untuk pertama kali (artboard 16).

**A3.5 Pengaturan.** Saklar per jenis (aktif bawaan: status level, BIG/RITEL, Perhatian, kesegaran; mati bawaan: analisa baru tersimpan, sinyal ML, berita per saham, fundamental mingguan), bisukan saham (R7), status izin dengan tombol ke pengaturan sistem, tautan pengaturan baterai dengan saran "Tidak dibatasi" (R15), waktu pemeriksaan terakhir, waktu data diperbarui, salin log galat lokal tanpa token/isi data (R16), versi dan commit (R25), keluar. Izin diminta saat Ikhsan menyalakan saklar notifikasi pertama kali (artboard 15), bukan saat app pertama dibuka.

## Tes
Unit untuk tiap aturan waktu (21.29/21.30 WIB, akhir pekan, libur, tahun tanpa kalender, dedup, ringkasan kosong, data basi). Widget: Pengaturan menyimpan saklar ke preferences. Tombol "uji notifikasi" hanya di build debug.

## Cara uji di HP
Uji izin ditolak lalu diberikan. Biarkan satu minggu hari bursa, catat jam notifikasi tiba dan waktu pemeriksaan terakhir. Bila sering terlambat atau hilang, laporkan; FCM hanya diputuskan Ikhsan setelah data itu.

## Selesai bila
analyze bersih, tes hijau, notifikasi uji tampil di HP, tidak ada penulisan ke Supabase (cek diff).
